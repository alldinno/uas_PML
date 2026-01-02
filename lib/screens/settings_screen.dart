import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/providers/auth_provider.dart';
import '/screens/login_screen.dart';
import '/screens/upgrade_screen.dart';
import '/screens/shop_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authNotifier = ref.watch(authProvider.notifier);
    final user = authNotifier.currentUser;
    final userPrefs = ref.watch(userPrefsProvider);
    
    // PENGECEKAN STATUS PRO TERBARU
    final bool isPro = ref.watch(authProvider.notifier).isProUser;
    final int targetMinum = userPrefs['targetMinum'] ?? 2000;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Pengaturan", style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildProfileSection(context, ref, user?.name ?? "User", user?.email ?? ""),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _buildProCard(context, isPro),
            ),
            const SizedBox(height: 20),
            _buildSectionHeader("Umum"),
            _buildSettingTile(
              context,
              icon: Icons.water_drop,
              color: Colors.blue,
              title: "Target Minum Harian",
              subtitle: "$targetMinum ml",
              onTap: () => _showEditTargetDialog(context, ref, targetMinum),
            ),
            _buildSettingTile(
              context,
              icon: Icons.palette,
              color: Colors.purple,
              title: "Tema & Tampilan",
              subtitle: "Ganti warna aplikasi",
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ShopScreen())),
            ),
            _buildSectionHeader("Akun"),
            _buildSettingTile(
              context,
              icon: Icons.edit,
              color: Colors.orange,
              title: "Ubah Nama",
              onTap: () => _showEditNameDialog(context, ref, user?.name ?? ""),
            ),
            _buildSectionHeader("Info"),
            _buildSettingTile(
              context,
              icon: Icons.info_outline,
              color: Colors.teal,
              title: "Tentang Aplikasi",
              subtitle: "Versi 1.0.0",
              onTap: () {},
            ),
            const SizedBox(height: 30),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade50,
                  foregroundColor: Colors.red,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                    );
                  }
                },
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [Icon(Icons.logout), SizedBox(width: 8), Text("Keluar Akun")],
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileSection(BuildContext context, WidgetRef ref, String name, String email) {
    return Column(
      children: [
        CircleAvatar(
          radius: 40,
          backgroundColor: Colors.blue.shade100,
          child: Text(name.isNotEmpty ? name[0].toUpperCase() : "U", style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.blue)),
        ),
        const SizedBox(height: 10),
        Text(name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        Text(email, style: TextStyle(color: Colors.grey[600], fontSize: 14)),
      ],
    );
  }

  Widget _buildProCard(BuildContext context, bool isPro) {
    if (isPro) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFB8860B)]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          children: [
            Icon(Icons.workspace_premium, color: Colors.white, size: 30),
            SizedBox(width: 15),
            Text("MEMBER PREMIUM", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    } else {
      return GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UpgradeScreen())),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF1A237E), Color(0xFF3949AB)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Row(
            children: [
              Text("Upgrade ke PRO", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18)),
              Spacer(),
              Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      child: Align(alignment: Alignment.centerLeft, child: Text(title, style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold, fontSize: 13))),
    );
  }

  Widget _buildSettingTile(BuildContext context, {required IconData icon, required Color color, required String title, String? subtitle, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: color),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: subtitle != null ? Text(subtitle) : null,
      onTap: onTap,
    );
  }

  void _showEditNameDialog(BuildContext context, WidgetRef ref, String currentName) {
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Ubah Nama"),
        content: TextField(controller: controller),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(onPressed: () {
            // ref.read(authProvider.notifier).updateName(controller.text); // Jika ada fungsi updateName
            Navigator.pop(context);
          }, child: const Text("Simpan")),
        ],
      ),
    );
  }

  void _showEditTargetDialog(BuildContext context, WidgetRef ref, int currentTarget) {
    final controller = TextEditingController(text: currentTarget.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Target Minum"),
        content: TextField(controller: controller, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Batal")),
          ElevatedButton(onPressed: () {
            final val = int.tryParse(controller.text);
            if (val != null) {
              ref.read(authProvider.notifier).updatePrefs({'targetMinum': val});
              Navigator.pop(context);
            }
          }, child: const Text("Simpan")),
        ],
      ),
    );
  }
}