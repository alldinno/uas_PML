// lib/widgets/habit_card.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/models/habit_model.dart';
import '/providers/habit_provider.dart';

class HabitCard extends ConsumerWidget {
  final HabitModel habit;

  const HabitCard({super.key, required this.habit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- LOGIKA BARU ---
    // Habit dianggap selesai jika progress >= target
    final bool isCompleted = habit.progress >= habit.target;
    // --- AKHIR LOGIKA BARU ---

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        // --- UI BARU: Tampilkan Judul dan Target ---
        title: Text(
          habit.title,
          style: TextStyle(
            decoration: isCompleted
                ? TextDecoration.lineThrough
                : TextDecoration.none,
            color: isCompleted ? Colors.grey : Colors.black,
          ),
        ),
        subtitle: Text('Target: ${habit.target} (Progres: ${habit.progress})'),
        // --- AKHIR UI BARU ---

        // Checkbox di kanan
        trailing: Checkbox(
          value: isCompleted,
          onChanged: (bool? newValue) {
            if (newValue == null) return;
            // --- PANGGIL FUNGSI BARU ---
            ref.read(habitProvider.notifier).setHabitCompleted(habit, newValue);
            // --- AKHIR PANGGILAN ---
          },
        ),
        // Tombol Hapus (dipindah ke long press agar lebih rapi)
        onLongPress: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Hapus Habit?'),
              content: Text('Anda yakin ingin menghapus "${habit.title}"?'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
                TextButton(
                  onPressed: () {
                    ref.read(habitProvider.notifier).deleteHabit(habit);
                    Navigator.of(context).pop();
                  },
                  child: const Text('Hapus', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
