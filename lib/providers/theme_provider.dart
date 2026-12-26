import 'package:flutter/material.dart';
import 'package:mu_kiks/services/app_preferences.dart';

enum AppThemeMode { dark, amoled, light }

class ThemeProvider extends ChangeNotifier {
  static const List<Color> presetAccents = [
    Color(0xFF2196F3), // Ocean Blue
    Color(0xFF7C4DFF), // Deep Purple
    Color(0xFF00C853), // Emerald
    Color(0xFFFF6D00), // Amber Orange
    Color(0xFFFF4081), // Rose Pink
    Color(0xFF00BCD4), // Cyan
  ];

  AppThemeMode _mode = AppThemeMode.dark;
  Color _accentColor = presetAccents.first;

  AppThemeMode get mode => _mode;
  Color get accentColor => _accentColor;
  bool get isDark => _mode != AppThemeMode.light;

  Future<void> loadTheme() async {
    final savedMode = await AppPreferences.getThemeMode();
    _mode = switch (savedMode) {
      'amoled' => AppThemeMode.amoled,
      'light' => AppThemeMode.light,
      _ => AppThemeMode.dark,
    };
    final savedColor = await AppPreferences.getAccentColorValue();
    if (savedColor != null) {
      _accentColor = Color(savedColor);
    }
    notifyListeners();
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    _mode = mode;
    await AppPreferences.setThemeMode(mode.name);
    notifyListeners();
  }

  Future<void> setAccentColor(Color color) async {
    _accentColor = color;
    await AppPreferences.setAccentColorValue(color.toARGB32());
    notifyListeners();
  }
}
