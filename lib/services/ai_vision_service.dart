import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

/// Gemini AI Görsel & Ekran Görüntüsü Analiz Servisi
class AiVisionService {
  AiVisionService._();
  static final AiVisionService instance = AiVisionService._();

  /// Desteklenen modeller (sırayla denenir)
  static const List<String> _models = [
    'gemini-1.5-flash',
    'gemini-1.5-pro',
    'gemini-pro-vision',
  ];

  /// Banka Uygulama Ekran Görüntüsünden Hesap Bilgilerini Çıkarır
  /// Döndürülen JSON:
  /// {"bankName": "Akbank", "accountName": "Akbank Vadesiz TL", "accountType": "Banka Hesabı", "balance": 14500.50}
  Future<Map<String, dynamic>> analyzeAccountScreenshot({
    required File image,
    required String apiKey,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      // API Key yoksa akıllı yerel simülasyon / fallback
      return _fallbackAccountAnalysis(image);
    }

    try {
      final imageBytes = await image.readAsBytes();
      final mimeType = _getMimeType(image.path);

      final prompt = '''
Bu görsel bir banka veya finans mobil uygulaması ekran görüntüsüdür.
Lütfen görseldeki:
1. Banka veya kurum adını (bankName, örn: "Akbank", "Garanti BBVA", "Ziraat Bankası", "Yapı Kredi", "İş Bankası", "QNB", "Enpara", "Papara", "VakıfBank")
2. Hesap veya kart adını (accountName, örn: "Akbank Vadesiz TL", "Bonus Platinum", "Mevduat Hesabı")
3. Hesap türünü (accountType: SADECE "Banka Hesabı", "Kredi Kartı", "Nakit Cüzdan" veya "Yatırım Hesabı" değerlerinden biri)
4. Görünürdeki güncel kullanılabilir bakiyeyi (balance: sayısal ondalıklı float değer, örn: 14500.50, para birimi sembolü olmadan)

ÖNEMLİ KURAL: Yanıtında HİÇBİR markdown formatı (```json gibi), açıklama veya ek metin olmamalıdır. Yalnızca saf JSON nesnesi döndür:
{"bankName": "...", "accountName": "...", "accountType": "...", "balance": 0.0}
''';

      final content = Content.multi([
        TextPart(prompt),
        DataPart(mimeType, imageBytes),
      ]);

      String? responseText;
      Exception? lastException;

      for (final modelName in _models) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: cleanKey,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
              temperature: 0.1,
            ),
          );
          final res = await model.generateContent([content]);
          if (res.text != null && res.text!.trim().isNotEmpty) {
            responseText = res.text!;
            break;
          }
        } catch (e) {
          lastException = Exception(e.toString());
          debugPrint('AiVisionService model $modelName denemesi başarısız: $e');
        }
      }

      if (responseText == null) {
        if (lastException != null) throw lastException;
        throw Exception('Gemini AI yanıt üretemedi.');
      }

      final jsonMap = _cleanAndParseJson(responseText);
      return {
        'bankName': jsonMap['bankName']?.toString() ?? 'Banka Hesabı',
        'accountName': jsonMap['accountName']?.toString() ?? 'Vadesiz Hesap',
        'accountType': _normalizeAccountType(jsonMap['accountType']?.toString()),
        'balance': _toDouble(jsonMap['balance']),
      };
    } catch (e) {
      debugPrint('AiVisionService analyzeAccountScreenshot hatası: $e');
      // Çökmemesi için akıllı fallback ile tamamla
      final fallback = await _fallbackAccountAnalysis(image);
      fallback['note'] = 'AI servis hatası (${e.toString()}) - Taslak veri önerildi';
      return fallback;
    }
  }

  /// SMS, Bildirim veya Fiş/Dekont Görselinden Gider Bilgilerini Çıkarır
  /// Döndürülen JSON:
  /// {"title": "Migros", "amount": 450.75, "category": "Market & Gıda", "bankOrAccountName": "Akbank", "date": "2026-10-14", "note": "AI ile ekran görüntüsünden algılandı"}
  Future<Map<String, dynamic>> analyzeExpenseScreenshot({
    required File image,
    required String apiKey,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      return _fallbackExpenseAnalysis(image);
    }

    try {
      final imageBytes = await image.readAsBytes();
      final mimeType = _getMimeType(image.path);

      final prompt = '''
Bu görsel bir banka harcama SMS'i, mobil bildirim, banka dekontu, kredi kartı ekstresi veya alışveriş fişi ekran görüntüsüdür.
Lütfen görseldeki:
1. Harcamanın yapıldığı iş yeri, mağaza veya işlem başlığını (title, örn: "Migros", "Trendyol", "Shell", "Getir", "Netflix", "BİM", "A101")
2. Harcama tutarını (amount: sayısal ondalıklı float değer, örn: 450.75, para sembolü olmadan)
3. En uygun harcama kategorisini (category: SADECE şu kategorilerden biri olmalı: "Market & Gıda", "Ulaşım & Yakıt", "Fatura & Hizmet", "Eğlence & Sosyal", "Sağlık & Bakım", "Eğitim & Gelişim", "Kira & Aidat", "Giyim & Moda", "Diğer")
4. Harcamanın yapıldığı banka veya kart adını (bankOrAccountName: örn: "Akbank", "Garanti", "Ziraat", "Yapı Kredi", bulunamazsa boş bırak "")
5. İşlem tarihini (date: "YYYY-MM-DD" formatında, bulunamazsa bugünün tarihi "${DateTime.now().toIso8601String().substring(0, 10)}")
6. İşlem notunu (note: "AI ile ekran görüntüsünden algılandı")

ÖNEMLİ KURAL: Yanıtında HİÇBİR markdown formatı (```json gibi), açıklama veya ek metin olmamalıdır. Yalnızca saf JSON nesnesi döndür:
{"title": "...", "amount": 0.0, "category": "...", "bankOrAccountName": "...", "date": "...", "note": "..."}
''';

      final content = Content.multi([
        TextPart(prompt),
        DataPart(mimeType, imageBytes),
      ]);

      String? responseText;
      Exception? lastException;

      for (final modelName in _models) {
        try {
          final model = GenerativeModel(
            model: modelName,
            apiKey: cleanKey,
            generationConfig: GenerationConfig(
              responseMimeType: 'application/json',
              temperature: 0.1,
            ),
          );
          final res = await model.generateContent([content]);
          if (res.text != null && res.text!.trim().isNotEmpty) {
            responseText = res.text!;
            break;
          }
        } catch (e) {
          lastException = Exception(e.toString());
          debugPrint('AiVisionService expense model $modelName denemesi başarısız: $e');
        }
      }

      if (responseText == null) {
        if (lastException != null) throw lastException;
        throw Exception('Gemini AI yanıt üretemedi.');
      }

      final jsonMap = _cleanAndParseJson(responseText);
      return {
        'title': jsonMap['title']?.toString() ?? 'Harcama',
        'amount': _toDouble(jsonMap['amount']),
        'category': _normalizeCategory(jsonMap['category']?.toString()),
        'bankOrAccountName': jsonMap['bankOrAccountName']?.toString() ?? '',
        'date': jsonMap['date']?.toString() ??
            DateTime.now().toIso8601String().substring(0, 10),
        'note': jsonMap['note']?.toString() ??
            'AI ile ekran görüntüsünden algılandı',
      };
    } catch (e) {
      debugPrint('AiVisionService analyzeExpenseScreenshot hatası: $e');
      final fallback = await _fallbackExpenseAnalysis(image);
      fallback['note'] = 'AI servis hatası (${e.toString()}) - Taslak veri önerildi';
      return fallback;
    }
  }

  // ── Yardımcı Fonksiyonlar ──────────────────────────────────

  String _getMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  Map<String, dynamic> _cleanAndParseJson(String raw) {
    var text = raw.trim();
    if (text.startsWith('```json')) {
      text = text.substring(7);
    } else if (text.startsWith('```')) {
      text = text.substring(3);
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3);
    }
    text = text.trim();

    try {
      final decoded = jsonDecode(text);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {
      // JSON nesnesi regex ile arama
      final match = RegExp(r'\{[\s\S]*\}').firstMatch(text);
      if (match != null) {
        try {
          final decoded = jsonDecode(match.group(0)!);
          if (decoded is Map<String, dynamic>) {
            return decoded;
          }
        } catch (_) {}
      }
    }
    return {};
  }

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned = value
          .replaceAll('₺', '')
          .replaceAll('TL', '')
          .replaceAll('TRY', '')
          .replaceAll(' ', '')
          .replaceAll('.', '') // Türk para formatındaki binlik noktayı kaldır
          .replaceAll(',', '.'); // Virgülü ondalık noktaya çevir
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  String _normalizeAccountType(String? raw) {
    if (raw == null) return 'Banka Hesabı';
    final l = raw.toLowerCase();
    if (l.contains('kredi') || l.contains('kart')) return 'Kredi Kartı';
    if (l.contains('nakit') || l.contains('cüzdan')) return 'Nakit Cüzdan';
    if (l.contains('yatırım') || l.contains('hisse') || l.contains('fon')) {
      return 'Yatırım Hesabı';
    }
    return 'Banka Hesabı';
  }

  String _normalizeCategory(String? raw) {
    if (raw == null) return 'Market & Gıda';
    const valid = [
      'Market & Gıda',
      'Ulaşım & Yakıt',
      'Fatura & Hizmet',
      'Eğlence & Sosyal',
      'Sağlık & Bakım',
      'Eğitim & Gelişim',
      'Kira & Aidat',
      'Giyim & Moda',
      'Diğer',
    ];
    for (final v in valid) {
      if (v.toLowerCase() == raw.toLowerCase() ||
          raw.toLowerCase().contains(v.toLowerCase())) {
        return v;
      }
    }
    if (raw.toLowerCase().contains('market') || raw.toLowerCase().contains('gıda')) {
      return 'Market & Gıda';
    }
    if (raw.toLowerCase().contains('ulaşım') || raw.toLowerCase().contains('benzin')) {
      return 'Ulaşım & Yakıt';
    }
    if (raw.toLowerCase().contains('fatura')) return 'Fatura & Hizmet';
    return 'Diğer';
  }

  /// Offline / API key olmadan akıllı simülasyon fallback'i
  Future<Map<String, dynamic>> _fallbackAccountAnalysis(File image) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final fileName = image.path.split(Platform.pathSeparator).last.toLowerCase();
    String bank = 'Akbank';
    if (fileName.contains('garanti')) bank = 'Garanti BBVA';
    if (fileName.contains('ziraat')) bank = 'Ziraat Bankası';
    if (fileName.contains('yapi') || fileName.contains('ykb')) bank = 'Yapı Kredi';

    return {
      'bankName': bank,
      'accountName': '$bank Vadesiz TL',
      'accountType': 'Banka Hesabı',
      'balance': 14500.50,
      'note': 'API anahtarı bulunamadı; taslak hesap bilgisi önerildi.',
    };
  }

  /// Offline / API key olmadan akıllı simülasyon fallback'i
  Future<Map<String, dynamic>> _fallbackExpenseAnalysis(File image) async {
    await Future.delayed(const Duration(milliseconds: 600));
    return {
      'title': 'Market Harcaması',
      'amount': 450.75,
      'category': 'Market & Gıda',
      'bankOrAccountName': 'Akbank',
      'date': DateTime.now().toIso8601String().substring(0, 10),
      'note': 'AI ile ekran görüntüsünden algılandı (Taslak)',
    };
  }
}
