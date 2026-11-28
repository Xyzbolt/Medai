import 'package:isar/isar.dart';

part 'sleep_entry.g.dart';

/// A single night of sleep. [date] is the morning the user woke up.
@collection
class SleepEntry {
  Id id = Isar.autoIncrement;

  DateTime date = DateTime.now();
  double hours = 0.0;

  @ignore
  String get dateString => '${date.year}-${_two(date.month)}-${_two(date.day)}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}
