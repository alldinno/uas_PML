// lib/providers/auth_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/services/appwrite_service.dart';
import 'package:appwrite/models.dart' as models;
import 'package:hive_flutter/hive_flutter.dart'; 
import '/providers/habit_provider.dart';
import '/providers/theme_provider.dart'; 

final userPrefsProvider = StateProvider<Map<String, dynamic>>((ref) => {});

final authProvider = StateNotifierProvider<AuthNotifier, AuthStatus>((ref) {
  final appwriteService = ref.watch(appwriteServiceProvider);
  return AuthNotifier(appwriteService, ref);
});

enum AuthStatus { unknown, authenticated, unauthenticated }

class AuthNotifier extends StateNotifier<AuthStatus> {
  final AppwriteService _appwriteService;
  final Ref _ref;
  
  models.User? currentUser; 
  Map<String, dynamic> userPrefs = {
    'coins': 0,          
    'inventory': [],     
    'equipped_theme': 'theme_ocean',
    'daily_earned': 0,
    'last_coin_date': '',
    'last_login': '', 
  }; 
  bool isProUser = false;

  // FIX: Menggunakan lowerCamelCase agar linter tidak error
  static const int maxDailyCoinsFromGameplay = 150; 

  AuthNotifier(this._appwriteService, this._ref) : super(AuthStatus.unknown) {
    checkSession();
  }

  // --- LOGIKA SESI & AUTH ---

  Future<void> checkSession() async {
    try {
      currentUser = await _appwriteService.getCurrentUser();
      
      if (currentUser != null) {
        // FIX: Tambahkan .data untuk mengambil Map dari objek Preferences
        final prefs = await _appwriteService.getUserPrefs();
        userPrefs = prefs.data; 
        
        _ref.read(userPrefsProvider.notifier).state = userPrefs;
        
        final settingsBox = await Hive.openBox('settings');
        isProUser = settingsBox.get('isPro', defaultValue: false);

        state = AuthStatus.authenticated;
        
        // Panggil pengecekan reset harian
        await checkAndResetDaily();

        final themeId = userPrefs['equipped_theme'] ?? 'theme_ocean';
        _ref.read(activeThemeIdProvider.notifier).state = themeId;

        _ref.read(habitProvider.notifier).loadHabits();
      } else {
        state = AuthStatus.unauthenticated;
      }
    } catch (e) {
      state = AuthStatus.unauthenticated;
    }
  }

  // FIX: Metode yang dicari oleh lifecycle_manager
  Future<void> checkAndResetDaily() async {
    final now = DateTime.now();
    final String todayStr = "${now.year}-${now.month}-${now.day}";
    final String lastLoginStr = userPrefs['last_login'] ?? '';

    if (lastLoginStr != todayStr) {
      await _ref.read(habitProvider.notifier).resetDailyHabits(lastLoginStr.isEmpty ? todayStr : lastLoginStr);
      await updatePrefs({
        'daily_earned': 0,
        'last_login': todayStr,
        'last_coin_date': todayStr
      });
    }
  }

  Future<void> register(String email, String password, String name) async {
    try {
      await _appwriteService.register(email, password, name);
      await login(email, password);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> login(String email, String password) async {
    try {
      await _appwriteService.login(email, password);
      await checkSession();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _appwriteService.logout();
      final settingsBox = await Hive.openBox('settings');
      await settingsBox.put('isPro', false); 
      
      currentUser = null;
      userPrefs = {};
      isProUser = false;
      state = AuthStatus.unauthenticated;
    } catch (e) {
      rethrow;
    }
  }

  // --- LOGIKA DATABASE & PREFS ---

  Future<void> updatePrefs(Map<String, dynamic> newPrefs) async {
    try {
      final updatedPrefs = Map<String, dynamic>.from(userPrefs);
      updatedPrefs.addAll(newPrefs);
      
      await _appwriteService.updateUserPrefs(updatedPrefs);
      
      userPrefs = updatedPrefs;
      _ref.read(userPrefsProvider.notifier).state = userPrefs;
    } catch (e) {
      rethrow;
    }
  }

  Future<void> addCoins(int amount, {bool isTopUp = false}) async {
    int currentCoins = userPrefs['coins'] ?? 0;
    int dailyEarned = userPrefs['daily_earned'] ?? 0;
    
    if (!isTopUp && amount > 0) {
      if (dailyEarned >= maxDailyCoinsFromGameplay) return;
      if (dailyEarned + amount > maxDailyCoinsFromGameplay) {
        amount = maxDailyCoinsFromGameplay - dailyEarned;
      }
      dailyEarned += amount;
    }

    await updatePrefs({
      'coins': currentCoins + amount,
      'daily_earned': dailyEarned,
    });
  }

  // FIX: Metode yang dicari oleh purchase_service
  Future<void> processTopUp(int amount) async {
    int currentCoins = userPrefs['coins'] ?? 0;
    await updatePrefs({
      'coins': currentCoins + amount,
    });
  }

  Future<bool> buyItem(String itemId, int price) async {
    int currentCoins = userPrefs['coins'] ?? 0;
    List<dynamic> currentInventory = List.from(userPrefs['inventory'] ?? []);
    if (currentInventory.contains(itemId)) return true; 
    if (currentCoins < price) return false; 

    try {
      await updatePrefs({
        'coins': currentCoins - price,
        'inventory': [...currentInventory, itemId]
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  Future<void> equipItem(String itemId) async {
    try {
      await updatePrefs({'equipped_theme': itemId});
      _ref.read(activeThemeIdProvider.notifier).state = itemId;
    } catch (e) {
      // Menghindari penggunaan print di produksi
    }
  }

  Future<void> upgradeToPro() async {
    if (userPrefs['isPro'] == true) return;

    final settingsBox = await Hive.openBox('settings');
    await settingsBox.put('isPro', true);
    
    int currentCoins = userPrefs['coins'] ?? 0;
    await updatePrefs({
      'isPro': true,
      'coins': currentCoins + 500, 
    });
    
    isProUser = true;
  }
}