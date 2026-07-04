import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/habit.dart';
import '../models/habit_entry.dart';
import '../services/habit_storage.dart';
import '../services/habit_entry_service.dart';
import '../services/streak_service.dart';
import 'calendar_history_screen.dart';
import 'settings_screen.dart';
import 'add_habit_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Habit> habits = [];
  Map<String, bool> todayStatus = {};
  Map<String, int> streaks = {};
  Map<String, String?> todayNotes = {};
  bool isLoading = true;

  String selectedCategory = 'All';

  DateTime get today => DateTime(
      DateTime.now().year, DateTime.now().month, DateTime.now().day);

  List<String> get allCategories {
    final cats = habits.map((h) => h.category).toSet().toList();
    cats.sort();
    return ['All', ...cats];
  }

  List<Habit> get filteredHabits {
    if (selectedCategory == 'All') return habits;
    return habits
        .where((h) => h.category == selectedCategory)
        .toList();
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  // ---------------- LOAD DATA (FAST) ----------------
  Future<void> loadData() async {
    setState(() => isLoading = true);

    final rawHabits = await HabitStorage.getHabits();
    final prefs = await SharedPreferences.getInstance();
    final savedOrder = prefs.getStringList('habitOrder');

    if (savedOrder != null && savedOrder.isNotEmpty) {
      habits = [];
      for (final id in savedOrder) {
        final match = rawHabits.where((h) => h.id == id);
        if (match.isNotEmpty) habits.add(match.first);
      }
      for (final h in rawHabits) {
        if (!habits.any((e) => e.id == h.id)) habits.add(h);
      }
    } else {
      habits = rawHabits;
    }

    // ✅ Load ALL entries and streaks at the same time in parallel
    // instead of one by one — much faster
    await Future.wait(habits.map((habit) async {
      final entry =
          await HabitEntryService.getEntry(habit.id, today);
      todayStatus[habit.id] = entry?.isCompleted ?? false;
      todayNotes[habit.id] = entry?.note;
      streaks[habit.id] =
          await StreakService.calculateStreak(habit.id);
    }));

    if (!mounted) return;
    setState(() => isLoading = false);
  }

  // ---------------- SAVE ORDER ----------------
  Future<void> _saveOrder() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'habitOrder', habits.map((h) => h.id).toList());
  }

  void _onReorder(int oldIndex, int newIndex) {
    final filtered = filteredHabits;
    if (newIndex > oldIndex) newIndex--;
    final moved = filtered[oldIndex];
    final target = filtered[newIndex];
    final fullOld = habits.indexOf(moved);
    final fullNew = habits.indexOf(target);
    setState(() {
      habits.removeAt(fullOld);
      habits.insert(fullNew, moved);
    });
    _saveOrder();
  }

  // ---------------- CALENDAR POPUP ----------------
  void showCalendarDialog() {
    DateTime focusedDay = DateTime.now();
    DateTime selectedDay = DateTime.now();

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text("Calendar"),
            content: SizedBox(
              width: 350,
              height: 400,
              child: TableCalendar(
                firstDay: DateTime(2020),
                lastDay: DateTime(2100),
                focusedDay: focusedDay,
                selectedDayPredicate: (day) =>
                    isSameDay(selectedDay, day),
                onDaySelected: (selDay, focDay) {
                  setDialogState(() {
                    selectedDay = selDay;
                    focusedDay = focDay;
                  });
                },
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close"),
              )
            ],
          );
        },
      ),
    );
  }

  // ---------------- DELETE HABIT ----------------
  Future<void> deleteHabit(String habitId) async {
    await HabitEntryService.deleteAllEntriesForHabit(habitId);
    final index = habits.indexWhere((h) => h.id == habitId);
    if (index != -1) await HabitStorage.deleteHabit(index);
    loadData();
  }

  // ---------------- DELETE ALL ----------------
  Future<void> deleteAllHabitsDialog() async {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete All Habits"),
        content:
            const Text("This will remove ALL habits. Continue?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              for (final habit in habits) {
                await HabitEntryService
                    .deleteAllEntriesForHabit(habit.id);
              }
              await HabitStorage.deleteAllHabits();
              final prefs = await SharedPreferences.getInstance();
              await prefs.remove('habitOrder');
              Navigator.pop(context);
              loadData();
            },
            child: const Text("Delete All",
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  // ---------------- ENTRY DIALOG ----------------
  Future<void> openEntryDialog(Habit habit) async {
    bool completed = todayStatus[habit.id] ?? false;
    final noteController = TextEditingController();

    final existingEntry =
        await HabitEntryService.getEntry(habit.id, today);
    if (existingEntry?.note != null) {
      noteController.text = existingEntry!.note!;
    }

    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Row(
              children: [
                Text(habit.icon,
                    style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 8),
                Expanded(child: Text(habit.name)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CheckboxListTile(
                  title: const Text("Completed Today"),
                  value: completed,
                  onChanged: (v) => setDialogState(
                      () => completed = v ?? false),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: noteController,
                  decoration: const InputDecoration(
                      hintText: "Add note for today"),
                  maxLines: 3,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await HabitEntryService.deleteEntry(
                      habit.id, today);
                  Navigator.pop(context);
                  loadData();
                },
                child: const Text("Delete Entry",
                    style: TextStyle(color: Colors.red)),
              ),
              TextButton(
                onPressed: () async {
                  await HabitEntryService.saveEntry(
                    habit.id,
                    HabitEntry(
                      date: today,
                      isCompleted: completed,
                      note: noteController.text.trim().isEmpty
                          ? null
                          : noteController.text.trim(),
                    ),
                  );
                  Navigator.pop(context);
                  loadData();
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
    final filtered = filteredHabits;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Habit Tracker"),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            onPressed: showCalendarDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_forever),
            onPressed: deleteAllHabitsDialog,
          ),
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => const AddHabitScreen()),
          );
          if (result == true) loadData();
        },
        child: const Icon(Icons.add),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : habits.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.self_improvement,
                          size: 72,
                          color: Colors.purple.shade200),
                      const SizedBox(height: 16),
                      const Text("No habits yet.",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text("Tap + to add your first habit!",
                          style: TextStyle(
                              color: Colors.grey.shade500)),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // CATEGORY FILTER TABS
                    if (allCategories.length > 2) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 40,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12),
                          itemCount: allCategories.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 8),
                          itemBuilder: (_, i) {
                            final cat = allCategories[i];
                            final isSelected =
                                selectedCategory == cat;
                            return GestureDetector(
                              onTap: () => setState(() =>
                                  selectedCategory = cat),
                              child: AnimatedContainer(
                                duration: const Duration(
                                    milliseconds: 200),
                                padding:
                                    const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 8),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? const Color(0xFFBFA2DB)
                                      : Colors.transparent,
                                  borderRadius:
                                      BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFFBFA2DB)
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isSelected
                                        ? Colors.white
                                        : null,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],

                    // HABIT LIST
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(
                              child: Text(
                                "No habits in this category",
                                style: TextStyle(
                                    color: Colors.grey.shade400),
                              ),
                            )
                          : ReorderableListView.builder(
                              padding:
                                  const EdgeInsets.symmetric(
                                      vertical: 10,
                                      horizontal: 12),
                              onReorder: _onReorder,
                              itemCount: filtered.length,
                              itemBuilder: (_, index) {
                                final habit = filtered[index];
                                final note =
                                    todayNotes[habit.id];
                                final hasNote = note != null &&
                                    note.trim().isNotEmpty;
                                final isCompleted =
                                    todayStatus[habit.id] ==
                                        true;
                                final habitColor = Color(
                                    int.parse(habit.color));

                                return Dismissible(
                                  key: ValueKey(habit.id),
                                  background: Container(
                                    margin: const EdgeInsets
                                        .only(bottom: 12),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent,
                                      borderRadius:
                                          BorderRadius.circular(
                                              20),
                                    ),
                                    alignment:
                                        Alignment.centerLeft,
                                    padding:
                                        const EdgeInsets.only(
                                            left: 20),
                                    child: const Icon(
                                        Icons.delete,
                                        color: Colors.white),
                                  ),
                                  onDismissed: (_) =>
                                      deleteHabit(habit.id),
                                  child: Card(
                                    key: ValueKey(
                                        'card_${habit.id}'),
                                    margin: const EdgeInsets
                                        .only(bottom: 12),
                                    child: InkWell(
                                      borderRadius:
                                          BorderRadius.circular(
                                              20),
                                      onTap: () =>
                                          openEntryDialog(habit),
                                      onLongPress: () {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                CalendarHistoryScreen(
                                              habitId: habit.id,
                                              habit: habit,
                                            ),
                                          ),
                                        ).then(
                                            (_) => loadData());
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets
                                            .symmetric(
                                                horizontal: 16,
                                                vertical: 14),
                                        child: Row(
                                          children: [
                                            Icon(
                                                Icons
                                                    .drag_handle_rounded,
                                                color: Colors
                                                    .grey
                                                    .shade400,
                                                size: 20),
                                            const SizedBox(
                                                width: 10),
                                            Container(
                                              width: 48,
                                              height: 48,
                                              decoration:
                                                  BoxDecoration(
                                                color: habitColor
                                                    .withOpacity(
                                                        0.15),
                                                borderRadius:
                                                    BorderRadius
                                                        .circular(
                                                            14),
                                              ),
                                              child: Center(
                                                child: Text(
                                                    habit.icon,
                                                    style: const TextStyle(
                                                        fontSize:
                                                            24)),
                                              ),
                                            ),
                                            const SizedBox(
                                                width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment
                                                        .start,
                                                children: [
                                                  Text(
                                                    habit.name,
                                                    style:
                                                        TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight
                                                              .bold,
                                                      decoration: isCompleted
                                                          ? TextDecoration
                                                              .lineThrough
                                                          : null,
                                                      color: isCompleted
                                                          ? Colors
                                                              .grey
                                                          : null,
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                      height: 2),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                            horizontal:
                                                                8,
                                                            vertical:
                                                                2),
                                                    decoration:
                                                        BoxDecoration(
                                                      color: habitColor
                                                          .withOpacity(
                                                              0.12),
                                                      borderRadius:
                                                          BorderRadius
                                                              .circular(
                                                                  10),
                                                    ),
                                                    child: Text(
                                                      habit.category,
                                                      style:
                                                          TextStyle(
                                                        fontSize:
                                                            10,
                                                        fontWeight:
                                                            FontWeight
                                                                .w600,
                                                        color:
                                                            habitColor,
                                                      ),
                                                    ),
                                                  ),
                                                  const SizedBox(
                                                      height: 4),
                                                  Row(
                                                    children: [
                                                      const Text(
                                                          "🔥",
                                                          style: TextStyle(
                                                              fontSize:
                                                                  13)),
                                                      const SizedBox(
                                                          width:
                                                              4),
                                                      Text(
                                                        "${streaks[habit.id] ?? 0} day streak",
                                                        style:
                                                            TextStyle(
                                                          fontSize:
                                                              12,
                                                          color: Colors
                                                              .orange
                                                              .shade700,
                                                          fontWeight:
                                                              FontWeight
                                                                  .w500,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  if (hasNote) ...[
                                                    const SizedBox(
                                                        height: 4),
                                                    Row(
                                                      children: [
                                                        Icon(
                                                            Icons
                                                                .notes_rounded,
                                                            size:
                                                                13,
                                                            color:
                                                                habitColor),
                                                        const SizedBox(
                                                            width:
                                                                4),
                                                        Expanded(
                                                          child:
                                                              Text(
                                                            note,
                                                            style:
                                                                TextStyle(
                                                              fontSize:
                                                                  12,
                                                              color:
                                                                  habitColor,
                                                              fontStyle:
                                                                  FontStyle
                                                                      .italic,
                                                            ),
                                                            maxLines:
                                                                1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            GestureDetector(
                                              onTap: () async {
                                                await HabitEntryService
                                                    .saveEntry(
                                                  habit.id,
                                                  HabitEntry(
                                                    date: today,
                                                    isCompleted:
                                                        !isCompleted,
                                                    note: todayNotes[
                                                        habit.id],
                                                  ),
                                                );
                                                loadData();
                                              },
                                              child:
                                                  AnimatedContainer(
                                                duration:
                                                    const Duration(
                                                        milliseconds:
                                                            300),
                                                width: 36,
                                                height: 36,
                                                decoration:
                                                    BoxDecoration(
                                                  color: isCompleted
                                                      ? habitColor
                                                      : Colors
                                                          .transparent,
                                                  shape: BoxShape
                                                      .circle,
                                                  border:
                                                      Border.all(
                                                    color: isCompleted
                                                        ? habitColor
                                                        : Colors
                                                            .grey
                                                            .shade400,
                                                    width: 2,
                                                  ),
                                                ),
                                                child: isCompleted
                                                    ? const Icon(
                                                        Icons
                                                            .check,
                                                        color: Colors
                                                            .white,
                                                        size: 20)
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(
                                                width: 8),
                                            GestureDetector(
                                              onTap: () async {
                                                final idx =
                                                    habits.indexOf(
                                                        habit);
                                                final result =
                                                    await Navigator
                                                        .push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (_) =>
                                                        AddHabitScreen(
                                                      existingHabit:
                                                          habit,
                                                      habitIndex:
                                                          idx,
                                                    ),
                                                  ),
                                                );
                                                if (result ==
                                                    true)
                                                  loadData();
                                              },
                                              child: Icon(
                                                Icons
                                                    .edit_outlined,
                                                color: habitColor
                                                    .withOpacity(
                                                        0.7),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
    );
  }
}