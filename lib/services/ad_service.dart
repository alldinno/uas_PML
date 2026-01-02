// lib/services/ad_service.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '/providers/auth_provider.dart';

// Provider untuk memanggil service ini dari mana saja
final adServiceProvider = Provider<AdService>((ref) {
  return AdService(ref);
});

class AdService {
  final Ref _ref;

  AdService(this._ref);

  // --- ID IKLAN (Gunakan TEST ID ini selama development) ---
  // Saat rilis ke PlayStore, ganti dengan ID asli dari dashboard AdMob Anda.
  
  String get bannerAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/6300978111'; // Android Test ID
    }
    return 'ca-app-pub-3940256099942544/2934735716'; // iOS Test ID
  }

  String get interstitialAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/1033173712'; // Android Test ID
    }
    return 'ca-app-pub-3940256099942544/4411468910'; // iOS Test ID
  }

  String get rewardedAdUnitId {
    if (Platform.isAndroid) {
      return 'ca-app-pub-3940256099942544/5224354917'; // Android Test ID
    }
    return 'ca-app-pub-3940256099942544/1712485313'; // iOS Test ID
  }

  // =================================================================
  // 1. BANNER AD (Muncul di bawah layar)
  // =================================================================
  Widget buildBannerAd() {
    // Cek apakah user sudah PRO
    final userPrefs = _ref.watch(userPrefsProvider);
    final isPro = userPrefs['isPro'] == true;
    
    // Jika PRO, jangan tampilkan apa-apa (Widget kosong)
    if (isPro) return const SizedBox.shrink();

    // Jika Gratis, tampilkan Banner
    return const BannerAdWidget();
  }

  // =================================================================
  // 2. INTERSTITIAL AD (Muncul menutup layar, misal setelah tambah habit)
  // =================================================================
  void showInterstitialAd() {
    final userPrefs = _ref.read(userPrefsProvider);
    final isPro = userPrefs['isPro'] == true;
    
    if (isPro) return; // User Pro bebas gangguan

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          ad.show(); // Tampilkan iklan
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('InterstitialAd gagal dimuat: $error');
        },
      ),
    );
  }

  // =================================================================
  // 3. REWARDED AD (Nonton Video dapat Koin - Bisa untuk Pro & Gratis)
  // =================================================================
  void showRewardedAd(Function(int amount) onRewardEarned) {
    RewardedAd.load(
      adUnitId: rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (RewardedAd ad) {
          ad.show(
            onUserEarnedReward: (AdWithoutView ad, RewardItem reward) {
              // User selesai nonton sampai habis
              debugPrint('User dapat reward: ${reward.amount}');
              onRewardEarned(reward.amount.toInt());
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          debugPrint('RewardedAd gagal dimuat: $error');
        },
      ),
    );
  }
}

// --- WIDGET HELPER UNTUK BANNER ---
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    _bannerAd = BannerAd(
      adUnitId: Platform.isAndroid 
          ? 'ca-app-pub-3940256099942544/6300978111' // Test ID Android
          : 'ca-app-pub-3940256099942544/2934735716', // Test ID iOS
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, err) {
          ad.dispose();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoaded && _bannerAd != null) {
      return Container(
        alignment: Alignment.center,
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      );
    }
    return const SizedBox.shrink();
  }
}