import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:isar/isar.dart';

import '../models/habit.dart';
import '../models/location_reminder.dart';
import '../models/meal_entry.dart';
import '../models/memory.dart';
import '../models/reminder.dart';
import '../models/sleep_entry.dart';
import '../models/tip_entry.dart';
import '../models/user_profile.dart';
import '../models/water_entry.dart';
import '../services/api_key_service.dart';
import '../services/chatbot_service.dart';
import '../services/database_service.dart';
import '../services/location_service.dart';
import '../services/notification_service.dart';

/// App-wide state. Loads from [DatabaseService] on start and mirrors every
/// change back to it. When the database is unavailable (e.g. widget tests)
/// it degrades to in-memory data instead of throwing.
class AppState extends ChangeNotifier {
  final DatabaseService _db = DatabaseService.instance;

  UserProfile profile = UserProfile();
  List<MealEntry> meals = [];
  List<SleepEntry> sleep = [];
  List<Habit> habits = [];
  List<WaterEntry> water = [];
  List<Reminder> reminders = [];
  List<LocationReminder> locationReminders = [];
  List<Memory> memories = [];

  /// The AI tip of the day, once it has been generated or loaded from cache.
  String? dailyTip;

  /// The user's Gemini API key, loaded from private local storage on startup.
  String? apiKey;

  bool get hasApiKey => apiKey != null && apiKey!.trim().isNotEmpty;

  /// Daily water target, in glasses (1 glass ≈ 250 ml).
  static const int waterGoal = 8;

  /// Notification ids for reminders start here to avoid clashing with the
  /// immediate-notification id (0).
  static const int _reminderIdBase = 1000;

  final List<ChatMessage> messages = [];
  bool sending = false;

  AiService? _ai;

  /// Pulls the current database contents into memory. Safe to call repeatedly.
  Future<void> load() async {
    if (!_db.isReady) return;
    apiKey = await ApiKeyService.instance.read();
    profile = await _db.profile() ?? UserProfile();
    meals = await _db.meals();
    sleep = await _db.sleep();
    habits = await _db.habits();
    water = await _db.water();
    reminders = await _db.reminders();
    locationReminders = await _db.locationReminders();
    memories = await _db.memories();
    dailyTip = await _db.tipForToday();
    await _reArmReminders();
    notifyListeners();
  }

  // --- Profile -------------------------------------------------------------

  Future<void> updateProfile(UserProfile value) async {
    profile = value;
    if (_db.isReady) await _db.saveProfile(value);
    notifyListeners();
  }

  /// Estimated daily calorie goal: Mifflin-St Jeor BMR scaled by activity level
  /// and nudged by the profile goal. Falls back to 2000 kcal when the profile
  /// is incomplete.
  double get dailyCalorieGoal {
    final UserProfile p = profile;
    final double? weight = p.weightKg;
    final double? height = p.heightCm;
    final int? age = p.age;
    if (weight == null || height == null || age == null) return 2000;

    final bool female = (p.gender ?? '').toLowerCase().startsWith('f');
    final double bmr =
        10 * weight + 6.25 * height - 5 * age + (female ? -161 : 5);

    final double activity = switch ((p.activityLevel ?? '').toLowerCase()) {
      'sedentary' => 1.2,
      'light' => 1.375,
      'moderate' => 1.55,
      'active' => 1.725,
      'very active' => 1.9,
      _ => 1.375,
    };

    double goal = bmr * activity;
    final String target = (p.goal ?? '').toLowerCase();
    if (target.contains('lose')) {
      goal *= 0.85;
    } else if (target.contains('gain') ||
        target.contains('muscle') ||
        target.contains('bulk')) {
      goal *= 1.1;
    }
    return (goal / 50).round() * 50.0;
  }

  // --- Meals ---------------------------------------------------------------

  Future<void> addMeal(MealEntry meal) async {
    if (_db.isReady) {
      await _db.saveMeal(meal);
      meals = await _db.meals();
    } else {
      meals = [meal, ...meals];
    }
    notifyListeners();
  }

  Future<void> deleteMeal(Id id) async {
    if (_db.isReady) {
      await _db.deleteMeal(id);
      meals = await _db.meals();
    } else {
      meals = meals.where((MealEntry m) => m.id != id).toList();
    }
    notifyListeners();
  }

  // --- Sleep ---------------------------------------------------------------

  Future<void> logSleep(double hours, {DateTime? date}) async {
    final SleepEntry entry = SleepEntry()
      ..date = date ?? DateTime.now()
      ..hours = hours;
    if (_db.isReady) {
      await _db.saveSleep(entry);
      sleep = await _db.sleep();
    } else {
      sleep = [entry, ...sleep];
    }
    notifyListeners();
  }

  double get averageSleep {
    if (sleep.isEmpty) return 0;
    final double total = sleep.fold(
      0,
      (double sum, SleepEntry s) => sum + s.hours,
    );
    return total / sleep.length;
  }

  // --- Habits --------------------------------------------------------------

  Future<void> addHabit(String name, {String schedule = 'Every day'}) async {
    final Habit habit = Habit()
      ..name = name
      ..schedule = schedule;
    if (_db.isReady) {
      await _db.saveHabit(habit);
      habits = await _db.habits();
    } else {
      habits = [...habits, habit];
    }
    notifyListeners();
  }

  Future<void> toggleHabit(Habit habit, {DateTime? day}) async {
    habit.toggleDay(day ?? DateTime.now());
    if (_db.isReady) {
      await _db.saveHabit(habit);
      habits = await _db.habits();
    }
    notifyListeners();
  }

  Future<void> deleteHabit(Habit habit) async {
    if (_db.isReady) {
      await _db.deleteHabit(habit.id);
      habits = await _db.habits();
    } else {
      habits = habits.where((Habit h) => h.id != habit.id).toList();
    }
    notifyListeners();
  }

  // --- Water ---------------------------------------------------------------

  /// Glasses of water logged today.
  int get waterToday {
    final DateTime now = DateTime.now();
    for (final WaterEntry entry in water) {
      if (_sameDay(entry.date, now)) return entry.glasses;
    }
    return 0;
  }

  /// Sets today's glass count (clamped at zero) and saves it.
  Future<void> setWater(int glasses) async {
    final int value = glasses < 0 ? 0 : glasses;
    final DateTime today = DateTime.now();
    if (_db.isReady) {
      final WaterEntry? existing = await _db.waterOn(today);
      final WaterEntry entry = existing ?? WaterEntry();
      entry
        ..date = today
        ..glasses = value;
      await _db.saveWater(entry);
      water = await _db.water();
    } else {
      int index = water.indexWhere((WaterEntry w) => _sameDay(w.date, today));
      if (index == -1) {
        final WaterEntry entry = WaterEntry()
          ..date = today
          ..glasses = value;
        water = [entry, ...water];
      } else {
        water[index].glasses = value;
      }
    }
    notifyListeners();
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  // --- Reminders -----------------------------------------------------------

  Future<void> addReminder(String title, int hour, int minute) async {
    final Reminder reminder = Reminder()
      ..title = title
      ..hour = hour
      ..minute = minute;
    if (_db.isReady) {
      await _db.saveReminder(reminder);
      reminders = await _db.reminders();
    } else {
      reminders = [...reminders, reminder];
    }
    await _scheduleReminder(reminder);
    notifyListeners();
  }

  Future<void> toggleReminder(Reminder reminder) async {
    reminder.enabled = !reminder.enabled;
    if (_db.isReady) {
      await _db.saveReminder(reminder);
      reminders = await _db.reminders();
    }
    if (reminder.enabled) {
      await _scheduleReminder(reminder);
    } else {
      await NotificationService.cancel(id: _reminderIdBase + reminder.id);
    }
    notifyListeners();
  }

  Future<void> deleteReminder(Reminder reminder) async {
    if (_db.isReady) {
      await _db.deleteReminder(reminder.id);
      reminders = await _db.reminders();
    } else {
      reminders = reminders.where((Reminder r) => r.id != reminder.id).toList();
    }
    await NotificationService.cancel(id: _reminderIdBase + reminder.id);
    notifyListeners();
  }

  /// Re-arms every enabled reminder. Call once when the app starts.
  Future<void> rescheduleReminders() async {
    if (!_db.isReady) return;
    await _reArmReminders();
  }

  Future<void> _reArmReminders() async {
    if (!_db.isReady) return;
    for (final Reminder reminder in reminders) {
      await _scheduleReminder(reminder);
    }
    await _syncLocationReminders();
  }

  Future<void> _scheduleReminder(Reminder reminder) async {
    if (!reminder.enabled) return;
    await NotificationService.scheduleDaily(
      id: _reminderIdBase + reminder.id,
      title: 'MedAI reminder',
      body: reminder.title,
      hour: reminder.hour,
      minute: reminder.minute,
    );
  }

  // --- Location reminders --------------------------------------------------

  Future<void> addLocationReminder(LocationReminder reminder) async {
    if (_db.isReady) {
      await _db.saveLocationReminder(reminder);
      locationReminders = await _db.locationReminders();
    } else {
      locationReminders = [...locationReminders, reminder];
    }
    await _syncLocationReminders();
    notifyListeners();
  }

  Future<void> toggleLocationReminder(LocationReminder reminder) async {
    reminder.enabled = !reminder.enabled;
    if (_db.isReady) {
      await _db.saveLocationReminder(reminder);
      locationReminders = await _db.locationReminders();
    }
    await _syncLocationReminders();
    notifyListeners();
  }

  Future<void> deleteLocationReminder(LocationReminder reminder) async {
    if (_db.isReady) {
      await _db.deleteLocationReminder(reminder.id);
      locationReminders = await _db.locationReminders();
    } else {
      locationReminders = locationReminders
          .where((LocationReminder r) => r.id != reminder.id)
          .toList();
    }
    await _syncLocationReminders();
    notifyListeners();
  }

  Future<void> _syncLocationReminders() =>
      LocationReminderService.instance.apply(locationReminders);

  // --- API key --------------------------------------------------------------

  /// Saves a new key locally and rebuilds the AI service with it.
  Future<void> setApiKey(String key) async {
    final String value = key.trim();
    if (value.isEmpty) return;
    await ApiKeyService.instance.save(value);
    apiKey = value;
    _ai = null;
    notifyListeners();
    unawaited(ensureDailyTip());
  }

  /// Forgets the stored key. Local data stays available, but AI calls stop
  /// until a new key is provided.
  Future<void> clearApiKey() async {
    await ApiKeyService.instance.clear();
    apiKey = null;
    _ai = null;
    notifyListeners();
  }

  // --- Daily tip -----------------------------------------------------------

  /// Generates today's AI tip once and caches it. Safe to call repeatedly; it
  /// does nothing once a tip for today is already in memory or the database.
  Future<void> ensureDailyTip() async {
    if (!_db.isReady || !hasApiKey || dailyTip != null) return;
    try {
      final AiService ai = _ai ??= AiService(
        onDataChanged: load,
        apiKey: apiKey!,
      );
      final Map<String, Object?> snapshot = await _db.snapshot();
      final String tip = await ai.generateTip(snapshot);
      if (tip.isEmpty) return;
      await _db.saveTip(TipEntry()..text = tip);
      dailyTip = tip;
      notifyListeners();
    } catch (_) {
      // Non-fatal: the tip simply doesn't show today.
    }
  }

  /// Clears today's cached tip and regenerates it.
  Future<void> refreshDailyTip() async {
    if (!_db.isReady) return;
    await _db.clearTips();
    dailyTip = null;
    notifyListeners();
    await ensureDailyTip();
  }

  // --- Chat ----------------------------------------------------------------

  Future<void> sendMessage(String text) async {
    final String prompt = text.trim();
    if (prompt.isEmpty || sending) return;

    if (!hasApiKey) {
      messages.add(
        ChatMessage(
          text: 'Add your Gemini API key with the key button above to start '
              'chatting.',
          fromUser: false,
        ),
      );
      notifyListeners();
      return;
    }

    messages.add(ChatMessage(text: prompt, fromUser: true));
    sending = true;
    notifyListeners();

    try {
      final AiService ai = _ai ??= AiService(
        onDataChanged: load,
        apiKey: apiKey!,
      );
      final String reply = await ai.send(prompt);
      messages.add(ChatMessage(text: reply, fromUser: false));
    } catch (error) {
      messages.add(
        ChatMessage(
          text: "I couldn't reach the assistant. ($error)",
          fromUser: false,
        ),
      );
    } finally {
      sending = false;
      notifyListeners();
    }
  }
}
