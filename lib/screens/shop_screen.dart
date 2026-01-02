// lib/screens/shop_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '/providers/auth_provider.dart';
import '/services/ad_service.dart';
import '/services/purchase_service.dart';

class ShopItem {
  final String id;
  final String name;
  final String description;
  final int price;
  final IconData icon;
  final Color color;

  ShopItem(this.id, this.name, this.description, this.price, this.icon, this.color);
}

class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Katalog Item (Termasuk Tema Musiman Baru)
  final List<ShopItem> items = [
    ShopItem('theme_forest', 'Hutan Zen', 'Tema hijau menyegarkan.', 150, Icons.forest, Colors.green),
    ShopItem('theme_sunset', 'Senja Glow', 'Warna oranye hangat.', 200, Icons.wb_twilight, Colors.orange),
    ShopItem('theme_sakura', 'Sakura Bloom', 'Pink lembut estetik.', 250, Icons.local_florist, Colors.pink),
    ShopItem('theme_christmas', 'Natal Ceria', 'Merah Hijau khas Natal.', 300, Icons.card_giftcard, Colors.red),
    ShopItem('theme_snow', 'Salju Dingin', 'Biru Kristal Salju.', 300, Icons.ac_unit, Colors.lightBlueAccent),
    ShopItem('theme_newyear', 'Tahun Baru', 'Kembang Api & Emas.', 350, Icons.celebration, Colors.amber),
    ShopItem('badge_sultan', 'Badge Sultan', 'Simbol kekayaan.', 500, Icons.workspace_premium, Colors.amber),
  ];

  @override
  Widget build(BuildContext context) {
    final userPrefs = ref.watch(userPrefsProvider);
    final int currentCoins = userPrefs['coins'] ?? 0;
    final List<dynamic> inventory = userPrefs['inventory'] ?? [];
    final String equippedTheme = userPrefs['equipped_theme'] ?? 'theme_ocean';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Toko & Top Up", style: TextStyle(fontWeight: FontWeight.bold)),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: "Katalog", icon: Icon(Icons.store)),
            Tab(text: "Isi Saldo", icon: Icon(Icons.add_card))
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Chip(
              label: Text("$currentCoins", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.amber)),
              avatar: const Icon(Icons.monetization_on, color: Colors.amber, size: 20),
              backgroundColor: Colors.white,
            ),
          )
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildCatalogTab(context, inventory, equippedTheme, currentCoins),
          _buildTopUpTab(context),
        ],
      ),
    );
  }

  Widget _buildCatalogTab(BuildContext context, List<dynamic> inventory, String equippedTheme, int currentCoins) {
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final bool isOwned = inventory.contains(item.id);
        final bool isEquipped = equippedTheme == item.id;

        return Card(
          elevation: 2,
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            leading: Icon(item.icon, color: item.color, size: 35),
            title: Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(item.description),
            trailing: isOwned
                ? ElevatedButton(
                    onPressed: () => ref.read(authProvider.notifier).equipItem(item.id),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isEquipped ? Colors.grey : Colors.green,
                      foregroundColor: Colors.white,
                    ),
                    child: Text(isEquipped ? "Dipakai" : "Pakai"),
                  )
                : ElevatedButton(
                    onPressed: () async {
                      if (currentCoins < item.price) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Koin tidak cukup! Silakan Top Up.")),
                        );
                        return;
                      }
                      final success = await ref.read(authProvider.notifier).buyItem(item.id, item.price);
                      if (success && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Berhasil membeli ${item.name}! 🎉")),
                        );
                      }
                    },
                    child: Text("${item.price} Koin"),
                  ),
          ),
        );
      },
    );
  }

  Widget _buildTopUpTab(BuildContext context) {
    return FutureBuilder<List<ProductDetails>>(
      future: ref.read(purchaseServiceProvider).fetchAllProducts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        // Filter hanya produk paket koin
        final coinProducts = snapshot.data?.where((p) => p.id.contains('coins')).toList() ?? [];

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Iklan Gratis
            Card(
              color: Colors.purple.shade50,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: const Icon(Icons.play_circle_filled, color: Colors.purple, size: 40),
                title: const Text("Koin Gratis", style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text("Tonton video iklan untuk +10 Koin"),
                trailing: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white),
                  onPressed: () {
                    ref.read(adServiceProvider).showRewardedAd((amount) {
                      ref.read(authProvider.notifier).addCoins(10, isTopUp: true);
                    });
                  },
                  child: const Text("Tonton"),
                ),
              ),
            ),
            const SizedBox(height: 24),
            const Text("Beli Paket Koin Resmi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 12),
            
            if (coinProducts.isEmpty)
              const Center(child: Text("Tidak ada produk koin ditemukan.")),

            ...coinProducts.map((product) => Card(
              margin: const EdgeInsets.symmetric(vertical: 4),
              child: ListTile(
                leading: const Icon(Icons.monetization_on, color: Colors.amber, size: 30),
                title: Text(product.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(product.description),
                trailing: ElevatedButton(
                  onPressed: () => ref.read(purchaseServiceProvider).buyProduct(product),
                  child: Text(product.price),
                ),
              ),
            )),
          ],
        );
      },
    );
  }
}