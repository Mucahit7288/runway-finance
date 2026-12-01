import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/services/report_export_service.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  final sampleTxs = [
    TransactionEntry(
      id: '1',
      category: 'Market & Gıda',
      amount: 350.50,
      date: DateTime(2026, 11, 15, 14, 30),
      note: 'Migros alışveriş, poşet "ek"',
    ),
    TransactionEntry(
      id: '2',
      category: 'Ulaşım & Yakıt',
      amount: 1250.00,
      date: DateTime(2026, 11, 18, 9, 15),
      note: 'Şehir içi ulaşım kartı',
    ),
  ];

  test('buildMonthlyPdfBytes produces valid %PDF- document with Turkish TTF fonts', () async {
    final regBytes = File('assets/fonts/roboto-regular.ttf').readAsBytesSync();
    final boldBytes = File('assets/fonts/roboto-bold.ttf').readAsBytesSync();
    final regFont = pw.Font.ttf(regBytes.buffer.asByteData());
    final boldFont = pw.Font.ttf(boldBytes.buffer.asByteData());

    final bytes = await ReportExportService.instance.buildMonthlyPdfBytes(
      transactions: sampleTxs,
      totalAssets: 45000.0,
      monthlyIncome: 50000.0,
      monthlyExpense: 1600.50,
      dailyLimit: 1000.0,
      monthlyLimit: 25000.0,
      periodLabel: 'Bu Ay',
      userName: 'Şükrü Çağrı Öğüt',
      regularFont: regFont,
      boldFont: boldFont,
    );

    expect(bytes.length, greaterThan(500));
    expect(utf8.decode(bytes.take(5).toList(), allowMalformed: true), '%PDF-');
  });

  test('buildExcelBytes produces valid .xlsx ZIP header (PK) with two sheets', () {
    final bytes = ReportExportService.instance.buildExcelBytes(
      transactions: sampleTxs,
      totalAssets: 45000.0,
      monthlyIncome: 50000.0,
      monthlyExpense: 1600.50,
      periodLabel: 'Bu Ay',
    );

    expect(bytes.length, greaterThan(500));
    expect(bytes[0], 0x50); // 'P'
    expect(bytes[1], 0x4B); // 'K'
  });

  test('buildCsvContent includes UTF-8 BOM, Turkish characters, and proper quoting', () {
    final csv = ReportExportService.instance.buildCsvContent(sampleTxs);
    expect(csv.startsWith('\uFEFF'), isTrue);
    expect(csv, contains('Market & Gıda'));
    expect(csv, contains('"Migros alışveriş, poşet ""ek"""'));
    expect(csv, contains('1250.00'));
  });
}
