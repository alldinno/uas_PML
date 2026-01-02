// lib/screens/dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/models/habit_model.dart';
import '/providers/auth_provider.dart';
import '/providers/habit_provider.dart';
import '/screens/achievements_screen.dart';
import '/screens/add_water_screen.dart';
import '/screens/shop_screen.dart'; 
import '/providers/increment_provider.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {

  @override
  void initState() {
    super.initState();
    // Memaksa load data saat aplikasi dibuka pertama kali
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(habitProvider.notifier).loadHabits();
    });
  }

  HabitModel? _findWaterHabit(List<HabitModel> habits) {
    try {
      return habits.firstWhere((h) => h.title.toLowerCase().contains('minum'));
    } catch (e) {
      return null;
    }
  }

  void _showRewardDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('🏆 Target Tercapai!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Luar biasa! Kamu dapat BONUS 50 KOIN!'),
              const SizedBox(height: 20),
              Image.asset('assets/images/air.png', height: 100),
            ],
          ),
          actions: [
            TextButton(
              child: const Text('Ambil Hadiah'),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Listener untuk Reward Dialog
    ref.listen<HabitState>(habitProvider, (previous, next) {
      final oldHabit = _findWaterHabit(previous?.habits ?? []);
      final newHabit = _findWaterHabit(next.habits);
      if (newHabit != null && oldHabit != null) {
        if (oldHabit.progress < newHabit.target && newHabit.progress >= newHabit.target) {
          _showRewardDialog(context);
        }
      }
    });

    final userName = ref.watch(authProvider.notifier).currentUser?.name ?? 'Pengguna';
    
    // Ambil Data Koin untuk AppBar
    final userPrefs = ref.watch(authProvider.notifier).userPrefs;
    final int coins = userPrefs['coins'] ?? 0;

    final habitState = ref.watch(habitProvider);
    final waterHabit = _findWaterHabit(habitState.habits);
    final int currentIncrement = ref.watch(incrementProvider);

    // --- PERBAIKAN PENTING DI SINI (ANTI-CRASH) ---
    // Pastikan progress tidak pernah negatif untuk tampilan UI
    int rawProgress = waterHabit?.progress ?? 0;
    int progress = rawProgress < 0 ? 0 : rawProgress;
    
    int target = waterHabit?.target ?? 2000;
    double fillPercent = (progress / target).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Halo, $userName 👋', style: const TextStyle(fontSize: 18)),
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen())),
              child: Row(
                children: [
                  const Icon(Icons.monetization_on, size: 14, color: Colors.amber),
                  const SizedBox(width: 4),
                  Text("$coins Koin", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black54)),
                  const Icon(Icons.arrow_forward_ios, size: 10, color: Colors.grey),
                ],
              ),
            ),
          ],
        ),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.storefront, color: Colors.blue),
            tooltip: "Toko",
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ShopScreen()));
            },
          ),
          IconButton(
            icon: const Icon(Icons.emoji_events_outlined),
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AchievementsScreen()));
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(habitProvider.notifier).loadHabits(),
        child: habitState.isLoading
            ? const Center(child: CircularProgressIndicator())
            : waterHabit == null
                ? _buildEmptyState() 
                : _buildWaterDashboard(context, waterHabit, progress, target, fillPercent, currentIncrement),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Habit "Minum Air" tidak ditemukan.'),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              ref.read(habitProvider.notifier).createHabit('Minum Air', target: 2000);
            },
            child: const Text('Buat Habit Minum Air'),
          ),
        ],
      ),
    );
  }

  Widget _buildWaterDashboard(BuildContext context, HabitModel waterHabit, int progress, int target, double fillPercent, int currentIncrement) {
    const int amountPerDrop = 200;
    
    // --- PERBAIKAN PENTING DI SINI ---
    // Pastikan dropCount tidak pernah negatif agar List.generate tidak error
    int dropCount = (progress / amountPerDrop).floor();
    if (dropCount < 0) dropCount = 0;

    return Column(
      children: [
        const SizedBox(height: 20),
        Text('$progress / $target ml', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        Padding(
          padding: const EdgeInsets.all(20.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: fillPercent,
              minHeight: 20,
              backgroundColor: Colors.blue.shade100,
              color: fillPercent >= 1.0 ? Colors.green : Colors.purple,
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 12.0,
                runSpacing: 12.0,
                alignment: WrapAlignment.center,
                children: dropCount == 0
                    ? [
                        Padding(
                          padding: const EdgeInsets.only(top: 40.0),
                          child: Text('Tekan + untuk menambah air & dapat koin!', style: TextStyle(fontSize: 18, color: Colors.grey[600])),
                        ),
                      ]
                    : List.generate(dropCount, (index) {
                        return Image.asset('assets/images/air.png', width: 60, height: 60);
                      }),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Tombol Undo
              FloatingActionButton(
                heroTag: 'undo',
                mini: true,
                backgroundColor: Colors.grey.shade300,
                onPressed: () {
                  ref.read(habitProvider.notifier).addWaterProgress(waterHabit, -currentIncrement);
                },
                child: const Icon(Icons.undo, color: Colors.black87),
              ),
              // Tombol Tambah
              IconButton.filled(
                icon: const Icon(Icons.add),
                iconSize: 40,
                padding: const EdgeInsets.all(20),
                style: IconButton.styleFrom(backgroundColor: const Color(0xFF0288D1)),
                onPressed: () {
                  ref.read(habitProvider.notifier).addWaterProgress(waterHabit, currentIncrement);
                },
              ),
              // Tombol Pilih Takaran
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onPressed: () {
                  Navigator.of(context).push(MaterialPageRoute(builder: (context) => const AddWaterScreen(), fullscreenDialog: true));
                },
                child: Row(
                  children: [
                    Icon(Icons.opacity, color: Colors.blue.shade700),
                    const SizedBox(width: 8),
                    Text('$currentIncrement ml'),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}