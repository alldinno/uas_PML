// lib/providers/increment_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider ini hanya menyimpan satu angka:
/// Berapa ml air yang akan ditambahkan oleh tombol '+'
///
/// Kita beri nilai default 200.
final incrementProvider = StateProvider<int>((ref) {
  return 200;
});