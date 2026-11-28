import 'package:isar/isar.dart';
import 'package:path_provider/path_provider.dart';

import '../models/habit.dart';
import '../models/location_reminder.dart';
import '../models/meal_entry.dart';
import '../models/memory.dart';
import '../models/reminder.dart';
import '../models/sleep_entry.dart';
import '../models/tip_entry.dart';
import '../models/user_profile.dart';
import '../models/water_entry.dart';

/// Single entry point for all local persistence.
///
/// The service is a thin async wrapper over Isar. It is safe to construct
/// anywhere, but every data method requires [init] to have completed first;
/// [isReady] lets callers (and tests) check without throwing.
class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  Isar? _isar;

  bool get isReady => _isar != null;

  Isar get _db {
    final Isar? db = _isar;
    if (db == null) {
      throw StateError('DatabaseService.init() has not been called.');
    }
    return db;
  }

  Future<void> init() async {
    if (isReady) return;
    final dir = await getApplicationDocumentsDirectory();
    _isar = await Isar.open(<CollectionSchema<dynamic>>[
      MealEntrySchema,
      UserProfileSchema,
      SleepEntrySchema,
      HabitSchema,
      WaterEntrySchema,
      ReminderSchema,
      TipEntrySchema,
      MemorySchema,
      LocationReminderSchema,
    ], directory: dir.path);
  }

  Future<void> close() async {
    await _isar?.close();
    _isar = null;
  }

  // --- Meals ---------------------------------------------------------------

  Future<List<MealEntry>> meals() =>
      _db.mealEntrys.where().sortByDateTimeDesc().findAll();

  Future<MealEntry?> mealById(Id id) => _db.mealEntrys.get(id);

  Future<void> saveMeal(MealEntry meal) =>
      _db.writeTxn(() => _db.mealEntrys.put(meal));

  Future<void> deleteMeal(Id id) =>
      _db.writeTxn(() => _db.mealEntrys.delete(id));

  // --- Profile -------------------------------------------------------------

  Future<UserProfile?> profile() async {
    final List<UserProfile> all = await _db.userProfiles.where().findAll();
    return all.isEmpty ? null : all.first;
  }

  Future<void> saveProfile(UserProfile profile) =>
      _db.writeTxn(() => _db.userProfiles.put(profile));

  // --- Sleep ---------------------------------------------------------------

  Future<List<SleepEntry>> sleep() =>
      _db.sleepEntrys.where().sortByDateDesc().findAll();

  Future<void> saveSleep(SleepEntry entry) =>
      _db.writeTxn(() => _db.sleepEntrys.put(entry));

  Future<void> deleteSleep(Id id) =>
      _db.writeTxn(() => _db.sleepEntrys.delete(id));

  Future<void> clearSleep() => _db.writeTxn(() => _db.sleepEntrys.clear());

  // --- Habits --------------------------------------------------------------

  Future<List<Habit>> habits() => _db.habits.where().findAll();

  Future<void> saveHabit(Habit habit) =>
      _db.writeTxn(() => _db.habits.put(habit));

  Future<void> deleteHabit(Id id) => _db.writeTxn(() => _db.habits.delete(id));

  // --- Water ---------------------------------------------------------------

  Future<List<WaterEntry>> water() =>
      _db.waterEntrys.where().sortByDateDesc().findAll();

  /// The water entry for [day], if one has been logged.
  Future<WaterEntry?> waterOn(DateTime day) async {
    final List<WaterEntry> all = await _db.waterEntrys.where().findAll();
    for (final WaterEntry entry in all) {
      if (entry.date.year == day.year &&
          entry.date.month == day.month &&
          entry.date.day == day.day) {
        return entry;
      }
    }
    return null;
  }

  Future<void> saveWater(WaterEntry entry) =>
      _db.writeTxn(() => _db.waterEntrys.put(entry));

  // --- Reminders -----------------------------------------------------------

  Future<List<Reminder>> reminders() =>
      _db.reminders.where().sortByHour().thenByMinute().findAll();

  Future<void> saveReminder(Reminder reminder) =>
      _db.writeTxn(() => _db.reminders.put(reminder));

  Future<void> deleteReminder(Id id) =>
      _db.writeTxn(() => _db.reminders.delete(id));

  // --- Daily tip -----------------------------------------------------------

  /// The cached tip for today, if one has already been generated.
  Future<String?> tipForToday() async {
    final DateTime now = DateTime.now();
    final List<TipEntry> all = await _db.tipEntrys.where().findAll();
    for (final TipEntry entry in all) {
      if (entry.date.year == now.year &&
          entry.date.month == now.month &&
          entry.date.day == now.day) {
        return entry.text;
      }
    }
    return null;
  }

  Future<void> saveTip(TipEntry tip) =>
      _db.writeTxn(() => _db.tipEntrys.put(tip));

  Future<void> clearTips() => _db.writeTxn(() => _db.tipEntrys.clear());

  // --- Memories ------------------------------------------------------------

  Future<List<Memory>> memories() =>
      _db.memorys.where().sortByCreatedAtDesc().findAll();

  Future<void> saveMemory(Memory memory) =>
      _db.writeTxn(() => _db.memorys.put(memory));

  Future<void> deleteMemory(Id id) =>
      _db.writeTxn(() => _db.memorys.delete(id));

  // --- Location reminders --------------------------------------------------

  Future<List<LocationReminder>> locationReminders() =>
      _db.locationReminders.where().findAll();

  Future<void> saveLocationReminder(LocationReminder reminder) =>
      _db.writeTxn(() => _db.locationReminders.put(reminder));

  Future<void> deleteLocationReminder(Id id) =>
      _db.writeTxn(() => _db.locationReminders.delete(id));

  // --- Snapshot for the AI -------------------------------------------------

  /// Everything the assistant is allowed to read, as plain maps.
  Future<Map<String, Object?>> snapshot() async {
    final List<MealEntry> meals = await this.meals();
    final List<SleepEntry> sleep = await this.sleep();
    final List<Habit> habits = await this.habits();
    final List<WaterEntry> water = await this.water();
    final UserProfile profile = await this.profile() ?? UserProfile();
    final List<Memory> memories = await this.memories();
    final List<Reminder> reminders = await this.reminders();
    final List<LocationReminder> places = await locationReminders();

    return <String, Object?>{
      'profile': profile.toMap(),
      'meals': meals
          .map(
            (MealEntry m) => <String, Object?>{
              'id': m.id,
              'title': m.title,
              'slot': m.slot,
              'date': m.dateString,
              'time': m.timeString,
              'kcal': m.kcal,
              'protein': m.protein,
              'carbs': m.carbs,
              'fat': m.fat,
              'note': m.note,
            },
          )
          .toList(),
      'sleep': sleep
          .map(
            (SleepEntry s) => <String, Object?>{
              'id': s.id,
              'date': s.dateString,
              'hours': s.hours,
            },
          )
          .toList(),
      'habits': habits
          .map(
            (Habit h) => <String, Object?>{
              'id': h.id,
              'name': h.name,
              'schedule': h.schedule,
              'doneToday': h.doneToday,
              'consistency': double.parse(h.consistency.toStringAsFixed(2)),
            },
          )
          .toList(),
      'water': water
          .map(
            (WaterEntry w) => <String, Object?>{
              'id': w.id,
              'date': w.dateString,
              'glasses': w.glasses,
            },
          )
          .toList(),
      'memories': memories
          .map((Memory m) => <String, Object?>{'id': m.id, 'text': m.text})
          .toList(),
      'reminders': reminders
          .map(
            (Reminder r) => <String, Object?>{
              'id': r.id,
              'title': r.title,
              'hour': r.hour,
              'minute': r.minute,
              'enabled': r.enabled,
              'repeat': r.repeat,
            },
          )
          .toList(),
      'locationReminders': places
          .map(
            (LocationReminder l) => <String, Object?>{
              'id': l.id,
              'name': l.name,
              'lat': l.lat,
              'lng': l.lng,
              'radiusMeters': l.radiusMeters,
              'dwellMinutes': l.dwellMinutes,
              'enabled': l.enabled,
            },
          )
          .toList(),
    };
  }
}
