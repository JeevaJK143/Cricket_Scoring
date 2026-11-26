import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _prefsKeyIsDarkMode = 'isDarkMode';

/// true = dark mode, false = light mode. Seeded from SharedPreferences via
/// an override in main() so the persisted value is available before the
/// first frame.
final themeModeProvider = StateProvider<bool>((ref) => true);

Future<void> setDarkMode(bool isDark) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_prefsKeyIsDarkMode, isDark);
}

Future<bool> loadInitialDarkMode() async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_prefsKeyIsDarkMode) ?? true;
}
