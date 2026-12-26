import 'package:flutter/material.dart';
import 'package:mu_kiks/providers/theme_provider.dart';

ThemeData buildAppTheme(AppThemeMode mode, Color accent) {
  final isLight = mode == AppThemeMode.light;
  final isAmoled = mode == AppThemeMode.amoled;

  final scaffoldBg = isLight
      ? const Color(0xFFF6F7FB)
      : (isAmoled ? Colors.black : const Color(0xFF0D0D0D));
  final surfaceColor = isLight
      ? Colors.white
      : (isAmoled ? const Color(0xFF111111) : const Color(0xFF1C1C1E));

  final colorScheme = ColorScheme.fromSeed(
    seedColor: accent,
    brightness: isLight ? Brightness.light : Brightness.dark,
    surface: surfaceColor,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: isLight ? Brightness.light : Brightness.dark,
    colorScheme: colorScheme,
    primaryColor: accent,
    scaffoldBackgroundColor: scaffoldBg,
    cardColor: surfaceColor,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: isLight ? Colors.black87 : Colors.white,
      titleTextStyle: TextStyle(
        color: isLight ? Colors.black87 : Colors.white,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    ),
    iconTheme: IconThemeData(
      color: isLight ? Colors.black87 : Colors.white,
    ),
  );
}

/// Legacy default dark theme alias for tests/imports.
ThemeData get darkTheme =>
    buildAppTheme(AppThemeMode.dark, ThemeProvider.presetAccents.first);
