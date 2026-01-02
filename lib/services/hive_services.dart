import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '/models/habit_model.dart';
import 'package:uuid/uuid.dart';

class HiveService {
  final Box<HabitModel> _habitBox;
  final Box<Map> _pendingActionsBox;

  HiveService(this._habitBox, this._pendingActionsBox);

  // --- Habit ---
  List<HabitModel> getHabits() {
    return _habitBox.values.toList();
  }
  
  Future<void> saveHabits(List<HabitModel> habits) async {
    await _habitBox.clear(); // Hapus cache lama
    await _habitBox.putAll(habits.asMap().map((key, value) => MapEntry(value.id, value)));
  }

  Future<void> addHabit(HabitModel habit) async {
    await _habitBox.put(habit.tempId ?? habit.id, habit);
  }
  
  Future<void> updateHabit(HabitModel habit) async {
    await _habitBox.put(habit.id, habit);
  }
  
  Future<void> deleteHabit(String id) async {
    await _habitBox.delete(id);
  }
  
  Future<void> updateHabitAfterSync(String tempId, HabitModel syncedHabit) async {
    await _habitBox.delete(tempId); // Hapus data dengan ID sementara
    await _habitBox.put(syncedHabit.id, syncedHabit); // Tambah data dengan ID server
  }

  // --- Pending Actions (Untuk Sinkronisasi) ---
  
  Future<String> addPendingAction(String type, Map<String, dynamic> payload) async {
    final id = const Uuid().v4();
    await _pendingActionsBox.put(id, {
      'id': id,
      'type': type,
      'payload': payload,
    });
    return id;
  }
  
  Future<void> removePendingAction(String id) async {
    await _pendingActionsBox.delete(id);
  }
  
  List<Map> getPendingActions() {
    return _pendingActionsBox.values.map((e) => Map.from(e)).toList();
  }
}

// Provider untuk HiveService
final hiveServiceProvider = Provider<HiveService>((ref) {
  final habitBox = Hive.box<HabitModel>('habits');
  final pendingBox = Hive.box<Map>('pending_actions');
  return HiveService(habitBox, pendingBox);
});