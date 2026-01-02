// lib/providers/pro_status_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider ini hanya menyimpan status Pro (untuk demo).
/// Default-nya 'false' (pengguna bukan Pro).
final isProProvider = StateProvider<bool>((ref) => false);