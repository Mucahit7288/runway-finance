import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ai_vision_service.dart';

/// Ayrıştırılmış Banka SMS Harcama Bilgisi
class ParsedSmsExpense {
  final String bankName;
  final String merchant;
  final double amount;
  final String category;
  final DateTime date;
  final String rawText;
  final String note;

  const ParsedSmsExpense({
    required this.bankName,
    required this.merchant,
    required this.amount,
    required this.category,
    required this.date,
    required this.rawText,
    required this.note,
  });

  Map<String, dynamic> toJson() => {
        'bankName': bankName,
        'merchant': merchant,
        'amount': amount,
        'category': category,
        'date': date.toIso8601String(),
        'rawText': rawText,
        'note': note,
      };

  factory ParsedSmsExpense.fromJson(Map<String, dynamic> json) {
    return ParsedSmsExpense(
      bankName: json['bankName']?.toString() ?? 'Banka',
      merchant: json['merchant']?.toString() ?? 'Harcama',
      amount: (json['amount'] is num) ? (json['amount'] as num).toDouble() : 0.0,
      category: json['category']?.toString() ?? 'Diğer',
      date: json['date'] != null
          ? DateTime.tryParse(json['date'].toString()) ?? DateTime.now()
          : DateTime.now(),
      rawText: json['rawText']?.toString() ?? '',
      note: json['note']?.toString() ?? 'SMS Harcaması',
    );
  }
}

/// Akıllı Türk Banka SMS ve Bildirim Çözümleyici Servis
class SmsExpenseDetector {
  SmsExpenseDetector._();
  static final SmsExpenseDetector instance = SmsExpenseDetector._();

  static const _kDailyProcessedSmsKey = 'processed_sms_daily_v1';
  static const int _kMaxDailyEntries = 200;

  static const List<String> _geminiModels = [
    'gemini-3.8-flash',
    'gemini-3.6-flash',
    'gemini-2.5-flash',
    'gemini-flash-latest',
  ];

  // Bilinen Türk bankaları
  static const List<String> _knownBanks = [
    'Garanti BBVA',
    'QNB Finansbank',
    'Ziraat Bankası',
    'Yapı Kredi',
    'İş Bankası',
    'Kuveyt Türk',
    'Akbank',
    'Ziraat',
    'Garanti',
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

  // Finansal tetikleyici kelimeler ('ile' gibi genel kelimeler çıkarıldı)
  static const List<String> _financialKeywords = [
    'harcama',
    'işlem',
    'islem',
    'çekim',
    'cekim',
    'ödeme',
    'odeme',
    'kartınız',
    'kartiniz',
    'kartıyla',
    'kartiyla',
    'hesabınızdan',
    'hesabinizdan',
    'satış',
    'satis',
    'tutarında',
    'tutarinda',
    'tutar',
    'bakiyeniz',
    'onay',
    '₺',
  ];

  static final RegExp _shortCurrencyOrPosRegex = RegExp(
    r'(?:^|[\s\d.,*])(tl|try|pos)(?:$|[\s.,!?:;/])',
    caseSensitive: false,
  );

  bool _hasFinancialTrigger(String cleanText) {
    final lower = cleanText.toLowerCase();
    for (final kw in _financialKeywords) {
      if (lower.contains(kw)) {
        return true;
      }
    }
    return _shortCurrencyOrPosRegex.hasMatch(cleanText);
  }

  /// Gelen bir metni (SMS/Bildirim/Pano) analiz eder
  Future<ParsedSmsExpense?> parseBankSms(
    String text, {
    String? geminiApiKey,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;

    final lower = clean.toLowerCase();

    // 1. Finansal kelime kontrolü
    if (!_hasFinancialTrigger(clean)) return null;

    // 2. Banka Adı Tespiti
    String detectedBank = 'Banka';
    for (final bank in _knownBanks) {
      if (lower.contains(bank.toLowerCase())) {
        detectedBank = bank;
        break;
      }
    }

    // 3. Tutar Tespiti (Regex)
    double? detectedAmount = _extractAmount(clean);

    // 4. Mağaza / Merchant ve Kategori Tespiti
    final merchantAndCategory = _extractMerchantAndCategory(clean);
    String detectedMerchant = merchantAndCategory['merchant']!;
    String detectedCategory = merchantAndCategory['category']!;

    // 5. Eğer Regex tutar bulamadıysa ve Gemini API anahtarı varsa AI'ya sor
    if ((detectedAmount == null || detectedAmount <= 0) &&
        geminiApiKey != null &&
        geminiApiKey.trim().isNotEmpty) {
      final aiResult = await _parseExpenseWithGemini(clean, geminiApiKey.trim());
      if (aiResult != null) {
        return aiResult;
      }
    }

    if (detectedAmount == null || detectedAmount <= 0) {
      return null;
    }

    return ParsedSmsExpense(
      bankName: detectedBank,
      merchant: detectedMerchant,
      amount: detectedAmount,
      category: detectedCategory,
      date: DateTime.now(),
      rawText: clean,
      note: '$detectedBank - $detectedMerchant (Otomatik SMS)',
    );
  }

  /// Tutar çıkarma mantığı (Türkçe binlik nokta ve ondalık virgül/nokta formatları)
  @visibleForTesting
  double? extractAmountForTest(String text) => _extractAmount(text);

  double? _extractAmount(String text) {
    // Tarih, saat ve maskeli kart numaralarını tutar eşleşmesinden hariç tut
    var sanitized = text;
    sanitized = sanitized.replaceAll(
      RegExp(r'\b\d{1,4}[./-]\d{1,2}[./-]\d{2,4}\b'),
      ' ',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b'),
      ' ',
    );
    sanitized = sanitized.replaceAll(RegExp(r'[*xX]{2,}\s*\d{4}'), ' ');
    sanitized = sanitized.replaceAll(
      RegExp(
        r"\b\d{4}\s*(?:no[.'’\s]{0,2}lu|numaral[ıiİ]|sonu)\b",
        caseSensitive: false,
      ),
      ' ',
    );
    sanitized = sanitized.replaceAll(
      RegExp(
        r'\b(?:sonu|kart(?:[ıiİ]|[ıiİ]m[ıiİ]z|[ıiİ]n[ıiİ]z)?(?:\s*no)?)\s*[:#-]?\s*[*xX#•]*\s*\d{4}\b(?!\s*[.,]\d|\s*(?:(?:TL|TRY)\b|₺))',
        caseSensitive: false,
      ),
      ' ',
    );

    // Örnek: "645,50 TL", "1.250 TL", "1.250,50 TL", "1\u00A0250,50 TL", "320.50 TRY", "₺ 99,90"
    final regexes = [
      RegExp(
        r'(\d{1,3}(?:[.,\u00A0\u202F]\d{3})*(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)\s*(?:TL|TRY|₺)',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:TL|TRY|₺)\s*(\d{1,3}(?:[.,\u00A0\u202F]\d{3})+(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)(?!\d)',
        caseSensitive: false,
      ),
      RegExp(
        r'(\d{1,3}(?:[.,\u00A0\u202F]\d{3})*(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)\s*(?:tutarında|tutarinda|harcama|çekim|cekim|ödeme|odeme)',
        caseSensitive: false,
      ),
    ];

    for (final r in regexes) {
      final match = r.firstMatch(sanitized);
      if (match != null && match.groupCount >= 1) {
        final rawNum = (match.group(1) ?? '').trim();
        final parsed = AiVisionService.instance.parseAmountValue(rawNum);
        if (parsed > 0 && parsed < 10000000) {
          return parsed;
        }
      }
    }
    return null;
  }

  /// Mağaza ve kategori çıkarımı
  Map<String, String> _extractMerchantAndCategory(String text) {
    final lower = text.toLowerCase();

    // Market
    if (lower.contains('migros') || lower.contains('mıgros')) {
      return {'merchant': 'Migros', 'category': 'Market'};
    }
    if (lower.contains('bim ') || lower.contains('bım ') || lower.contains('bim.')) {
      return {'merchant': 'BİM', 'category': 'Market'};
    }
    if (lower.contains('a101')) {
      return {'merchant': 'A101', 'category': 'Market'};
    }
    if (lower.contains('şok') || lower.contains('sok market')) {
      return {'merchant': 'Şok Market', 'category': 'Market'};
    }
    if (lower.contains('carrefour')) {
      return {'merchant': 'CarrefourSA', 'category': 'Market'};
    }
    if (lower.contains('file market') || lower.contains('fıle')) {
      return {'merchant': 'File Market', 'category': 'Market'};
    }
    if (lower.contains('tarım kredi')) {
      return {'merchant': 'Tarım Kredi Koop.', 'category': 'Market'};
    }

    // Yeme-İçme
    if (lower.contains('getir')) {
      return {'merchant': 'Getir', 'category': 'Yemek'};
    }
    if (lower.contains('yemeksepeti')) {
      return {'merchant': 'Yemeksepeti', 'category': 'Yemek'};
    }
    if (lower.contains('trendyol yemek')) {
      return {'merchant': 'Trendyol Yemek', 'category': 'Yemek'};
    }
    if (lower.contains('starbucks')) {
      return {'merchant': 'Starbucks', 'category': 'Yemek'};
    }
    if (lower.contains('mcdonald') || lower.contains('burger king') || lower.contains('popeyes')) {
      return {'merchant': 'Fast Food', 'category': 'Yemek'};
    }
    if (lower.contains('restoran') || lower.contains('cafe') || lower.contains('lokanta')) {
      return {'merchant': 'Kafe / Restoran', 'category': 'Yemek'};
    }

    // Ulaşım / Akaryakıt
    if (lower.contains('shell')) {
      return {'merchant': 'Shell Akaryakıt', 'category': 'Ulaşım'};
    }
    if (lower.contains('opet')) {
      return {'merchant': 'Opet Akaryakıt', 'category': 'Ulaşım'};
    }
    if (lower.contains('petrol ofisi') || lower.contains('po ')) {
      return {'merchant': 'Petrol Ofisi', 'category': 'Ulaşım'};
    }
    if (lower.contains('bp ') || lower.contains('total')) {
      return {'merchant': 'Akaryakıt İstasyonu', 'category': 'Ulaşım'};
    }
    if (lower.contains('uber') || lower.contains('bitaksi') || lower.contains('taksi')) {
      return {'merchant': 'Taksi / Yolculuk', 'category': 'Ulaşım'};
    }
    if (lower.contains('thy') || lower.contains('pegasus') || lower.contains('bilet')) {
      return {'merchant': 'Bilet / Ulaşım', 'category': 'Ulaşım'};
    }

    // Alışveriş / E-Ticaret
    if (lower.contains('trendyol')) {
      return {'merchant': 'Trendyol', 'category': 'Alışveriş'};
    }
    if (lower.contains('hepsiburada')) {
      return {'merchant': 'Hepsiburada', 'category': 'Alışveriş'};
    }
    if (lower.contains('amazon')) {
      return {'merchant': 'Amazon', 'category': 'Alışveriş'};
    }
    if (lower.contains('zara') || lower.contains('h&m') || lower.contains('boyner') || lower.contains('lcw')) {
      return {'merchant': 'Giyim Mağazası', 'category': 'Alışveriş'};
    }
    if (lower.contains('teknosa') || lower.contains('mediamarkt') || lower.contains('vatan')) {
      return {'merchant': 'Elektronik Mağazası', 'category': 'Alışveriş'};
    }

    // Fatura
    if (lower.contains('turkcell') || lower.contains('vodafone') || lower.contains('türk telekom')) {
      return {'merchant': 'GSM / İletişim', 'category': 'Fatura'};
    }
    if (lower.contains('enerjisa') || lower.contains('ck boğaziçi') || lower.contains('elektrik')) {
      return {'merchant': 'Elektrik Faturası', 'category': 'Fatura'};
    }
    if (lower.contains('igdaş') || lower.contains('doğalgaz')) {
      return {'merchant': 'Doğalgaz Faturası', 'category': 'Fatura'};
    }
    if (lower.contains('iski') || lower.contains('su faturası')) {
      return {'merchant': 'Su Faturası', 'category': 'Fatura'};
    }
    if (lower.contains('netflix') || lower.contains('spotify') || lower.contains('youtube')) {
      return {'merchant': 'Dijital Abonelik', 'category': 'Abonelik'};
    }

    // Genel cümlenin içinden harcama yeri kalıbını çekmeye çalış
    final match = RegExp(
      r'(?:ile|kartınızla|kartınız ile)\s+([A-ZÇĞİÖŞÜa-zçğıöşü0-9\s\.\-]{3,35})\s+(?:işyerinden|mağazasından|harcama)',
    ).firstMatch(text);
    if (match != null && match.groupCount >= 1) {
      final extracted = match.group(1)?.trim();
      if (extracted != null && extracted.isNotEmpty && extracted.length > 2) {
        return {'merchant': extracted, 'category': 'Alışveriş'};
      }
    }

    return {'merchant': 'Banka Harcaması', 'category': 'Diğer'};
  }

  /// Gemini AI ile metin analizi (Fallback)
  Future<ParsedSmsExpense?> _parseExpenseWithGemini(String text, String apiKey) async {
    final prompt = '''
Aşağıdaki banka SMS metnini analiz et ve JSON nesnesi olarak döndür:
"$text"

Şu alanları çıkar:
- "bankName": Banka adı (örn: Akbank, Ziraat, Garanti)
- "merchant": Harcama yapılan mağaza veya yer
- "amount": Sayısal harcama tutarı (float, sembolsüz)
- "category": Uygun kategori ("Market", "Yemek", "Ulaşım", "Alışveriş", "Fatura", "Diğer")

ÖNEMLİ: Yalnızca saf JSON nesnesi döndür:
{"bankName": "...", "merchant": "...", "amount": 0.0, "category": "..."}
''';

    for (final modelName in _geminiModels) {
      try {
        final model = GenerativeModel(
          model: modelName,
          apiKey: apiKey,
          generationConfig: GenerationConfig(
            responseMimeType: 'application/json',
            temperature: 0.1,
          ),
        );

        final res = await model.generateContent([Content.text(prompt)]);
        final resText = res.text?.trim() ?? '';
        if (resText.isEmpty) continue;

        final cleanJson =
            resText.replaceAll('```json', '').replaceAll('```', '').trim();
        final data = jsonDecode(cleanJson) as Map<String, dynamic>;

        final amount = AiVisionService.instance.parseAmountValue(data['amount']);
        if (amount <= 0) continue;

        return ParsedSmsExpense(
          bankName: data['bankName']?.toString() ?? 'Banka',
          merchant: data['merchant']?.toString() ?? 'Harcama',
          amount: amount,
          category: data['category']?.toString() ?? 'Diğer',
          date: DateTime.now(),
          rawText: text,
          note:
              '${data['bankName'] ?? 'Banka'} - ${data['merchant'] ?? 'Harcama'} (AI SMS)',
        );
      } catch (e) {
        debugPrint('SmsExpenseDetector model $modelName başarısız: $e');
      }
    }
    return null;
  }

  // ── Günlük Deterministik FNV-1a Tekilleştirme ─────────────

  String _normalizeForFingerprint(String text) {
    return text.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  }

  /// Metin için deterministik 64-bit FNV-1a hex parmak izi üretir (yeniden başlatmalarda kararlıdır).
  @visibleForTesting
  String computeFingerprint(String text) {
    final normalized = _normalizeForFingerprint(text);
    final bytes = utf8.encode(normalized);
    BigInt hash = BigInt.parse('cbf29ce484222325', radix: 16);
    final prime = BigInt.parse('100000001b3', radix: 16);
    final mask = BigInt.parse('ffffffffffffffff', radix: 16);

    for (final b in bytes) {
      hash = (hash ^ BigInt.from(b)) & mask;
      hash = (hash * prime) & mask;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  String _datePrefix([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Mesajın bugün içinde otomatik SMS/bildirim akışında işlenip işlenmediğini kontrol eder.
  /// Önceki günlere ait eski kayıtları otomatik olarak temizler.
  Future<bool> isProcessedToday(String text, {DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_kDailyProcessedSmsKey) ?? [];
    final today = _datePrefix(now);

    final todayOnly = rawList
        .where((entry) => entry.startsWith('$today|'))
        .toList();
    if (todayOnly.length != rawList.length) {
      await prefs.setStringList(_kDailyProcessedSmsKey, todayOnly);
    }

    final key = '$today|${computeFingerprint(text)}';
    return todayOnly.contains(key);
  }

  /// Mesajı yalnızca bugün için işlenmiş olarak işaretler.
  /// [isSimulation] true ise kalıcı kayda yazılmaz (test/simülasyonlar engellenmez).
  Future<void> markProcessedToday(
    String text, {
    bool isSimulation = false,
    DateTime? now,
  }) async {
    if (isSimulation) return;
    final clean = text.trim();
    if (clean.isEmpty) return;

    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_kDailyProcessedSmsKey) ?? [];
    final today = _datePrefix(now);

    final todayOnly = rawList
        .where((entry) => entry.startsWith('$today|'))
        .toList();

    final key = '$today|${computeFingerprint(clean)}';
    if (!todayOnly.contains(key)) {
      todayOnly.add(key);
      if (todayOnly.length > _kMaxDailyEntries) {
        todayOnly.removeRange(0, todayOnly.length - _kMaxDailyEntries);
      }
      await prefs.setStringList(_kDailyProcessedSmsKey, todayOnly);
    } else if (todayOnly.length != rawList.length) {
      await prefs.setStringList(_kDailyProcessedSmsKey, todayOnly);
    }
  }

  /// Geriye dönük uyumluluk sarmalayıcısı — günlük kapsamlı kontrol yapar.
  Future<bool> isSmsIgnoredOrProcessed(String text) => isProcessedToday(text);

  /// Geriye dönük uyumluluk sarmalayıcısı — günlük kapsamlı işaretleme yapar.
  Future<void> markSmsAsProcessed(
    String text, {
    bool isSimulation = false,
  }) =>
      markProcessedToday(text, isSimulation: isSimulation);
}
