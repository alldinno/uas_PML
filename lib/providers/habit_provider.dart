// lib/providers/habit_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '/models/habit_model.dart';
import '/providers/auth_provider.dart';
import '/providers/connectivity_provider.dart';
import '/services/appwrite_service.dart';
import '/services/hive_services.dart';

// State
class HabitState {
  final List<HabitModel> habits;
  final bool isLoading;
  final String? error;

  HabitState({this.habits = const [], this.isLoading = false, this.error});

  HabitState copyWith({List<HabitModel>? habits, bool? isLoading, String? error}) {
    return HabitState(
      habits: habits ?? this.habits,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

// Notifier
class HabitNotifier extends StateNotifier<HabitState> {
  final AppwriteService _appwrite;
  final HiveService _hive;
  final String? _userId;
  final Ref _ref;
  bool _isSyncing = false;

  HabitNotifier(this._appwrite, this._hive, this._userId, this._ref)
      : super(HabitState(isLoading: true)) {
    _ref.listen(connectivityProvider, (previous, next) {
      if (next.value == ConnectivityStatus.online && !_isSyncing) {
        syncPendingActions();
      }
    });
  }

  // 1. Load Data (PERBAIKAN UTAMA DI SINI)
  Future<void> loadHabits() async {
    // Jika tidak ada user login, kosongkan data
    if (_userId == null) {
      state = state.copyWith(isLoading: false, habits: []);
      return;
    }

    state = state.copyWith(isLoading: true);
    try {
      // A. AMBIL DARI LOKAL (HIVE) DENGAN FILTER USER ID
      final allCachedHabits = _hive.getHabits();
      // Filter: Hanya ambil habit milik user yang sedang login!
      final userHabits = allCachedHabits.where((h) => h.userId == _userId).toList();
      
      state = state.copyWith(habits: userHabits, isLoading: false);

      // B. SINKRONISASI DENGAN SERVER (JIKA ONLINE)
      final connectivity = _ref.read(connectivityProvider).value;
      if (connectivity == ConnectivityStatus.online) {
        final serverHabits = await _appwrite.getHabits();
        
        // Simpan data server ke lokal (timpa yang lama biar update)
        await _hive.saveHabits(serverHabits);
        
        // Update state tampilan
        state = state.copyWith(habits: serverHabits, isLoading: false);
      }
    } catch (e) {
      state = state.copyWith(error: e.toString(), isLoading: false);
    }
  }

  // 2. Create Habit
  Future<void> createHabit(String title, {required int target}) async {
    if (_userId == null) return;

    final isPro = _ref.read(authProvider.notifier).isProUser;
    
    if (!isPro) {
      final now = DateTime.now();
      final todayHabitsCount = state.habits.where((h) {
        return h.createdAt.year == now.year &&
               h.createdAt.month == now.month &&
               h.createdAt.day == now.day;
      }).length;

      if (todayHabitsCount >= 3) {
        throw Exception("LIMIT_REACHED"); 
      }
    }

    final tempId = const Uuid().v4();
    final newHabit = HabitModel(
      id: tempId,
      tempId: tempId,
      title: title,
      progress: 0,
      target: target,
      createdAt: DateTime.now(),
      userId: _userId!, // Pastikan ID User terisi benar
      needsSync: true,
    );

    // Update UI Lokal Langsung
    state = state.copyWith(habits: [newHabit, ...state.habits]);
    await _hive.addHabit(newHabit);

    final connectivity = _ref.read(connectivityProvider).value;
    if (connectivity == ConnectivityStatus.online) {
      try {
        final syncedHabit = await _appwrite.createHabit(title, _userId!, target: newHabit.target);
        await _hive.updateHabitAfterSync(tempId, syncedHabit);
        
        // Update state dengan data yang sudah ada ID aslinya dari server
        state = state.copyWith(
          habits: state.habits.map((h) => h.tempId == tempId ? syncedHabit : h).toList(),
        );
      } catch (e) {
        await _hive.addPendingAction('create', newHabit.toJson());
      }
    } else {
      await _hive.addPendingAction('create', newHabit.toJson());
    }
  }

  // 3. Add Water / Progress
  Future<void> addWaterProgress(HabitModel habit, int amount) async {
    final oldProgress = habit.progress;
    int calculatedProgress = habit.progress + amount;
    final newProgress = calculatedProgress < 0 ? 0 : calculatedProgress;
    
    String message = "";
    if (oldProgress < habit.target && newProgress >= habit.target) {
      await _ref.read(authProvider.notifier).addCoins(50); 
    } else if (amount > 0) {
      await _ref.read(authProvider.notifier).addCoins(50);
    }
    if (message.isNotEmpty) print("Info Koin: $message");

    final updatedHabit = habit.copyWith(progress: newProgress, needsSync: true);

    state = state.copyWith(
      habits: state.habits.map((h) => h.id == habit.id ? updatedHabit : h).toList(),
    );
    await _hive.updateHabit(updatedHabit);

    final connectivity = _ref.read(connectivityProvider).value;
    if (connectivity == ConnectivityStatus.online) {
      try {
        final syncedHabit = await _appwrite.updateHabitProgress(updatedHabit.id, updatedHabit.progress);
        await _hive.updateHabit(syncedHabit.copyWith(needsSync: false));
      } catch (e) {
        await _hive.addPendingAction('update', updatedHabit.toJson());
      }
    } else {
      await _hive.addPendingAction('update', updatedHabit.toJson());
    }
  }

  // 4. Set Completed
  Future<void> setHabitCompleted(HabitModel habit, bool isCompleted) async {
    final newProgress = isCompleted ? habit.target : 0;
    
    if (isCompleted) {
       await _ref.read(authProvider.notifier).addCoins(10);
    } else {
       await _ref.read(authProvider.notifier).addCoins(-10);
    }

    final updatedHabit = habit.copyWith(progress: newProgress, needsSync: true);
    
    state = state.copyWith(
      habits: state.habits.map((h) => h.id == habit.id ? updatedHabit : h).toList(),
    );
    await _hive.updateHabit(updatedHabit);

    final connectivity = _ref.read(connectivityProvider).value;
    if (connectivity == ConnectivityStatus.online) {
      try {
        await _appwrite.updateHabitProgress(updatedHabit.id, updatedHabit.progress);
      } catch (_) {}
    } else {
      await _hive.addPendingAction('update', updatedHabit.toJson());
    }
  }

  // 5. Delete
  Future<void> deleteHabit(HabitModel habit) async {
    state = state.copyWith(habits: state.habits.where((h) => h.id != habit.id).toList());
    await _hive.deleteHabit(habit.id);

    final connectivity = _ref.read(connectivityProvider).value;
    if (connectivity == ConnectivityStatus.online) {
      try {
        await _appwrite.deleteHabit(habit.id);
      } catch (e) {
        await _hive.addPendingAction('delete', habit.toJson());
      }
    } else {
      await _hive.addPendingAction('delete', habit.toJson());
    }
  }

  // 6. Reset Harian (Public)
  Future<void> resetDailyHabits(String dateToSave) async {
    print('🔄 [RESET] Memproses Reset untuk tanggal data: $dateToSave');
    
    // Pastikan load habits dulu agar state terisi
    await loadHabits(); 
    
    // HITUNG SKOR BERDASARKAN HABIT USER INI SAJA
    int totalScore = 0;
    int totalWater = 0;

    final completedHabits = state.habits.where((h) => h.progress >= h.target);
    totalScore += completedHabits.length * 50;
    
    final minumHabit = state.habits
        .where((h) => h.title.toLowerCase().contains('minum'))
        .firstOrNull;

    if (minumHabit != null) {
      totalWater = minumHabit.progress;
      if (minumHabit.progress >= minumHabit.target) totalScore += 200; 
      if (minumHabit.progress >= 3000) totalScore += 150; 
    }
    
    print("📊 [SUMMARY] Skor: $totalScore, Air: $totalWater ml (Tgl: $dateToSave)");

    if (_userId != null && (totalScore > 0 || totalWater > 0)) {
        try {
          await _appwrite.recordDailyScore(_userId!, totalScore, totalWater, dateToSave);
          print("✅ [SAVED] History berhasil disimpan.");
        } catch (e) {
          print("❌ [ERROR] Gagal menyimpan history: $e");
        }
    }

    final habitsToReset = state.habits.where((h) => h.progress > 0).toList();
    if (habitsToReset.isEmpty) return;

    final connectivity = _ref.read(connectivityProvider).value;
    final List<Future> resetFutures = [];

    for (final habit in habitsToReset) {
      final resetHabit = habit.copyWith(progress: 0, needsSync: true);
      await _hive.updateHabit(resetHabit);

      if (connectivity == ConnectivityStatus.online) {
        resetFutures.add(_appwrite.updateHabitProgress(habit.id, 0));
      } else {
        await _hive.addPendingAction('update', resetHabit.toJson());
      }
    }

    if (resetFutures.isNotEmpty) {
      try { await Future.wait(resetFutures); } catch (_) {}
    }
    await loadHabits();
    print("✨ Reset Selesai.");
  }

  // 7. Sync
  Future<void> syncPendingActions() async {
    if (_isSyncing) return;
    _isSyncing = true;
    final actions = _hive.getPendingActions();
    if (actions.isEmpty) { _isSyncing = false; return; }

    for (final action in actions) {
      try {
        final payload = Map<String, dynamic>.from(action['payload']);
        // Pastikan sync menggunakan user ID yang benar dari payload
        // Jika ID user di payload beda dengan user login sekarang, skip (jangan sync punya orang lain)
        if (payload['userId'] != null && payload['userId'] != _userId) continue;

        if (action['type'] == 'create') {
          final habit = HabitModel.fromJson(payload);
          final syncedHabit = await _appwrite.createHabit(habit.title, habit.userId, target: habit.target);
          await _hive.updateHabitAfterSync(habit.tempId!, syncedHabit);
        } else if (action['type'] == 'update') {
          final habit = HabitModel.fromJson(payload);
          final syncedHabit = await _appwrite.updateHabitProgress(habit.id, habit.progress);
          await _hive.updateHabit(syncedHabit.copyWith(needsSync: false));
        } else if (action['type'] == 'delete') {
          final habit = HabitModel.fromJson(payload);
          await _appwrite.deleteHabit(habit.id);
        }
        await _hive.removePendingAction(action['id']);
      } catch (_) {}
    }
    _isSyncing = false;
    await loadHabits();
  }
}

// Provider
final habitProvider = StateNotifierProvider<HabitNotifier, HabitState>((ref) {
  final appwrite = ref.watch(appwriteServiceProvider);
  final hive = ref.watch(hiveServiceProvider);
  final userId = ref.read(authProvider.notifier).currentUser?.$id;
  return HabitNotifier(appwrite, hive, userId, ref);
});