import 'package:isar/isar.dart';

part 'location_reminder.g.dart';

/// A reminder that fires after the user has stayed within [radiusMeters] of
/// ([lat], [lng]) for [dwellMinutes].
@collection
class LocationReminder {
  Id id = Isar.autoIncrement;

  String name = '';
  double lat = 0;
  double lng = 0;
  double radiusMeters = 150;
  int dwellMinutes = 15;
  bool enabled = true;
  @ignore
  String get summary => '${radiusMeters.round()} m · $dwellMinutes min dwell';
}
