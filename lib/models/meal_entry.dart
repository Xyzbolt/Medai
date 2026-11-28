import 'package:isar/isar.dart';

part 'meal_entry.g.dart';

@embedded
class MealItem {
  String name = '';
  String portion = '';
  double kcal = 0.0;
}

@collection
class MealEntry {
  Id id = Isar.autoIncrement;

  String title = '';
  String slot = '';
  DateTime dateTime = DateTime.now();

  double kcal = 0.0;
  double protein = 0.0;
  double carbs = 0.0;
  double fat = 0.0;

  List<MealItem> items = [];
  String note = '';

  @ignore
  String get dateString =>
      '${dateTime.year}-${dateTime.month.toString().padLeft(2, '0')}-${dateTime.day.toString().padLeft(2, '0')}';

  @ignore
  String get timeString =>
      '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';

  @ignore
  String get when => '$dateString · $slot · $timeString';
}
