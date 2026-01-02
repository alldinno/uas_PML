// lib/providers/theme_provider.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
// Ganti 'hydrohabit' sesuai nama project di pubspec.yaml
import 'package:hydrohabit/utils/app_themes.dart'; 

// 1. PROVIDER KECIL UNTUK MENYIMPAN ID TEMA (String)
// Ini adalah "Trigger" agar UI tahu kapan harus berubah warna
final activeThemeIdProvider = StateProvider<String>((ref) => 'theme_ocean');

// 2. PROVIDER UTAMA (ThemeData)
final themeProvider = Provider<ThemeData>((ref) {
  // Provider ini sekarang menonton activeThemeIdProvider.
  // Jadi begitu ID berubah, Theme Data otomatis terupdate.
  final currentThemeId = ref.watch(activeThemeIdProvider);
  
  return AppThemes.getThemeById(currentThemeId);
});