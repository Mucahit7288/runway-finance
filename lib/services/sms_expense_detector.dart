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
  final bool isIncome;
  final bool isRefund;
  final String? installmentInfo;
  final String transactionKind;

  const ParsedSmsExpense({
    required this.bankName,
    required this.merchant,
    required this.amount,
    required this.category,
    required this.date,
    required this.rawText,
    required this.note,
    this.isIncome = false,
    this.isRefund = false,
    this.installmentInfo,
    this.transactionKind = 'expense',
  });

  Map<String, dynamic> toJson() => {
        'bankName': bankName,
        'merchant': merchant,
        'amount': amount,
        'category': category,
        'date': date.toIso8601String(),
        'rawText': rawText,
        'note': note,
        'isIncome': isIncome,
        'isRefund': isRefund,
        'installmentInfo': installmentInfo,
        'transactionKind': transactionKind,
      };

  factory ParsedSmsExpense.fromJson(Map<String, dynamic> json) {
    const validKinds = {
      'expense',
      'installment',
      'refund',
      'transfer_out',
      'transfer_in',
    };
    final rawKind = json['transactionKind']?.toString();
    final kind = (rawKind != null && validKinds.contains(rawKind))
        ? rawKind
        : 'expense';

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
      isIncome: json['isIncome'] is bool ? json['isIncome'] as bool : false,
      isRefund: json['isRefund'] is bool ? json['isRefund'] as bool : false,
      installmentInfo: json['installmentInfo']?.toString(),
      transactionKind: kind,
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

  // Banka kalıpları: (Kanonik Banka Adı, eşleştirilecek ASCII-katlanmış Regex)
  static final List<({String name, RegExp pattern})> _bankPatterns = [
    (
      name: 'Garanti BBVA',
      pattern: RegExp(r'\bgaranti\s*bbva\b|\bgarantibbva\b|\bgaranti\s+bankasi\b|\bgaranti\b'),
    ),
    (
      name: 'QNB Finansbank',
      pattern: RegExp(r'\bqnb\s*finansbank\b|\bqnb\s*bank\b|\bfinansbank\b|\bcardfinans\b|\bqnb\b'),
    ),
    (
      name: 'Ziraat Bankası',
      pattern: RegExp(r'\bziraat\s+bankasi\b|\bziraat\s+katilim\b|\bziraat\s+mobil\b|\bziraat\b|\bbankkart\b'),
    ),
    (
      name: 'Yapı Kredi',
      pattern: RegExp(r'\byapi\s*kredi\b|\byapi\s+ve\s+kredi\b|\bworldcard\b'),
    ),
    (
      name: 'İş Bankası',
      pattern: RegExp(r'\bturkiye\s+is\s+bankasi\b|\bis\s+bankasi\b|\bisbankasi\b|\bisbank\b|\biscep\b|\bmaximum\s+kart\b'),
    ),
    (
      name: 'Kuveyt Türk',
      pattern: RegExp(r'\bkuveyt\s*turk\b|\bsaglam\s+kart\b'),
    ),
    (
      name: 'Akbank',
      pattern: RegExp(r'\bakbank\b|\baxess\b'),
    ),
    (
      name: 'Enpara',
      pattern: RegExp(r'\benpara(?:\.com)?\b'),
    ),
    (
      name: 'Papara',
      pattern: RegExp(r'\bpapara\b'),
    ),
    (
      name: 'VakıfBank',
      pattern: RegExp(r'\bvakif\s*bank\b|\bvakif\s+katilim\b|\bvakiflar\s+bankasi\b'),
    ),
    (
      name: 'Halkbank',
      pattern: RegExp(r'\bhalk\s*bankasi\b|\bhalk\s*bank\b|\bparaf\b'),
    ),
    (
      name: 'DenizBank',
      pattern: RegExp(r'\bdeniz\s*bank\b'),
    ),
    (
      name: 'TEB',
      pattern: RegExp(r'\bcepteteb\b|\bturk\s+ekonomi\s+bankasi\b|\bteb\b'),
    ),
    (
      name: 'Tosla',
      pattern: RegExp(r'\btosla\b'),
    ),
    (
      name: 'İNG',
      pattern: RegExp(r'\bing\s*bank\b|\bingbank\b|\bing\b'),
    ),
    (
      name: 'Fibabanka',
      pattern: RegExp(r'\bfibabanka\b'),
    ),
    (
      name: 'Albaraka',
      pattern: RegExp(r'\balbaraka\b'),
    ),
    (
      name: 'Hayhay',
      pattern: RegExp(r'\bhayhay\b'),
    ),
  ];

  // Finansal tetikleyici kelimeler (ASCII-katlanmış metin üzerinde kontrol edilir)
  static const List<String> _financialKeywordsAscii = [
    'harcama',
    'islem',
    'cekim',
    'odeme',
    'kartiniz',
    'kartiyla',
    'kartiniza',
    'hesabinizdan',
    'hesabiniza',
    'satis',
    'tutarinda',
    'tutar',
    'bakiyeniz',
    'onay',
    'taksit',
    'iade',
    'iptal',
    'geri odeme',
    'eft',
    'havale',
    'para transferi',
    'gonderildi',
    'aktarildi',
    'yatti',
    'yatirildi',
    'alisveris',
    'cuzdan',
  ];

  static final RegExp _shortCurrencyOrPosRegex = RegExp(
    r'(?:^|[\s\d.,*])(tl|try|pos|fast)(?:$|[\s.,!?:;/])',
    caseSensitive: false,
  );

  // OTP / doğrulama kodu / promosyon / başarısız işlem filtreleri (ASCII-katlanmış)
  static final List<RegExp> _otpAndNonTransactionPatterns = [
    RegExp(r'\bdogrulama\s+kod\w*\b'),
    RegExp(r'\btek\s+kullanimlik\b'),
    RegExp(r'\bguvenlik\s+(?:kod\w*|sifre\w*)\b'),
    RegExp(r'\bonay\s+(?:kod\w*|sifre\w*)\b'),
    RegExp(r'\b(?:islem|giris|sms)\s+(?:kod\w*|sifre\w*)\b'),
    RegExp(r'\bgecici\s+sifre\w*\b'),
    RegExp(r'\b(?:sifre|kod)(?:niz|n)?\s*:\s*\d{4,8}\b'),
    RegExp(r'\bkimseyle\s+paylasmayin\w*\b'),
    RegExp(r'\bgecerlilik\s+suresi\b'),
    RegExp(r'\b3d[\s-]?secure\b.*\b(?:sifre\w*|kod\w*|dogrulama|onay)\b'),
    RegExp(r'\b(?:sifre\w*|kod\w*|dogrulama)\b.*\b3d[\s-]?secure\b'),
    RegExp(r'\botp\b'),
    // Promosyon / kampanya / spam
    RegExp(r'\bkampanya\w*\b'),
    RegExp(r'\bfirsat\w*\b'),
    RegExp(r'\bmujde\b'),
    RegExp(r'\bcekilis\w*\b'),
    RegExp(r'\bkazanin\b|\bkazanabilirsiniz\b|\bkazanma\b'),
    RegExp(r'\bbasvurun\b|\bhemen\s+basvur\w*\b'),
    RegExp(r'\bindirim\s+kodu\b|\bkupon\s+kodu\b|\bhediye\s+ceki\b'),
    RegExp(r'\bfaizsiz\s+kredi\b|\bkredi\s+teklif\w*\b'),
    RegExp(r'\bharcamaniza\b.*\b(?:bonus|puan|chip|iade|hediye|indirim)\b'),
    RegExp(r"\b\d+\s*(?:tl|try|ay)?(?:'?[ae])?\s*varan\s+(?:kredi|taksit|indirim|bonus|puan|iade|hediye)\b"),
    // Başarısız / yetersiz bakiye / ekstre hatırlatma
    RegExp(r'\byetersiz\s+bakiye\b|\bbakiye\s+yetersiz\b|\byetersiz\s+limit\b|\blimit\s+yetersiz\b'),
    RegExp(r'\bgerceklestirilemedi\b|\bonaylanmadi\b|\breddedildi\b|\bbasarisiz\b|\byapilamadi\b'),
    RegExp(r'\bekstreniz\s+kesilmistir\b'),
  ];

  static final RegExp _statementReminderRegex = RegExp(
    r'\bson\s+odeme\s+tarihi\b.*\basgari\b|\basgari\b.*\bson\s+odeme\s+tarihi\b',
  );
  static final RegExp _completedPaymentRegex = RegExp(
    r'\b(?:odendi|tahsil\s+edildi|odeme\s+yapildi|odemeniz\s+alinmistir)\b',
  );

  /// Türkçe İ/I/ı büyük-küçük harf farkını normalize eder (birleşik nokta \u0307 temizlenir)
  String _normalizeTurkishLower(String text) {
    return text
        .replaceAll('\u0130', 'i')
        .toLowerCase()
        .replaceAll('\u0307', '');
  }

  /// Türkçe karakterleri ASCII karşılıklarına katlar (eşleştirme dayanıklılığı için)
  String _foldToAscii(String turkishLower) {
    return turkishLower
        .replaceAll('ı', 'i')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }

  bool _isNonTransactionOrSpam(String asciiFolded) {
    for (final pattern in _otpAndNonTransactionPatterns) {
      if (pattern.hasMatch(asciiFolded)) {
        return true;
      }
    }
    if (_statementReminderRegex.hasMatch(asciiFolded) &&
        !_completedPaymentRegex.hasMatch(asciiFolded)) {
      return true;
    }
    return false;
  }

  bool _hasFinancialTrigger(String cleanText, String asciiFolded) {
    if (cleanText.contains('₺')) return true;
    for (final kw in _financialKeywordsAscii) {
      if (asciiFolded.contains(kw)) {
        return true;
      }
    }
    return _shortCurrencyOrPosRegex.hasMatch(asciiFolded);
  }

  String _detectBankName(String asciiFolded) {
    String bestBank = 'Banka';
    int bestIndex = 1 << 30;
    int bestLength = 0;

    for (final entry in _bankPatterns) {
      final match = entry.pattern.firstMatch(asciiFolded);
      if (match != null) {
        final idx = match.start;
        final len = match.end - match.start;
        if (idx < bestIndex || (idx == bestIndex && len > bestLength)) {
          bestIndex = idx;
          bestLength = len;
          bestBank = entry.name;
        }
      }
    }
    return bestBank;
  }

  String? _extractInstallmentInfo(String asciiFolded) {
    // Örn: "2/6 taksit", "2 / 6. taksit"
    final fractionMatch = RegExp(
      r'\b(\d{1,2})\s*/\s*(\d{1,2})\s*\.?\s*taksit\b',
    ).firstMatch(asciiFolded);
    if (fractionMatch != null) {
      return '${fractionMatch.group(1)}/${fractionMatch.group(2)} Taksit';
    }

    // Örn: "3 taksit", "6 taksitli", "12 ay taksit"
    final countMatch = RegExp(
      r'\b(\d{1,2})\s*(?:ay\s*)?taksit(?:li)?\b',
    ).firstMatch(asciiFolded);
    if (countMatch != null) {
      final count = int.tryParse(countMatch.group(1) ?? '');
      if (count != null && count >= 2 && count <= 60) {
        return '$count Taksit';
      }
    }

    // Örn: "taksit sayisi: 6", "taksit: 3"
    final labeledMatch = RegExp(
      r'\btaksit(?:\s+sayisi)?\s*[:=]\s*(\d{1,2})\b',
    ).firstMatch(asciiFolded);
    if (labeledMatch != null) {
      final count = int.tryParse(labeledMatch.group(1) ?? '');
      if (count != null && count >= 2 && count <= 60) {
        return '$count Taksit';
      }
    }

    // Örn: "2. taksit"
    final ordinalMatch = RegExp(
      r'\b(\d{1,2})\.\s*taksit\b',
    ).firstMatch(asciiFolded);
    if (ordinalMatch != null) {
      return '${ordinalMatch.group(1)}. Taksit';
    }

    if (RegExp(r'\btaksit\s+tutari\b|\btaksitli\b').hasMatch(asciiFolded)) {
      return 'Taksitli';
    }

    return null;
  }

  ({
    String transactionKind,
    bool isIncome,
    bool isRefund,
    String? installmentInfo,
  }) _classifyTransaction(String asciiFolded) {
    // 1. İade / İptal kontrolü (en yüksek öncelik)
    final hasRefundKeyword = RegExp(
      r'\b(?:iade|iadesi|iadedir|geri\s+odeme|geri\s+odendi)\b|'
      r'\b(?:hesabiniza|kartiniza|cuzdaniniza)\s+iade\b|'
      r'\biptal\s+(?:edil\w*|islem\w*)\b|'
      r'\b(?:islem\w*|alisveris\w*|satis\w*|siparis\w*)\s+iptal\b',
    ).hasMatch(asciiFolded);

    if (hasRefundKeyword) {
      return (
        transactionKind: 'refund',
        isIncome: true,
        isRefund: true,
        installmentInfo: null,
      );
    }

    // 2. FAST / EFT / Havale transfer kontrolü ("fast food" hariç)
    final hasFastTransfer =
        RegExp(r'\bfast\b(?!\s+food\b)').hasMatch(asciiFolded) &&
            RegExp(
              r'\b(?:gelen|giden|ile|transfer\w*|gonder\w*|aktar\w*|geldi|yatti|hesab\w*|cikis\w*|alici|gonderen|odeme)\b',
            ).hasMatch(asciiFolded);
    final hasEftOrHavale =
        RegExp(r'\b(?:eft|havale|para\s+transferi)\b').hasMatch(asciiFolded);
    final hasGenericAccountTransfer = RegExp(
      r'\b(?:hesabiniza|cuzdaniniza)\b.*\b(?:geldi|yatti|yatirildi|aktarildi|yuklendi)\b|'
      r'\bhesabinizdan\b.*\b(?:gonderildi|aktarildi|cikisi)\b|'
      r'\bpara\s+gonder\w*\b|'
      r'\b(?:gonderildi|gonderdiniz)\b(?!.*\b(?:kargo|siparis)\b)',
    ).hasMatch(asciiFolded);

    if (hasFastTransfer || hasEftOrHavale || hasGenericAccountTransfer) {
      final isIncoming = RegExp(
        r'\bgelen\s+(?:fast|eft|havale|transfer)\b|'
        r'\b(?:hesabiniza|hesabina|cuzdaniniza)\b|'
        r'\b(?:geldi|yatti|yatirildi|alindi|gonderen)\b',
      ).hasMatch(asciiFolded);

      final isOutgoing = RegExp(
        r'\bgiden\s+(?:fast|eft|havale|transfer)\b|'
        r'\b(?:eft|havale|fast)\s+cikis\w*\b|'
        r'\b(?:hesabinizdan|gonderildi|gonderdiniz|gonderim|gonderilen|cikisi|alici)\b',
      ).hasMatch(asciiFolded);

      if (isIncoming && !isOutgoing) {
        return (
          transactionKind: 'transfer_in',
          isIncome: true,
          isRefund: false,
          installmentInfo: null,
        );
      }
      if (isOutgoing) {
        return (
          transactionKind: 'transfer_out',
          isIncome: false,
          isRefund: false,
          installmentInfo: null,
        );
      }
      // Yalnızca "aktarıldı" ve "hesabınıza" belirsizse veya alıcı yönlüyse
      if (asciiFolded.contains('aktarildi') &&
          !asciiFolded.contains('hesabinizdan')) {
        return (
          transactionKind: 'transfer_in',
          isIncome: true,
          isRefund: false,
          installmentInfo: null,
        );
      }
      return (
        transactionKind: 'transfer_out',
        isIncome: false,
        isRefund: false,
        installmentInfo: null,
      );
    }

    // 3. Taksitli alışveriş kontrolü
    final installmentInfo = _extractInstallmentInfo(asciiFolded);
    if (installmentInfo != null) {
      return (
        transactionKind: 'installment',
        isIncome: false,
        isRefund: false,
        installmentInfo: installmentInfo,
      );
    }

    // 4. Standart tek çekim harcama
    return (
      transactionKind: 'expense',
      isIncome: false,
      isRefund: false,
      installmentInfo: null,
    );
  }

  /// Gelen bir metni (SMS/Bildirim/Pano) analiz eder
  Future<ParsedSmsExpense?> parseBankSms(
    String text, {
    String? geminiApiKey,
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return null;

    final turkishLower = _normalizeTurkishLower(clean);
    final asciiFolded = _foldToAscii(turkishLower);

    // 0. OTP / Doğrulama kodu / Kampanya / Başarısız işlem reddi
    if (_isNonTransactionOrSpam(asciiFolded)) return null;

    // 1. Finansal kelime kontrolü
    if (!_hasFinancialTrigger(clean, asciiFolded)) return null;

    // 2. Banka Adı Tespiti
    final detectedBank = _detectBankName(asciiFolded);

    // 3. İşlem Sınıflandırması (Harcama / Taksit / İade / FAST-EFT-Havale)
    final classification = _classifyTransaction(asciiFolded);

    // 4. Tutar Tespiti (Regex)
    final double? detectedAmount = _extractAmount(clean);

    // 5. Mağaza / Merchant ve Kategori Tespiti
    final merchantAndCategory = _extractMerchantAndCategory(
      clean,
      turkishLower,
      asciiFolded,
      transactionKind: classification.transactionKind,
    );
    final String detectedMerchant = merchantAndCategory['merchant']!;
    final String detectedCategory = merchantAndCategory['category']!;

    // 6. Eğer Regex tutar bulamadıysa ve Gemini API anahtarı varsa AI'ya sor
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

    final noteSuffix = switch (classification.transactionKind) {
      'installment' => ' (${classification.installmentInfo}) (Otomatik SMS)',
      'refund' => ' (İade) (Otomatik SMS)',
      'transfer_in' => ' (Gelen Transfer) (Otomatik SMS)',
      'transfer_out' => ' (Giden Transfer) (Otomatik SMS)',
      _ => ' (Otomatik SMS)',
    };

    return ParsedSmsExpense(
      bankName: detectedBank,
      merchant: detectedMerchant,
      amount: detectedAmount,
      category: detectedCategory,
      date: DateTime.now(),
      rawText: clean,
      note: '$detectedBank - $detectedMerchant$noteSuffix',
      isIncome: classification.isIncome,
      isRefund: classification.isRefund,
      installmentInfo: classification.installmentInfo,
      transactionKind: classification.transactionKind,
    );
  }

  /// Tutar çıkarma mantığı (Türkçe binlik nokta ve ondalık virgül/nokta formatları)
  @visibleForTesting
  double? extractAmountForTest(String text) => _extractAmount(text);

  double? _extractAmount(String text) {
    // Tarih, saat, IBAN ve maskeli kart numaralarını tutar eşleşmesinden hariç tut
    var sanitized = text;
    sanitized = sanitized.replaceAll(
      RegExp(r'\b\d{1,4}[./-]\d{1,2}[./-]\d{2,4}\b'),
      ' ',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b'),
      ' ',
    );
    sanitized = sanitized.replaceAll(
      RegExp(r'\bTR\d{2}(?:\s*\d{4}){5}\s*\d{2}\b', caseSensitive: false),
      ' ',
    );
    sanitized = sanitized.replaceAll(RegExp(r'\b\d{4,6}[*xX•]{2,}\d{4}\b'), ' ');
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
  Map<String, String> _extractMerchantAndCategory(
    String text,
    String turkishLower,
    String asciiFolded, {
    String transactionKind = 'expense',
  }) {
    // Market
    if (asciiFolded.contains('migros')) {
      return {'merchant': 'Migros', 'category': 'Market'};
    }
    if (RegExp(r'\bbim\b').hasMatch(asciiFolded)) {
      return {'merchant': 'BİM', 'category': 'Market'};
    }
    if (asciiFolded.contains('a101')) {
      return {'merchant': 'A101', 'category': 'Market'};
    }
    if (RegExp(r'\bşok\b').hasMatch(turkishLower) ||
        asciiFolded.contains('sok market')) {
      return {'merchant': 'Şok Market', 'category': 'Market'};
    }
    if (asciiFolded.contains('carrefour')) {
      return {'merchant': 'CarrefourSA', 'category': 'Market'};
    }
    if (asciiFolded.contains('file market') ||
        RegExp(r'\bfile\b').hasMatch(asciiFolded)) {
      return {'merchant': 'File Market', 'category': 'Market'};
    }
    if (asciiFolded.contains('tarim kredi')) {
      return {'merchant': 'Tarım Kredi Koop.', 'category': 'Market'};
    }

    // Yeme-İçme
    if (asciiFolded.contains('trendyol yemek')) {
      return {'merchant': 'Trendyol Yemek', 'category': 'Yemek'};
    }
    if (asciiFolded.contains('getir')) {
      return {'merchant': 'Getir', 'category': 'Yemek'};
    }
    if (asciiFolded.contains('yemeksepeti')) {
      return {'merchant': 'Yemeksepeti', 'category': 'Yemek'};
    }
    if (asciiFolded.contains('starbucks')) {
      return {'merchant': 'Starbucks', 'category': 'Yemek'};
    }
    if (asciiFolded.contains('mcdonald') ||
        asciiFolded.contains('burger king') ||
        asciiFolded.contains('popeyes')) {
      return {'merchant': 'Fast Food', 'category': 'Yemek'};
    }
    if (asciiFolded.contains('restoran') ||
        asciiFolded.contains('cafe') ||
        asciiFolded.contains('lokanta') ||
        asciiFolded.contains('kahve dunyasi')) {
      return {'merchant': 'Kafe / Restoran', 'category': 'Yemek'};
    }

    // Ulaşım / Akaryakıt
    if (RegExp(r'\bshell\b').hasMatch(asciiFolded)) {
      return {'merchant': 'Shell Akaryakıt', 'category': 'Ulaşım'};
    }
    if (RegExp(r'\bopet\b').hasMatch(asciiFolded)) {
      return {'merchant': 'Opet Akaryakıt', 'category': 'Ulaşım'};
    }
    if (asciiFolded.contains('petrol ofisi') ||
        RegExp(r'\bpo\b').hasMatch(asciiFolded)) {
      return {'merchant': 'Petrol Ofisi', 'category': 'Ulaşım'};
    }
    if (RegExp(r'\bbp\b|\btotal\b').hasMatch(asciiFolded)) {
      return {'merchant': 'Akaryakıt İstasyonu', 'category': 'Ulaşım'};
    }
    if (RegExp(r'\buber\b|\bbitaksi\b|\btaksi\b').hasMatch(asciiFolded)) {
      return {'merchant': 'Taksi / Yolculuk', 'category': 'Ulaşım'};
    }
    if (RegExp(r'\bthy\b|\bturk hava yollari\b|\bpegasus\b|\bbilet\w*\b')
        .hasMatch(asciiFolded)) {
      return {'merchant': 'Bilet / Ulaşım', 'category': 'Ulaşım'};
    }

    // Alışveriş / E-Ticaret
    if (asciiFolded.contains('trendyol')) {
      return {'merchant': 'Trendyol', 'category': 'Alışveriş'};
    }
    if (asciiFolded.contains('hepsiburada')) {
      return {'merchant': 'Hepsiburada', 'category': 'Alışveriş'};
    }
    if (RegExp(r'\bamazon\b').hasMatch(asciiFolded)) {
      return {'merchant': 'Amazon', 'category': 'Alışveriş'};
    }
    if (RegExp(r'\bn11\b').hasMatch(asciiFolded) ||
        asciiFolded.contains('ciceksepeti')) {
      return {'merchant': 'E-Ticaret', 'category': 'Alışveriş'};
    }
    if (RegExp(r'\bzara\b|\bh&m\b|\bboyner\b|\blcw\b|\blc\s*waikiki\b')
        .hasMatch(asciiFolded)) {
      return {'merchant': 'Giyim Mağazası', 'category': 'Alışveriş'};
    }
    if (RegExp(r'\bteknosa\b|\bmediamarkt\b|\bmedia\s*markt\b|\bvatan\b')
        .hasMatch(asciiFolded)) {
      return {'merchant': 'Elektronik Mağazası', 'category': 'Alışveriş'};
    }

    // Fatura & Abonelik
    if (asciiFolded.contains('turkcell') ||
        asciiFolded.contains('vodafone') ||
        asciiFolded.contains('turk telekom')) {
      return {'merchant': 'GSM / İletişim', 'category': 'Fatura'};
    }
    if (asciiFolded.contains('enerjisa') ||
        asciiFolded.contains('ck bogazici') ||
        asciiFolded.contains('elektrik')) {
      return {'merchant': 'Elektrik Faturası', 'category': 'Fatura'};
    }
    if (asciiFolded.contains('igdas') || asciiFolded.contains('dogalgaz')) {
      return {'merchant': 'Doğalgaz Faturası', 'category': 'Fatura'};
    }
    if (RegExp(r'\biski\b').hasMatch(asciiFolded) ||
        asciiFolded.contains('su faturasi')) {
      return {'merchant': 'Su Faturası', 'category': 'Fatura'};
    }
    if (RegExp(r'\bnetflix\b|\bspotify\b|\byoutube\b|\bapple\b|\bexxen\b|\bblutv\b')
        .hasMatch(asciiFolded)) {
      return {'merchant': 'Dijital Abonelik', 'category': 'Abonelik'};
    }

    // Transfer yönü için gönderici / alıcı adı çıkarma
    if (transactionKind == 'transfer_in') {
      final senderMatch = RegExp(
        r'(?:Gönderen|Gonderen)\s*:\s*([A-ZÇĞİÖŞÜa-zçğıöşü\.\-\s]{2,35}?)(?=\s*(?:,|;|\n|:|\badına\b|\badina\b|\bhesabından\b|\bhesabindan\b|\btarafından\b|\btarafindan\b|\bTutar\b|\bIBAN\b|\bAçıklama\b|\bAciklama\b|\d[\d.,\s]*(?:TL|TRY|₺)|$))',
        caseSensitive: false,
      ).firstMatch(text);
      final sender = senderMatch?.group(1)?.trim();
      return {
        'merchant': (sender != null && sender.isNotEmpty) ? sender : 'Gelen Transfer',
        'category': 'Transfer',
      };
    }
    if (transactionKind == 'transfer_out') {
      final recipientMatch = RegExp(
        r'(?:Alıcı|Alici)\s*:\s*([A-ZÇĞİÖŞÜa-zçğıöşü\.\-\s]{2,35}?)(?=\s*(?:,|;|\n|:|\badına\b|\badina\b|\bhesabına\b|\bhesabina\b|\bTutar\b|\bIBAN\b|\bAçıklama\b|\bAciklama\b|\d[\d.,\s]*(?:TL|TRY|₺)|$))',
        caseSensitive: false,
      ).firstMatch(text);
      final recipient = recipientMatch?.group(1)?.trim();
      return {
        'merchant':
            (recipient != null && recipient.isNotEmpty) ? recipient : 'Giden Transfer',
        'category': 'Transfer',
      };
    }

    // Genel cümlenin içinden harcama yeri kalıbını çekmeye çalış
    final merchantPatterns = [
      RegExp(
        r'(?:ile|kartınızla|kartinizla|kartınız ile|kartiniz ile)\s+([A-ZÇĞİÖŞÜa-zçğıöşü0-9\s\.\-&]{3,35}?)\s+(?:işyerinden|isyerinden|işyerinde|isyerinde|mağazasından|magazasindan|firmasından|firmasindan|harcama)',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:İşyeri|Isyeri|Üye İşyeri|Uye Isyeri)\s*:\s*([A-ZÇĞİÖŞÜa-zçğıöşü0-9\.\-\s&]{2,35}?)(?=\s*(?:,|;|\n|:|\bTutar\b|\bTarih\b|\d+[.,]?\d*\s*(?:TL|TRY|₺)|$))',
        caseSensitive: false,
      ),
    ];
    for (final p in merchantPatterns) {
      final match = p.firstMatch(text);
      if (match != null && match.groupCount >= 1) {
        final extracted = match.group(1)?.trim();
        if (extracted != null && extracted.isNotEmpty && extracted.length > 2) {
          return {
            'merchant': extracted,
            'category': transactionKind == 'refund' ? 'İade' : 'Alışveriş',
          };
        }
      }
    }

    if (transactionKind == 'refund') {
      return {'merchant': 'İade / İptal', 'category': 'İade'};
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
    return _normalizeTurkishLower(text).trim().replaceAll(RegExp(r'\s+'), ' ');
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
