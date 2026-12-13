import 'dart:convert';
import 'dart:math';

import 'package:google_generative_ai/google_generative_ai.dart';

/// Sesli komutun niyeti.
enum VoiceIntent { expense, income, transfer, account }

/// Sesli komuttan çıkarılan yapılandırılmış veri.
class ParsedVoiceCommand {
  final VoiceIntent intent;
  final double? amount;
  final String category;
  final String? bankOrAccountName;
  final String? targetBankOrAccountName;
  final String? accountType;
  final String note;
  final String rawTranscript;
  final bool isIntentAmbiguous;

  const ParsedVoiceCommand({
    required this.intent,
    this.amount,
    required this.category,
    this.bankOrAccountName,
    this.targetBankOrAccountName,
    this.accountType,
    required this.note,
    required this.rawTranscript,
    this.isIntentAmbiguous = false,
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

  // Normalize edilmiş anahtar -> görünen ad (uzun ve spesifik olanlar önce).
  static const Map<String, String> _banks = {
    'kuveyt turk': 'Kuveyt Türk',
    'yapi kredi': 'Yapı Kredi',
    'yapikredi': 'Yapı Kredi',
    'is bankasi': 'İş Bankası',
    'is bank': 'İş Bankası',
    'isbank': 'İş Bankası',
    'ziraat bankasi': 'Ziraat Bankası',
    'garanti bbva': 'Garanti BBVA',
    'vakif bank': 'VakıfBank',
    'vakifbank': 'VakıfBank',
    'halk bank': 'Halkbank',
    'halkbank': 'Halkbank',
    'deniz bank': 'DenizBank',
    'denizbank': 'DenizBank',
    'turkiye finans': 'Türkiye Finans',
    'kuveyt': 'Kuveyt Türk',
    'garanti': 'Garanti BBVA',
    'akbank': 'Akbank',
    'ziraat': 'Ziraat Bankası',
    'enpara': 'Enpara',
    'papara': 'Papara',
    'finansbank': 'QNB',
    'odeabank': 'Odeabank',
    'fibabanka': 'Fibabanka',
    'albaraka': 'Albaraka',
    'pttbank': 'PTTBank',
    'tosla': 'Tosla',
    'nays': 'Nays',
    'qnb': 'QNB',
    'teb': 'TEB',
    'ing': 'ING',
    'nakit': 'Nakit',
  };

  static const Set<String> _accountNoiseWords = {
    'yeni', 'bir', 'hesap', 'hesabi', 'hesabim', 'hesabima', 'hesabimda',
    'ekle', 'olustur', 'ac', 'tanimla', 'kaydet', 'banka', 'bankasi',
    'kredi', 'karti', 'kartim', 'cuzdan', 'cuzdanim', 'yatirim', 'bakiye',
    'bakiyesi', 'bakiyem', 'tl', 'try', 'lira', 'turk', 'lirasi', 'ile',
    'icin', 've', 'adli', 'isimli', 'olarak', 'icinde', 'var', 'olsun',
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
      'abonelik', 'netflix', 'spotify', 'youtube', 'vodafone', 'turkcell',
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
        case '\u0307':
          break;
        default:
          buffer.write(ch.toLowerCase());
      }
    }
    return buffer.toString();
  }

  /// Bilinen hesap adları arasından komuttaki banka/hesap adını Türkçe ek toleransıyla eşleştirir.
  static String? matchKnownAccount(
    String queryOrText,
    Iterable<String> knownAccountNames,
  ) {
    final normQuery = normalize(queryOrText);
    if (normQuery.trim().isEmpty) return null;

    final queryTokens = normQuery
        .split(RegExp(r'[^a-z0-9]+'))
        .where((t) => t.length >= 2)
        .toList();

    String? bestMatch;
    int bestScore = 0;

    for (final rawAcc in knownAccountNames) {
      final accName = rawAcc.trim();
      final normAcc = normalize(accName);
      if (normAcc.isEmpty) continue;

      int score = 0;
      if (RegExp('\\b${RegExp.escape(normAcc)}\\b').hasMatch(normQuery) ||
          normQuery.contains(normAcc)) {
        score = max(score, 200 + normAcc.length);
      }

      final accTokens = normAcc
          .split(RegExp(r'[^a-z0-9]+'))
          .where((t) =>
              t.length >= 3 &&
              t != 'hesap' &&
              t != 'hesabi' &&
              t != 'bankasi' &&
              t != 'bank')
          .toList();

      for (final token in accTokens) {
        if (RegExp('\\b${RegExp.escape(token)}').hasMatch(normQuery)) {
          score = max(score, 100 + token.length);
        } else {
          for (final qt in queryTokens) {
            if (qt.length >= 3 &&
                (qt.startsWith(token) || token.startsWith(qt))) {
              score = max(score, 70 + min(qt.length, token.length));
            }
          }
        }
      }

      if (score > bestScore) {
        bestScore = score;
        bestMatch = accName;
      }
    }

    return bestMatch;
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

  static String? _detectBank(
    String normText, {
    List<String> knownAccountNames = const [],
  }) {
    if (knownAccountNames.isNotEmpty) {
      final knownMatch = matchKnownAccount(normText, knownAccountNames);
      if (knownMatch != null) return knownMatch;
    }
    for (final entry in _banks.entries) {
      final pattern = entry.key.length <= 4
          ? RegExp('\\b${RegExp.escape(entry.key)}\\b')
          : RegExp('\\b${RegExp.escape(entry.key)}');
      if (pattern.hasMatch(normText)) return entry.value;
    }
    return null;
  }

  /// Bilinen banka listesinde olmayan özel hesap adını (örn. "Birikim Hesabı") çıkarır.
  static String? _extractCustomAccountName(String raw) {
    final words = raw.trim().split(RegExp(r'\s+'));
    final kept = <String>[];
    for (final w in words) {
      final clean = w.replaceAll(RegExp(r'[^\wçğıöşüÇĞİÖŞÜ-]'), '');
      if (clean.isEmpty) continue;
      final n = normalize(clean);
      if (RegExp(r'^\d+(?:[.,]\d+)?$').hasMatch(n)) continue;
      if (_accountNoiseWords.contains(n)) continue;
      kept.add(clean);
    }
    if (kept.isEmpty) return null;
    final joined = kept.take(3).join(' ').trim();
    if (joined.isEmpty) return null;
    return joined[0].toUpperCase() + joined.substring(1);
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
    if (normText.contains('kredi karti') ||
        RegExp(r'\bkart(i|im|ima|imdan)?\b').hasMatch(normText)) {
      return 'Kredi Kartı';
    }
    if (normText.contains('nakit') || normText.contains('cuzdan')) {
      return 'Nakit Cüzdan';
    }
    if (normText.contains('yatirim')) return 'Yatırım Hesabı';
    return 'Banka Hesabı';
  }

  static bool _matchesAny(String norm, List<String> needles) {
    for (final n in needles) {
      if (RegExp('\\b$n').hasMatch(norm)) return true;
    }
    return false;
  }

  /// Metindeki tüm banka/hesap adlarını geçiş sırası ve çekim eki (-dan / -e) ile çıkarır.
  static List<({String name, int index, String role})> _extractMentionedAccounts(
    String normText, {
    List<String> knownAccountNames = const [],
  }) {
    final candidates = <({String pattern, String canonical, bool exactWord})>[];

    // Önce kullanıcının bilinen hesap adları (daha uzunlar önce)
    final sortedKnown = knownAccountNames.where((e) => e.trim().isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final rawAcc in sortedKnown) {
      final normAcc = normalize(rawAcc.trim());
      if (normAcc.isEmpty) continue;
      candidates.add((pattern: normAcc, canonical: rawAcc.trim(), exactWord: false));
      final tokens = normAcc
          .split(RegExp(r'[^a-z0-9]+'))
          .where((t) =>
              t.length >= 4 &&
              t != 'hesap' &&
              t != 'hesabi' &&
              t != 'bankasi' &&
              t != 'bank' &&
              t != 'karti' &&
              t != 'kredi')
          .toList();
      for (final t in tokens) {
        candidates.add((pattern: t, canonical: rawAcc.trim(), exactWord: false));
      }
    }

    for (final entry in _banks.entries) {
      final resolved = knownAccountNames.isNotEmpty
          ? (matchKnownAccount(entry.value, knownAccountNames) ?? entry.value)
          : entry.value;
      candidates.add((
        pattern: entry.key,
        canonical: resolved,
        exactWord: entry.key.length <= 3,
      ));
    }

    final hits = <({int start, int end, String canonical, String role})>[];
    final occupied = <({int start, int end})>[];

    for (final cand in candidates) {
      final regex = cand.exactWord
          ? RegExp('\\b${RegExp.escape(cand.pattern)}\\b')
          : RegExp('\\b${RegExp.escape(cand.pattern)}[a-z]*\\b');
      for (final m in regex.allMatches(normText)) {
        final overlaps = occupied.any((o) => m.start < o.end && m.end > o.start);
        if (overlaps) continue;
        occupied.add((start: m.start, end: m.end));

        final matchedWord = normText.substring(m.start, m.end);
        final remainderInWord = matchedWord.startsWith(cand.pattern)
            ? matchedWord.substring(cand.pattern.length)
            : '';
        final tail = remainderInWord +
            normText.substring(m.end, min(m.end + 22, normText.length));

        var role = 'unknown';
        if (RegExp(
          r"^(?:['’]?(?:d[ae]n|t[ae]n)|"
          r"\s+(?:hesabimdan|hesabindan|hesaptan|kartimdan|cuzdanimdan))\b",
        ).hasMatch(tail)) {
          role = 'source';
        } else if (RegExp(
          r"^(?:['’]?(?:y?[ae]|n[ae])|"
          r"\s+(?:hesabima|hesabina|hesaba|kartima|cuzdanima))\b",
        ).hasMatch(tail)) {
          role = 'target';
        }

        hits.add((start: m.start, end: m.end, canonical: cand.canonical, role: role));
      }
    }

    hits.sort((a, b) => a.start.compareTo(b.start));

    final unique = <({String name, int index, String role})>[];
    for (final h in hits) {
      final idx = unique.indexWhere((u) => u.name == h.canonical);
      if (idx == -1) {
        unique.add((name: h.canonical, index: h.start, role: h.role));
      } else if (unique[idx].role == 'unknown' && h.role != 'unknown') {
        unique[idx] = (
          name: h.canonical,
          index: unique[idx].index,
          role: h.role,
        );
      }
    }
    return unique;
  }

  /// Tamamen çevrimdışı, deterministik Türkçe ayrıştırıcı.
  ParsedVoiceCommand parseTranscriptLocally(
    String text, {
    List<String> knownAccountNames = const [],
    bool forceAccountMode = false,
  }) {
    final raw = text.trim();
    final norm = normalize(raw);

    final bank = _detectBank(norm, knownAccountNames: knownAccountNames);

    if (forceAccountMode) {
      final accountName = bank ?? _extractCustomAccountName(raw);
      return ParsedVoiceCommand(
        intent: VoiceIntent.account,
        amount: _extractAmount(raw, preferAfterBalance: true),
        category: 'Hesap',
        bankOrAccountName: accountName,
        accountType: _detectAccountType(norm),
        note: raw,
        rawTranscript: raw,
      );
    }

    // 1. Transfer kontrolü (iki hesap veya açık transfer fiili)
    final mentions = _extractMentionedAccounts(
      norm,
      knownAccountNames: knownAccountNames,
    );
    final hasExplicitTransferVerb = _matchesAny(norm, [
      'transfer', 'aktar', 'havale', 'eft', 'gecir', 'tasi', 'virman',
    ]);
    final hasDirectionalPair = mentions.length >= 2 &&
        (mentions.any((m) => m.role == 'source') ||
            mentions.any((m) => m.role == 'target') ||
            _matchesAny(norm, ['gonder', 'yolla']));

    if (hasExplicitTransferVerb || hasDirectionalPair) {
      String? sourceAcc;
      String? targetAcc;
      if (mentions.length >= 2) {
        final explicitSource = mentions
            .where((m) => m.role == 'source')
            .map((m) => m.name)
            .firstOrNull;
        final explicitTarget = mentions
            .where((m) => m.role == 'target')
            .map((m) => m.name)
            .firstOrNull;
        sourceAcc = explicitSource ?? mentions.first.name;
        targetAcc = explicitTarget ??
            mentions.firstWhere((m) => m.name != sourceAcc, orElse: () => mentions[1]).name;
        if (targetAcc == sourceAcc && mentions.length > 1) {
          targetAcc = mentions.firstWhere((m) => m.name != sourceAcc).name;
        }
      } else if (mentions.length == 1) {
        if (mentions.first.role == 'target') {
          targetAcc = mentions.first.name;
        } else {
          sourceAcc = mentions.first.name;
        }
      } else {
        sourceAcc = bank;
      }

      return ParsedVoiceCommand(
        intent: VoiceIntent.transfer,
        amount: _extractAmount(raw),
        category: 'Transfer',
        bankOrAccountName: sourceAcc,
        targetBankOrAccountName: targetAcc,
        note: raw,
        rawTranscript: raw,
      );
    }

    // 2. Mevcut hesaba ekleme veya hesaptan azaltma ipuçları
    final targetsExistingDeposit =
        _matchesAny(norm, ['hesabima', 'hesaba', 'kartima', 'cuzdanima', 'bakiyeme']);
    final hasDepositVerb = _matchesAny(norm, [
      'yukle', 'yatir', 'ekle', 'artir', 'arttir', 'cogalt', 'geldi', 'koy',
      'iade', 'yatti', 'yatan',
    ]);

    final targetsExistingWithdraw = _matchesAny(
      norm,
      ['hesabimdan', 'hesaptan', 'kartimdan', 'cuzdanimdan', 'bakiyemden'],
    );
    final hasWithdrawVerb = _matchesAny(norm, [
      'azalt', 'eksilt', 'dusur', 'dus', 'cikar', 'harca', 'ode', 'cektim', 'cek',
      'verdim', 'ver', 'gider', 'cikti', 'kesildi', 'satin al', 'aldim',
    ]);

    if (targetsExistingDeposit && hasDepositVerb && !hasWithdrawVerb) {
      return ParsedVoiceCommand(
        intent: VoiceIntent.income,
        amount: _extractAmount(raw),
        category: _detectIncomeCategory(norm),
        bankOrAccountName: bank,
        note: raw,
        rawTranscript: raw,
      );
    }

    if (targetsExistingWithdraw && hasWithdrawVerb) {
      return ParsedVoiceCommand(
        intent: VoiceIntent.expense,
        amount: _extractAmount(raw),
        category: _detectExpenseCategory(norm),
        bankOrAccountName: bank,
        note: raw,
        rawTranscript: raw,
      );
    }

    // 3. Yeni hesap oluşturma niyeti
    final isExplicitAccountCreation = RegExp(
      r'\b(yeni\s+.*?(hesap|hesabi|kart|cuzdan)|'
      r'hesap\s+(ekle|olustur|tanimla|ac)|'
      r'hesabi\s+(ekle|olustur|tanimla|ac)|'
      r'kredi\s+karti\s+(ekle|olustur|tanimla)|'
      r'kart\s+(ekle|olustur|tanimla)|'
      r'cuzdan\s+(ekle|olustur|tanimla)|'
      r'bakiye(?:si)?\s+\d+)\b',
    ).hasMatch(norm);

    final createsAccount = isExplicitAccountCreation &&
        !targetsExistingDeposit &&
        !targetsExistingWithdraw &&
        !hasWithdrawVerb &&
        !_matchesAny(norm, ['yukle', 'yatir', 'maas', 'gelir', 'geldi', 'artir', 'arttir']);

    if (createsAccount) {
      return ParsedVoiceCommand(
        intent: VoiceIntent.account,
        amount: _extractAmount(raw, preferAfterBalance: true),
        category: 'Hesap',
        bankOrAccountName: bank ?? _extractCustomAccountName(raw),
        accountType: _detectAccountType(norm),
        note: raw,
        rawTranscript: raw,
      );
    }

    // 4. Genel gelir ipuçları (yalnızca açık arttır/gelir/yatır ifadeleriyle)
    const incomeWords = [
      'yukle', 'yatir', 'gelir', 'maas', 'yatti', 'yatan', 'kazandim',
      'prim', 'tahsil', 'ikramiye', 'temettu', 'artir', 'arttir', 'cogalt',
      'geldi', 'iade', 'para ekle', 'bakiye ekle',
    ];
    final hasExplicitIncome =
        _matchesAny(norm, incomeWords) && !hasWithdrawVerb;

    if (hasExplicitIncome) {
      return ParsedVoiceCommand(
        intent: VoiceIntent.income,
        amount: _extractAmount(raw),
        category: _detectIncomeCategory(norm),
        bankOrAccountName: bank,
        note: raw,
        rawTranscript: raw,
      );
    }

    // 5. Gider veya belirsiz yön uyarısı
    final detectedExpenseCategory = _detectExpenseCategory(norm);
    final isIncomeCat = _detectIncomeCategory(norm) != 'Diğer';
    final hasClearExpenseCue = hasWithdrawVerb ||
        targetsExistingWithdraw ||
        detectedExpenseCategory != 'Diğer';

    final isAmbiguous = !hasClearExpenseCue && !isIncomeCat;

    return ParsedVoiceCommand(
      intent: VoiceIntent.expense,
      amount: _extractAmount(raw),
      category: detectedExpenseCategory,
      bankOrAccountName: bank,
      note: raw,
      rawTranscript: raw,
      isIntentAmbiguous: isAmbiguous,
    );
  }

  /// Gemini anahtarı varsa AI ile, yoksa/başarısızsa yerel ayrıştırıcı ile çözer.
  Future<ParsedVoiceCommand> parseTranscript(
    String text, {
    String? geminiApiKey,
    List<String> knownAccountNames = const [],
    bool forceAccountMode = false,
  }) async {
    final raw = text.trim();
    final local = parseTranscriptLocally(
      raw,
      knownAccountNames: knownAccountNames,
      forceAccountMode: forceAccountMode,
    );
    final key = geminiApiKey?.trim() ?? '';
    if (raw.isEmpty || key.isEmpty) return local;

    final ai = await _parseWithGemini(
      raw,
      key,
      knownAccountNames: knownAccountNames,
      forceAccountMode: forceAccountMode,
    );
    if (ai == null) return local;

    final resolvedBank = ai.bankOrAccountName ?? local.bankOrAccountName;
    final resolvedTarget =
        ai.targetBankOrAccountName ?? local.targetBankOrAccountName;
    final resolvedIntent = forceAccountMode ? VoiceIntent.account : ai.intent;
    return ParsedVoiceCommand(
      intent: resolvedIntent,
      amount: ai.hasAmount ? ai.amount : local.amount,
      category: resolvedIntent == VoiceIntent.account ? 'Hesap' : ai.category,
      bankOrAccountName: resolvedBank,
      targetBankOrAccountName: resolvedTarget,
      accountType: ai.accountType ?? local.accountType,
      note: ai.note,
      rawTranscript: raw,
    );
  }

  Future<ParsedVoiceCommand?> _parseWithGemini(
    String raw,
    String key, {
    List<String> knownAccountNames = const [],
    bool forceAccountMode = false,
  }) async {
    final accountsHint = knownAccountNames.isNotEmpty
        ? 'Mevcut hesaplar: ${knownAccountNames.join(', ')}. Eşleşen hesap adlarını seç.'
        : '';
    final modeHint = forceAccountMode
        ? 'Kullanıcı yeni hesap oluşturuyor: intent MUTLAKA "account" olmalı.'
        : '';
    final prompt = '''
Aşağıdaki Türkçe sesli komutu analiz et ve YALNIZCA saf JSON döndür (markdown yok):
{"intent":"expense|income|transfer|account","amount":number|null,"category":"...","bankOrAccountName":"..."|null,"targetBankOrAccountName":"..."|null,"accountType":"Banka Hesabı|Kredi Kartı|Nakit Cüzdan|Yatırım Hesabı"|null,"note":"..."}
Kurallar:
- intent: harcama/azaltma/düşme/ödeme=expense; para yükleme/yatırma/arttırma/artırma/gelir/maaş=income; hesaplar arası transfer/aktar/havale/eft=transfer; yeni hesap/kart/cüzdan oluşturma=account.
- "Akbank hesabıma 500 tl arttır" -> income. "Kuveyt hesabımdan 200 tl azalt" -> expense. "Akbank'tan Kuveyt'e 1000 tl transfer" -> transfer (bankOrAccountName="Akbank", targetBankOrAccountName="Kuveyt").
- $accountsHint
- $modeHint
- amount: para sembolü olmadan sayı (örn 1250.5). Komutta tutar yoksa null. ASLA tutar uydurma.
- expense category SADECE: ${expenseCategories.join(', ')}.
- income category: Maaş, Serbest Çalışma, Yatırım Geliri, Kira Geliri, Hediye & Prim, Diğer.
- transfer category: "Transfer".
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
      } else if (intent == VoiceIntent.transfer) {
        category = 'Transfer';
      }
      final bank = map['bankOrAccountName']?.toString();
      final targetBank = map['targetBankOrAccountName']?.toString();
      return ParsedVoiceCommand(
        intent: intent,
        amount: amount,
        category: category,
        bankOrAccountName: (bank == null || bank.isEmpty || bank == 'null')
            ? null
            : bank,
        targetBankOrAccountName:
            (targetBank == null || targetBank.isEmpty || targetBank == 'null')
                ? null
                : targetBank,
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
