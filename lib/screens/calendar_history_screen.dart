import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/habit.dart';
import '../models/habit_entry.dart';
import '../services/habit_entry_service.dart';

class CalendarHistoryScreen extends StatefulWidget {
  final String habitId;
  final Habit habit;

  const CalendarHistoryScreen({
    super.key,
    required this.habitId,
    required this.habit,
  });

  @override
  State<CalendarHistoryScreen> createState() =>
      _CalendarHistoryScreenState();
}

class _CalendarHistoryScreenState
    extends State<CalendarHistoryScreen> {
  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();

  Map<DateTime, bool> completedDays = {};
  Map<DateTime, bool> missedDays = {};

  bool isLoading = true;

  DateTime normalize(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  DateTime get today => normalize(DateTime.now());

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  // ---------------- LOAD HISTORY ----------------
  Future<void> loadHistory() async {
    setState(() => isLoading = true);

    completedDays.clear();
    missedDays.clear();

    final now = DateTime.now();

    for (int i = 0; i < 90; i++) {
      final date = normalize(now.subtract(Duration(days: i)));
      final entry =
          await HabitEntryService.getEntry(widget.habitId, date);

      if (entry != null) {
        if (entry.isCompleted) {
          completedDays[date] = true;
        } else {
          missedDays[date] = true;
        }
      }
    }

    setState(() => isLoading = false);
  }

  // ---------------- DAY CELL ----------------
  Widget _buildDayCell(DateTime day,
      {required bool isCompleted}) {
    return Container(
      margin: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isCompleted
            ? Colors.green
            : Colors.red.withOpacity(0.75),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        '${day.day}',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
    );
  }

  // ---------------- EDIT ENTRY DIALOG ----------------
  // ✅ NEW — allows adding/editing entry for ANY past day
  Future<void> _openEditDialog(DateTime day) async {
    final normalizedDay = normalize(day);
    final isFuture = normalizedDay.isAfter(today);

    // Don't allow editing future days
    if (isFuture) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Cannot add entry for future days")),
      );
      return;
    }

    final existingEntry = await HabitEntryService.getEntry(
        widget.habitId, normalizedDay);

    bool completed = existingEntry?.isCompleted ?? false;
    final noteController = TextEditingController(
        text: existingEntry?.note ?? '');

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              "${normalizedDay.day}/${normalizedDay.month}/${normalizedDay.year}",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CheckboxListTile(
                  title: const Text("Completed"),
                  value: completed,
                  onChanged: (v) => setDialogState(
                      () => completed = v ?? false),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                      hintText: "Add note for this day"),
                  maxLines: 3,
                ),
              ],
            ),
            actions: [
              // Show delete only if entry exists
              if (existingEntry != null)
                TextButton(
                  onPressed: () async {
                    await HabitEntryService.deleteEntry(
                        widget.habitId, normalizedDay);
                    Navigator.pop(context);
                    loadHistory();
                  },
                  child: const Text("Delete Entry",
                      style: TextStyle(color: Colors.red)),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel"),
              ),
              TextButton(
                onPressed: () async {
                  await HabitEntryService.saveEntry(
                    widget.habitId,
                    HabitEntry(
                      date: normalizedDay,
                      isCompleted: completed,
                      note: noteController.text.trim().isEmpty
                          ? null
                          : noteController.text.trim(),
                    ),
                  );
                  Navigator.pop(context);
                  loadHistory();
                },
                child: const Text("Save"),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------- BUILD ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("${widget.habit.name} History"),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Column(
                children: [
                  // ── HINT ──────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        vertical: 10, horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.touch_app_rounded,
                            size: 14,
                            color: Colors.grey.shade500),
                        const SizedBox(width: 4),
                        Text(
                          "Tap any past day to add or edit entry",
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ),

                  // ── LEGEND ────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment.center,
                      children: [
                        _legendItem(Colors.green, "Completed"),
                        const SizedBox(width: 20),
                        _legendItem(
                            Colors.red.withOpacity(0.75),
                            "Missed"),
                        const SizedBox(width: 20),
                        _legendItem(
                            Colors.grey.shade300, "Not tracked"),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ── CALENDAR ──────────────────────────
                  TableCalendar(
                    firstDay: DateTime.utc(2023, 1, 1),
                    lastDay: DateTime.utc(2100, 12, 31),
                    focusedDay: focusedDay,
                    selectedDayPredicate: (day) =>
                        isSameDay(selectedDay, day),
                    // ✅ Tap any day to open edit dialog
                    onDaySelected: (selected, focused) {
                      setState(() {
                        selectedDay = selected;
                        focusedDay = focused;
                      });
                      _openEditDialog(selected);
                    },
                    calendarStyle: const CalendarStyle(
                      outsideDaysVisible: false,
                    ),
                    calendarBuilders: CalendarBuilders(
                      defaultBuilder: (context, day, _) {
                        final key = normalize(day);
                        if (completedDays.containsKey(key)) {
                          return _buildDayCell(day,
                              isCompleted: true);
                        } else if (missedDays
                            .containsKey(key)) {
                          return _buildDayCell(day,
                              isCompleted: false);
                        }
                        return null;
                      },
                      todayBuilder: (context, day, _) {
                        final key = normalize(day);
                        if (completedDays.containsKey(key)) {
                          return _buildDayCell(day,
                              isCompleted: true);
                        } else if (missedDays
                            .containsKey(key)) {
                          return _buildDayCell(day,
                              isCompleted: false);
                        }
                        return Container(
                          margin: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.blue, width: 2),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${day.day}',
                            style: const TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        );
                      },
                      selectedBuilder: (context, day, _) {
                        final key = normalize(day);
                        if (completedDays.containsKey(key)) {
                          return _buildDayCell(day,
                              isCompleted: true);
                        } else if (missedDays
                            .containsKey(key)) {
                          return _buildDayCell(day,
                              isCompleted: false);
                        }
                        return Container(
                          margin: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.grey, width: 2),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${day.day}',
                            style: const TextStyle(
                                color: Colors.grey,
                                fontSize: 13),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 8),

                  // ── STATS CARD ────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16),
                    child: Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      elevation: 3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 18, horizontal: 12),
                        child: Row(
                          mainAxisAlignment:
                              MainAxisAlignment.spaceAround,
                          children: [
                            _statItem(
                              '${completedDays.length}',
                              'Completed',
                              Colors.green,
                              Icons.check_circle_rounded,
                            ),
                            _statItem(
                              '${missedDays.length}',
                              'Missed',
                              Colors.redAccent,
                              Icons.cancel_rounded,
                            ),
                            _statItem(
                              _successRate(),
                              'Success',
                              Colors.purple.shade300,
                              Icons.bar_chart_rounded,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  // ---- SUCCESS RATE ----
  String _successRate() {
    final total = completedDays.length + missedDays.length;
    if (total == 0) return '0%';
    return '${((completedDays.length / total) * 100).round()}%';
  }

  // ---- LEGEND ITEM ----
  Widget _legendItem(Color color, String label) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration:
              BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 11)),
      ],
    );
  }

  // ---- STAT ITEM ----
  Widget _statItem(
      String value, String label, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: color, size: 30),
        const SizedBox(height: 5),
        Text(value,
            style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color)),
        Text(label,
            style: TextStyle(
                fontSize: 11, color: Colors.grey.shade500)),
      ],
    );
  }
}