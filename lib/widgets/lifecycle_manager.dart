// lib/widgets/lifecycle_manager.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/providers/auth_provider.dart';

class LifecycleManager extends ConsumerStatefulWidget {
  final Widget child;
  const LifecycleManager({super.key, required this.child});

  @override
  ConsumerState<LifecycleManager> createState() => _LifecycleManagerState();
}

class _LifecycleManagerState extends ConsumerState<LifecycleManager> with WidgetsBindingObserver {
  
  @override
  void initState() {
    super.initState();
    // Daftarkan pengamat (observer)
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    // Hapus pengamat saat widget hancur
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    // LOGIKA UTAMA:
    // Saat aplikasi 'resumed' (kembali aktif dari background/layar mati)
    if (state == AppLifecycleState.resumed) {
      print("👀 Aplikasi kembali aktif. Mengecek tanggal...");
      
      // Panggil fungsi cek reset di AuthProvider
      ref.read(authProvider.notifier).checkAndResetDaily();
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}