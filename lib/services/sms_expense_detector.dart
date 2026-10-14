import 'dart:convert';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static const _kIgnoredSmsKey = 'ignored_sms_fingerprints';

  // Bilinen Türk bankaları
  static const List<String> _knownBanks = [
    'Akbank',
    'Ziraat',
    'Garanti',
    'Garanti BBVA',
    'Enpara',
    'Yapı Kredi',
    'İş Bankası',
    'Kuveyt Türk',
    'QNB',
    'QNB Finansbank',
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

  // Finansal tetikleyici kelimeler
  static const List<String> _financialKeywords = [
    'harcama',
    'işlem',
    'tl',
    'try',
    'çekim',
    'ödeme',
    'ile',
    'kartınız',
    'hesabınızdan',
    'pos',
    'satış',
    'tutarında',
    'bakiyeniz',
  ];

  /// Gelen bir metni (SMS/Bildirim/Pano) analiz eder
  Future<ParsedSmsExpense?> parseBankSms(
    String text, {
    String? geminiApiKey,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;

    final lower = clean.toLowerCase();

    // 1. Finansal kelime kontrolü
    bool hasFinancialKeyword = false;
    for (final kw in _financialKeywords) {
      if (lower.contains(kw)) {
        hasFinancialKeyword = true;
        break;
      }
    }
    if (!hasFinancialKeyword) return null;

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

    // 5. Eğer Regex tutar veya mağaza bulamadıysa ve Gemini API anahtarı varsa AI'ya sor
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

  /// Tutar çıkarma mantığı (Türkçe ve genel formatlar)
  double? _extractAmount(String text) {
    // Örnek: "645,50 TL", "1.250,50 TL", "450 TL", "320.50 TRY", "TL 450.00"
    final regexes = [
      RegExp(r'(\d+(?:[.,]\d{3})*(?:[.,]\d{1,2})?)\s*(?:TL|TRY|₺)', caseSensitive: false),
      RegExp(r'(?:TL|TRY|₺)\s*(\d+(?:[.,]\d{3})*(?:[.,]\d{1,2})?)', caseSensitive: false),
      RegExp(r'(\d+(?:[.,]\d{1,2}))\s*(?:TL|TRY|₺)', caseSensitive: false),
      RegExp(r'(\d+)\s*(?:TL|TRY|₺)', caseSensitive: false),
    ];

    for (final r in regexes) {
      final match = r.firstMatch(text);
      if (match != null && match.groupCount >= 1) {
        var rawNum = match.group(1) ?? '';
        rawNum = rawNum.trim();
        // Türkçe sayı formatını dönüştür (1.250,50 -> 1250.50)
        if (rawNum.contains(',') && rawNum.contains('.')) {
          rawNum = rawNum.replaceAll('.', '').replaceAll(',', '.');
        } else if (rawNum.contains(',')) {
          rawNum = rawNum.replaceAll(',', '.');
        }
        final parsed = double.tryParse(rawNum);
        if (parsed != null && parsed > 0) {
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
    // Örnek: "... MİGROS TİCARET A.Ş. işyerinden ..."
    final match = RegExp(r'(?:ile|kartınızla|kartınız ile)\s+([A-ZÇĞİÖŞÜa-zçğıöşü0-9\s\.\-]{3,35})\s+(?:işyerinden|mağazasından|harcama)').firstMatch(text);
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
    try {
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: apiKey,
        generationConfig: GenerationConfig(
          responseMimeType: 'application/json',
          temperature: 0.1,
        ),
      );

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

      final res = await model.generateContent([Content.text(prompt)]);
      final resText = res.text?.trim() ?? '';
      if (resText.isEmpty) return null;

      final cleanJson = resText.replaceAll('```json', '').replaceAll('```', '').trim();
      final data = jsonDecode(cleanJson) as Map<String, dynamic>;

      final amount = (data['amount'] is num) ? (data['amount'] as num).toDouble() : 0.0;
      if (amount <= 0) return null;

      return ParsedSmsExpense(
        bankName: data['bankName']?.toString() ?? 'Banka',
        merchant: data['merchant']?.toString() ?? 'Harcama',
        amount: amount,
        category: data['category']?.toString() ?? 'Diğer',
        date: DateTime.now(),
        rawText: text,
        note: '${data['bankName'] ?? 'Banka'} - ${data['merchant'] ?? 'Harcama'} (AI SMS)',
      );
    } catch (_) {
      return null;
    }
  }

  /// Mesajın daha önce yoksayılıp yoksayılmadığını kontrol eder
  Future<bool> isSmsIgnoredOrProcessed(String text) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kIgnoredSmsKey) ?? [];
    final hash = text.hashCode.toString();
    return list.contains(hash);
  }

  /// Mesajı işlenmiş veya yoksayılmış olarak işaretler
  Future<void> markSmsAsProcessed(String text) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kIgnoredSmsKey) ?? [];
    final hash = text.hashCode.toString();
    if (!list.contains(hash)) {
      list.add(hash);
      // Son 100 kaydı tut
      if (list.length > 100) list.removeAt(0);
      await prefs.setStringList(_kIgnoredSmsKey, list);
    }
  }
}
