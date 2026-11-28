import 'package:isar/isar.dart';

part 'reminder.g.dart';

/// A daily reminder the user sets, delivered as a local notification.
@collection
class Reminder {
  Id id = Isar.autoIncrement;

  String title = '';
  int hour = 9;
  int minute = 0;
  String repeat = 'Every day';
  bool enabled = true;

  @ignore
  String get timeLabel =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}
