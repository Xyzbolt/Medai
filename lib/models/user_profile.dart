import 'package:isar/isar.dart';

part 'user_profile.g.dart';

/// The user's health profile. Stored as a single row in Isar and editable
/// either from the UI or by the AI assistant through the `update_profile` tool.
@collection
class UserProfile {
  Id id = Isar.autoIncrement;

  String fullName = '';
  int? age;
  String? gender;
  double? heightCm;
  double? weightKg;
  String? activityLevel;
  String? goal;
  List<String> conditions = [];

  /// Body Mass Index, when height and weight are known.
  @ignore
  double? get bmi {
    final double? h = heightCm;
    final double? w = weightKg;
    if (h == null || w == null || h == 0) return null;
    final double meters = h / 100;
    return w / (meters * meters);
  }

  /// A compact map used when handing profile data to the AI.
  Map<String, Object?> toMap() => {
    'fullName': fullName,
    'age': age,
    'gender': gender,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'bmi': bmi == null ? null : double.parse(bmi!.toStringAsFixed(1)),
    'activityLevel': activityLevel,
    'goal': goal,
    'conditions': conditions,
  };
}
