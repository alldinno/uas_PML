import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'models/habit_model.dart';
import 'screens/splash_screen.dart';
import 'providers/theme_provider.dart';
import 'widgets/lifecycle_manager.dart'; 
import 'services/notification_service.dart';
import 'services/purchase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MobileAds.instance.initialize(); 

  await Hive.initFlutter();
  if (!Hive.isAdapterRegistered(0)) {
    Hive.registerAdapter(HabitModelAdapter()); 
  }
  
  await Hive.openBox<HabitModel>('habits');
  await Hive.openBox<Map>('pending_actions'); 
  await Hive.openBox('settings');

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    // Jalankan listener pembayaran Google Play sejak start
    ref.read(purchaseServiceProvider).initListener();
  }

  @override
  Widget build(BuildContext context) {
    final currentTheme = ref.watch(themeProvider);
    return LifecycleManager(
      child: MaterialApp(
        title: 'HydroHabit',
        debugShowCheckedModeBanner: false,
        theme: currentTheme, 
        home: const SplashScreen(),
      ),
    );
  }
}