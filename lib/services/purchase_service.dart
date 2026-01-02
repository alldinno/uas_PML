// lib/services/purchase_service.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '/providers/auth_provider.dart';

final purchaseServiceProvider = Provider<PurchaseService>((ref) => PurchaseService(ref));

class PurchaseService {
  final Ref _ref;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  PurchaseService(this._ref);

  void initListener() {
    final Stream<List<PurchaseDetails>> purchaseUpdated = _iap.purchaseStream;
    _subscription = purchaseUpdated.listen((purchaseDetailsList) {
      _handlePurchaseUpdates(purchaseDetailsList);
    }, onDone: () {
      _subscription?.cancel();
    }, onError: (error) {
      debugPrint("Billing Error: $error");
    });
  }

  // Mengambil semua produk (PRO & Paket Koin)
  Future<List<ProductDetails>> fetchAllProducts() async {
    final bool available = await _iap.isAvailable();
    if (!available) return [];

    // Daftar ID Produk Koin harus sama dengan di Play Console
    const Set<String> ids = {
      'hydrohabit_monthly',
      'coins_50_pack', 
      'coins_100_pack'
    }; 
    final ProductDetailsResponse response = await _iap.queryProductDetails(ids);
    return response.productDetails;
  }

  Future<void> buyProduct(ProductDetails product) async {
    final PurchaseParam purchaseParam = PurchaseParam(productDetails: product);
    await _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  void _handlePurchaseUpdates(List<PurchaseDetails> purchaseDetailsList) async {
    for (var purchase in purchaseDetailsList) {
      if (purchase.status == PurchaseStatus.purchased || purchase.status == PurchaseStatus.restored) {
        // Logika berdasarkan ID Produk
        if (purchase.productID == 'hydrohabit_monthly') {
          final settingsBox = await Hive.openBox('settings');
          await settingsBox.put('isPro', true);
          await _ref.read(authProvider.notifier).upgradeToPro();
        } else if (purchase.productID == 'coins_50_pack') {
          await _ref.read(authProvider.notifier).processTopUp(50);
        } else if (purchase.productID == 'coins_100_pack') {
          await _ref.read(authProvider.notifier).processTopUp(100);
        }
        
        if (purchase.pendingCompletePurchase) {
          await _iap.completePurchase(purchase);
        }
        debugPrint("✅ Transaksi Berhasil: ${purchase.productID}");
      }
    }
  }

  void dispose() => _subscription?.cancel();
}