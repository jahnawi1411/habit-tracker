import 'package:hive/hive.dart';
import '../models/habit_entry.dart';

class HabitEntryService {

  static const entryBoxName = "entryBox";

  // ---------- NORMALIZE DATE ----------
  static DateTime normalize(DateTime date) {
    return DateTime(date.year, date.month, date.day);
  }

  // ---------- KEY GENERATOR ----------
  // ✅ FIXED — uses habitId (unique string) instead of habitIndex (position)
  // Old: "0_2024_3_15"  → new habit at index 0 gets same key
  // New: "1710512345678_2024_3_15" → every habit has its own unique keys
  static String makeKey(String habitId, DateTime date) {
    final d = normalize(date);
    return "${habitId}_${d.year}_${d.month}_${d.day}";
  }

  // ---------- GET ENTRY ----------
  static Future<HabitEntry?> getEntry(
    String habitId,
    DateTime date,
  ) async {
    final box = await Hive.openBox<HabitEntry>(entryBoxName);
    final key = makeKey(habitId, date);
    return box.get(key);
  }

  // ---------- SAVE ENTRY ----------
  static Future<void> saveEntry(
    String habitId,
    HabitEntry entry,
  ) async {
    try {
      final box = await Hive.openBox<HabitEntry>(entryBoxName);

      final normalizedEntry = HabitEntry(
        date: normalize(entry.date),
        isCompleted: entry.isCompleted,
        note: entry.note,
      );

      final key = makeKey(habitId, normalizedEntry.date);
      await box.put(key, normalizedEntry);

    } catch (e) {
      print("❌ Save failed: $e");
    }
  }

  // ---------- DELETE ENTRY ----------
  static Future<void> deleteEntry(
    String habitId,
    DateTime date,
  ) async {
    try {
      final box = await Hive.openBox<HabitEntry>(entryBoxName);
      final key = makeKey(habitId, date);
      await box.delete(key);
    } catch (e) {
      print("❌ Delete failed: $e");
    }
  }

  // ---------- DELETE ALL ENTRIES FOR A HABIT ----------
  // ✅ NEW — cleans up all entries when a habit is deleted
  static Future<void> deleteAllEntriesForHabit(
    String habitId,
  ) async {
    try {
      final box = await Hive.openBox<HabitEntry>(entryBoxName);
      final keysToDelete = box.keys
          .where((k) => k.toString().startsWith("${habitId}_"))
          .toList();
      await box.deleteAll(keysToDelete);
      print("🗑 Deleted ${keysToDelete.length} entries for habit $habitId");
    } catch (e) {
      print("❌ Delete all entries failed: $e");
    }
  }
}