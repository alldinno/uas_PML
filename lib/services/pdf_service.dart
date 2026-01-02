// lib/services/pdf_service.dart

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart'; // Pastikan add intl di pubspec jika belum

class PdfService {
  Future<void> generateAndDownloadPdf(
    String userName,
    List<Map<String, dynamic>> historyData,
  ) async {
    final pdf = pw.Document();
    final font = await PdfGoogleFonts.nunitoExtraLight(); // Font cantik

    // 1. Hitung Ringkasan Data
    int totalScore = 0;
    int totalWater = 0;
    for (var item in historyData) {
      totalScore += (item['score'] as int? ?? 0);
      totalWater += (item['water_ml'] as int? ?? 0);
    }
    double avgWater = historyData.isNotEmpty ? totalWater / historyData.length : 0;

    // 2. Buat Halaman PDF
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(base: font),
        build: (pw.Context context) {
          return [
            // Header Laporan
            pw.Header(
              level: 0,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('Laporan HydroHabit', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: PdfColors.blue)),
                  pw.Text(DateFormat('dd MMMM yyyy').format(DateTime.now()), style: const pw.TextStyle(color: PdfColors.grey)),
                ],
              ),
            ),
            
            pw.SizedBox(height: 20),

            // Info User & Ringkasan
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey300),
                borderRadius: pw.BorderRadius.circular(8),
                color: PdfColors.blue50,
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  _buildSummaryItem("Nama User", userName),
                  _buildSummaryItem("Total Skor", "$totalScore Poin"),
                  _buildSummaryItem("Rata-rata Air", "${avgWater.toStringAsFixed(0)} ml/hari"),
                ],
              ),
            ),

            pw.SizedBox(height: 20),

            // Judul Tabel
            pw.Text("Riwayat Aktivitas Harian", style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),

            // Tabel Data
            pw.TableHelper.fromTextArray(
              headers: ['Tanggal', 'Air Minum (ml)', 'Skor', 'Status'],
              data: historyData.map((item) {
                final int water = item['water_ml'] ?? 0;
                final int score = item['score'] ?? 0;
                String status = "Kurang";
                if (water >= 2000) status = "Target Tercapai";
                if (water >= 3000) status = "Sangat Baik";

                return [
                  _formatDate(item['date']),
                  "$water ml",
                  score.toString(),
                  status
                ];
              }).toList(),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: PdfColors.white),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.blue),
              rowDecoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5))),
              cellAlignment: pw.Alignment.center,
              cellAlignments: {0: pw.Alignment.centerLeft},
            ),

            pw.SizedBox(height: 40),
            pw.Footer(
              leading: pw.Text("Dicetak otomatis oleh HydroHabit App"),
              trailing: pw.Text("Keep Healthy!"),
            ),
          ];
        },
      ),
    );

    // 3. Tampilkan Preview / Download
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Laporan_HydroHabit_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
  }

  pw.Widget _buildSummaryItem(String label, String value) {
    return pw.Column(
      children: [
        pw.Text(value, style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.Text(label, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700)),
      ],
    );
  }

  String _formatDate(String? dateStr) {
    if (dateStr == null) return "-";
    try {
      // Input: 2025-12-14 -> Output: 14 Dec 2025
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMM yyyy').format(date);
    } catch (_) {
      return dateStr;
    }
  }
}