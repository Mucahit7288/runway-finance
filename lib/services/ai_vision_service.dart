import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image/image.dart' as img;

/// Gemini AI Görsel & Cihaz İçi ML Kit OCR Analiz Servisi
class AiVisionService {
  AiVisionService._();
  static final AiVisionService instance = AiVisionService._();

  /// Desteklenen aktif multimodal modeller (sırayla denenir)
  static const List<String> _models = [
    'gemini-3.8-flash',
    'gemini-3.6-flash',
    'gemini-2.5-flash',
    'gemini-flash-latest',
  ];

  static const List<String> _knownBanks = [
    'Garanti BBVA',
    'QNB Finansbank',
    'Ziraat Bankası',
    'Yapı Kredi',
    'İş Bankası',
    'Kuveyt Türk',
    'Akbank',
    'Garanti',
    'Ziraat',
    'Enpara',
    'QNB',
    'Papara',
    'VakıfBank',
    'Halkbank',
    'DenizBank',
    'TEB',
    'İNG',
    'Fibabanka',
    'Albaraka',
    'Hayhay',
    'Tosla',
  ];

  static const List<String> _validExpenseCategories = [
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

  /// Banka Uygulama Ekran Görüntüsünden Hesap Bilgilerini Çıkarır
  Future<Map<String, dynamic>> analyzeAccountScreenshot({
    required File image,
    required String apiKey,
  }) async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      return _analyzeAccountWithOcr(image);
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
4. Görünürdeki güncel kullanılabilir bakiyeyi (balance: sayısal ondalıklı float değer, örn: 1450.50, para birimi sembolü olmadan)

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
      final balance = _toDouble(jsonMap['balance']);
      if (balance <= 0) {
        final ocrFallback = await _analyzeAccountWithOcr(image);
        final ocrBalance = _toDouble(ocrFallback['balance']);
        if (ocrBalance > 0) {
          return {
            'bankName': (jsonMap['bankName']?.toString().trim().isNotEmpty ?? false)
                ? jsonMap['bankName'].toString().trim()
                : ocrFallback['bankName'],
            'accountName': (jsonMap['accountName']?.toString().trim().isNotEmpty ?? false)
                ? jsonMap['accountName'].toString().trim()
                : ocrFallback['accountName'],
            'accountType': jsonMap['accountType'] != null
                ? _normalizeAccountType(jsonMap['accountType'].toString())
                : ocrFallback['accountType'],
            'balance': ocrBalance,
            'note': 'Gemini + cihaz içi OCR ile algılandı',
            'ocrUsed': true,
          };
        }
      }

      return {
        'bankName': jsonMap['bankName']?.toString() ?? 'Banka Hesabı',
        'accountName': jsonMap['accountName']?.toString() ?? 'Vadesiz Hesap',
        'accountType': _normalizeAccountType(jsonMap['accountType']?.toString()),
        'balance': balance,
        'note': balance > 0
            ? 'AI ile ekran görüntüsünden algılandı'
            : 'Görselden bakiye okunamadı; lütfen bakiyeyi kontrol edin',
        'ocrUsed': false,
      };
    } catch (e) {
      debugPrint('AiVisionService analyzeAccountScreenshot hatası: $e');
      return _analyzeAccountWithOcr(image);
    }
  }

  /// Düşük ışıklı veya yüksek çözünürlüklü fiş görsellerini OCR / Gemini öncesi optimize eder.
  @visibleForTesting
  Uint8List preprocessReceiptBytes(Uint8List inputBytes) {
    final decoded = img.decodeImage(inputBytes);
    if (decoded == null) return inputBytes;

    var processed = img.bakeOrientation(decoded);
    const maxDim = 1800;
    if (processed.width > maxDim || processed.height > maxDim) {
      processed = processed.width >= processed.height
          ? img.copyResize(processed, width: maxDim)
          : img.copyResize(processed, height: maxDim);
    }

    // Düşük ışıkta kontrastı güçlendirerek fiş yazısını netleştir
    processed = img.contrast(processed, contrast: 122);
    return Uint8List.fromList(img.encodeJpg(processed, quality: 90));
  }

  /// Görseli ön işleyip geçici dosyaya yazar (PDF dosyaları olduğu gibi döner).
  Future<File> preprocessReceiptImage(File source) async {
    if (source.path.toLowerCase().endsWith('.pdf')) return source;
    try {
      final rawBytes = await source.readAsBytes();
      final outBytes = preprocessReceiptBytes(rawBytes);
      if (identical(outBytes, rawBytes)) return source;
      final outFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'leita_preproc_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await outFile.writeAsBytes(outBytes, flush: true);
      return outFile;
    } catch (e) {
      debugPrint('AiVisionService ön işleme atlandı: $e');
      return source;
    }
  }

  /// SMS, Bildirim veya Fiş/Dekont Görselinden / PDF'inden Gider Bilgilerini Çıkarır
  Future<Map<String, dynamic>> analyzeExpenseScreenshot({
    required File image,
    required String apiKey,
  }) async {
    final preparedFile = await preprocessReceiptImage(image);
    final isPdf = preparedFile.path.toLowerCase().endsWith('.pdf');
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      if (isPdf) {
        return {
          'title': 'PDF Dekont',
          'amount': 0.0,
          'category': 'Diğer',
          'bankOrAccountName': '',
          'date': DateTime.now().toIso8601String().substring(0, 10),
          'note': 'PDF dekont analizi için Gemini API anahtarı gereklidir.',
          'ocrUsed': false,
        };
      }
      return _analyzeExpenseWithOcr(preparedFile);
    }

    try {
      final imageBytes = await preparedFile.readAsBytes();
      final mimeType = _getMimeType(preparedFile.path);

      final prompt = '''
Bu görsel bir banka harcama SMS'i, mobil bildirim, banka dekontu, kredi kartı ekstresi veya alışveriş fişi ekran görüntüsüdür.
Lütfen görseldeki:
1. Harcamanın yapıldığı iş yeri, mağaza veya işlem başlığını (title, örn: "Migros", "Trendyol", "Shell", "Getir", "Netflix", "BİM", "A101")
2. Harcama tutarını (amount: sayısal ondalıklı float değer, örn: 245.80, para sembolü olmadan)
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
      final amount = _toDouble(jsonMap['amount']);
      if (amount <= 0 && !isPdf) {
        final ocrFallback = await _analyzeExpenseWithOcr(preparedFile);
        final ocrAmount = _toDouble(ocrFallback['amount']);
        if (ocrAmount > 0) {
          return {
            'title': (jsonMap['title']?.toString().trim().isNotEmpty ?? false)
                ? jsonMap['title'].toString().trim()
                : ocrFallback['title'],
            'amount': ocrAmount,
            'category': jsonMap['category'] != null
                ? _normalizeCategory(jsonMap['category'].toString())
                : ocrFallback['category'],
            'bankOrAccountName':
                (jsonMap['bankOrAccountName']?.toString().trim().isNotEmpty ?? false)
                    ? jsonMap['bankOrAccountName'].toString().trim()
                    : ocrFallback['bankOrAccountName'],
            'date': jsonMap['date']?.toString() ?? ocrFallback['date'],
            'note': 'Gemini + cihaz içi OCR ile algılandı',
            'ocrUsed': true,
          };
        }
      }

      return {
        'title': jsonMap['title']?.toString() ?? 'Harcama',
        'amount': amount,
        'category': _normalizeCategory(jsonMap['category']?.toString()),
        'bankOrAccountName': jsonMap['bankOrAccountName']?.toString() ?? '',
        'date': jsonMap['date']?.toString() ??
            DateTime.now().toIso8601String().substring(0, 10),
        'note': amount > 0
            ? (jsonMap['note']?.toString() ?? 'AI ile ekran görüntüsünden algılandı')
            : 'Görselden tutar okunamadı; lütfen tutarı kontrol edin',
        'ocrUsed': false,
      };
    } catch (e) {
      debugPrint('AiVisionService analyzeExpenseScreenshot hatası: $e');
      if (isPdf) {
        return {
          'title': 'PDF Dekont',
          'amount': 0.0,
          'category': 'Diğer',
          'bankOrAccountName': '',
          'date': DateTime.now().toIso8601String().substring(0, 10),
          'note': 'PDF dekont analiz edilemedi (çevrimdışı veya API hatası).',
          'ocrUsed': false,
        };
      }
      return _analyzeExpenseWithOcr(preparedFile);
    }
  }

  // ── Cihaz İçi ML Kit OCR ─────────────────────────────────

  Future<String> _extractTextWithMlKit(File image) async {
    final inputImage = InputImage.fromFile(image);
    final textRecognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognizedText = await textRecognizer.processImage(inputImage);
      return recognizedText.text;
    } finally {
      await textRecognizer.close();
    }
  }

  Future<Map<String, dynamic>> _analyzeExpenseWithOcr(File image) async {
    try {
      final ocrText = await _extractTextWithMlKit(image);
      return parseExpenseText(ocrText);
    } catch (e) {
      debugPrint('AiVisionService OCR expense hatası: $e');
      return {
        'title': 'Harcama',
        'amount': 0.0,
        'category': 'Diğer',
        'bankOrAccountName': '',
        'date': DateTime.now().toIso8601String().substring(0, 10),
        'note': 'Görselden tutar okunamadı; lütfen tutarı manuel kontrol edin',
        'ocrUsed': true,
      };
    }
  }

  Future<Map<String, dynamic>> _analyzeAccountWithOcr(File image) async {
    try {
      final ocrText = await _extractTextWithMlKit(image);
      return parseAccountText(ocrText);
    } catch (e) {
      debugPrint('AiVisionService OCR account hatası: $e');
      return {
        'bankName': 'Banka Hesabı',
        'accountName': 'Vadesiz Hesap',
        'accountType': 'Banka Hesabı',
        'balance': 0.0,
        'note': 'Görselden bakiye okunamadı; lütfen bakiyeyi manuel kontrol edin',
        'ocrUsed': true,
      };
    }
  }

  // ── Saf Dart OCR Metin Çözümleyiciler (Test Edilebilir) ────

  /// OCR ile çıkarılan fiş, POS slip veya banka bildirimi metninden gider alanlarını ayıklar.
  Map<String, dynamic> parseExpenseText(String ocrText) {
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final cleanText = ocrText.trim();
    if (cleanText.isEmpty) {
      return {
        'title': 'Harcama',
        'amount': 0.0,
        'category': 'Diğer',
        'bankOrAccountName': '',
        'date': today,
        'note': 'Görselde okunabilir metin bulunamadı; lütfen tutarı girin',
        'ocrUsed': true,
      };
    }

    final lines = cleanText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final bank = _detectBank(cleanText) ?? '';
    final amount = _extractExpenseAmountFromLines(lines);
    final merchantInfo = _detectMerchantAndCategory(cleanText, lines, bank);
    final extractedDate = _extractDate(cleanText) ?? today;

    return {
      'title': merchantInfo['title'] ?? 'Harcama',
      'amount': amount,
      'category': merchantInfo['category'] ?? 'Diğer',
      'bankOrAccountName': bank,
      'date': extractedDate,
      'note': amount > 0
          ? 'Cihaz içi OCR ile görselden algılandı'
          : 'Görselden tutar okunamadı; lütfen tutarı kontrol edin',
      'ocrUsed': true,
    };
  }

  /// OCR ile çıkarılan banka uygulama ekranı metninden hesap ve bakiye bilgilerini ayıklar.
  @visibleForTesting
  Map<String, dynamic> parseAccountText(String ocrText) {
    final cleanText = ocrText.trim();
    if (cleanText.isEmpty) {
      return {
        'bankName': 'Banka Hesabı',
        'accountName': 'Vadesiz Hesap',
        'accountType': 'Banka Hesabı',
        'balance': 0.0,
        'note': 'Görselde okunabilir metin bulunamadı; lütfen bakiyeyi girin',
        'ocrUsed': true,
      };
    }

    final lines = cleanText
        .split(RegExp(r'\r?\n'))
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    final bank = _detectBank(cleanText) ?? 'Banka Hesabı';
    final accountType = _detectAccountType(cleanText);
    final balance = _extractBalanceFromLines(lines);

    String accountName = 'Vadesiz Hesap';
    if (bank != 'Banka Hesabı') {
      accountName = accountType == 'Kredi Kartı'
          ? '$bank Kredi Kartı'
          : accountType == 'Yatırım Hesabı'
              ? '$bank Yatırım'
              : '$bank Vadesiz TL';
    } else if (accountType == 'Kredi Kartı') {
      accountName = 'Kredi Kartı';
    }

    return {
      'bankName': bank,
      'accountName': accountName,
      'accountType': accountType,
      'balance': balance,
      'note': balance > 0
          ? 'Cihaz içi OCR ile hesap bilgisinden algılandı'
          : 'Görselden bakiye okunamadı; lütfen bakiyeyi kontrol edin',
      'ocrUsed': true,
    };
  }

  // ── Yardımcı Fonksiyonlar ──────────────────────────────────

  String _getMimeType(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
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

  /// Hem Türkçe ("1.250,50", "1.250", "450,75") hem de nokta-ondalıklı ("450.75", "1,250.50") sayıları doğru ayrıştırır.
  double parseAmountValue(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) {
      final d = value.toDouble();
      return d.isFinite ? d : 0.0;
    }
    if (value is String) {
      var cleaned = value
          .replaceAll('₺', '')
          .replaceAll(RegExp(r'\b(?:TRY|TL|USD|EUR)\b', caseSensitive: false), '')
          .replaceAll('TL', '')
          .replaceAll('TRY', '')
          .replaceAll('*', '')
          .replaceAll(RegExp(r'\s+'), '')
          .trim();

      if (cleaned.isEmpty) return 0.0;

      // Sayısal tokenı ayıkla
      final match = RegExp(r'-?\d[\d.,]*').firstMatch(cleaned);
      if (match == null) return 0.0;
      cleaned = match.group(0)!;

      final hasDot = cleaned.contains('.');
      final hasComma = cleaned.contains(',');

      if (hasDot && hasComma) {
        if (cleaned.lastIndexOf(',') > cleaned.lastIndexOf('.')) {
          // Türkçe/Avrupa formatı: 1.250,50
          cleaned = cleaned.replaceAll('.', '').replaceAll(',', '.');
        } else {
          // ABD formatı: 1,250.50
          cleaned = cleaned.replaceAll(',', '');
        }
      } else if (hasComma) {
        if (RegExp(r'^-?\d{1,3}(,\d{3})+$').hasMatch(cleaned)) {
          cleaned = cleaned.replaceAll(',', '');
        } else {
          cleaned = cleaned.replaceAll(',', '.');
        }
      } else if (hasDot) {
        // Türkçe binlik nokta formatı ("1.250", "15.000", "1.250.000")
        if (RegExp(r'^-?\d{1,3}(\.\d{3})+$').hasMatch(cleaned)) {
          cleaned = cleaned.replaceAll('.', '');
        }
        // "450.75" gibi tek ondalık nokta korunur
      }

      final parsed = double.tryParse(cleaned);
      if (parsed == null || !parsed.isFinite) return 0.0;
      return parsed;
    }
    return 0.0;
  }

  double _toDouble(dynamic value) => parseAmountValue(value);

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
    final lower = raw.toLowerCase();
    for (final v in _validExpenseCategories) {
      if (v.toLowerCase() == lower || lower.contains(v.toLowerCase())) {
        return v;
      }
    }
    if (lower.contains('market') ||
        lower.contains('gıda') ||
        lower.contains('yemek') ||
        lower.contains('kahve')) {
      return 'Market & Gıda';
    }
    if (lower.contains('ulaşım') ||
        lower.contains('yakıt') ||
        lower.contains('benzin') ||
        lower.contains('taksi')) {
      return 'Ulaşım & Yakıt';
    }
    if (lower.contains('fatura') || lower.contains('hizmet')) {
      return 'Fatura & Hizmet';
    }
    if (lower.contains('eğlence') ||
        lower.contains('sosyal') ||
        lower.contains('abonelik')) {
      return 'Eğlence & Sosyal';
    }
    if (lower.contains('sağlık') || lower.contains('eczane')) {
      return 'Sağlık & Bakım';
    }
    if (lower.contains('eğitim') || lower.contains('kitap')) {
      return 'Eğitim & Gelişim';
    }
    if (lower.contains('kira') || lower.contains('aidat')) {
      return 'Kira & Aidat';
    }
    if (lower.contains('giyim') ||
        lower.contains('moda') ||
        lower.contains('alışveriş')) {
      return 'Giyim & Moda';
    }
    return 'Diğer';
  }

  String _foldTurkish(String input) {
    return input
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ı', 'i')
        .replaceAll('Ğ', 'g')
        .replaceAll('ğ', 'g')
        .replaceAll('Ü', 'u')
        .replaceAll('ü', 'u')
        .replaceAll('Ş', 's')
        .replaceAll('ş', 's')
        .replaceAll('Ö', 'o')
        .replaceAll('ö', 'o')
        .replaceAll('Ç', 'c')
        .replaceAll('ç', 'c')
        .toLowerCase();
  }

  bool _isTaxOrFiscalLine(String foldedLine) {
    return foldedLine.contains('kdv') ||
        foldedLine.contains('k.d.v') ||
        foldedLine.contains('topkdv') ||
        foldedLine.contains('matrah') ||
        foldedLine.contains('eku');
  }

  bool _isPosOrMetadataLine(String foldedLine) {
    return foldedLine.contains('vkn') ||
        foldedLine.contains('tckn') ||
        foldedLine.contains('vergi no') ||
        foldedLine.contains('vergi dairesi') ||
        foldedLine.contains('fis no') ||
        foldedLine.contains('belge no') ||
        foldedLine.contains('sira no') ||
        foldedLine.contains('islem no') ||
        foldedLine.contains('mersis') ||
        foldedLine.contains('barkod') ||
        foldedLine.contains('onay:') ||
        foldedLine.contains('onay no') ||
        foldedLine.contains('onay kodu') ||
        RegExp(r'\bonay\s*[:#-]?\s*\d{4,}\b').hasMatch(foldedLine) ||
        foldedLine.contains('provizyon') ||
        foldedLine.contains('ref no') ||
        foldedLine.contains('ref. no') ||
        foldedLine.contains('referans') ||
        RegExp(r'\bstan\b').hasMatch(foldedLine) ||
        foldedLine.contains('batch') ||
        foldedLine.contains('terminal') ||
        foldedLine.contains('isyeri no') ||
        foldedLine.contains('pos no') ||
        foldedLine.contains('z no');
  }

  bool _isIgnoredReceiptLine(String foldedLine, {String? rawLine}) {
    if (_isTaxOrFiscalLine(foldedLine)) {
      return true;
    }
    if (!_isPosOrMetadataLine(foldedLine)) {
      return false;
    }
    if (rawLine != null) {
      // Aynı satırda gerçek tutar (para birimi veya ondalıklı) varsa satırı tamamen eleme;
      // _stripNoiseTokens zaten onay/ref/sıra numaralarını temizler.
      final hasGenuineAmount = _extractScoredCandidatesFromLine(rawLine)
          .any((c) => c.confidence >= 2);
      if (hasGenuineAmount) {
        return false;
      }
    }
    return true;
  }

  String _stripNoiseTokens(String line) {
    var cleaned = line;
    // Tarih (dd.MM.yyyy / dd/MM/yyyy / yyyy-MM-dd)
    cleaned = cleaned.replaceAll(
      RegExp(r'\b\d{1,4}[./-]\d{1,2}[./-]\d{2,4}\b'),
      ' ',
    );
    // Saat (HH:mm[:ss])
    cleaned = cleaned.replaceAll(RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b'), ' ');
    // Maskeli kart numaraları (**** 1234, XXXX1234)
    cleaned = cleaned.replaceAll(RegExp(r'[*xX]{2,}\s*\d{4}'), ' ');
    // Açık kart son 4 hane ifadeleri (4321 no'lu, 4321 nolu, 4321 no.lu, 4321 no.'lu, sonu 4321, kart: 4321, kredi kartı: *4321)
    cleaned = cleaned.replaceAll(
      RegExp(
        r"\b\d{4}\s*(?:no[.'’\s]{0,2}lu|numaral[ıiİ]|sonu)\b",
        caseSensitive: false,
      ),
      ' ',
    );
    cleaned = cleaned.replaceAll(
      RegExp(
        r'\b(?:sonu|kart(?:[ıiİ]|[ıiİ]m[ıiİ]z|[ıiİ]n[ıiİ]z)?(?:\s*no)?)\s*[:#-]?\s*[*xX#•]*\s*\d{4}\b(?!\s*[.,]\d|\s*(?:(?:TL|TRY)\b|₺))',
        caseSensitive: false,
      ),
      ' ',
    );
    // Satır içi POS onay, provizyon, referans, sıra, belge, işlem, terminal, stan, batch numaraları
    cleaned = cleaned.replaceAll(
      RegExp(
        r'\b(?:onay(?:\s*(?:no|kodu))?|prov[ıiİ]zyon(?:\s*no)?|ref(?:\.?\s*no|erans(?:\s*no)?)?|s[ıiİ]ra\s*no|belge\s*no|f[ıiİ][şs]\s*no|[ıiİ][şs]lem\s*no|stan|batch(?:\s*no)?|term[ıiİ]nal(?:\s*no)?|pos\s*no|[ıiİ][şs]yer[ıiİ]\s*no|z\s*no|vkn|tckn)\s*[:#-]?\s*\d+\b(?!\s*[.,]\d|\s*(?:(?:TL|TRY)\b|₺))',
        caseSensitive: false,
      ),
      ' ',
    );
    // Yüzde oranları (%20, %10, %1)
    cleaned = cleaned.replaceAll(RegExp(r'%\s*\d+(?:[.,]\d+)?'), ' ');
    // Uzun barkod / VKN / TCKN / kart numaraları (7+ basamak)
    cleaned = cleaned.replaceAll(RegExp(r'\b\d{7,}\b'), ' ');
    return cleaned;
  }

  List<({double amount, int confidence})> _extractScoredCandidatesFromLine(
    String line, {
    bool currencyOnly = false,
  }) {
    final cleaned = _stripNoiseTokens(line);
    final results = <({double amount, int confidence})>[];

    // Önce para birimi etiketli tutarlar (en yüksek güven: 3)
    final currencyRegexes = [
      RegExp(
        r'\*?\s*(\d{1,3}(?:[.,\u00A0\u202F]\d{3})*(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)\s*(?:TL|TRY|₺)',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:TL|TRY|₺)\s*\*?\s*(\d{1,3}(?:[.,\u00A0\u202F]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)(?!\d)',
        caseSensitive: false,
      ),
    ];

    for (final r in currencyRegexes) {
      for (final m in r.allMatches(cleaned)) {
        final raw = m.group(1);
        if (raw != null) {
          final val = parseAmountValue(raw);
          if (val > 0 && val < 10000000) {
            results.add((amount: val, confidence: 3));
          }
        }
      }
    }

    if (currencyOnly || results.isNotEmpty) {
      return results;
    }

    // Fiş toplamlarında yıldızlı (*245,80) veya ondalıklı sayılar (güven: 2)
    final decimalRegex = RegExp(
      r'\*?\s*(\d{1,3}(?:[.,\u00A0\u202F]\d{3})*[.,]\d{1,2}|\d+[.,]\d{1,2})(?!\d)',
    );
    for (final m in decimalRegex.allMatches(cleaned)) {
      final raw = m.group(1);
      if (raw != null) {
        final val = parseAmountValue(raw);
        if (val > 0 && val < 10000000) {
          results.add((amount: val, confidence: 2));
        }
      }
    }

    if (results.isNotEmpty) {
      return results;
    }

    // Tam sayı binlik formatı (örn. "1.250", "1\u00A0250") veya düz tam sayı (güven: 1)
    final intRegex = RegExp(
      r'\*?\s*(\d{1,3}(?:[.\u00A0\u202F]\d{3})+|\d{1,6})\b',
    );
    for (final m in intRegex.allMatches(cleaned)) {
      final raw = m.group(1);
      if (raw != null) {
        final val = parseAmountValue(raw);
        if (val > 0 && val < 10000000) {
          results.add((amount: val, confidence: 1));
        }
      }
    }

    return results;
  }

  List<double> _extractCandidatesFromLine(
    String line, {
    bool currencyOnly = false,
  }) {
    return _extractScoredCandidatesFromLine(line, currencyOnly: currencyOnly)
        .map((c) => c.amount)
        .toList();
  }

  double _extractExpenseAmountFromLines(List<String> lines) {
    const tier1Keywords = ['genel toplam', 'odenecek tutar', 'odenecek'];
    const tier2Keywords = ['toplam tutar', 'toplam', 'total'];
    const tier3Keywords = [
      'islem tutari',
      'satis tutari',
      'tutar',
      'satis',
      'kredi karti',
      'banka karti',
      'harcama',
      'odeme',
      'cekim',
    ];

    ({double amount, int confidence})? findByKeywords(
      List<String> keywords, {
      bool excludeAraToplam = false,
    }) {
      ({double amount, int confidence})? matched;
      for (int i = 0; i < lines.length; i++) {
        final folded = _foldTurkish(lines[i]);
        if (_isIgnoredReceiptLine(folded, rawLine: lines[i])) continue;
        if (excludeAraToplam && folded.contains('ara toplam')) continue;

        final hasKw = keywords.any((kw) => folded.contains(kw));
        if (!hasKw) continue;

        var candidates = _extractScoredCandidatesFromLine(lines[i]);
        if (candidates.isEmpty && i + 1 < lines.length) {
          final nextFolded = _foldTurkish(lines[i + 1]);
          if (!_isIgnoredReceiptLine(nextFolded, rawLine: lines[i + 1])) {
            candidates = _extractScoredCandidatesFromLine(lines[i + 1]);
          }
        }
        if (candidates.isEmpty && i + 2 < lines.length) {
          final next2Folded = _foldTurkish(lines[i + 2]);
          if (!_isIgnoredReceiptLine(next2Folded, rawLine: lines[i + 2]) &&
              lines[i + 1].replaceAll(RegExp(r'[^0-9]'), '').isEmpty) {
            candidates = _extractScoredCandidatesFromLine(lines[i + 2]);
          }
        }

        if (candidates.isNotEmpty) {
          // Aynı satırdaki en son tutarı al; para birimli/ondalıklı tutar ham tam sayıya göre önceliklidir
          final picked = candidates.last;
          if (matched == null ||
              picked.confidence > matched.confidence ||
              (picked.confidence == matched.confidence &&
                  picked.amount >= matched.amount)) {
            matched = picked;
          }
        }
      }
      return matched;
    }

    final t1 = findByKeywords(tier1Keywords);
    if (t1 != null && t1.amount > 0) return t1.amount;

    final t2 = findByKeywords(tier2Keywords, excludeAraToplam: true);
    if (t2 != null && t2.amount > 0) return t2.amount;

    final t3 = findByKeywords(tier3Keywords);
    if (t3 != null && t3.amount > 0) return t3.amount;

    // Fallback 1: Para birimi etiketli adaylar (TL, TRY, ₺)
    final currencyCandidates = <double>[];
    for (final line in lines) {
      final folded = _foldTurkish(line);
      if (_isIgnoredReceiptLine(folded, rawLine: line)) continue;
      currencyCandidates.addAll(_extractCandidatesFromLine(line, currencyOnly: true));
    }
    if (currencyCandidates.isNotEmpty) {
      currencyCandidates.sort();
      return currencyCandidates.last;
    }

    // Fallback 2: KDV/tarih/barkod hariç ondalıklı tutarlar
    final decimalCandidates = <double>[];
    for (final line in lines) {
      final folded = _foldTurkish(line);
      if (_isIgnoredReceiptLine(folded, rawLine: line)) continue;
      if (folded.contains('kg') || folded.contains('adet')) continue;
      final cleaned = _stripNoiseTokens(line);
      final decRegex = RegExp(
        r'(\d{1,3}(?:[.,\u00A0\u202F]\d{3})*[.,]\d{2}|\d+[.,]\d{2})(?!\d)',
      );
      for (final m in decRegex.allMatches(cleaned)) {
        final v = parseAmountValue(m.group(1));
        if (v > 0 && v < 10000000) {
          decimalCandidates.add(v);
        }
      }
    }
    if (decimalCandidates.isNotEmpty) {
      decimalCandidates.sort();
      return decimalCandidates.last;
    }

    return 0.0;
  }

  double _extractBalanceFromLines(List<String> lines) {
    const balanceKeywords = [
      'kullanilabilir bakiye',
      'guncel bakiye',
      'toplam bakiye',
      'hesap bakiyesi',
      'toplam varlik',
      'varliklarim',
      'bakiye',
      'kullanilabilir limit',
    ];

    bool isIgnoredAccountLine(String folded) {
      return folded.contains('iban') ||
          folded.contains('hesap no') ||
          folded.contains('kart no') ||
          folded.contains('musteri no');
    }

    for (final kw in balanceKeywords) {
      for (int i = 0; i < lines.length; i++) {
        final folded = _foldTurkish(lines[i]);
        if (isIgnoredAccountLine(folded)) continue;
        if (!folded.contains(kw)) continue;

        var candidates = _extractCandidatesFromLine(lines[i]);
        if (candidates.isEmpty && i + 1 < lines.length) {
          final nextFolded = _foldTurkish(lines[i + 1]);
          if (!isIgnoredAccountLine(nextFolded)) {
            candidates = _extractCandidatesFromLine(lines[i + 1]);
          }
        }
        if (candidates.isNotEmpty) {
          return candidates.first;
        }
      }
    }

    // Fallback: Para birimi etiketli tutarlar
    for (final line in lines) {
      final folded = _foldTurkish(line);
      if (isIgnoredAccountLine(folded)) continue;
      final c = _extractCandidatesFromLine(line, currencyOnly: true);
      if (c.isNotEmpty) return c.first;
    }

    return 0.0;
  }

  String? _detectBank(String text) {
    final lower = _foldTurkish(text);
    for (final bank in _knownBanks) {
      if (lower.contains(_foldTurkish(bank))) {
        return bank;
      }
    }
    return null;
  }

  String _detectAccountType(String text) {
    final lower = _foldTurkish(text);
    if (lower.contains('kredi kart') ||
        lower.contains('kart limiti') ||
        lower.contains('donem borcu') ||
        lower.contains('kullanilabilir limit') ||
        lower.contains('axess') ||
        lower.contains('bonus') ||
        lower.contains('world') ||
        lower.contains('maximum')) {
      return 'Kredi Kartı';
    }
    if (lower.contains('yatirim') ||
        lower.contains('hisse') ||
        lower.contains('fon') ||
        lower.contains('portfoy')) {
      return 'Yatırım Hesabı';
    }
    if (lower.contains('nakit') || lower.contains('cuzdan')) {
      return 'Nakit Cüzdan';
    }
    return 'Banka Hesabı';
  }

  Map<String, String> _detectMerchantAndCategory(
    String fullText,
    List<String> lines,
    String bank,
  ) {
    final lower = _foldTurkish(fullText);

    const brandRules = <List<String>>[
      ['migros', 'Migros', 'Market & Gıda'],
      ['bim ', 'BİM', 'Market & Gıda'],
      ['bim.', 'BİM', 'Market & Gıda'],
      ['a101', 'A101', 'Market & Gıda'],
      ['sok ', 'Şok Market', 'Market & Gıda'],
      ['carrefour', 'CarrefourSA', 'Market & Gıda'],
      ['file market', 'File Market', 'Market & Gıda'],
      ['tarim kredi', 'Tarım Kredi Koop.', 'Market & Gıda'],
      ['getir', 'Getir', 'Market & Gıda'],
      ['yemeksepeti', 'Yemeksepeti', 'Market & Gıda'],
      ['starbucks', 'Starbucks', 'Market & Gıda'],
      ['kahve dunyasi', 'Kahve Dünyası', 'Market & Gıda'],
      ['burger king', 'Burger King', 'Market & Gıda'],
      ['mcdonald', 'McDonald\'s', 'Market & Gıda'],
      ['popeyes', 'Popeyes', 'Market & Gıda'],
      ['shell', 'Shell', 'Ulaşım & Yakıt'],
      ['opet', 'Opet', 'Ulaşım & Yakıt'],
      ['petrol ofisi', 'Petrol Ofisi', 'Ulaşım & Yakıt'],
      ['uber', 'Uber', 'Ulaşım & Yakıt'],
      ['bitaksi', 'BiTaksi', 'Ulaşım & Yakıt'],
      ['thy', 'Türk Hava Yolları', 'Ulaşım & Yakıt'],
      ['pegasus', 'Pegasus', 'Ulaşım & Yakıt'],
      ['turkcell', 'Turkcell', 'Fatura & Hizmet'],
      ['vodafone', 'Vodafone', 'Fatura & Hizmet'],
      ['turk telekom', 'Türk Telekom', 'Fatura & Hizmet'],
      ['enerjisa', 'Enerjisa', 'Fatura & Hizmet'],
      ['igdas', 'İGDAŞ', 'Fatura & Hizmet'],
      ['iski', 'İSKİ', 'Fatura & Hizmet'],
      ['netflix', 'Netflix', 'Eğlence & Sosyal'],
      ['spotify', 'Spotify', 'Eğlence & Sosyal'],
      ['youtube', 'YouTube', 'Eğlence & Sosyal'],
      ['eczane', 'Eczane', 'Sağlık & Bakım'],
      ['hastane', 'Hastane', 'Sağlık & Bakım'],
      ['trendyol', 'Trendyol', 'Giyim & Moda'],
      ['hepsiburada', 'Hepsiburada', 'Giyim & Moda'],
      ['amazon', 'Amazon', 'Giyim & Moda'],
      ['zara', 'Zara', 'Giyim & Moda'],
      ['lc waikiki', 'LC Waikiki', 'Giyim & Moda'],
      ['lcw', 'LC Waikiki', 'Giyim & Moda'],
      ['teknosa', 'Teknosa', 'Diğer'],
      ['mediamarkt', 'MediaMarkt', 'Diğer'],
    ];

    for (final rule in brandRules) {
      if (lower.contains(rule[0])) {
        return {'title': rule[1], 'category': rule[2]};
      }
    }

    // Fişin üst satırlarından mağaza başlığı çıkar
    const skipWords = [
      'fatura',
      'e-arsiv',
      'e-fatura',
      'hosgeldiniz',
      'tesekkur',
      'vergi',
      'tarih',
      'saat',
      'toplam',
      'tutar',
      'kdv',
      'dekont',
      'onay',
      'mersis',
      'sicil',
      'tel:',
      'adres',
      'fis no',
      'kredi karti',
    ];

    for (final line in lines.take(5)) {
      final cleaned = line.replaceAll(RegExp(r'^[*#\-\s]+|[*#\-\s]+$'), '').trim();
      final folded = _foldTurkish(cleaned);
      if (cleaned.length < 3 || cleaned.length > 42) continue;
      if (!RegExp(r'[a-zA-ZçğıöşüÇĞİÖŞÜ]{3,}').hasMatch(cleaned)) continue;
      if (skipWords.any((w) => folded.contains(w))) continue;
      if (bank.isNotEmpty && folded == _foldTurkish(bank)) continue;
      return {'title': cleaned, 'category': _inferCategoryFromText(lower)};
    }

    return {
      'title': bank.isNotEmpty ? '$bank Harcaması' : 'Harcama',
      'category': _inferCategoryFromText(lower),
    };
  }

  String _inferCategoryFromText(String foldedLower) {
    if (foldedLower.contains('market') ||
        foldedLower.contains('gida') ||
        foldedLower.contains('restoran') ||
        foldedLower.contains('cafe') ||
        foldedLower.contains('kahve')) {
      return 'Market & Gıda';
    }
    if (foldedLower.contains('akaryakit') ||
        foldedLower.contains('benzin') ||
        foldedLower.contains('taksi') ||
        foldedLower.contains('ulasim')) {
      return 'Ulaşım & Yakıt';
    }
    if (foldedLower.contains('fatura') ||
        foldedLower.contains('elektrik') ||
        foldedLower.contains('dogalgaz')) {
      return 'Fatura & Hizmet';
    }
    if (foldedLower.contains('eczane') || foldedLower.contains('saglik')) {
      return 'Sağlık & Bakım';
    }
    if (foldedLower.contains('kira') || foldedLower.contains('aidat')) {
      return 'Kira & Aidat';
    }
    if (foldedLower.contains('giyim') || foldedLower.contains('magaza')) {
      return 'Giyim & Moda';
    }
    return 'Diğer';
  }

  String? _extractDate(String text) {
    final dmyMatch = RegExp(r'\b(\d{2})[./-](\d{2})[./-](\d{4})\b').firstMatch(text);
    if (dmyMatch != null) {
      final day = int.tryParse(dmyMatch.group(1)!);
      final month = int.tryParse(dmyMatch.group(2)!);
      final year = int.tryParse(dmyMatch.group(3)!);
      if (day != null &&
          month != null &&
          year != null &&
          month >= 1 &&
          month <= 12 &&
          day >= 1 &&
          day <= 31 &&
          year >= 2000 &&
          year <= 2100) {
        return '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
      }
    }
    final ymdMatch = RegExp(r'\b(\d{4})-(\d{2})-(\d{2})\b').firstMatch(text);
    if (ymdMatch != null) {
      return ymdMatch.group(0);
    }
    return null;
  }
}
