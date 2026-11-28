import 'package:isar/isar.dart';

part 'memory.g.dart';

/// A durable fact the user told the assistant (allergies, preferences, goals,
/// routines…). Injected into every chat so the AI keeps context over time.
@collection
class Memory {
  Id id = Isar.autoIncrement;

  String text = '';
  DateTime createdAt = DateTime.now();
}
