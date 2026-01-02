// test/services/habit_provider_test.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrohabit/models/habit_model.dart';
import 'package:hydrohabit/providers/auth_provider.dart';
import 'package:hydrohabit/providers/connectivity_provider.dart';
import 'package:hydrohabit/providers/habit_provider.dart';
import 'package:hydrohabit/services/appwrite_service.dart';
import 'package:hydrohabit/services/hive_services.dart';
import 'package:mocktail/mocktail.dart';

// 1. Buat Mocks
class MockAppwriteService extends Mock implements AppwriteService {}
class MockHiveService extends Mock implements HiveService {}
class MockAuthNotifier extends Mock implements AuthNotifier {}

void main() {
  late MockAppwriteService mockAppwrite;
  late MockHiveService mockHive;
  late MockAuthNotifier mockAuth;

  // Definisikan habit dummy dengan STRUKTUR BARU
  final testHabit = HabitModel(
    id: 'server1',
    title: 'Server Test',
    progress: 0, // <-- BARU
    target: 2000, // <-- BARU
    createdAt: DateTime.now(),
    userId: 'user1',
  );

  setUp(() {
    mockAppwrite = MockAppwriteService();
    mockHive = MockHiveService();
    mockAuth = MockAuthNotifier();
    
    // Stubbing (Persiapan Mock)
    when(() => mockAuth.currentUser).thenReturn(null); 
    when(() => mockHive.getHabits()).thenReturn([]); // Cache awal kosong
    when(() => mockHive.saveHabits(any())).thenAnswer((_) async {});
    when(() => mockHive.updateHabit(any())).thenAnswer((_) async {});
  });

  test('HabitProvider harus memuat habit dari cache saat offline', () async {
    // 1. Setup
    // Buat habit dummy dengan STRUKTUR BARU
    final cachedHabit = HabitModel(
      id: '1',
      title: 'Test',
      progress: 100, // <-- BARU
      target: 1000, // <-- BARU
      createdAt: DateTime.now(),
      userId: 'user1',
    );
    when(() => mockHive.getHabits()).thenReturn([cachedHabit]);
    
    final container = ProviderContainer(
      overrides: [
        appwriteServiceProvider.overrideWithValue(mockAppwrite),
        hiveServiceProvider.overrideWithValue(mockHive),
        authProvider.overrideWith((ref) => mockAuth),
        connectivityProvider.overrideWith((ref) => Stream.value(ConnectivityStatus.offline)),
      ],
    );

    // 2. Action
    final provider = container.read(habitProvider.notifier);
    await provider.loadHabits(); 

    // 3. Verify
    final state = container.read(habitProvider);
    
    expect(state.habits.length, 1);
    expect(state.habits.first.title, 'Test');
    expect(state.habits.first.progress, 100); // Cek field baru
    verifyNever(() => mockAppwrite.getHabits());
  });

  test('HabitProvider harus memuat habit dari server saat online', () async {
    // 1. Setup
    when(() => mockAppwrite.getHabits()).thenAnswer((_) async => [testHabit]);
    
    final container = ProviderContainer(
      overrides: [
        appwriteServiceProvider.overrideWithValue(mockAppwrite),
        hiveServiceProvider.overrideWithValue(mockHive),
        authProvider.overrideWith((ref) => mockAuth),
        connectivityProvider.overrideWith((ref) => Stream.value(ConnectivityStatus.online)),
      ],
    );

    // 2. Action
    final provider = container.read(habitProvider.notifier);
    await provider.loadHabits(); 

    // 3. Verify
    final state = container.read(habitProvider);
    
    expect(state.habits.length, 1);
    expect(state.habits.first.title, 'Server Test');
    expect(state.habits.first.progress, 0); // Cek field baru
    verify(() => mockAppwrite.getHabits()).called(1);
    verify(() => mockHive.saveHabits(any())).called(1);
  });

  test('addWaterProgress harus update progress (online)', () async {
      // 1. Setup
    when(() => mockAppwrite.getHabits()).thenAnswer((_) async => [testHabit]);
    
    // Mock method baru: updateHabitProgress
    when(() => mockAppwrite.updateHabitProgress(any(), any()))
        .thenAnswer((_) async => testHabit.copyWith(progress: 200));
    
    final container = ProviderContainer(
      overrides: [
        appwriteServiceProvider.overrideWithValue(mockAppwrite),
        hiveServiceProvider.overrideWithValue(mockHive),
        authProvider.overrideWith((ref) => mockAuth),
        connectivityProvider.overrideWith((ref) => Stream.value(ConnectivityStatus.online)),
      ],
    );
    
    // Muat data awal
    final provider = container.read(habitProvider.notifier);
    await provider.loadHabits();
    
    // 2. Action
    // Panggil method provider yang baru: addWaterProgress
    await provider.addWaterProgress(testHabit, 200);

    // 3. Verify
    final state = container.read(habitProvider);
    expect(state.habits.first.progress, 200); // Cek progress baru
    // Verifikasi method service yang baru dipanggil
    verify(() => mockAppwrite.updateHabitProgress(testHabit.id, 200)).called(1);
  });
}