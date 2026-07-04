import 'package:hive/hive.dart';
import '../models/habit.dart';

class HabitStorage {

  static const habitBoxName = "habitBox";

  // ---------- OPEN BOX ----------
  static Future<Box<Habit>> getHabitBox() async {
    return await Hive.openBox<Habit>(habitBoxName);
  }

  // ---------- GET ALL HABITS ----------
  static Future<List<Habit>> getHabits() async {
    final box = await getHabitBox();
    return box.values.toList();
  }

  // ---------- ADD HABIT ----------
  static Future<void> addHabit(Habit habit) async {
    final box = await getHabitBox();
    await box.add(habit);
  }

  // ---------- UPDATE HABIT ----------
  static Future<void> updateHabit(int index, Habit habit) async {
    final box = await getHabitBox();
    await box.putAt(index, habit);
  }

  // ---------- DELETE SINGLE HABIT ----------
  static Future<void> deleteHabit(int index) async {
    final box = await getHabitBox();
    await box.deleteAt(index);
  }

  // ---------- DELETE ALL HABITS ----------
  static Future<void> deleteAllHabits() async {
    final box = await getHabitBox();
    await box.clear();
  }

}