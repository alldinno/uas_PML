// lib/screens/upgrade_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/purchase_service.dart';

class UpgradeScreen extends ConsumerStatefulWidget {
  const UpgradeScreen({super.key});

  @override
  ConsumerState<UpgradeScreen> createState() => _UpgradeScreenState();
}

class _UpgradeScreenState extends ConsumerState<UpgradeScreen> {
  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      debugPrint("Gagal membuka link: $url");
    }
  }

  @override
  Widget build(BuildContext context) {
    final purchaseService = ref.read(purchaseServiceProvider);

    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: Column(
            children: [
              const Icon(Icons.workspace_premium, size: 80, color: Colors.amber),
              const SizedBox(height: 20),
              const Text(
                "HydroHabit PRO",
                style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              const Text("Buka Potensi Penuh Kesehatanmu", style: TextStyle(color: Colors.white70)),
              const Spacer(),
              _benefitRow("Unlimited Tracker", "Buat lebih dari 3 tracker"),
              _benefitRow("Bonus 500 Poin", "Langsung dapat poin bonus"),
              _benefitRow("Hapus Iklan", "Pengalaman lebih nyaman"),
              const Spacer(),

              // FIX: Penanganan tipe data ProductDetails agar tidak error casting
              FutureBuilder<List<ProductDetails>>(
                future: purchaseService.fetchAllProducts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator(color: Colors.amber);
                  }

                  if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                    // MENGGUNAKAN TRY-CATCH ATAU FINDER YANG LEBIH AMAN
                    ProductDetails? proProduct;
                    try {
                      proProduct = snapshot.data!.firstWhere(
                        (p) => p.id == 'hydrohabit_monthly',
                      );
                    } catch (e) {
                      // Jika ID tidak ditemukan, ambil produk pertama yang tersedia
                      proProduct = snapshot.data!.first;
                    }

                    return SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.amber,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.all(16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () => purchaseService.buyProduct(proProduct!),
                        child: Text(
                          "Beli Sekarang - ${proProduct.price}",
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  }

                  return const Text(
                    "Gagal memuat harga dari Play Store",
                    style: TextStyle(color: Colors.red),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Menghubungkan ke Google Play...")),
                  );
                },
                child: const Text(
                  "Restore Purchase",
                  style: TextStyle(color: Colors.white54, decoration: TextDecoration.underline),
                ),
              ),
              const SizedBox(height: 20),
              _buildLegalLinks(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLegalLinks() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: () => _launchUrl('https://sites.google.com/view/hydrohabit-privacy'),
            child: const Text("Privacy Policy", style: TextStyle(color: Colors.white30, fontSize: 11)),
          ),
          const Text("  •  ", style: TextStyle(color: Colors.white30, fontSize: 11)),
          GestureDetector(
            onTap: () => _launchUrl('https://sites.google.com/view/hydrohabit-terms'),
            child: const Text("Terms of Use", style: TextStyle(color: Colors.white30, fontSize: 11)),
          ),
        ],
      ),
    );
  }

  Widget _benefitRow(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.check_circle, color: Colors.green),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          )
        ],
      ),
    );
  }
}