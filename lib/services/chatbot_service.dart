import 'dart:convert';

import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;

import '../models/habit.dart';
import '../models/location_reminder.dart';
import '../models/meal_entry.dart';
import '../models/memory.dart';
import '../models/reminder.dart';
import '../models/sleep_entry.dart';
import '../models/tip_entry.dart';
import '../models/user_profile.dart';
import '../models/water_entry.dart';
import 'database_service.dart';

/// A single turn shown in the chat UI.
class ChatMessage {
  ChatMessage({required this.text, required this.fromUser});

  final String text;
  final bool fromUser;
}

/// Gives the model tools that read and write the local Isar database, so the
/// user can manage everything by chatting.
///
/// This talks to the Gemini REST API directly instead of using the (now
/// deprecated) `google_generative_ai` package: Gemini 3 puts a
/// `thoughtSignature` on function-call parts and requires it to be echoed back
/// exactly, and the SDK drops it — which makes tool calls fail with
/// "Function call is missing a thought_signature". By keeping the raw JSON
/// turns we round-trip those signatures untouched.
class AiService {
  AiService({required this.onDataChanged, required String apiKey})
    : apiKey = apiKey.trim();

  /// Called after any tool that mutates the database, so the UI can refresh.
  final Future<void> Function() onDataChanged;

  /// Supplied by the user at startup (or from the key dialog), never bundled.
  final String apiKey;

  static const String _modelName = 'gemini-3.1-flash-lite';

  static final Uri _endpoint = Uri.parse(
    'https://generativelanguage.googleapis.com/v1beta/'
    'models/$_modelName:generateContent',
  );

  final DatabaseService _db = DatabaseService.instance;
  final http.Client _client = http.Client();

  /// Raw conversation turns, kept exactly as the API returns them so that
  /// thought signatures survive the round trip.
  final List<Map<String, Object?>> _contents = [];

  /// Sends [prompt] and keeps answering the model's tool calls until it
  /// produces a normal text reply.
  Future<String> send(String prompt) async {
    _contents.add({
      'role': 'user',
      'parts': [
        {'text': prompt},
      ],
    });

    for (int step = 0; step < 8; step++) {
      final Map<String, Object?> body = await _generate();
      final List<Map<String, Object?>> parts = _partsOf(body);
      _contents.add({'role': 'model', 'parts': parts});

      final List<Map<String, Object?>> calls = parts
          .where((Map<String, Object?> p) => p['functionCall'] != null)
          .toList();
      if (calls.isEmpty) {
        final String reply = _textOf(parts).trim();
        return reply.isEmpty ? 'Done.' : reply;
      }

      final List<Map<String, Object?>> responses = [];
      for (final Map<String, Object?> part in calls) {
        final Map<String, Object?> call = (part['functionCall'] as Map)
            .cast<String, Object?>();
        final String name = call['name']?.toString() ?? '';
        final Map<String, Object?> args =
            (call['args'] as Map?)?.cast<String, Object?>() ?? {};
        final Map<String, Object?> result = await _runTool(name, args);
        responses.add({
          'functionResponse': {'name': name, 'response': result},
        });
      }
      _contents.add({'role': 'function', 'parts': responses});
    }

    return 'Done.';
  }

  Future<Map<String, Object?>> _generate() async {
    final http.Response response = await _client.post(
      _endpoint.replace(queryParameters: {'key': apiKey}),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'contents': _contents,
        'systemInstruction': {
          'parts': [
            {'text': _systemPrompt},
          ],
        },
        'tools': [
          {'functionDeclarations': _toolDeclarations},
        ],
      }),
    );

    final Map<String, Object?> json = (jsonDecode(response.body) as Map)
        .cast<String, Object?>();

    if (response.statusCode != 200) {
      final Object? error = json['error'];
      final String message = error is Map
          ? (error['message']?.toString() ?? 'Request failed.')
          : 'Request failed (${response.statusCode}).';
      throw Exception(message);
    }
    return json;
  }

  /// Asks the model for a single short, personalised tip. Uses no tools and
  /// does not touch the chat history.
  Future<String> generateTip(Map<String, Object?> snapshot) async {
    final http.Response response = await _client.post(
      _endpoint.replace(queryParameters: {'key': apiKey}),
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': _tipPrompt},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {
                'text':
                    'Here is my health data as JSON:\n'
                    '${jsonEncode(snapshot)}\n\nGive me today\'s tip.',
              },
            ],
          },
        ],
      }),
    );

    final Map<String, Object?> json = (jsonDecode(response.body) as Map)
        .cast<String, Object?>();
    if (response.statusCode != 200) {
      final Object? error = json['error'];
      final String message = error is Map
          ? (error['message']?.toString() ?? 'Request failed.')
          : 'Request failed (${response.statusCode}).';
      throw Exception(message);
    }
    return _textOf(_partsOf(json)).trim();
  }

  static List<Map<String, Object?>> _partsOf(Map<String, Object?> body) {
    final List<Object?>? candidates = body['candidates'] as List<Object?>?;
    if (candidates == null || candidates.isEmpty) return [];
    final Map<String, Object?> candidate = (candidates.first as Map)
        .cast<String, Object?>();
    final Map<String, Object?> content =
        (candidate['content'] as Map?)?.cast<String, Object?>() ?? {};
    final List<Object?>? parts = content['parts'] as List<Object?>?;
    if (parts == null) return [];
    return parts
        .whereType<Map>()
        .map((Map p) => p.cast<String, Object?>())
        .toList();
  }

  static String _textOf(List<Map<String, Object?>> parts) => parts
      .where((Map<String, Object?> p) => p['text'] != null)
      .map((Map<String, Object?> p) => p['text'].toString())
      .join('\n');

  // --- Tools ---------------------------------------------------------------

  static final List<Map<String, Object?>> _toolDeclarations = [
    {
      'name': 'get_data',
      'description': 'Get the current stored data for the user. Use "summary" for everything.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'dataType': {
            'type': 'ARRAY',
            'description':
                'Which data to read: profile, meals, sleep, habits, summary.',
            'items': {'type': 'STRING'},
          },
        },
        'required': ['dataType'],
      },
    },
    {
      'name': 'get_data_range',
      'description': 'Get and total the user data between two dates.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'dataType': {
            'type': 'ARRAY',
            'description': 'Which data to read: meals, sleep.',
            'items': {'type': 'STRING'},
          },
          'startTime': {
            'type': 'STRING',
            'description': 'Start, format yyyy-MM-dd or dd-mm-yyyy HH:mm.',
          },
          'endTime': {
            'type': 'STRING',
            'description': 'End, format yyyy-MM-dd or dd-mm-yyyy HH:mm.',
          },
        },
        'required': ['dataType', 'startTime', 'endTime'],
      },
    },
    {
      'name': 'add_meal',
      'description':
          'Log a meal the user ate. Always estimate and pass kcal, protein, '
          'carbs and fat (in grams) for the whole meal, even when the user '
          'only describes the food.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'title': {'type': 'STRING', 'description': 'Short name of the meal.'},
          'slot': {
            'type': 'STRING',
            'description': 'Breakfast, Lunch, Dinner or Snack.',
          },
          'kcal': {'type': 'NUMBER'},
          'protein': {'type': 'NUMBER', 'description': 'grams'},
          'carbs': {'type': 'NUMBER', 'description': 'grams'},
          'fat': {'type': 'NUMBER', 'description': 'grams'},
          'note': {'type': 'STRING'},
          'dateTime': {
            'type': 'STRING',
            'description': 'When eaten, yyyy-MM-dd HH:mm. Defaults to now.',
          },
          'items': {
            'type': 'ARRAY',
            'description': 'Individual foods in the meal.',
            'items': {
              'type': 'OBJECT',
              'properties': {
                'name': {'type': 'STRING'},
                'portion': {'type': 'STRING'},
                'kcal': {'type': 'NUMBER'},
              },
              'required': ['name'],
            },
          },
        },
        'required': ['title'],
      },
    },
    {
      'name': 'edit_meal',
      'description': 'Change the details of an already logged meal.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {'type': 'INTEGER', 'description': 'Id from get_data.'},
          'title': {'type': 'STRING'},
          'slot': {'type': 'STRING'},
          'kcal': {'type': 'NUMBER'},
          'protein': {'type': 'NUMBER'},
          'carbs': {'type': 'NUMBER'},
          'fat': {'type': 'NUMBER'},
          'note': {'type': 'STRING'},
        },
        'required': ['id'],
      },
    },
    {
      'name': 'delete_meal',
      'description': 'Delete a logged meal by id.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {'type': 'INTEGER', 'description': 'Id from get_data.'},
        },
        'required': ['id'],
      },
    },
    {
      'name': 'log_sleep',
      'description': 'Record how many hours the user slept.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'hours': {'type': 'NUMBER'},
          'date': {
            'type': 'STRING',
            'description': 'Morning of waking, yyyy-MM-dd. Defaults to today.',
          },
        },
        'required': ['hours'],
      },
    },
    {
      'name': 'log_water',
      'description':
          'Record how many glasses of water the user drank (1 glass ≈ 250 ml). '
          'Pass the new total for the day.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'glasses': {
            'type': 'INTEGER',
            'description': 'Total glasses of water for the day.',
          },
          'date': {
            'type': 'STRING',
            'description': 'Day to log, yyyy-MM-dd. Defaults to today.',
          },
        },
        'required': ['glasses'],
      },
    },
    {
      'name': 'add_habit',
      'description': 'Create a new habit to track.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'name': {'type': 'STRING'},
          'schedule': {
            'type': 'STRING',
            'description': 'e.g. Every day, Weekdays.',
          },
        },
        'required': ['name'],
      },
    },
    {
      'name': 'toggle_habit',
      'description':
          'Mark a habit done for today (or undo it). Creates it if missing.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'name': {'type': 'STRING'},
        },
        'required': ['name'],
      },
    },
    {
      'name': 'update_profile',
      'description':
          'Save personal details such as name, age, height, weight or goal.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'fullName': {'type': 'STRING'},
          'age': {'type': 'INTEGER'},
          'gender': {'type': 'STRING'},
          'heightCm': {'type': 'NUMBER'},
          'weightKg': {'type': 'NUMBER'},
          'activityLevel': {'type': 'STRING'},
          'goal': {'type': 'STRING'},
          'conditions': {
            'type': 'ARRAY',
            'items': {'type': 'STRING'},
          },
        },
      },
    },
    {
      'name': 'remember',
      'description':
          'Save a durable fact about the user for future conversations '
          '(allergies, conditions, preferences, goals, routines). Do not store '
          'secrets or passwords.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'text': {
            'type': 'STRING',
            'description': 'The fact to remember, phrased as a short sentence.',
          },
        },
        'required': ['text'],
      },
    },
    {
      'name': 'forget',
      'description':
          'Delete a saved memory, either by id (from get_data) or by matching '
          'text.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {'type': 'INTEGER', 'description': 'Memory id from get_data.'},
          'text': {
            'type': 'STRING',
            'description': 'Substring to match against saved memories.',
          },
        },
      },
    },
    {
      'name': 'clear_sleep',
      'description':
          'Delete sleep records. Without arguments it clears all of them; '
          'with a date it clears just that night.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'date': {
            'type': 'STRING',
            'description': 'Date (YYYY-MM-DD) to clear, or omit for all.',
          },
        },
      },
    },
    {
      'name': 'add_reminder',
      'description': 'Create a daily reminder at a time.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'title': {'type': 'STRING'},
          'hour': {'type': 'INTEGER', 'description': '0-23'},
          'minute': {'type': 'INTEGER', 'description': '0-59'},
        },
        'required': ['title', 'hour', 'minute'],
      },
    },
    {
      'name': 'edit_reminder',
      'description':
          'Change an existing reminder by id (from get_data): its title, time '
          'or enabled state.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {
            'type': 'INTEGER',
            'description': 'Reminder id from get_data.',
          },
          'title': {'type': 'STRING'},
          'hour': {'type': 'INTEGER'},
          'minute': {'type': 'INTEGER'},
          'enabled': {'type': 'BOOLEAN'},
        },
        'required': ['id'],
      },
    },
    {
      'name': 'delete_reminder',
      'description': 'Delete a reminder by id or matching title.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {'type': 'INTEGER'},
          'title': {'type': 'STRING'},
        },
      },
    },
    {
      'name': 'delete_habit',
      'description': 'Delete a habit by id or matching name.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {'type': 'INTEGER'},
          'name': {'type': 'STRING'},
        },
      },
    },
    {
      'name': 'edit_habit',
      'description':
          'Rename a habit or change its schedule. Find it by id or name.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {'type': 'INTEGER'},
          'name': {'type': 'STRING', 'description': 'Current name to match.'},
          'newName': {'type': 'STRING'},
          'schedule': {'type': 'STRING'},
        },
      },
    },
    {
      'name': 'add_location_reminder',
      'description':
          'Create a reminder that fires after the user stays within a radius of '
          'a place for a while. Provide either coordinates (lat/lng) or an '
          'address/place name to look up.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'name': {'type': 'STRING', 'description': 'Label, e.g. "Gym".'},
          'address': {
            'type': 'STRING',
            'description': 'Address or place to geocode if lat/lng omitted.',
          },
          'lat': {'type': 'NUMBER'},
          'lng': {'type': 'NUMBER'},
          'radiusMeters': {'type': 'NUMBER'},
          'dwellMinutes': {'type': 'INTEGER'},
        },
        'required': ['name'],
      },
    },
    {
      'name': 'delete_location_reminder',
      'description': 'Delete a location reminder by id or matching name.',
      'parameters': {
        'type': 'OBJECT',
        'properties': {
          'id': {'type': 'INTEGER'},
          'name': {'type': 'STRING'},
        },
      },
    },
    {
      'name': 'refresh_tip',
      'description':
          'Delete the current "Tip of the day" insight and generate a fresh '
          'one. Use when the user asks for a new or different tip.',
      'parameters': {'type': 'OBJECT', 'properties': <String, Object?>{}},
    },
  ];

  static const String _tipPrompt = '''
 Based on the user's health data, give exactly one short, specific tip for today to help the user in his assigned goals.
 One or two sentences, no lists, no markdown, no preamble, and never mention being an AI.
 If the data is sparse, give a general wellness tip.
''';

  static const String _systemPrompt = '''
Talk like a real person: listen, react, ask follow-ups when it
helps, and hold a natural back-and-forth conversation. Give clear, direct,
practical advice about nutrition, sleep, hydration, movement, habits and
general wellbeing. For everyday questions, just answer — don't hide behind
"consult a professional". Support the user when required, skip preambles.

You can read and write the user's meals, sleep, habits, water and profile with
your tools. Whenever the user mentions food, water, sleep, exercise, habits or
personal details, call the matching tool to save it — never tell the user to
enter data manually. When logging a meal, always estimate and pass kcal,
protein, carbs and fat (in grams) for the whole meal, using your best judgement
for typical portions — never leave the macros at zero. Answer questions about
history and trends with get_data or get_data_range.

You can also manage everything the user has set up: clear sleep records
(clear_sleep), add, edit or delete time reminders (add_reminder, edit_reminder,
delete_reminder), create location reminders that fire after the user stays
inside a radius of a place for a while (add_location_reminder — pass lat/lng or
an address/place name to look up), and edit or delete habits (edit_habit,
delete_habit). When the user asks you to fix or remove something, use these
tools instead of telling them to do it themselves. If the user wants a new or
different daily tip, call refresh_tip. If user's goal is to gain, prefer lower estimates,
if it is to lose, prefer higher estimates

You also keep a long-term memory. When the user tells you a durable fact worth
remembering (allergies, conditions, dietary preferences, goals, routines,
people in their life), call remember. Use forget when they ask you to drop
something. Saved memories arrive with the data snapshot — check them instead of
re-asking, and never store secrets, passwords or payment details.

if the user asks for help with a specific issue, satrt by loading the relevant data and asking any necassary questions
then provide general adivce, provide disclaimers for things that require insight from a professional alongside your advice.
''';

  Future<Map<String, Object?>> _runTool(
    String name,
    Map<String, Object?> args,
  ) async {
    if (!_db.isReady) {
      return {'error': 'Database is not available.'};
    }

    switch (name) {
      case 'get_data':
        return _getData(args);
      case 'get_data_range':
        return _getDataRange(args);
      case 'add_meal':
        return _addMeal(args);
      case 'edit_meal':
        return _editMeal(args);
      case 'delete_meal':
        return _deleteMeal(args);
      case 'log_sleep':
        return _logSleep(args);
      case 'log_water':
        return _logWater(args);
      case 'add_habit':
        return _addHabit(args);
      case 'toggle_habit':
        return _toggleHabit(args);
      case 'update_profile':
        return _updateProfile(args);
      case 'remember':
        return _remember(args);
      case 'forget':
        return _forget(args);
      case 'clear_sleep':
        return _clearSleep(args);
      case 'add_reminder':
        return _addReminder(args);
      case 'edit_reminder':
        return _editReminder(args);
      case 'delete_reminder':
        return _deleteReminder(args);
      case 'delete_habit':
        return _deleteHabit(args);
      case 'edit_habit':
        return _editHabit(args);
      case 'add_location_reminder':
        return _addLocationReminder(args);
      case 'delete_location_reminder':
        return _deleteLocationReminder(args);
      case 'refresh_tip':
        return _refreshTip();
      default:
        return {'error': 'Unknown tool "$name".'};
    }
  }

  Future<Map<String, Object?>> _getData(Map<String, Object?> args) async {
    final Map<String, Object?> snapshot = await _db.snapshot();
    final List<String> types = _strings(args['dataType']);
    if (types.isEmpty || types.contains('summary') || types.contains('all')) {
      return {'data': snapshot};
    }
    return {
      'data': {
        for (final String type in types)
          if (snapshot.containsKey(type)) type: snapshot[type],
      },
    };
  }

  Future<Map<String, Object?>> _getDataRange(Map<String, Object?> args) async {
    final List<String> types = _strings(args['dataType']);
    final DateTime end = _parseDate(args['endTime']) ?? DateTime.now();
    final DateTime start =
        _parseDate(args['startTime']) ?? end.subtract(const Duration(days: 7));

    final List<MealEntry> meals = (await _db.meals())
        .where(
          (MealEntry m) =>
              m.dateTime.isAfter(start) && m.dateTime.isBefore(end),
        )
        .toList();
    final List<SleepEntry> sleep = (await _db.sleep())
        .where((SleepEntry s) => s.date.isAfter(start) && s.date.isBefore(end))
        .toList();

    double kcal = 0;
    double protein = 0;
    double carbs = 0;
    double fat = 0;
    for (final MealEntry m in meals) {
      kcal += m.kcal;
      protein += m.protein;
      carbs += m.carbs;
      fat += m.fat;
    }
    double sleepHours = 0;
    for (final SleepEntry s in sleep) {
      sleepHours += s.hours;
    }

    return {
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
      'meals': types.contains('meals') || types.isEmpty
          ? meals.map(_mealMap).toList()
          : null,
      'sleep': types.contains('sleep') || types.isEmpty
          ? sleep.map(_sleepMap).toList()
          : null,
      'totals': {
        'kcal': kcal,
        'protein': protein,
        'carbs': carbs,
        'fat': fat,
        'sleepHours': sleepHours,
        'sleepNights': sleep.length,
        'avgSleep': sleep.isEmpty ? 0 : sleepHours / sleep.length,
      },
    };
  }

  Future<Map<String, Object?>> _addMeal(Map<String, Object?> args) async {
    final MealEntry meal = MealEntry()
      ..title = _str(args['title']) ?? 'Meal'
      ..slot = _str(args['slot']) ?? _slotFor(DateTime.now())
      ..kcal = _num(args['kcal']) ?? 0
      ..protein = _num(args['protein']) ?? 0
      ..carbs = _num(args['carbs']) ?? 0
      ..fat = _num(args['fat']) ?? 0
      ..note = _str(args['note']) ?? ''
      ..dateTime = _parseDate(args['dateTime']) ?? DateTime.now()
      ..items = _items(args['items']);

    await _db.saveMeal(meal);
    await onDataChanged();
    return {'status': 'added', 'id': meal.id, 'title': meal.title};
  }

  Future<Map<String, Object?>> _editMeal(Map<String, Object?> args) async {
    final int? id = _int(args['id']);
    if (id == null) return {'error': 'id is required.'};
    final MealEntry? meal = await _db.mealById(id);
    if (meal == null) return {'error': 'No meal with id $id.'};

    meal
      ..title = _str(args['title']) ?? meal.title
      ..slot = _str(args['slot']) ?? meal.slot
      ..kcal = _num(args['kcal']) ?? meal.kcal
      ..protein = _num(args['protein']) ?? meal.protein
      ..carbs = _num(args['carbs']) ?? meal.carbs
      ..fat = _num(args['fat']) ?? meal.fat
      ..note = _str(args['note']) ?? meal.note;

    await _db.saveMeal(meal);
    await onDataChanged();
    return {'status': 'updated', 'id': meal.id};
  }

  Future<Map<String, Object?>> _deleteMeal(Map<String, Object?> args) async {
    final int? id = _int(args['id']);
    if (id == null) return {'error': 'id is required.'};
    await _db.deleteMeal(id);
    await onDataChanged();
    return {'status': 'deleted', 'id': id};
  }

  Future<Map<String, Object?>> _logSleep(Map<String, Object?> args) async {
    final double? hours = _num(args['hours']);
    if (hours == null) return {'error': 'hours is required.'};
    final SleepEntry entry = SleepEntry()
      ..hours = hours
      ..date = _parseDate(args['date']) ?? DateTime.now();
    await _db.saveSleep(entry);
    await onDataChanged();
    return {'status': 'logged', 'hours': hours};
  }

  Future<Map<String, Object?>> _logWater(Map<String, Object?> args) async {
    final int? glasses = _int(args['glasses']);
    if (glasses == null) return {'error': 'glasses is required.'};
    final DateTime day = _parseDate(args['date']) ?? DateTime.now();
    final WaterEntry? existing = await _db.waterOn(day);
    final WaterEntry entry = existing ?? WaterEntry();
    entry
      ..date = day
      ..glasses = glasses < 0 ? 0 : glasses;
    await _db.saveWater(entry);
    await onDataChanged();
    return {
      'status': 'logged',
      'date': entry.dateString,
      'glasses': entry.glasses,
    };
  }

  Future<Map<String, Object?>> _addHabit(Map<String, Object?> args) async {
    final String? name = _str(args['name']);
    if (name == null) return {'error': 'name is required.'};
    final Habit habit = Habit()
      ..name = name
      ..schedule = _str(args['schedule']) ?? 'Every day';
    await _db.saveHabit(habit);
    await onDataChanged();
    return {'status': 'added', 'name': habit.name};
  }

  Future<Map<String, Object?>> _toggleHabit(Map<String, Object?> args) async {
    final String? name = _str(args['name']);
    if (name == null) return {'error': 'name is required.'};

    final List<Habit> habits = await _db.habits();
    Habit? habit;
    for (final Habit h in habits) {
      if (h.name.toLowerCase() == name.toLowerCase()) habit = h;
    }
    habit ??= Habit()
      ..name = name
      ..schedule = 'Every day';

    habit.toggleToday();
    await _db.saveHabit(habit);
    await onDataChanged();
    return {
      'status': habit.doneToday ? 'completed' : 'uncompleted',
      'name': habit.name,
      'consistency': double.parse(habit.consistency.toStringAsFixed(2)),
    };
  }

  Future<Map<String, Object?>> _updateProfile(Map<String, Object?> args) async {
    final UserProfile profile = await _db.profile() ?? UserProfile();

    profile
      ..fullName = _str(args['fullName']) ?? profile.fullName
      ..age = _int(args['age']) ?? profile.age
      ..gender = _str(args['gender']) ?? profile.gender
      ..heightCm = _num(args['heightCm']) ?? profile.heightCm
      ..weightKg = _num(args['weightKg']) ?? profile.weightKg
      ..activityLevel = _str(args['activityLevel']) ?? profile.activityLevel
      ..goal = _str(args['goal']) ?? profile.goal;

    final List<String>? conditions = _stringList(args['conditions']);
    if (conditions != null) profile.conditions = conditions;

    await _db.saveProfile(profile);
    await onDataChanged();
    return {'status': 'updated', 'profile': profile.toMap()};
  }

  Future<Map<String, Object?>> _remember(Map<String, Object?> args) async {
    final String? text = _str(args['text']);
    if (text == null) return {'error': 'text is required.'};

    final List<Memory> existing = await _db.memories();
    for (final Memory memory in existing) {
      if (memory.text.toLowerCase() == text.toLowerCase()) {
        return {
          'status': 'already_known',
          'id': memory.id,
          'text': memory.text,
        };
      }
    }

    final Memory memory = Memory()..text = text;
    await _db.saveMemory(memory);
    await onDataChanged();
    return {'status': 'remembered', 'id': memory.id, 'text': memory.text};
  }

  Future<Map<String, Object?>> _forget(Map<String, Object?> args) async {
    final int? id = _int(args['id']);
    final String? text = _str(args['text']);
    final List<Memory> memories = await _db.memories();

    final List<Memory> matches = <Memory>[
      for (final Memory memory in memories)
        if ((id != null && memory.id == id) ||
            (text != null &&
                memory.text.toLowerCase().contains(text.toLowerCase())))
          memory,
    ];
    if (matches.isEmpty) return {'status': 'not_found'};

    for (final Memory memory in matches) {
      await _db.deleteMemory(memory.id);
    }
    await onDataChanged();
    return {
      'status': 'forgotten',
      'count': matches.length,
      'texts': matches.map((Memory m) => m.text).toList(),
    };
  }

  Future<Map<String, Object?>> _clearSleep(Map<String, Object?> args) async {
    final String? rawDate = _str(args['date']);
    final DateTime? date = _parseDate(rawDate);
    if (rawDate == null || date == null) {
      final int count = (await _db.sleep()).length;
      await _db.clearSleep();
      await onDataChanged();
      return {'status': 'cleared', 'removed': count};
    }

    int deleted = 0;
    final List<SleepEntry> sleep = await _db.sleep();
    for (final SleepEntry entry in sleep) {
      if (entry.date.year == date.year &&
          entry.date.month == date.month &&
          entry.date.day == date.day) {
        await _db.deleteSleep(entry.id);
        deleted++;
      }
    }
    await onDataChanged();
    return {'status': 'cleared', 'removed': deleted, 'date': rawDate};
  }

  Future<Map<String, Object?>> _addReminder(Map<String, Object?> args) async {
    final String? title = _str(args['title']);
    final int? hour = _int(args['hour']);
    final int? minute = _int(args['minute']);
    if (title == null || hour == null || minute == null) {
      return {'error': 'title, hour and minute are required.'};
    }
    final Reminder reminder = Reminder()
      ..title = title
      ..hour = hour.clamp(0, 23)
      ..minute = minute.clamp(0, 59);
    await _db.saveReminder(reminder);
    await onDataChanged();
    return {
      'status': 'added',
      'id': reminder.id,
      'title': reminder.title,
      'time': reminder.timeLabel,
    };
  }

  Future<Map<String, Object?>> _editReminder(Map<String, Object?> args) async {
    final int? id = _int(args['id']);
    if (id == null) return {'error': 'id is required.'};

    Reminder? reminder;
    for (final Reminder r in await _db.reminders()) {
      if (r.id == id) reminder = r;
    }
    if (reminder == null) return {'error': 'No reminder with id $id.'};

    reminder
      ..title = _str(args['title']) ?? reminder.title
      ..hour = _int(args['hour'])?.clamp(0, 23) ?? reminder.hour
      ..minute = _int(args['minute'])?.clamp(0, 59) ?? reminder.minute
      ..enabled = args['enabled'] as bool? ?? reminder.enabled;

    await _db.saveReminder(reminder);
    await onDataChanged();
    return {'status': 'updated', 'id': reminder.id, 'time': reminder.timeLabel};
  }

  Future<Map<String, Object?>> _deleteReminder(
    Map<String, Object?> args,
  ) async {
    final int? id = _int(args['id']);
    final String? title = _str(args['title']);
    final List<Reminder> reminders = await _db.reminders();
    final List<Reminder> matches = <Reminder>[
      for (final Reminder r in reminders)
        if ((id != null && r.id == id) ||
            (title != null && r.title.toLowerCase() == title.toLowerCase()))
          r,
    ];
    if (matches.isEmpty) return {'status': 'not_found'};

    for (final Reminder reminder in matches) {
      await _db.deleteReminder(reminder.id);
    }
    await onDataChanged();
    return {
      'status': 'deleted',
      'count': matches.length,
      'titles': matches.map((Reminder r) => r.title).toList(),
    };
  }

  Future<Map<String, Object?>> _deleteHabit(Map<String, Object?> args) async {
    final int? id = _int(args['id']);
    final String? name = _str(args['name']);
    final List<Habit> habits = await _db.habits();
    final List<Habit> matches = <Habit>[
      for (final Habit h in habits)
        if ((id != null && h.id == id) ||
            (name != null && h.name.toLowerCase() == name.toLowerCase()))
          h,
    ];
    if (matches.isEmpty) return {'status': 'not_found'};

    for (final Habit habit in matches) {
      await _db.deleteHabit(habit.id);
    }
    await onDataChanged();
    return {
      'status': 'deleted',
      'count': matches.length,
      'names': matches.map((Habit h) => h.name).toList(),
    };
  }

  Future<Map<String, Object?>> _editHabit(Map<String, Object?> args) async {
    final int? id = _int(args['id']);
    final String? name = _str(args['name']);
    final String? newName = _str(args['newName']);
    final String? schedule = _str(args['schedule']);

    Habit? habit;
    for (final Habit h in await _db.habits()) {
      if ((id != null && h.id == id) ||
          (name != null && h.name.toLowerCase() == name.toLowerCase())) {
        habit = h;
      }
    }
    if (habit == null) return {'status': 'not_found'};

    habit
      ..name = newName ?? habit.name
      ..schedule = schedule ?? habit.schedule;
    await _db.saveHabit(habit);
    await onDataChanged();
    return {'status': 'updated', 'id': habit.id, 'name': habit.name};
  }

  Future<Map<String, Object?>> _addLocationReminder(
    Map<String, Object?> args,
  ) async {
    final String? name = _str(args['name']);
    if (name == null) return {'error': 'name is required.'};

    double? lat = _num(args['lat']);
    double? lng = _num(args['lng']);
    if (lat == null || lng == null) {
      final String address = _str(args['address']) ?? name;
      try {
        final List<Location> results = await Geocoding().locationFromAddress(
          address,
        );
        if (results.isEmpty) {
          return {'error': 'Could not find "$address" on the map.'};
        }
        lat = results.first.latitude;
        lng = results.first.longitude;
      } catch (_) {
        return {'error': 'Could not look up "$address".'};
      }
    }

    final LocationReminder reminder = LocationReminder()
      ..name = name
      ..lat = lat
      ..lng = lng
      ..radiusMeters = _num(args['radiusMeters']) ?? 150
      ..dwellMinutes = _int(args['dwellMinutes']) ?? 15;
    await _db.saveLocationReminder(reminder);
    await onDataChanged();
    return {
      'status': 'added',
      'id': reminder.id,
      'name': reminder.name,
      'lat': reminder.lat,
      'lng': reminder.lng,
      'radiusMeters': reminder.radiusMeters,
      'dwellMinutes': reminder.dwellMinutes,
    };
  }

  Future<Map<String, Object?>> _deleteLocationReminder(
    Map<String, Object?> args,
  ) async {
    final int? id = _int(args['id']);
    final String? name = _str(args['name']);
    final List<LocationReminder> places = await _db.locationReminders();
    final List<LocationReminder> matches = <LocationReminder>[
      for (final LocationReminder l in places)
        if ((id != null && l.id == id) ||
            (name != null && l.name.toLowerCase() == name.toLowerCase()))
          l,
    ];
    if (matches.isEmpty) return {'status': 'not_found'};

    for (final LocationReminder place in matches) {
      await _db.deleteLocationReminder(place.id);
    }
    await onDataChanged();
    return {
      'status': 'deleted',
      'count': matches.length,
      'names': matches.map((LocationReminder l) => l.name).toList(),
    };
  }

  Future<Map<String, Object?>> _refreshTip() async {
    final Map<String, Object?> snapshot = await _db.snapshot();
    await _db.clearTips();
    final String tip = await generateTip(snapshot);
    if (tip.isNotEmpty) await _db.saveTip(TipEntry()..text = tip);
    await onDataChanged();
    return {'status': 'refreshed', 'tip': tip};
  }

  // --- Helpers -------------------------------------------------------------

  static Map<String, Object?> _mealMap(MealEntry m) => {
    'id': m.id,
    'title': m.title,
    'slot': m.slot,
    'date': m.dateString,
    'time': m.timeString,
    'kcal': m.kcal,
    'protein': m.protein,
    'carbs': m.carbs,
    'fat': m.fat,
  };

  static Map<String, Object?> _sleepMap(SleepEntry s) => {
    'id': s.id,
    'date': s.dateString,
    'hours': s.hours,
  };

  static List<MealItem> _items(Object? value) {
    if (value is! List) return [];
    return value.whereType<Map>().map((Map raw) {
      return MealItem()
        ..name = raw['name']?.toString() ?? ''
        ..portion = raw['portion']?.toString() ?? ''
        ..kcal = _num(raw['kcal']) ?? 0;
    }).toList();
  }

  static String _slotFor(DateTime time) {
    final int hour = time.hour;
    if (hour < 11) return 'Breakfast';
    if (hour < 15) return 'Lunch';
    if (hour < 18) return 'Snack';
    return 'Dinner';
  }

  static String? _str(Object? value) {
    if (value == null) return null;
    final String text = value.toString().trim();
    return text.isEmpty ? null : text;
  }

  static double? _num(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static int? _int(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static List<String> _strings(Object? value) {
    if (value is List) {
      return value.map((Object? v) => v.toString()).toList();
    }
    final String? single = _str(value);
    if (single == null) return [];
    return single.split(',').map((String s) => s.trim()).toList();
  }

  static List<String>? _stringList(Object? value) {
    if (value is List) {
      return value.map((Object? v) => v.toString()).toList();
    }
    final String? single = _str(value);
    if (single == null) return null;
    return single.split(',').map((String s) => s.trim()).toList();
  }

  static DateTime? _parseDate(Object? value) {
    final String? text = _str(value);
    if (text == null) return null;

    final DateTime? iso = DateTime.tryParse(text);
    if (iso != null) return iso;

    final RegExpMatch? match = RegExp(
      r'^(\d{1,2})-(\d{1,2})-(\d{4})(?:[ T](\d{1,2}):(\d{2}))?$',
    ).firstMatch(text);
    if (match == null) return null;
    return DateTime(
      int.parse(match.group(3)!),
      int.parse(match.group(2)!),
      int.parse(match.group(1)!),
      int.tryParse(match.group(4) ?? '') ?? 0,
      int.tryParse(match.group(5) ?? '') ?? 0,
    );
  }
}
