import 'package:isar/isar.dart';

part 'habit.g.dart';

/// A tracked habit. [completedDays] holds one entry per day the habit was done;
/// consistency is derived from how many of the recent days are present.
@collection
class Habit {
  Id id = Isar.autoIncrement;

  String name = '';
  String schedule = 'Every day';
  List<DateTime> completedDays = [];

  @ignore
  bool get doneToday => isDoneOn(DateTime.now());

  /// Whether the habit was completed on [day].
  bool isDoneOn(DateTime day) =>
      completedDays.any((DateTime d) => _sameDay(d, day));

  /// Share of the last 7 days the habit was completed (0.0 – 1.0).
  @ignore
  double get consistency {
    final DateTime now = DateTime.now();
    int done = 0;
    for (int i = 0; i < 7; i++) {
      final DateTime day = now.subtract(Duration(days: i));
      if (completedDays.any((DateTime d) => _sameDay(d, day))) done++;
    }
    return done / 7;
  }

  /// Marks today complete/incomplete and returns the habit.
  Habit toggleToday() => toggleDay(DateTime.now());

  /// Marks [day] complete/incomplete and returns the habit.
  Habit toggleDay(DateTime day) {
    final bool wasDone = isDoneOn(day);
    completedDays = completedDays
        .where((DateTime d) => !_sameDay(d, day))
        .toList();
    if (!wasDone) {
      completedDays = [...completedDays, day];
    }
    return this;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}
