import '../features/transactions/presentation/widgets/add_tx_models.dart';
import 'ai_vision_service.dart';
import 'sms_expense_detector.dart';

/// Toplu SMS veya ekstre ayrıştırma sonucu oluşan tekil işlem adayı.
class BulkParsedEntry {
  final String id;
  final String bankName;
  final String merchant;
  final double amount;
  final String category;
  final bool isIncome;
  final bool isRefund;
  final String rawSnippet;
  final String sourceType; // 'sms' | 'statement'
  final bool selected;

  BulkParsedEntry({
    String? id,
    required this.bankName,
    required this.merchant,
    required this.amount,
    required this.category,
    this.isIncome = false,
    this.isRefund = false,
    required this.rawSnippet,
    required this.sourceType,
    this.selected = true,
  }) : id = id ??
            buildDeterministicId(
              bankName: bankName,
              amount: amount,
              isIncome: isIncome,
              isRefund: isRefund,
              merchant: merchant,
            );

  static String buildDeterministicId({
    required String bankName,
    required double amount,
    required bool isIncome,
    required bool isRefund,
    required String merchant,
  }) {
    return '${bankName}_${amount.toStringAsFixed(2)}_${isIncome}_${isRefund}_${merchant.toLowerCase()}';
  }

  BulkParsedEntry copyWith({
    bool? selected,
    String? category,
  }) {
    return BulkParsedEntry(
      id: id,
      bankName: bankName,
      merchant: merchant,
      amount: amount,
      category: category ?? this.category,
      isIncome: isIncome,
      isRefund: isRefund,
      rawSnippet: rawSnippet,
      sourceType: sourceType,
      selected: selected ?? this.selected,
    );
  }
}

/// Birden fazla banka SMS'ini ve kopyalanmış ekstre satırlarını toplu ayrıştıran servis.
class BulkSmsImportService {
  BulkSmsImportService._();
  static final BulkSmsImportService instance = BulkSmsImportService._();

  static final RegExp _amountLinePattern = RegExp(
    r'(?:\d+[.,]\d{2}|\d+\s*(?:TL|TRY|₺)|(?:TL|TRY|₺)\s*\d+)',
    caseSensitive: false,
  );

  static final RegExp _startsWithDateRegex = RegExp(
    r'^\s*(?:\d{1,2}[./-]\d{1,2}[./-]\d{2,4}|\d{4}[./-]\d{1,2}[./-]\d{1,2})\b',
  );

  static final RegExp _smsSentenceHintsRegex = RegExp(
    r'\b(?:kartiniz\w*|kartiyla|hesabiniz\w*|isyerinden|yapilmistir|onaylandi|tutarinda|nolu|no\.?lu|tarihinde|sayin|musterimiz)\b',
    caseSensitive: false,
  );

  static final RegExp _explicitPlusAmountRegex = RegExp(
    r'(?:^|\s)\+\s*(?:(?:TL|TRY|₺)\s*)?\d',
    caseSensitive: false,
  );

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

  static final List<RegExp> _ignoredOtpAndPromoPatterns = [
    RegExp(r'\bdogrulama\s+kod\w*\b'),
    RegExp(r'\btek\s+kullanimlik\b'),
    RegExp(r'\bguvenlik\s+(?:kod\w*|sifre\w*)\b'),
    RegExp(r'\bonay\s+(?:kod\w*|sifre\w*)\b'),
    RegExp(r'\b(?:islem|giris|sms)\s+(?:kod\w*|sifre\w*)\b'),
    RegExp(r'\bgecici\s+sifre\w*\b'),
    RegExp(r'\bsifreniz\b'),
    RegExp(r'\b(?:sifre|kod)(?:niz|n)?\s*[:=]?\s*\d{4,8}\b'),
    RegExp(r'\bkimseyle\s+paylasmayin\w*\b'),
    RegExp(r'\botp\b'),
    RegExp(r'\bkampanya\w*\b'),
    RegExp(r'\bfirsat\w*\b'),
    RegExp(r'\bcekilis\w*\b'),
    RegExp(r'\bkazanin\b|\bkazanabilirsiniz\b'),
    RegExp(r'\bbasvurun\b|\bhemen\s+basvur\w*\b'),
    RegExp(r'\bindirim\s+kodu\b|\bkupon\s+kodu\b|\bhediye\s+ceki\b'),
    RegExp(r'\byetersiz\s+bakiye\b|\bbakiye\s+yetersiz\b|\byetersiz\s+limit\b|\blimit\s+yetersiz\b'),
    RegExp(r'\bgerceklestirilemedi\b|\bonaylanmadi\b|\breddedildi\b|\bbasarisiz\b|\byapilamadi\b'),
  ];

  static final RegExp _balanceSummaryPhraseRegex = RegExp(
    r'\b(?:toplam\s+bakiye|kullanilabilir\s+limit|kullanilabilir\s+bakiye|guncel\s+bakiye|hesap\s+bakiyesi|kalan\s+bakiye|kalan\s+limit|donem\s+borcu|asgari\s+odeme|toplam\s+borc|devreden\s+bakiye|acilis\s+bakiyesi|kapanis\s+bakiyesi)\b',
  );

  static final RegExp _transactionActionRegex = RegExp(
    r'\b(?:harcama|alisveris|cekim|odeme\s+yapildi|odendi|tahsil\s+edildi|yatirildi|gonderildi|aktarildi|iade|iptal|gelen\s+fast|giden\s+fast|gelen\s+eft|giden\s+eft|havale)\b',
  );

  static const Set<String> _headerTokens = {
    'tarih',
    'islem',
    'aciklama',
    'tutar',
    'miktar',
    'bakiye',
    'valor',
    'borc',
    'alacak',
    'para',
    'birimi',
    'kategori',
    'durum',
    'kart',
    'hesap',
    'belge',
    'no',
    'saat',
    'saati',
    'dekont',
    'kanal',
    'tip',
    'tipi',
  };

  /// Ham metni analiz edip tekilleştirilmiş işlem listesi döndürür.
  Future<List<BulkParsedEntry>> parseBulkText(String rawText) async {
    final normalizedInput = rawText.replaceAll('\r\n', '\n').replaceAll('\r', '\n').trim();
    if (normalizedInput.isEmpty) return const [];

    final candidateChunks = <String>[];
    final paragraphs = normalizedInput.split(RegExp(r'\n\s*\n'));

    for (final paragraph in paragraphs) {
      final lines = paragraph
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();
      if (lines.isEmpty) continue;

      if (lines.length > 1) {
        final amountLineCount =
            lines.where((line) => _amountLinePattern.hasMatch(line)).length;
        if (amountLineCount > 1) {
          candidateChunks.addAll(lines);
        } else {
          candidateChunks.add(lines.join('\n'));
        }
      } else {
        candidateChunks.add(lines.first);
      }
    }

    final results = <BulkParsedEntry>[];
    final seenIds = <String>{};

    for (final chunk in candidateChunks) {
      final entry = await _parseCandidateChunk(chunk);
      if (entry == null || entry.amount <= 0) continue;
      if (seenIds.add(entry.id)) {
        results.add(entry);
      }
    }

    return results;
  }

  Future<BulkParsedEntry?> _parseCandidateChunk(String chunk) async {
    final clean = chunk.trim();
    if (clean.isEmpty) return null;

    final asciiFolded = _foldToAscii(clean);
    if (_isIgnoredChunk(clean, asciiFolded)) {
      return null;
    }

    final isSingleLine = !clean.contains('\n');
    final looksLikeTabularRow = isSingleLine &&
        !_smsSentenceHintsRegex.hasMatch(asciiFolded) &&
        (_startsWithDateRegex.hasMatch(clean) ||
            _explicitPlusAmountRegex.hasMatch(clean) ||
            clean.contains(';') ||
            clean.contains('\t') ||
            clean.contains('|'));

    if (!looksLikeTabularRow) {
      final parsedSms = await SmsExpenseDetector.instance.parseBankSms(clean);
      if (parsedSms != null && parsedSms.amount > 0) {
        return BulkParsedEntry(
          bankName: parsedSms.bankName,
          merchant: parsedSms.merchant,
          amount: parsedSms.amount,
          category: parsedSms.category,
          isIncome: parsedSms.isIncome,
          isRefund: parsedSms.isRefund,
          rawSnippet: _buildSnippet(clean),
          sourceType: 'sms',
        );
      }
    }

    return _parseStatementRow(clean);
  }

  BulkParsedEntry? _parseStatementRow(String line) {
    final clean = line.trim();
    if (clean.isEmpty) return null;

    final asciiFolded = _foldToAscii(clean);
    if (_isIgnoredChunk(clean, asciiFolded)) {
      return null;
    }

    // CSV / TSV ayırıcılarını normalize et (tırnaklı sayıları koruyarak)
    var working = clean.replaceAllMapped(
      RegExp(r'"([^"]*)"'),
      (m) => m.group(1) ?? '',
    );
    working = working.replaceAll(RegExp(r'[;\t|]+'), ' ');

    // Tarih, saat, IBAN ve maskeli kart numaralarını ayıkla
    working = working.replaceAll(
      RegExp(r'\b\d{1,4}[./-]\d{1,2}[./-]\d{2,4}\b'),
      ' ',
    );
    working = working.replaceAll(
      RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b'),
      ' ',
    );
    working = working.replaceAll(
      RegExp(r'\bTR\d{2}(?:\s*\d{4}){5}\s*\d{2}\b', caseSensitive: false),
      ' ',
    );
    working = working.replaceAll(RegExp(r'\b\d{4,6}[*xX•]{2,}\d{4}\b'), ' ');
    working = working.replaceAll(RegExp(r'[*xX]{2,}\s*\d{4}'), ' ');
    working = working.replaceAll(
      RegExp(
        r"\b\d{4}\s*(?:no[.'’\s]{0,2}lu|numaral[ıiİ]|sonu)\b",
        caseSensitive: false,
      ),
      ' ',
    );
    working = working.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (working.isEmpty) return null;

    final amountRegex = RegExp(
      r'(?<![A-Za-zÇĞİÖŞÜçğıöşü\d])([+-]?)\s*(TL|TRY|₺)?\s*(\d{1,3}(?:[.\u00A0\u202F]\d{3})*(?:[.,]\d{1,2})?|\d+(?:[.,]\d{1,2})?)\s*(TL|TRY|₺)?(?![A-Za-zÇĞİÖŞÜçğıöşü\d])',
      caseSensitive: false,
    );

    final candidates = <_StatementAmountMatch>[];
    for (final match in amountRegex.allMatches(working)) {
      final sign = (match.group(1) ?? '').trim();
      final prefixCurrency = match.group(2);
      final rawNumber = (match.group(3) ?? '').trim();
      final suffixCurrency = match.group(4);
      final hasCurrency = prefixCurrency != null || suffixCurrency != null;
      final hasDecimal = RegExp(r'[.,]\d{1,2}$').hasMatch(rawNumber);
      final hasThousands =
          RegExp(r'^\d{1,3}(?:[.\u00A0\u202F]\d{3})+$').hasMatch(rawNumber);

      if (!hasCurrency && !hasDecimal && sign.isEmpty && !hasThousands) {
        continue;
      }

      final parsedAmount =
          AiVisionService.instance.parseAmountValue(rawNumber).abs();
      if (parsedAmount > 0 && parsedAmount < 10000000) {
        candidates.add(
          _StatementAmountMatch(
            start: match.start,
            end: match.end,
            sign: sign,
            amount: parsedAmount,
          ),
        );
      }
    }

    if (candidates.isEmpty) return null;

    // Ekstre satırında hem işlem tutarı hem sonda bakiye varsa işaretli olanı veya ilk tutarı seç
    final selectedAmount = candidates.firstWhere(
      (c) => c.sign.isNotEmpty,
      orElse: () => candidates.first,
    );

    final isRefund = RegExp(
      r'\b(?:iade|iadesi|iadedir|geri\s+odeme|iptal)\b',
    ).hasMatch(asciiFolded);

    final bool isIncome;
    if (selectedAmount.sign == '+') {
      isIncome = true;
    } else if (selectedAmount.sign == '-') {
      isIncome = false;
    } else {
      isIncome = isRefund ||
          RegExp(
            r'\b(?:gelen\s+(?:fast|eft|havale|transfer)|alacak|maas|yatirilan|yatan|hesabiniza)\b',
          ).hasMatch(asciiFolded);
    }

    final bankName = _detectBankName(asciiFolded);

    // Tutar ve varsa sondaki bakiye sütununu çıkararak temiz mağaza/açıklama metni elde et
    var merchantRaw = working;
    for (final c in candidates.reversed) {
      merchantRaw =
          '${merchantRaw.substring(0, c.start)} ${merchantRaw.substring(c.end)}';
    }
    merchantRaw = merchantRaw
        .replaceAll(RegExp(r'\b(?:TL|TRY)\b|₺', caseSensitive: false), ' ')
        .replaceAll(RegExp(r'^[\s\-/:;,|]+|[\s\-/:;,|]+$'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();

    final merchant = merchantRaw.length >= 2
        ? merchantRaw
        : (isRefund
            ? 'İade / İptal'
            : (isIncome ? 'Gelen Transfer' : 'Banka İşlemi'));

    final expenseCategories = buildDefaultExpenseCategories();
    final suggested = suggestCategoryForNote(merchant, expenseCategories) ??
        suggestCategoryForNote(
          _normalizeTurkishLower(merchant),
          expenseCategories,
        );
    final category = suggested?.name ?? 'Diğer';

    return BulkParsedEntry(
      bankName: bankName,
      merchant: merchant,
      amount: selectedAmount.amount,
      category: category,
      isIncome: isIncome,
      isRefund: isRefund,
      rawSnippet: _buildSnippet(clean),
      sourceType: 'statement',
    );
  }

  bool _isIgnoredChunk(String clean, String asciiFolded) {
    for (final pattern in _ignoredOtpAndPromoPatterns) {
      if (pattern.hasMatch(asciiFolded)) {
        return true;
      }
    }

    if (_balanceSummaryPhraseRegex.hasMatch(asciiFolded) &&
        !_transactionActionRegex.hasMatch(asciiFolded)) {
      return true;
    }

    // Saf tablo başlığı satırlarını ele (örn: "Tarih | Açıklama | Tutar | Bakiye")
    final words = asciiFolded
        .split(RegExp(r'[\s,;|\t/\\:-]+'))
        .where((w) => w.isNotEmpty)
        .toList();
    if (words.isEmpty) return true;
    final allHeaderWords = words.every((w) => _headerTokens.contains(w));
    if (allHeaderWords) return true;

    return false;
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

  String _normalizeTurkishLower(String text) {
    return text
        .replaceAll('\u0130', 'i')
        .toLowerCase()
        .replaceAll('\u0307', '');
  }

  String _foldToAscii(String text) {
    return _normalizeTurkishLower(text)
        .replaceAll('ı', 'i')
        .replaceAll('ş', 's')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
  }

  String _buildSnippet(String text) {
    final compact = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (compact.length <= 120) return compact;
    return '${compact.substring(0, 117)}...';
  }
}

class _StatementAmountMatch {
  final int start;
  final int end;
  final String sign;
  final double amount;

  const _StatementAmountMatch({
    required this.start,
    required this.end,
    required this.sign,
    required this.amount,
  });
}
