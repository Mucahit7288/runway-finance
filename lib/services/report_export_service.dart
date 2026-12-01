import 'dart:convert';
import 'dart:io';

import 'package:excel/excel.dart' as xl;
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../core/utils/calculation_utils.dart';
import '../features/dashboard/providers/capital_provider.dart';

/// Türkçe karakter destekli PDF, Excel (.xlsx) ve CSV finansal rapor dışa aktarım servisi.
class ReportExportService {
  ReportExportService._();
  static final ReportExportService instance = ReportExportService._();

  static const String _regularFontPath = 'assets/fonts/roboto-regular.ttf';
  static const String _boldFontPath = 'assets/fonts/roboto-bold.ttf';

  Future<(pw.Font?, pw.Font?)> _loadFonts(
    pw.Font? regularFont,
    pw.Font? boldFont,
  ) async {
    if (regularFont != null && boldFont != null) {
      return (regularFont, boldFont);
    }
    pw.Font? reg = regularFont;
    pw.Font? bold = boldFont;
    try {
      reg ??= pw.Font.ttf(await rootBundle.load(_regularFontPath));
    } catch (_) {
      // Saf Dart test ortamında rootBundle yoksa yerleşik fonta düş.
    }
    try {
      bold ??= pw.Font.ttf(await rootBundle.load(_boldFontPath));
    } catch (_) {}
    return (reg, bold ?? reg);
  }

  /// Aylık finansal özet A4 PDF baytlarını üretir.
  Future<Uint8List> buildMonthlyPdfBytes({
    required List<TransactionEntry> transactions,
    required double totalAssets,
    required double monthlyIncome,
    required double monthlyExpense,
    required double dailyLimit,
    required double monthlyLimit,
    required String periodLabel,
    required String userName,
    pw.Font? regularFont,
    pw.Font? boldFont,
  }) async {
    final (reg, bold) = await _loadFonts(regularFont, boldFont);
    final theme = (reg != null)
        ? pw.ThemeData.withFont(base: reg, bold: bold ?? reg)
        : null;
    final doc = pw.Document(theme: theme);

    final categoryTotals = <String, double>{};
    for (final tx in transactions) {
      categoryTotals[tx.category] =
          (categoryTotals[tx.category] ?? 0.0) + tx.amount;
    }
    final sortedCategories = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final safeReg = reg;
    final safeBold = bold ?? reg;

    pw.TextStyle tStyle({
      double size = 10,
      bool isBold = false,
      PdfColor color = PdfColors.grey900,
    }) {
      return pw.TextStyle(
        font: isBold ? safeBold : safeReg,
        fontSize: size,
        fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
        color: color,
      );
    }

    final generatedStr = DateFormat('dd.MM.yyyy HH:mm').format(DateTime.now());
    final owner = userName.trim().isNotEmpty ? userName.trim() : 'Kullanıcı';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (ctx) => [
          // Üst başlık
          pw.Container(
            padding: const pw.EdgeInsets.all(16),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromHex('#191C1E'),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(10)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'LeitaWalleT Finansal Rapor',
                      style: tStyle(
                        size: 18,
                        isBold: true,
                        color: PdfColors.white,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    pw.Text(
                      'Dönem: $periodLabel  •  Hesap Sahibi: $owner',
                      style: tStyle(size: 10, color: PdfColors.grey300),
                    ),
                  ],
                ),
                pw.Text(
                  generatedStr,
                  style: tStyle(size: 9, color: PdfColors.grey300),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 16),

          // KPI Özeti
          pw.Row(
            children: [
              _kpiBox(
                'Toplam Varlık',
                CalculationUtils.formatCurrency(totalAssets),
                tStyle,
              ),
              pw.SizedBox(width: 8),
              _kpiBox(
                'Toplam Gelir',
                CalculationUtils.formatCurrency(monthlyIncome),
                tStyle,
              ),
              pw.SizedBox(width: 8),
              _kpiBox(
                'Dönem Gideri',
                CalculationUtils.formatCurrency(monthlyExpense),
                tStyle,
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            'Bütçe Limitleri: Günlük ${CalculationUtils.formatCurrency(dailyLimit)}  |  Aylık ${CalculationUtils.formatCurrency(monthlyLimit)}',
            style: tStyle(size: 9, color: PdfColors.grey700),
          ),
          pw.SizedBox(height: 18),

          // Kategori Dağılımı
          pw.Text(
            'Kategori Dağılımı',
            style: tStyle(size: 13, isBold: true),
          ),
          pw.SizedBox(height: 6),
          if (sortedCategories.isEmpty)
            pw.Text(
              'Bu dönemde kayıtlı harcama bulunmamaktadır.',
              style: tStyle(size: 10, color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: tStyle(size: 10, isBold: true, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#006C49'),
              ),
              cellStyle: tStyle(size: 9),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              headers: ['Kategori', 'Toplam Tutar', 'Pay (%)'],
              data: sortedCategories.map((e) {
                final share = monthlyExpense > 0
                    ? (e.value / monthlyExpense * 100)
                    : 0.0;
                return [
                  e.key,
                  CalculationUtils.formatCurrency(e.value),
                  '%${share.toStringAsFixed(1)}',
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 18),

          // İşlem Listesi
          pw.Text(
            'İşlem Geçmişi (${transactions.length} kayıt)',
            style: tStyle(size: 13, isBold: true),
          ),
          pw.SizedBox(height: 6),
          if (transactions.isEmpty)
            pw.Text(
              'Listelenecek işlem yok.',
              style: tStyle(size: 10, color: PdfColors.grey600),
            )
          else
            pw.TableHelper.fromTextArray(
              headerStyle: tStyle(size: 9, isBold: true, color: PdfColors.white),
              headerDecoration: pw.BoxDecoration(
                color: PdfColor.fromHex('#191C1E'),
              ),
              cellStyle: tStyle(size: 9),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 5,
              ),
              headers: ['Tarih', 'Kategori', 'Not', 'Tutar'],
              data: transactions.map((tx) {
                return [
                  DateFormat('dd.MM.yyyy HH:mm').format(tx.date),
                  tx.category,
                  (tx.note ?? '').trim().isEmpty ? '-' : tx.note!.trim(),
                  CalculationUtils.formatCurrency(tx.amount),
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _kpiBox(
    String label,
    String value,
    pw.TextStyle Function({double size, bool isBold, PdfColor color}) tStyle,
  ) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: PdfColors.grey100,
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
          border: pw.Border.all(color: PdfColors.grey300),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: tStyle(size: 9, color: PdfColors.grey700)),
            pw.SizedBox(height: 4),
            pw.Text(value, style: tStyle(size: 12, isBold: true)),
          ],
        ),
      ),
    );
  }

  /// Çok sayfalı Excel (.xlsx) dosyası baytlarını üretir (`Özet` + `İşlemler`).
  Uint8List buildExcelBytes({
    required List<TransactionEntry> transactions,
    required double totalAssets,
    required double monthlyIncome,
    required double monthlyExpense,
    required String periodLabel,
  }) {
    final workbook = xl.Excel.createExcel();
    final defaultSheet = workbook.getDefaultSheet() ?? 'Sheet1';
    workbook.rename(defaultSheet, 'Özet');

    final summarySheet = workbook['Özet'];
    summarySheet.appendRow([
      xl.TextCellValue('LeitaWalleT Finansal Özet'),
      xl.TextCellValue(periodLabel),
    ]);
    summarySheet.appendRow([
      xl.TextCellValue('Toplam Varlık (TRY)'),
      xl.DoubleCellValue(totalAssets),
    ]);
    summarySheet.appendRow([
      xl.TextCellValue('Toplam Gelir / Sermaye (TRY)'),
      xl.DoubleCellValue(monthlyIncome),
    ]);
    summarySheet.appendRow([
      xl.TextCellValue('Dönem Gideri (TRY)'),
      xl.DoubleCellValue(monthlyExpense),
    ]);
    summarySheet.appendRow([
      xl.TextCellValue('İşlem Sayısı'),
      xl.IntCellValue(transactions.length),
    ]);

    final txSheet = workbook['İşlemler'];
    txSheet.appendRow([
      xl.TextCellValue('Tarih'),
      xl.TextCellValue('Kategori'),
      xl.TextCellValue('Tür'),
      xl.TextCellValue('Tutar (TRY)'),
      xl.TextCellValue('Not'),
    ]);
    for (final tx in transactions) {
      txSheet.appendRow([
        xl.TextCellValue(DateFormat('yyyy-MM-dd HH:mm').format(tx.date)),
        xl.TextCellValue(tx.category),
        xl.TextCellValue('Gider'),
        xl.DoubleCellValue(tx.amount),
        xl.TextCellValue(tx.note ?? ''),
      ]);
    }

    final encoded = workbook.encode();
    if (encoded == null) {
      throw StateError('Excel dosyası oluşturulamadı.');
    }
    return Uint8List.fromList(encoded);
  }

  /// UTF-8 BOM'lu, RFC 4180 uyumlu CSV içeriği üretir.
  String buildCsvContent(List<TransactionEntry> transactions) {
    final buf = StringBuffer('\uFEFF');
    buf.writeln('Tarih,Kategori,Tür,Tutar,Not');
    for (final tx in transactions) {
      final date = DateFormat('yyyy-MM-dd HH:mm').format(tx.date);
      final fields = [
        _escapeCsv(date),
        _escapeCsv(tx.category),
        _escapeCsv('Gider'),
        _escapeCsv(tx.amount.toStringAsFixed(2)),
        _escapeCsv(tx.note ?? ''),
      ];
      buf.writeln(fields.join(','));
    }
    return buf.toString();
  }

  String _escapeCsv(String value) {
    final sanitized = value.replaceAll('\r\n', ' ').replaceAll('\n', ' ');
    if (sanitized.contains(',') ||
        sanitized.contains('"') ||
        sanitized.contains(';')) {
      return '"${sanitized.replaceAll('"', '""')}"';
    }
    return sanitized;
  }

  Future<File> _writeTempFile(String filename, List<int> bytes) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}${Platform.pathSeparator}$filename');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<void> exportAndSharePdf({
    required List<TransactionEntry> transactions,
    required double totalAssets,
    required double monthlyIncome,
    required double monthlyExpense,
    required double dailyLimit,
    required double monthlyLimit,
    required String periodLabel,
    required String userName,
  }) async {
    final bytes = await buildMonthlyPdfBytes(
      transactions: transactions,
      totalAssets: totalAssets,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      dailyLimit: dailyLimit,
      monthlyLimit: monthlyLimit,
      periodLabel: periodLabel,
      userName: userName,
    );
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = await _writeTempFile('LeitaWallet_Rapor_$stamp.pdf', bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/pdf')],
        subject: 'LeitaWalleT Finansal Rapor ($periodLabel)',
        text: 'LeitaWalleT $periodLabel finansal özet raporu.',
      ),
    );
  }

  Future<void> exportAndShareExcel({
    required List<TransactionEntry> transactions,
    required double totalAssets,
    required double monthlyIncome,
    required double monthlyExpense,
    required String periodLabel,
  }) async {
    final bytes = buildExcelBytes(
      transactions: transactions,
      totalAssets: totalAssets,
      monthlyIncome: monthlyIncome,
      monthlyExpense: monthlyExpense,
      periodLabel: periodLabel,
    );
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = await _writeTempFile('LeitaWallet_Rapor_$stamp.xlsx', bytes);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType:
                'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          ),
        ],
        subject: 'LeitaWalleT Excel Rapor ($periodLabel)',
        text: 'LeitaWalleT $periodLabel Excel finansal tablosu.',
      ),
    );
  }

  Future<void> exportAndShareCsv({
    required List<TransactionEntry> transactions,
    required String periodLabel,
  }) async {
    final content = buildCsvContent(transactions);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final file = await _writeTempFile(
      'LeitaWallet_Rapor_$stamp.csv',
      utf8.encode(content),
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'LeitaWalleT CSV Döküm ($periodLabel)',
        text: 'LeitaWalleT $periodLabel işlem dökümü (CSV).',
      ),
    );
  }
}
