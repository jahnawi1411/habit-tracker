import 'habit_entry_service.dart';

class StreakService {

  // ✅ FIXED — takes habitId (String) instead of habitIndex (int)
  static Future<int> calculateStreak(String habitId) async {

    int streak = 0;
    DateTime current = DateTime.now();

    while (true) {

      final entry = await HabitEntryService.getEntry(
        habitId,
        DateTime(current.year, current.month, current.day),
      );

      if (entry == null || !entry.isCompleted) {
        break;
      }

      streak++;
      current = current.subtract(const Duration(days: 1));
    }

    return streak;
  }
}