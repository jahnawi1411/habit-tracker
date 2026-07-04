import 'package:hive/hive.dart';

part 'habit.g.dart';

@HiveType(typeId: 0)
class Habit extends HiveObject {

  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  DateTime createdDate;

  @HiveField(3)
  String color;

  @HiveField(4)
  String icon;

  @HiveField(5)
  String category; // ✅ NEW — e.g. "Health", "Study", "Fitness"

  Habit({
    required this.id,
    required this.name,
    required this.createdDate,
    this.color = '0xFFBFA2DB',
    this.icon = '⭐',
    this.category = 'General', // default category
  });
}