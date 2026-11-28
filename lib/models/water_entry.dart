import 'package:isar/isar.dart';

part 'water_entry.g.dart';

/// Water logged for a single day, measured in glasses (1 glass ≈ 250 ml).
@collection
class WaterEntry {
  Id id = Isar.autoIncrement;

  DateTime date = DateTime.now();
  int glasses = 0;

  @ignore
  String get dateString => '${date.year}-${_two(date.month)}-${_two(date.day)}';

  static String _two(int value) => value.toString().padLeft(2, '0');
}
