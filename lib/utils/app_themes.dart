// lib/utils/app_themes.dart

import 'package:flutter/material.dart';

class AppThemes {
  // 1. TEMA SAMUDRA (Default)
  static final ThemeData oceanTheme = _buildTheme(
    seed: const Color(0xFF0072FF),
    bg: const Color(0xFFE3F2FD),
    appBar: const Color(0xFF0288D1),
    fab: const Color(0xFF00C6FF),
  );

  // 2. TEMA HUTAN
  static final ThemeData forestTheme = _buildTheme(
    seed: const Color(0xFF2E7D32),
    bg: const Color(0xFFF1F8E9),
    appBar: const Color(0xFF2E7D32),
    fab: const Color(0xFF4CAF50),
  );

  // 3. TEMA SENJA
  static final ThemeData sunsetTheme = _buildTheme(
    seed: const Color(0xFFE65100),
    bg: const Color(0xFFFFF3E0),
    appBar: const Color(0xFFEF6C00),
    fab: const Color(0xFFFF9800),
  );

  // 4. TEMA SAKURA (Pink Lembut) 🌸
  static final ThemeData sakuraTheme = _buildTheme(
    seed: const Color(0xFFE91E63),
    bg: const Color(0xFFFCE4EC),
    appBar: const Color(0xFFD81B60),
    fab: const Color(0xFFF06292),
  );

  // 5. TEMA MIDNIGHT (Mode Gelap Elegan) 🌙
  static final ThemeData midnightTheme = _buildTheme(
    seed: const Color(0xFF1A237E),
    bg: const Color(0xFF121212), // Gelap
    appBar: const Color(0xFF1A237E),
    fab: const Color(0xFF3949AB),
    isDark: true,
  );

  // 6. TEMA KOPI (Coklat Hangat) ☕
  static final ThemeData coffeeTheme = _buildTheme(
    seed: const Color(0xFF795548),
    bg: const Color(0xFFEFEBE9),
    appBar: const Color(0xFF5D4037),
    fab: const Color(0xFF8D6E63),
  );

  // 7. TEMA LAVENDER (Ungu Pastel) 💜
  static final ThemeData lavenderTheme = _buildTheme(
    seed: const Color(0xFF673AB7),
    bg: const Color(0xFFEDE7F6),
    appBar: const Color(0xFF512DA8),
    fab: const Color(0xFF9575CD),
  );

  // --- HELPER BUILDER ---
  static ThemeData _buildTheme({
    required Color seed,
    required Color bg,
    required Color appBar,
    required Color fab,
    bool isDark = false,
  }) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seed,
        brightness: isDark ? Brightness.dark : Brightness.light,
      ),
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: appBar,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: fab,
        foregroundColor: Colors.white,
      ),
      // Atur warna teks body agar kontras
      textTheme: isDark 
          ? const TextTheme(bodyMedium: TextStyle(color: Colors.white)) 
          : const TextTheme(bodyMedium: TextStyle(color: Colors.black87)),
    );
  }

  static ThemeData getThemeById(String themeId) {
    switch (themeId) {
      case 'theme_forest': return forestTheme;
      case 'theme_sunset': return sunsetTheme;
      case 'theme_sakura': return sakuraTheme;
      case 'theme_midnight': return midnightTheme;
      case 'theme_coffee': return coffeeTheme;
      case 'theme_lavender': return lavenderTheme;
      case 'theme_ocean':
      default: return oceanTheme;
    }
  }
}