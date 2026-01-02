// lib/screens/achievements_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '/providers/habit_provider.dart';
import '/providers/pro_status_provider.dart'; 
import '/providers/auth_provider.dart'; 
import '/services/appwrite_service.dart'; 
import '/widgets/badge_cart.dart'; 
import 'dart:io'; 
import 'package:flutter/foundation.dart' show kIsWeb;

class AchievementsScreen extends ConsumerStatefulWidget {
  const AchievementsScreen({super.key});

  @override
  ConsumerState<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends ConsumerState<AchievementsScreen> {
  RewardedAd? _rewardedAd;
  bool _isAdLoading = false;
  
  // VARIABLE DATA SKOR
  List<Map<String, dynamic>> _scoreHistory = []; // Data mentah
  int _grandTotalScore = 0;
  bool _isLoadingScore = true;

  // --- FUNGSI IKLAN ---
  String get rewardedAdUnitId {
    if (kIsWeb) return '';
    if (Platform.isAndroid) return 'ca-app-pub-3940256099942544/5224354917';
    if (Platform.isIOS) return 'ca-app-pub-3940256099942544/1712485313';
    return '';
  }

  void _loadRewardedAd() {
    if (kIsWeb || rewardedAdUnitId.isEmpty) return;
    setState(() => _isAdLoading = true);
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) => setState(() { _rewardedAd = ad; _isAdLoading = false; }),
        onAdFailedToLoad: (e) => setState(() => _isAdLoading = false),
      ),
    );
  }

  void _showRewardedAd() {
    if (_rewardedAd != null) {
      _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selamat! Anda mendapat 100 Poin!')));
      });
      _rewardedAd = null;
      _loadRewardedAd();
    }
  }

  @override
  void initState() {
    super.initState();
    _loadRewardedAd();
    _fetchHistoryAndCalculate(); 
  }

  // --- AMBIL DATA & HITUNG TOTAL ---
  Future<void> _fetchHistoryAndCalculate() async {
    final user = ref.read(authProvider.notifier).currentUser;
    if (user != null) {
      final service = ref.read(appwriteServiceProvider);
      final history = await service.getDailyHistory(user.$id);
      
      int total = 0;
      for (var doc in history) {
        total += (doc['score'] as int? ?? 0);
      }

      if (mounted) {
        setState(() {
          _scoreHistory = history; // Simpan list untuk klasemen
          _grandTotalScore = total;
          _isLoadingScore = false;
        });
      }
    }
  }

  // Helper Rank
  String _getRankName(int score) {
    if (score < 500) return "Pemula";
    if (score < 1500) return "Pejuang";
    if (score < 3000) return "Master";
    if (score < 5000) return "Grandmaster";
    return "Legenda";
  }

  // Helper Parse Date
  String _formatDate(String dateStr) {
    try {
      final parts = dateStr.split('-'); 
      const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
      return "${parts[2]} ${months[int.parse(parts[1])]} ${parts[0]}";
    } catch (_) { return dateStr; }
  }

  // --- POP-UP KLASEMEN (LEADERBOARD) ---
  void _showLeaderboardDialog(BuildContext context, int liveScoreToday) {
    // 1. Gabungkan skor history + skor hari ini (jika ada)
    List<Map<String, dynamic>> leaderboardData = List.from(_scoreHistory);
    
    // Tambahkan hari ini ke list untuk perbandingan (opsional, agar hari ini juga masuk klasemen)
    if (liveScoreToday > 0) {
      final now = DateTime.now();
      leaderboardData.add({
        'date': "${now.year}-${now.month}-${now.day}",
        'score': liveScoreToday,
        'isToday': true
      });
    }

    // 2. SORTING: Dari Besar ke Kecil (High Score)
    leaderboardData.sort((a, b) => (b['score'] as int).compareTo(a['score'] as int));

    // 3. Tampilkan Dialog
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Container(
            padding: const EdgeInsets.all(16),
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header Total Skor
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.orange, Colors.deepOrange]),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(_getRankName(_grandTotalScore + liveScoreToday).toUpperCase(), 
                        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                      Text(
                        "${_grandTotalScore + liveScoreToday}", 
                        style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)
                      ),
                      const Text("Total Akumulasi Poin Saya", style: TextStyle(color: Colors.white, fontSize: 12)),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                const Text("🏆 Hari Terbaik Saya", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blueAccent)),
                const SizedBox(height: 10),

                // List Klasemen
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: leaderboardData.length,
                    itemBuilder: (context, index) {
                      final item = leaderboardData[index];
                      final score = item['score'] as int;
                      final date = item['date'] as String;
                      final isToday = item['isToday'] ?? false;

                      // Tentukan Warna & Ikon Ranking
                      Color? rankColor;
                      IconData? rankIcon;
                      if (index == 0) { rankColor = const Color(0xFFFFD700); rankIcon = Icons.emoji_events; } // Gold
                      else if (index == 1) { rankColor = const Color(0xFFC0C0C0); rankIcon = Icons.emoji_events; } // Silver
                      else if (index == 2) { rankColor = const Color(0xFFCD7F32); rankIcon = Icons.emoji_events; } // Bronze
                      else { rankColor = Colors.grey[200]; }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: isToday ? Colors.blue[50] : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4, offset: const Offset(0, 2))],
                        ),
                        child: ListTile(
                          leading: Container(
                            width: 40, height: 40,
                            decoration: BoxDecoration(color: rankColor, shape: BoxShape.circle),
                            child: Icon(rankIcon ?? Icons.star, color: index < 3 ? Colors.white : Colors.grey, size: 20),
                          ),
                          title: Text(
                            isToday ? "Hari Ini (Live)" : _formatDate(date),
                            style: TextStyle(fontWeight: FontWeight.bold, color: isToday ? Colors.blue : Colors.black87),
                          ),
                          trailing: Text(
                            "$score Poin",
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.green),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Tutup")),
              ],
            ),
          ),
        );
      },
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  @override
  Widget build(BuildContext context) {
    final habitState = ref.watch(habitProvider);
    final habits = habitState.habits;
    final isPro = ref.watch(isProProvider);

    // 1. Hitung Skor Live (untuk digabung di klasemen)
    int liveScoreToday = 0;
    liveScoreToday += habits.where((h) => h.progress >= h.target).length * 50;
    final minumHabit = habits.where((h) => h.title.toLowerCase().contains('minum')).firstOrNull;
    if (minumHabit != null) {
      if (minumHabit.progress >= minumHabit.target) liveScoreToday += 200; 
      if (minumHabit.progress >= 3000) liveScoreToday += 150; 
    }

    // 2. Logika Pencapaian (Badge)
    final todayHabits = habits.where((h) => _isSameDay(h.createdAt, DateTime.now())).toList();
    final otherHabits = habits.where((h) => !h.title.toLowerCase().contains('minum')).toList();
    final Set<String> completedDates = {};
    for (final h in habits) {
      if (h.progress >= h.target) completedDates.add("${h.createdAt.year}-${h.createdAt.month}-${h.createdAt.day}");
    }
    int streak = completedDates.isEmpty ? 0 : 3; 

    // Status Badge
    final bool langkahPertamaDidapat = habits.any((h) => !h.title.toLowerCase().contains('minum') && h.progress > 0);
    final bool peminumPemulaDidapat = (minumHabit != null && minumHabit.progress >= minumHabit.target);
    final bool apiMembaraDidapat = streak >= 3;
    final bool kembungAirDidapat = (minumHabit != null && minumHabit.progress >= 3000);
    final int habitsLainSelesai = todayHabits.where((h) => !h.title.toLowerCase().contains('minum') && h.progress >= h.target).length;
    final bool siProduktifDidapat = habitsLainSelesai >= 3;
    final bool sapuBersihDidapat = todayHabits.isNotEmpty && todayHabits.every((h) => h.progress >= h.target);
    final bool burungHantuDidapat = DateTime.now().hour >= 21 && (minumHabit != null && minumHabit.progress > 0);
    final bool sangVisionerDidapat = isPro && otherHabits.length > 3;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pencapaian'),
        automaticallyImplyLeading: false,
        actions: [
          // TOMBOL KLASEMEN / TOTAL SKOR
          IconButton(
            icon: const Icon(Icons.emoji_events, color: Colors.amber), // Ikon Piala Emas
            tooltip: 'Lihat Klasemen Skor',
            onPressed: () => _showLeaderboardDialog(context, liveScoreToday),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await _fetchHistoryAndCalculate(); 
          await ref.read(habitProvider.notifier).loadHabits();
        },
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            // IKLAN
            if (!kIsWeb && !isPro)
              Card(
                color: Colors.amber[100],
                child: ListTile(
                  leading: const Icon(Icons.star, color: Colors.orange),
                  title: const Text('Tonton Iklan, Dapat Hadiah!'),
                  subtitle: const Text('Dapatkan 100 poin bonus'),
                  trailing: _isAdLoading
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : const Icon(Icons.play_circle_fill),
                  onTap: _isAdLoading ? null : _showRewardedAd,
                ),
              ),
            
            if (!kIsWeb && !isPro) const SizedBox(height: 10),

            const Text('Lencana Didapat 🏆', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
            const SizedBox(height: 12),

            if (!langkahPertamaDidapat && !peminumPemulaDidapat && !sangVisionerDidapat)
               const Center(child: Text('Belum ada lencana. Ayo mulai!', style: TextStyle(color: Colors.grey))),

            // UNLOCKED BADGES
            if (langkahPertamaDidapat) const BadgeCard(title: 'Langkah Pertama', description: 'Mulai 1 habit selain minum. (+50 Poin)', icon: '👟', isUnlocked: true),
            if (peminumPemulaDidapat) const BadgeCard(title: 'Peminum Pemula', description: 'Capai target minum harian. (+200 Poin)', icon: '💧', isUnlocked: true),
            if (apiMembaraDidapat) const BadgeCard(title: 'Api Membara', description: 'Streak 3 hari berturut-turut! (+300 Poin)', icon: '🔥', isUnlocked: true),
            if (kembungAirDidapat) const BadgeCard(title: 'Kembung Air', description: 'Minum > 3000ml. (+150 Poin)', icon: '🌊', isUnlocked: true),
            if (siProduktifDidapat) const BadgeCard(title: 'Si Produktif', description: 'Selesaikan 3 habit. (+400 Poin)', icon: '📝', isUnlocked: true),
            if (sapuBersihDidapat) const BadgeCard(title: 'Sapu Bersih', description: 'Semua habit selesai! (+500 Poin)', icon: '🧹', isUnlocked: true),
            if (burungHantuDidapat) const BadgeCard(title: 'Burung Hantu', description: 'Aktif malam hari. (+100 Poin)', icon: '🦉', isUnlocked: true),
            if (sangVisionerDidapat) const BadgeCard(title: 'Sang Visioner', description: 'Pengguna Pro dengan >3 Habit. (+1000 Poin)', icon: '👑', isUnlocked: true),

            const SizedBox(height: 24),
            const Text('Lencana Terkunci 🔒', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey)),
            const SizedBox(height: 12),

            // LOCKED BADGES
            if (!langkahPertamaDidapat) const BadgeCard(title: 'Langkah Pertama', description: 'Mulai 1 habit selain minum. (+50 Poin)', icon: '👟', isUnlocked: false),
            if (!peminumPemulaDidapat) const BadgeCard(title: 'Peminum Pemula', description: 'Capai target minum harian. (+200 Poin)', icon: '💧', isUnlocked: false),
            if (!apiMembaraDidapat) const BadgeCard(title: 'Api Membara', description: 'Streak 3 hari berturut-turut. (+300 Poin)', icon: '🔥', isUnlocked: false),
            if (!kembungAirDidapat) const BadgeCard(title: 'Kembung Air', description: 'Minum lebih dari 3000ml sehari. (+150 Poin)', icon: '🌊', isUnlocked: false),
            if (!siProduktifDidapat) const BadgeCard(title: 'Si Produktif', description: 'Selesaikan 3 habit produktif hari ini. (+400 Poin)', icon: '📝', isUnlocked: false),
            if (!sapuBersihDidapat) const BadgeCard(title: 'Sapu Bersih', description: 'Selesaikan SEMUA habit hari ini. (+500 Poin)', icon: '🧹', isUnlocked: false),
            if (!burungHantuDidapat) const BadgeCard(title: 'Burung Hantu', description: 'Aktif di aplikasi di atas jam 21:00. (+100 Poin)', icon: '🦉', isUnlocked: false),
            if (!sangVisionerDidapat) const BadgeCard(title: 'Sang Visioner', description: 'Jadilah Pro dan buat >3 habit. (+1000 Poin)', icon: '👑', isUnlocked: false),
            
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}