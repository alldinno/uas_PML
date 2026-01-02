// lib/screens/statistics_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/models/habit_model.dart';
import '/providers/habit_provider.dart';
import '/services/appwrite_service.dart';
import '/providers/auth_provider.dart';
import 'package:table_calendar/table_calendar.dart';
import 'dart:collection'; 
import 'package:fl_chart/fl_chart.dart';
// IMPORT BARU
import '/services/pdf_service.dart'; 

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  // --- VARIABLE DATA ---
  List<Map<String, dynamic>> _scoreHistory = [];
  bool _isLoadingHistory = true;
  String _chartMode = 'score'; 

  // --- VARIABLE KALENDER ---
  final Set<DateTime> _completedDays = LinkedHashSet<DateTime>(
    equals: isSameDay,
    hashCode: (day) => day.day * 1000000 + day.month * 10000 + day.year,
  );

  @override
  void initState() {
    super.initState();
    _fetchScoreHistory();
  }

  Future<void> _fetchScoreHistory() async {
    final user = ref.read(authProvider.notifier).currentUser;
    if (user != null) {
      final service = ref.read(appwriteServiceProvider);
      final history = await service.getDailyHistory(user.$id);
      
      // Urutkan data berdasarkan tanggal (terbaru ke terlama) untuk list
      // Tapi untuk Chart nanti kita filter lagi
      history.sort((a, b) => (b['date'] ?? '').compareTo(a['date'] ?? ''));
      
      if (mounted) setState(() { _scoreHistory = history; _isLoadingHistory = false; });
    }
  }

  // Helper: Ubah string tanggal jadi Map
  Map<String, String> _parseDate(String dateStr) {
    try {
      final parts = dateStr.split('-'); 
      final year = parts[0];
      final monthNum = int.parse(parts[1]);
      final day = parts[2];
      const months = ['', 'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
      return {'day': day, 'month': months[monthNum], 'year': year};
    } catch (_) {
      return {'day': '?', 'month': '-', 'year': '-'};
    }
  }

  // --- FUNGSI MUNCULKAN KALENDER INTERAKTIF ---
  void _showCalendarDialog(BuildContext context, List<HabitModel> currentHabits) {
    showDialog(
      context: context,
      builder: (context) {
        DateTime selectedDate = DateTime.now(); 
        
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final bool isToday = isSameDay(selectedDate, DateTime.now());
            
            // Siapkan Data
            int displayScore = 0;
            int displayWater = 0;
            List<String> completedHabitsList = [];
            bool hasData = false;

            if (isToday) {
              hasData = true;
              int completedCount = currentHabits.where((h) => h.progress >= h.target).length;
              displayScore += completedCount * 50;
              final minumHabit = currentHabits.where((h) => h.title.toLowerCase().contains('minum')).firstOrNull;
              if (minumHabit != null) {
                displayWater = minumHabit.progress;
                if (minumHabit.progress >= minumHabit.target) displayScore += 200;
                if (minumHabit.progress >= 3000) displayScore += 150;
              }
              completedHabitsList = currentHabits
                  .where((h) => h.progress >= h.target && !h.title.toLowerCase().contains('minum'))
                  .map((h) => h.title)
                  .toList();
            } else {
              final historyItem = _scoreHistory.firstWhere(
                (element) {
                   try {
                     final parts = element['date'].toString().split('-');
                     final hDate = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
                     return isSameDay(hDate, selectedDate);
                   } catch (_) { return false; }
                },
                orElse: () => {},
              );

              if (historyItem.isNotEmpty) {
                hasData = true;
                displayScore = historyItem['score'] ?? 0;
                displayWater = historyItem['water_ml'] ?? 0;
              }
            }

            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: Container(
                padding: const EdgeInsets.all(16),
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("📅 Riwayat Aktivitas", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blueAccent)),
                    const SizedBox(height: 10),
                    
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TableCalendar(
                              firstDay: DateTime.utc(2024, 1, 1),
                              lastDay: DateTime.utc(2030, 12, 31),
                              focusedDay: selectedDate, 
                              currentDay: DateTime.now(),
                              calendarFormat: CalendarFormat.month,
                              headerStyle: const HeaderStyle(formatButtonVisible: false, titleCentered: true),
                              availableGestures: AvailableGestures.horizontalSwipe,
                              
                              selectedDayPredicate: (day) => isSameDay(selectedDate, day),
                              onDaySelected: (selected, focused) {
                                setDialogState(() { selectedDate = selected; });
                              },

                              eventLoader: (day) {
                                 final hasHistory = _scoreHistory.any((h) {
                                     final parts = h['date'].toString().split('-');
                                     final d = DateTime(int.parse(parts[0]), int.parse(parts[1]), int.parse(parts[2]));
                                     return isSameDay(d, day);
                                 });
                                 final isTodayAndActive = isSameDay(day, DateTime.now()) && _completedDays.contains(day);
                                 return (hasHistory || isTodayAndActive) ? ['data'] : [];
                              },
                              
                              calendarBuilders: CalendarBuilders(
                                markerBuilder: (context, day, events) {
                                  if (events.isNotEmpty) {
                                    return Positioned(
                                      right: 1, bottom: 1,
                                      child: Container(width: 6, height: 6, decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.green)),
                                    );
                                  }
                                  return null;
                                },
                                selectedBuilder: (context, date, events) => Container(
                                  margin: const EdgeInsets.all(4.0),
                                  alignment: Alignment.center,
                                  decoration: const BoxDecoration(color: Colors.blueAccent, shape: BoxShape.circle),
                                  child: Text(date.day.toString(), style: const TextStyle(color: Colors.white)),
                                ),
                                todayBuilder: (context, date, events) => Container(
                                  margin: const EdgeInsets.all(4.0),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: Colors.transparent, shape: BoxShape.circle, border: Border.all(color: Colors.blueAccent)),
                                  child: Text(date.day.toString(), style: const TextStyle(color: Colors.blueAccent)),
                                ),
                              ),
                            ),

                            const Divider(height: 20, thickness: 1),

                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200)
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isToday ? "Aktivitas Hari Ini (Live)" : "Arsip Tanggal ${selectedDate.day}/${selectedDate.month}/${selectedDate.year}",
                                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]),
                                  ),
                                  const SizedBox(height: 10),

                                  if (!hasData)
                                    const Center(child: Padding(
                                      padding: EdgeInsets.all(20.0),
                                      child: Text("Tidak ada catatan aktivitas.", style: TextStyle(color: Colors.grey)),
                                    ))
                                  else ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: _buildDetailCard(Icons.emoji_events, Colors.amber, "$displayScore Poin", "Total Skor"),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: _buildDetailCard(Icons.water_drop, Colors.blue, "$displayWater ml", "Air Minum"),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    if (isToday && completedHabitsList.isNotEmpty) ...[
                                      const Text("Habit Selesai:", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                                      const SizedBox(height: 4),
                                      ListView.builder(
                                        shrinkWrap: true,
                                        physics: const NeverScrollableScrollPhysics(),
                                        itemCount: completedHabitsList.length,
                                        itemBuilder: (context, index) => Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 2),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.check_circle, size: 16, color: Colors.green),
                                              const SizedBox(width: 8),
                                              Text(completedHabitsList[index], style: const TextStyle(fontSize: 13)),
                                            ],
                                          ),
                                        ),
                                      )
                                    ] else if (!isToday) ...[
                                      const Center(
                                        child: Padding(
                                          padding: EdgeInsets.symmetric(vertical: 10),
                                          child: Text(
                                            "Detail nama habit tidak tersedia\nuntuk data masa lalu.",
                                            textAlign: TextAlign.center,
                                            style: TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic),
                                          ),
                                        ),
                                      ),
                                    ]
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("Tutup"))
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  Widget _buildDetailCard(IconData icon, Color color, String value, String label) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 4)]),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        ],
      ),
    );
  }

  int _calculateLiveScore(List<HabitModel> habits) {
    int score = 0;
    int completedCount = habits.where((h) => h.progress >= h.target).length;
    score += completedCount * 50; 
    final minumHabit = habits.where((h) => h.title.toLowerCase().contains('minum')).firstOrNull;
    if (minumHabit != null && minumHabit.progress >= minumHabit.target) score += 200; 
    if (minumHabit != null && minumHabit.progress >= 3000) score += 150; 
    return score;
  }

  void _loadCompletedDays(List<HabitModel> habits) {
    _completedDays.clear(); 
    for (final habit in habits) {
      if (habit.progress >= habit.target) {
        _completedDays.add(DateTime(habit.createdAt.year, habit.createdAt.month, habit.createdAt.day));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final habitState = ref.watch(habitProvider);
    final habits = habitState.habits;
    
    _loadCompletedDays(habits);
    final int currentLiveScore = _calculateLiveScore(habits);
    
    int currentLiveWater = 0;
    final minumHabit = habits.where((h) => h.title.toLowerCase().contains('minum')).firstOrNull;
    if (minumHabit != null) currentLiveWater = minumHabit.progress;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistik'), 
        automaticallyImplyLeading: false,
        actions: [
          // --- TOMBOL DOWNLOAD PDF (BARU) ---
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
            tooltip: 'Download Laporan PDF',
            onPressed: () async {
              // 1. Ambil Nama User
              final user = ref.read(authProvider.notifier).currentUser;
              final String userName = user?.name ?? "User";
              
              // 2. Cek apakah ada data
              if (_scoreHistory.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Belum ada data untuk dicetak.")));
                return;
              }

              // 3. Generate PDF
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Menyiapkan PDF...")));
              await PdfService().generateAndDownloadPdf(userName, _scoreHistory);
            },
          ),
          
          // Tombol Kalender
          IconButton(
            icon: const Icon(Icons.calendar_month, color: Colors.blueAccent),
            tooltip: 'Lihat Kalender',
            onPressed: () => _showCalendarDialog(context, habits),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(habitProvider.notifier).loadHabits();
          await _fetchScoreHistory();
        },
        child: ListView(
          children: [
            // KARTU SKOR HARI INI
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF00C6FF), Color(0xFF0072FF)]),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.blue.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 5))]
                ),
                child: Column(
                  children: [
                    const Text("SKOR SEMENTARA HARI INI", style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                    const SizedBox(height: 8),
                    Text("$currentLiveScore", style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.bold)),
                    const Text("Poin", style: TextStyle(color: Colors.white, fontSize: 18)),
                  ],
                ),
              ),
            ),

            // GRAFIK
            const Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 16), child: Text("Aktivitas Mingguan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            _buildMixedChart(currentLiveScore, currentLiveWater),

            const SizedBox(height: 20),
            
            // LIST RIWAYAT
            const Padding(padding: EdgeInsets.symmetric(horizontal: 16), child: Text("Riwayat Skor", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            
            if (_scoreHistory.isEmpty)
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(10)),
                child: const Center(child: Text("Belum ada riwayat tersimpan.", textAlign: TextAlign.center, style: TextStyle(color: Colors.grey))),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _scoreHistory.length,
                itemBuilder: (context, index) {
                  final data = _scoreHistory[index];
                  final dateMap = _parseDate(data['date'] ?? '2000-01-01');
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [BoxShadow(color: Colors.grey.withOpacity(0.1), blurRadius: 5, offset: const Offset(0, 2))],
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 80,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(dateMap['day']!, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blue.shade800)),
                              Text("${dateMap['month']} ${dateMap['year']}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.blue.shade400)),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.emoji_events, color: Colors.amber, size: 20),
                                    const SizedBox(width: 8),
                                    const Text("Total Poin", style: TextStyle(color: Colors.grey, fontSize: 12)),
                                    const Spacer(),
                                    Text("${data['score']}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                                const Divider(height: 16),
                                Row(
                                  children: [
                                    const Icon(Icons.water_drop, color: Colors.blueAccent, size: 20),
                                    const SizedBox(width: 8),
                                    const Text("Air Minum", style: TextStyle(color: Colors.grey, fontSize: 12)),
                                    const Spacer(),
                                    Text("${data['water_ml'] ?? 0} ml", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  // Widget Grafik
  Widget _buildMixedChart(int liveScore, int liveWater) {
    Map<int, double> weeklyData = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};
    final now = DateTime.now();
    final bool isScoreMode = _chartMode == 'score';
    final Color barColor = isScoreMode ? Colors.blue : Colors.cyan;
    final double targetLine = isScoreMode ? 500 : 2000; 

    for (var data in _scoreHistory) {
      try {
        final dateParts = data['date'].toString().split('-');
        final dateObj = DateTime(int.parse(dateParts[0]), int.parse(dateParts[1]), int.parse(dateParts[2]));
        if (dateObj.isAfter(now.subtract(const Duration(days: 7)))) {
          int value = isScoreMode ? (data['score'] as int) : (data['water_ml'] ?? 0);
          weeklyData[dateObj.weekday] = value.toDouble();
        }
      } catch (_) {}
    }
    weeklyData[now.weekday] = isScoreMode ? liveScore.toDouble() : liveWater.toDouble();

    return Column(
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 20),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(20)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildChartToggleBtn('Skor', 'score', Icons.emoji_events),
              _buildChartToggleBtn('Air Minum', 'water', Icons.water_drop),
            ],
          ),
        ),
        SizedBox(
          height: 220,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: BarChart(
              BarChartData(
                extraLinesData: ExtraLinesData(horizontalLines: [
                  HorizontalLine(y: targetLine, color: Colors.red.withOpacity(0.5), strokeWidth: 1, dashArray: [5, 5], label: HorizontalLineLabel(show: true, labelResolver: (line) => isScoreMode ? 'Target' : 'Target', style: const TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold))),
                ]),
                barGroups: weeklyData.entries.map((e) => BarChartGroupData(
                  x: e.key,
                  barRods: [BarChartRodData(
                    toY: e.value, 
                    color: e.key == now.weekday ? Colors.green : barColor, 
                    width: 16, 
                    borderRadius: BorderRadius.circular(4),
                    backDrawRodData: BackgroundBarChartRodData(show: true, toY: targetLine * 1.5, color: Colors.transparent), 
                  )]
                )).toList(),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (val, _) {
                    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
                    if (val.toInt() >= 1 && val.toInt() <= 7) return Text(days[val.toInt() - 1], style: const TextStyle(fontSize: 10));
                    return const Text('');
                  })),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChartToggleBtn(String label, String value, IconData icon) {
    final isSelected = _chartMode == value;
    return GestureDetector(
      onTap: () => setState(() => _chartMode = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isSelected ? [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 4)] : [],
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: isSelected ? Colors.blue : Colors.grey),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: isSelected ? Colors.blue : Colors.grey)),
          ],
        ),
      ),
    );
  }
}