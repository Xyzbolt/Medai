import 'package:isar/isar.dart';

part 'tip_entry.g.dart';

/// The AI tip of the day. One row per day, keyed by [dateString].
@collection
class TipEntry {
  Id id = Isar.autoIncrement;

  DateTime date = DateTime.now();
  String text = '';

  @ignore
  String get dateString => '${date.year}-${_two(date.month)}-${_two(date.day)}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}
