import 'package:hive/hive.dart';

part 'habit_entry.g.dart';

@HiveType(typeId: 1)
class HabitEntry extends HiveObject {

  @HiveField(0)
  DateTime date;

  @HiveField(1)
  bool isCompleted;

  @HiveField(2)
  String? note; // NEW FIELD

  HabitEntry({
    required this.date,
    required this.isCompleted,
    this.note,
  });
}