// lib/screens/add_water_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '/providers/increment_provider.dart'; // Import provider baru
import 'package:numberpicker/numberpicker.dart';

class AddWaterScreen extends ConsumerStatefulWidget {
  // Kita tidak perlu HabitModel lagi di sini
  const AddWaterScreen({super.key});

  @override
  ConsumerState<AddWaterScreen> createState() => _AddWaterScreenState();
}

class _AddWaterScreenState extends ConsumerState<AddWaterScreen> {
  late int _selectedAmount;

  @override
  void initState() {
    super.initState();
    // Ambil nilai yang tersimpan di provider sebagai nilai awal
    _selectedAmount = ref.read(incrementProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilih Takaran Air'),
      ),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Pilihan Cepat
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Wrap(
              spacing: 12.0,
              runSpacing: 12.0,
              alignment: WrapAlignment.center,
              children: [
                _buildQuickAddButton(100),
                _buildQuickAddButton(150),
                _buildQuickAddButton(200),
                _buildQuickAddButton(250),
                _buildQuickAddButton(300),
              ],
            ),
          ),
          
          // Pemilih Angka (Number Picker)
          Column(
            children: [
              Text(
                'Atau masukkan jumlah kustom:',
                style: TextStyle(fontSize: 16, color: Colors.grey[600]),
              ),
              const SizedBox(height: 20),
              NumberPicker(
                minValue: 0,
                maxValue: 2000,
                value: _selectedAmount,
                step: 10,
                itemHeight: 80,
                axis: Axis.horizontal,
                selectedTextStyle: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
                onChanged: (value) {
                  setState(() {
                    _selectedAmount = value;
                  });
                },
              ),
              Text(
                'ml',
                style: TextStyle(fontSize: 18, color: Colors.grey[700]),
              ),
            ],
          ),

          // Tombol Konfirmasi
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: FloatingActionButton.large(
              onPressed: _submit, // Panggil fungsi _submit
              backgroundColor: Colors.green,
              child: const Icon(Icons.check),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAddButton(int amount) {
    return ElevatedButton(
      onPressed: () {
        setState(() {
          _selectedAmount = amount;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: _selectedAmount == amount 
            ? const Color(0xFF0288D1)
            : Colors.grey[200],
        foregroundColor: _selectedAmount == amount 
            ? Colors.white 
            : Colors.black,
      ),
      child: Text('$amount ml'),
    );
  }

  // --- FUNGSI SUBMIT YANG DI-UPGRADE ---
  void _submit() {
    if (_selectedAmount > 0) {
      // 1. SET provider dengan nilai baru
      ref.read(incrementProvider.notifier).state = _selectedAmount;
      
      // 2. Kembali ke halaman dashboard
      Navigator.of(context).pop();
    }
  }
}