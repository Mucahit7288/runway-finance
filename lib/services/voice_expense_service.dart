import 'dart:convert';

import 'package:google_generative_ai/google_generative_ai.dart';

/// Sesli komutun niyeti.
enum VoiceIntent { expense, income, account }

/// Sesli komuttan çıkarılan yapılandırılmış veri.
class ParsedVoiceCommand {
  final VoiceIntent intent;
  final double? amount;
  final String category;
  final String? bankOrAccountName;
  final String? accountType;
  final String note;
  final String rawTranscript;

  const ParsedVoiceCommand({
    required this.intent,
    this.amount,
    required this.category,
    this.bankOrAccountName,
    this.accountType,
    required this.note,
    required this.rawTranscript,
  });

  bool get hasAmount => amount != null && amount! > 0;
}

/// Türkçe sesli/yazılı komutlardan gider, gelir ve hesap bilgisi çıkarır.
/// Gemini anahtarı varsa önce AI, aksi halde (veya hata durumunda) çevrimdışı
/// deterministik ayrıştırıcı kullanılır. Asla sahte tutar üretmez.
class VoiceExpenseService {
  VoiceExpenseService._();
  static final VoiceExpenseService instance = VoiceExpenseService._();

  static const List<String> _geminiModels = [
    'gemini-2.5-flash',
    'gemini-flash-latest',
  ];

  static const List<String> expenseCategories = [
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

  // Normalize edilmiş anahtar -> görünen ad (uzun olanlar önce).
  static const Map<String, String> _banks = {
    'yapi kredi': 'Yapı Kredi',
    'is bankasi': 'İş Bankası',
    'ziraat bankasi': 'Ziraat Bankası',
    'kuveyt turk': 'Kuveyt Türk',
    'garanti': 'Garanti BBVA',
    'akbank': 'Akbank',
    'ziraat': 'Ziraat Bankası',
    'enpara': 'Enpara',
    'papara': 'Papara',
    'qnb': 'QNB',
    'vakifbank': 'VakıfBank',
    'vakif bank': 'VakıfBank',
    'halkbank': 'Halkbank',
    'denizbank': 'DenizBank',
    'deniz bank': 'DenizBank',
    'finansbank': 'QNB',
    'nakit': 'Nakit',
  };

  static const Map<String, List<String>> _expenseKeywords = {
    'Market & Gıda': [
      'market', 'migros', 'bim', 'a101', 'sok', 'bakkal', 'manav', 'yemek',
      'restoran', 'kahve', 'cafe', 'kafe', 'getir', 'yemeksepeti', 'ekmek',
      'kasap', 'firin', 'lokanta', 'cay', 'burger', 'pizza', 'kebap',
    ],
    'Ulaşım & Yakıt': [
      'benzin', 'yakit', 'akaryakit', 'otobus', 'metro', 'taksi', 'ulasim',
      'shell', 'opet', 'bilet', 'otopark', 'dolmus', 'marmaray', 'tren',
    ],
    'Fatura & Hizmet': [
      'fatura', 'elektrik', 'dogalgaz', 'internet', 'telefon', 'su faturasi',
      'abonelik', 'netflix', 'spotify',
    ],
    'Eğlence & Sosyal': [
      'sinema', 'oyun', 'eglence', 'konser', 'tiyatro', 'parti',
    ],
    'Sağlık & Bakım': [
      'eczane', 'doktor', 'hastane', 'ilac', 'saglik', 'berber', 'kuafor',
    ],
    'Eğitim & Gelişim': ['kitap', 'kurs', 'okul', 'egitim', 'dershane'],
    'Kira & Aidat': ['kira', 'aidat'],
    'Giyim & Moda': [
      'giyim', 'kiyafet', 'ayakkabi', 'mont', 'pantolon', 'tisort', 'elbise',
    ],
  };

  static const Map<String, List<String>> _incomeKeywords = {
    'Maaş': ['maas'],
    'Serbest Çalışma': ['serbest', 'freelance', 'proje'],
    'Kira Geliri': ['kira geliri', 'kiramiz', 'kiracidan'],
    'Yatırım Geliri': ['yatirim', 'temettu', 'faiz'],
    'Hediye & Prim': ['prim', 'hediye', 'ikramiye', 'bonus'],
  };

  /// Türkçe karakterleri sadeleştirip küçük harfe çevirir (eşleştirme için).
  static String normalize(String input) {
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      switch (ch) {
        case 'İ':
        case 'I':
        case 'ı':
          buffer.write('i');
          break;
        case 'Ş':
        case 'ş':
          buffer.write('s');
          break;
        case 'Ğ':
        case 'ğ':
          buffer.write('g');
          break;
        case 'Ü':
        case 'ü':
          buffer.write('u');
          break;
        case 'Ö':
        case 'ö':
          buffer.write('o');
          break;
        case 'Ç':
        case 'ç':
          buffer.write('c');
          break;
        default:
          buffer.write(ch.toLowerCase());
      }
    }
    return buffer.toString();
  }

  /// "1.250,50", "450,50", "350", "12.5" biçimlerini double'a çevirir.
  static double? parseTurkishNumber(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return null;
    if (s.contains(',')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(s)) {
      s = s.replaceAll('.', '');
    }
    return double.tryParse(s);
  }

  static final RegExp _numberPattern = RegExp(
    r'(\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:[.,]\d{1,2})?)',
  );

  static double? _extractAmount(String text, {bool preferAfterBalance = false}) {
    final norm = normalize(text);
    if (preferAfterBalance) {
      final m = RegExp(
        r'bakiye\w*\s*[:=]?\s*(\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:[.,]\d{1,2})?)',
      ).firstMatch(norm);
      if (m != null) {
        final v = parseTurkishNumber(m.group(1)!);
        if (v != null && v >= 0) return v;
      }
    }
    // Para birimi ile birlikte yazılan sayı öncelikli.
    final withCurrency = RegExp(
      r'(\d{1,3}(?:\.\d{3})+(?:,\d{1,2})?|\d+(?:[.,]\d{1,2})?)\s*(?:tl|try|₺|lira|turk lirasi)',
    ).firstMatch(norm);
    if (withCurrency != null) {
      final v = parseTurkishNumber(withCurrency.group(1)!);
      if (v != null && v > 0) return v;
    }
    final any = _numberPattern.firstMatch(norm);
    if (any != null) {
      final v = parseTurkishNumber(any.group(1)!);
      if (v != null && v > 0) return v;
    }
    return null;
  }

  static String? _detectBank(String normText) {
    for (final entry in _banks.entries) {
      if (normText.contains(entry.key)) return entry.value;
    }
    return null;
  }

  static String _detectExpenseCategory(String normText) {
    for (final entry in _expenseKeywords.entries) {
      for (final kw in entry.value) {
        if (RegExp('\\b$kw').hasMatch(normText)) return entry.key;
      }
    }
    return 'Diğer';
  }

  static String _detectIncomeCategory(String normText) {
    for (final entry in _incomeKeywords.entries) {
      for (final kw in entry.value) {
        if (normText.contains(kw)) return entry.key;
      }
    }
    return 'Diğer';
  }

  static String _detectAccountType(String normText) {
    if (normText.contains('kredi karti') || normText.contains('kart')) {
      return 'Kredi Kartı';
    }
    if (normText.contains('nakit') || normText.contains('cuzdan')) {
      return 'Nakit Cüzdan';
    }
    if (normText.contains('yatirim')) return 'Yatırım Hesabı';
    return 'Banka Hesabı';
  }

  /// Tamamen çevrimdışı, deterministik Türkçe ayrıştırıcı.
  ParsedVoiceCommand parseTranscriptLocally(String text) {
    final raw = text.trim();
    final norm = normalize(raw);

    const expenseVerbs = ['harca', 'ode', 'cektim', 'verdim'];
    final hasExpenseVerb = expenseVerbs.any(norm.contains);
    final mentionsAccount = norm.contains('hesap') ||
        norm.contains('hesab') ||
        norm.contains('cuzdan') ||
        norm.contains('kredi karti');
    final createsAccount = mentionsAccount &&
        (norm.contains('ekle') ||
            norm.contains('olustur') ||
            norm.contains('yeni') ||
            norm.contains('bakiye') ||
            RegExp(r'\bac\b').hasMatch(norm)) &&
        !norm.contains('harca') &&
        !norm.contains('ode');

    final bank = _detectBank(norm);

    if (createsAccount) {
      final type = _detectAccountType(norm);
      return ParsedVoiceCommand(
        intent: VoiceIntent.account,
        amount: _extractAmount(raw, preferAfterBalance: true),
        category: 'Hesap',
        bankOrAccountName: bank,
        accountType: type,
        note: raw,
        rawTranscript: raw,
      );
    }

    const incomeWords = [
      'gelir', 'maas', 'yatti', 'yatan', 'kazandim', 'prim', 'tahsil',
      'ikramiye', 'temettu',
    ];
    final isIncome = incomeWords.any(norm.contains) && !hasExpenseVerb;

    if (isIncome) {
      return ParsedVoiceCommand(
        intent: VoiceIntent.income,
        amount: _extractAmount(raw),
        category: _detectIncomeCategory(norm),
        bankOrAccountName: bank,
        note: raw,
        rawTranscript: raw,
      );
    }

    return ParsedVoiceCommand(
      intent: VoiceIntent.expense,
      amount: _extractAmount(raw),
      category: _detectExpenseCategory(norm),
      bankOrAccountName: bank,
      note: raw,
      rawTranscript: raw,
    );
  }

  /// Gemini anahtarı varsa AI ile, yoksa/başarısızsa yerel ayrıştırıcı ile çözer.
  Future<ParsedVoiceCommand> parseTranscript(
    String text, {
    String? geminiApiKey,
  }) async {
    final raw = text.trim();
    final local = parseTranscriptLocally(raw);
    final key = geminiApiKey?.trim() ?? '';
    if (raw.isEmpty || key.isEmpty) return local;

    final ai = await _parseWithGemini(raw, key);
    if (ai == null) return local;
    // AI tutar bulamadıysa yerel tutarı koru.
    if (!ai.hasAmount && local.hasAmount) {
      return ParsedVoiceCommand(
        intent: ai.intent,
        amount: local.amount,
        category: ai.category,
        bankOrAccountName: ai.bankOrAccountName ?? local.bankOrAccountName,
        accountType: ai.accountType ?? local.accountType,
        note: ai.note,
        rawTranscript: raw,
      );
    }
    return ai;
  }

  Future<ParsedVoiceCommand?> _parseWithGemini(String raw, String key) async {
    final prompt = '''
Aşağıdaki Türkçe sesli komutu analiz et ve YALNIZCA saf JSON döndür (markdown yok):
{"intent":"expense|income|account","amount":number|null,"category":"...","bankOrAccountName":"..."|null,"accountType":"Banka Hesabı|Kredi Kartı|Nakit Cüzdan|Yatırım Hesabı"|null,"note":"..."}
Kurallar:
- intent: harcama=expense, gelir/maaş=income, yeni hesap/kart/cüzdan ekleme=account.
- amount: para sembolü olmadan sayı (örn 1250.5). Komutta tutar yoksa null. ASLA tutar uydurma.
- expense category SADECE: ${expenseCategories.join(', ')}.
- income category: Maaş, Serbest Çalışma, Yatırım Geliri, Kira Geliri, Hediye & Prim, Diğer.
- account için amount başlangıç bakiyesidir, category "Hesap".
Komut: "$raw"
''';
    for (final modelName in _geminiModels) {
      try {
        final model = GenerativeModel(
          model: modelName,
          apiKey: key,
          generationConfig: GenerationConfig(
            temperature: 0,
            responseMimeType: 'application/json',
          ),
        );
        final response = await model
            .generateContent([Content.text(prompt)])
            .timeout(const Duration(seconds: 12));
        final parsed = _decodeGeminiJson(response.text, raw);
        if (parsed != null) return parsed;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  ParsedVoiceCommand? _decodeGeminiJson(String? body, String raw) {
    if (body == null) return null;
    var s = body.trim();
    s = s.replaceAll(RegExp(r'^```(?:json)?', multiLine: false), '');
    s = s.replaceAll('```', '').trim();
    final start = s.indexOf('{');
    final end = s.lastIndexOf('}');
    if (start < 0 || end <= start) return null;
    try {
      final map = jsonDecode(s.substring(start, end + 1));
      if (map is! Map) return null;
      final intentStr = map['intent']?.toString() ?? 'expense';
      final intent = VoiceIntent.values.firstWhere(
        (e) => e.name == intentStr,
        orElse: () => VoiceIntent.expense,
      );
      final amountRaw = map['amount'];
      double? amount;
      if (amountRaw is num) {
        amount = amountRaw.toDouble();
      } else if (amountRaw is String) {
        amount = parseTurkishNumber(amountRaw);
      }
      if (amount != null && amount <= 0) amount = null;
      var category = map['category']?.toString() ?? 'Diğer';
      if (intent == VoiceIntent.expense &&
          !expenseCategories.contains(category)) {
        category = 'Diğer';
      }
      final bank = map['bankOrAccountName']?.toString();
      return ParsedVoiceCommand(
        intent: intent,
        amount: amount,
        category: category,
        bankOrAccountName: (bank == null || bank.isEmpty || bank == 'null')
            ? null
            : bank,
        accountType: map['accountType']?.toString(),
        note: (map['note']?.toString().isNotEmpty ?? false)
            ? map['note'].toString()
            : raw,
        rawTranscript: raw,
      );
    } catch (_) {
      return null;
    }
  }
}
