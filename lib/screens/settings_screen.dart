import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../main.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool isDarkMode = false;

  @override
  void initState() {
    super.initState();
    isDarkMode = themeModeNotifier.value == ThemeMode.dark;
  }

  Future<void> _toggleTheme(bool value) async {
    // Save preference
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', value);

    // Update app theme globally
    themeModeNotifier.value =
        value ? ThemeMode.dark : ThemeMode.light;

    setState(() => isDarkMode = value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── APPEARANCE SECTION ──
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              "Appearance",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Card(
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 8),
              secondary: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isDarkMode
                      ? Colors.indigo.shade900
                      : Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  color: isDarkMode
                      ? Colors.white
                      : Colors.amber.shade700,
                ),
              ),
              title: const Text(
                "Dark Mode",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                isDarkMode ? "Dark theme is on" : "Light theme is on",
                style: const TextStyle(fontSize: 12),
              ),
              value: isDarkMode,
              onChanged: _toggleTheme,
            ),
          ),

          const SizedBox(height: 24),

          // ── APP INFO SECTION ──
          const Padding(
            padding: EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              "About",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20, vertical: 8),
              leading: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.purple.shade100,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.info_outline_rounded,
                    color: Colors.purple.shade400),
              ),
              title: const Text(
                "Habit Tracker",
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                "Version 1.0.0",
                style: TextStyle(fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}