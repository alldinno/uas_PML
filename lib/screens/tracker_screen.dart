import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/habit_model.dart';
import '../widgets/empty_state_widget.dart';
import 'upgrade_screen.dart';
import '../providers/auth_provider.dart'; 

class TrackerScreen extends ConsumerStatefulWidget {
  const TrackerScreen({super.key});

  @override
  ConsumerState<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends ConsumerState<TrackerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _targetController = TextEditingController();

  // --- LOGIKA UTAMA: BATASI 3 TRACKER ---
  void _addNewHabit(String userId) {
    // 1. Cek Status PRO (Ambil dari Hive settings atau Provider)
    final settingsBox = Hive.box('settings'); // Pastikan box ini sudah dibuka di main.dart
    final bool isPro = settingsBox.get('isPro', defaultValue: false);

    // 2. Hitung jumlah tracker user ini
    final habitBox = Hive.box<HabitModel>('habits');
    final currentHabitCount = habitBox.values.where((h) => h.userId == userId).length;

    // 3. GERBANG PEMBATAS (LIMIT GATE)
    // Jika BUKAN PRO dan Tracker >= 3 -> BLOKIR
    if (!isPro && currentHabitCount >= 3) {
      _showPremiumPopup(); // Tampilkan Pop-up
      return; // Berhenti, jangan lanjut buka form
    }

    // 4. Jika Lolos, Buka Form
    _openFormDialog(userId);
  }

  // --- POP UP "HARUS PRO" ---
  void _showPremiumPopup() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(children: [Icon(Icons.lock, color: Colors.amber), SizedBox(width: 10), Text("Limit Tercapai")]),
        content: const Text(
          "Pengguna Gratis hanya bisa membuat 3 Tracker.\n\n"
          "Upgrade ke PRO untuk:\n"
          "✅ Unlimited Tracker\n"
          "✅ Bonus 500 Poin Langsung!",
          style: TextStyle(fontSize: 14),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Nanti")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.amber, foregroundColor: Colors.black),
            onPressed: () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (_) => const UpgradeScreen()));
            },
            child: const Text("Upgrade Sekarang"),
          )
        ],
      ),
    );
  }

  // --- FORM INPUT BIASA ---
  void _openFormDialog(String userId) {
    _nameController.clear();
    _targetController.clear();
    
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Tambah Target Baru'),
          content: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameController,
                  decoration: const InputDecoration(labelText: 'Nama (misal: Botol Siang)', prefixIcon: Icon(Icons.edit)),
                  validator: (v) => (v == null || v.isEmpty) ? 'Isi nama dulu' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _targetController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Target (ml)', suffixText: 'ml', prefixIcon: Icon(Icons.water_drop)),
                  validator: (v) => (v == null || v.isEmpty) ? 'Isi target' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () {
                if (_formKey.currentState!.validate()) {
                  final newHabit = HabitModel(
                    id: DateTime.now().millisecondsSinceEpoch.toString(),
                    title: _nameController.text,
                    target: int.parse(_targetController.text),
                    progress: 0,
                    createdAt: DateTime.now(),
                    userId: userId,
                    needsSync: true,
                  );
                  Hive.box<HabitModel>('habits').add(newHabit);
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tracker berhasil dibuat!')));
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  // --- LOGIKA HAPUS (Wajib ada agar user bisa hapus untuk ganti tracker) ---
  void _confirmDelete(HabitModel habit) {
     showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Hapus?"),
        content: Text("Yakin hapus '${habit.title}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          TextButton(
            onPressed: () { habit.delete(); Navigator.pop(context); },
            child: const Text("Hapus", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = ref.watch(authProvider.notifier).currentUser;
    final currentUserId = currentUser?.$id ?? 'local_user';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Hydro Tracker"),
        actions: [
          IconButton(
            icon: const Icon(Icons.workspace_premium, color: Colors.amber),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UpgradeScreen())),
          )
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: Hive.box<HabitModel>('habits').listenable(),
        builder: (context, Box<HabitModel> box, _) {
          final myHabits = box.values.where((h) => h.userId == currentUserId).toList();
          
          if (myHabits.isEmpty) {
            return EmptyStateWidget(
              message: "Mulai sehat dengan tracker pertamamu!",
              onAction: () => _addNewHabit(currentUserId),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: myHabits.length,
            itemBuilder: (context, index) {
              final habit = myHabits[index];
              final percent = habit.target > 0 ? (habit.progress / habit.target).clamp(0.0, 1.0) : 0.0;
              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.grey),
                    onPressed: () => _confirmDelete(habit),
                  ),
                  title: Text(habit.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("${habit.progress} / ${habit.target} ml"),
                  trailing: IconButton(
                    icon: const Icon(Icons.add_circle, color: Colors.blue, size: 40),
                    onPressed: () {
                      final newProg = habit.progress + 250;
                      final updated = habit.copyWith(progress: newProg, needsSync: true);
                      box.put(habit.key, updated);
                    },
                  ),
                  titleAlignment: ListTileTitleAlignment.center,
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addNewHabit(currentUserId),
        child: const Icon(Icons.add),
      ),
    );
  }
}