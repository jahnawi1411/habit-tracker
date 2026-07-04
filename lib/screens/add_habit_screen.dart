import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../services/habit_storage.dart';

class AddHabitScreen extends StatefulWidget {
  final Habit? existingHabit;
  final int? habitIndex;

  const AddHabitScreen({
    super.key,
    this.existingHabit,
    this.habitIndex,
  });

  @override
  State<AddHabitScreen> createState() => _AddHabitScreenState();
}

class _AddHabitScreenState extends State<AddHabitScreen> {
  final nameController = TextEditingController();

  String selectedColor = '0xFFBFA2DB';
  String selectedIcon = '⭐';
  String selectedCategory = 'General';

  bool get isEditing => widget.existingHabit != null;

  // ── Categories ────────────────────────────────────────
  final List<Map<String, dynamic>> categories = [
    {'name': 'General',  'emoji': '📌'},
    {'name': 'Health',   'emoji': '❤️'},
    {'name': 'Fitness',  'emoji': '💪'},
    {'name': 'Study',    'emoji': '📚'},
    {'name': 'Sleep',    'emoji': '😴'},
    {'name': 'Food',     'emoji': '🥗'},
    {'name': 'Mind',     'emoji': '🧘'},
    {'name': 'Personal', 'emoji': '🌟'},
  ];

  // ── Colors ────────────────────────────────────────────
  final List<String> colors = [
    '0xFFBFA2DB', '0xFFEF5350', '0xFFEC407A', '0xFFFF7043',
    '0xFFFFCA28', '0xFF66BB6A', '0xFF26C6DA', '0xFF42A5F5',
    '0xFF7E57C2', '0xFF8D6E63', '0xFF78909C', '0xFF26A69A',
  ];

  // ── Icons ─────────────────────────────────────────────
  final List<String> icons = [
    '⭐', '💧', '📚', '🏃', '💪', '🧘',
    '🥗', '😴', '🎯', '🎨', '🎵', '💊',
    '🧹', '🌿', '⚡', '🤝', '📝', '🏋️',
    '🧠', '❤️', '🌟', '☀️', '🔥', '🏆',
  ];

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      nameController.text = widget.existingHabit!.name;
      selectedColor = widget.existingHabit!.color;
      selectedIcon = widget.existingHabit!.icon;
      selectedCategory = widget.existingHabit!.category;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? "Edit Habit" : "New Habit"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            // ── PREVIEW ───────────────────────────────
            Center(
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Color(int.parse(selectedColor)),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Color(int.parse(selectedColor))
                              .withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Center(
                      child: Text(selectedIcon,
                          style: const TextStyle(fontSize: 36)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  // ✅ show selected category below preview
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(int.parse(selectedColor))
                          .withOpacity(0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      selectedCategory,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(int.parse(selectedColor)),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // ── HABIT NAME ────────────────────────────
            const Text("Habit Name",
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            TextField(
              controller: nameController,
              autofocus: !isEditing,
              decoration: const InputDecoration(
                  hintText: "e.g. Drink Water, Exercise..."),
            ),

            const SizedBox(height: 24),

            // ── CATEGORY ─────────────────────────────
            const Text("Category",
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: categories.map((cat) {
                  final isSelected =
                      selectedCategory == cat['name'];
                  return GestureDetector(
                    onTap: () => setState(
                        () => selectedCategory = cat['name']),
                    child: AnimatedContainer(
                      duration:
                          const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Color(int.parse(selectedColor))
                            : Color(int.parse(selectedColor))
                                .withOpacity(0.08),
                        borderRadius:
                            BorderRadius.circular(20),
                        border: isSelected
                            ? null
                            : Border.all(
                                color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(cat['emoji'],
                              style: const TextStyle(
                                  fontSize: 14)),
                          const SizedBox(width: 6),
                          Text(
                            cat['name'],
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSelected
                                  ? Colors.white
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 24),

            // ── PICK ICON ─────────────────────────────
            const Text("Pick Icon",
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: icons.length,
                itemBuilder: (_, i) {
                  final isSelected = selectedIcon == icons[i];
                  return GestureDetector(
                    onTap: () =>
                        setState(() => selectedIcon = icons[i]),
                    child: AnimatedContainer(
                      duration:
                          const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Color(int.parse(selectedColor))
                                .withOpacity(0.2)
                            : Colors.transparent,
                        borderRadius:
                            BorderRadius.circular(10),
                        border: isSelected
                            ? Border.all(
                                color: Color(
                                    int.parse(selectedColor)),
                                width: 2)
                            : null,
                      ),
                      child: Center(
                        child: Text(icons[i],
                            style: const TextStyle(
                                fontSize: 22)),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 24),

            // ── PICK COLOR ────────────────────────────
            const Text("Pick Color",
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 6,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                ),
                itemCount: colors.length,
                itemBuilder: (_, i) {
                  final isSelected = selectedColor == colors[i];
                  return GestureDetector(
                    onTap: () => setState(
                        () => selectedColor = colors[i]),
                    child: AnimatedContainer(
                      duration:
                          const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: Color(int.parse(colors[i])),
                        shape: BoxShape.circle,
                        border: isSelected
                            ? Border.all(
                                color: Colors.white, width: 3)
                            : null,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: Color(int.parse(
                                          colors[i]))
                                      .withOpacity(0.5),
                                  blurRadius: 8,
                                )
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? const Icon(Icons.check,
                              color: Colors.white, size: 16)
                          : null,
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 32),

            // ── SAVE BUTTON ───────────────────────────
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      Color(int.parse(selectedColor)),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  isEditing ? "Save Changes" : "Add Habit",
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Please enter a habit name")),
      );
      return;
    }

    if (isEditing) {
      await HabitStorage.updateHabit(
        widget.habitIndex!,
        Habit(
          id: widget.existingHabit!.id,
          name: nameController.text.trim(),
          createdDate: widget.existingHabit!.createdDate,
          color: selectedColor,
          icon: selectedIcon,
          category: selectedCategory,
        ),
      );
    } else {
      await HabitStorage.addHabit(
        Habit(
          id: DateTime.now()
              .millisecondsSinceEpoch
              .toString(),
          name: nameController.text.trim(),
          createdDate: DateTime.now(),
          color: selectedColor,
          icon: selectedIcon,
          category: selectedCategory,
        ),
      );
    }

    if (mounted) Navigator.pop(context, true);
  }
}