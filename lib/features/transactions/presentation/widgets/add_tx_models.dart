import 'package:flutter/material.dart';

/// İşlem tipi (Gider / Gelir / Transfer).
enum TxType { expense, income, transfer }

/// İşlem ekranında kullanılan hesap özeti modeli.
class AddTxAccountItem {
  final String id;
  final String name;
  final String shortName;
  final String balance;
  final IconData icon;

  const AddTxAccountItem({
    required this.id,
    required this.name,
    required this.shortName,
    required this.balance,
    required this.icon,
  });
}

/// Varsayılan nakit hesap öğesi.
const AddTxAccountItem kDefaultAddTxAccount = AddTxAccountItem(
  id: 'default_cash',
  name: 'Nakit Cüzdan',
  shortName: 'Nakit Cüzdan',
  balance: '0,00 ₺',
  icon: Icons.payments_outlined,
);

/// İşlem kategorisi modeli.
class AddTxCategory {
  final String name;
  final String shortLabel;
  final IconData icon;
  final bool isCustom;

  const AddTxCategory(
    this.name,
    this.shortLabel,
    this.icon, {
    this.isCustom = false,
  });

  factory AddTxCategory.custom(String name, IconData icon) {
    final trimmed = name.trim();
    final short =
        trimmed.length > 12 ? '${trimmed.substring(0, 11)}…' : trimmed;
    return AddTxCategory(trimmed, short, icon, isCustom: true);
  }
}

/// Varsayılan gider kategorileri.
List<AddTxCategory> buildDefaultExpenseCategories() => [
      const AddTxCategory('Market & Gıda', 'Market', Icons.shopping_bag_outlined),
      const AddTxCategory('Ulaşım & Yakıt', 'Ulaşım', Icons.directions_car_outlined),
      const AddTxCategory('Fatura & Hizmet', 'Fatura', Icons.receipt_long_outlined),
      const AddTxCategory('Eğlence & Sosyal', 'Eğlence', Icons.sports_esports_outlined),
      const AddTxCategory('Sağlık & Bakım', 'Sağlık', Icons.medical_services_outlined),
      const AddTxCategory('Eğitim & Gelişim', 'Eğitim', Icons.school_outlined),
      const AddTxCategory('Kira & Aidat', 'Kira', Icons.home_outlined),
      const AddTxCategory('Giyim & Moda', 'Giyim', Icons.checkroom_outlined),
      const AddTxCategory('Diğer', 'Diğer', Icons.more_horiz),
    ];

/// Varsayılan transfer kategorileri.
List<AddTxCategory> buildDefaultTransferCategories() => [
      const AddTxCategory('Kendi Hesabıma', 'Kendi Hesabım', Icons.sync_alt_outlined),
      const AddTxCategory('Kredi Kartı Ödemesi', 'Kredi Kartı', Icons.credit_card_outlined),
      const AddTxCategory('Kira Transferi', 'Kira', Icons.home_outlined),
      const AddTxCategory('Arkadaş / Aile', 'Arkadaş / Aile', Icons.people_outline),
      const AddTxCategory('Yatırım Hesabı', 'Yatırım', Icons.trending_up_outlined),
      const AddTxCategory('Borç / Alacak', 'Borç Ödeme', Icons.handshake_outlined),
      const AddTxCategory('Diğer', 'Diğer', Icons.more_horiz),
    ];

/// Varsayılan gelir kategorileri.
List<AddTxCategory> buildDefaultIncomeCategories() => [
      const AddTxCategory('Maaş', 'Maaş', Icons.payments_outlined),
      const AddTxCategory('Serbest Çalışma', 'Freelance', Icons.work_outline),
      const AddTxCategory('Yatırım Geliri', 'Yatırım', Icons.trending_up),
      const AddTxCategory('Kira Geliri', 'Kira Geliri', Icons.real_estate_agent_outlined),
      const AddTxCategory('Hediye & Prim', 'Hediye', Icons.card_giftcard_outlined),
      const AddTxCategory('Diğer', 'Diğer', Icons.more_horiz),
    ];

/// Türkçe karakterleri koruyarak küçük harfe dönüştürür.
String _normalizeTurkish(String input) {
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .trim();
}

const Map<String, List<String>> _kCategoryKeywordMap = {
  'Market & Gıda': [
    'migros',
    'bim',
    'a101',
    'şok',
    'sok',
    'carrefour',
    'file',
    'macro',
    'market',
    'kahve',
    'starbucks',
    'espresso',
    'yemek',
    'restoran',
    'lokanta',
    'kafe',
    'cafe',
    'fırın',
    'firin',
    'manav',
    'kasap',
    'getir',
    'yemeksepeti',
    'süt',
    'ekmek',
    'kahvaltı',
    'kahvalti',
  ],
  'Ulaşım & Yakıt': [
    'shell',
    'opet',
    'bp',
    'petrol',
    'total',
    'benzin',
    'mazot',
    'yakıt',
    'yakit',
    'akaryakıt',
    'akaryakit',
    'taksi',
    'bitaksi',
    'uber',
    'otobüs',
    'otobus',
    'metro',
    'metrobüs',
    'metrobus',
    'tramvay',
    'marmaray',
    'vapur',
    'martı',
    'marti',
    'istanbulkart',
    'ulaşım',
    'ulasim',
    'uçak',
    'ucak',
  ],
  'Sağlık & Bakım': [
    'eczane',
    'hastane',
    'doktor',
    'klinik',
    'sağlık',
    'saglik',
    'ilaç',
    'ilac',
    'muayene',
    'diş',
    'dis',
    'optik',
    'kuaför',
    'kuafor',
    'berber',
  ],
  'Fatura & Hizmet': [
    'elektrik',
    'su',
    'internet',
    'fatura',
    'doğalgaz',
    'dogalgaz',
    'igdaş',
    'igdas',
    'iski',
    'turkcell',
    'vodafone',
    'telekom',
    'superonline',
    'telefon',
    'gsm',
  ],
  'Eğlence & Sosyal': [
    'netflix',
    'spotify',
    'sinema',
    'youtube',
    'disney',
    'blutv',
    'exxen',
    'tiyatro',
    'konser',
    'oyun',
    'steam',
    'playstation',
    'xbox',
    'eğlence',
    'eglence',
    'bilet',
  ],
  'Kira & Aidat': [
    'kira',
    'aidat',
    'apartman',
  ],
  'Giyim & Moda': [
    'giyim',
    'kıyafet',
    'kiyafet',
    'ayakkabı',
    'ayakkabi',
    'zara',
    'lcw',
    'mavi',
    'koton',
    'mango',
  ],
  'Eğitim & Gelişim': [
    'eğitim',
    'egitim',
    'kurs',
    'kitap',
    'okul',
    'üniversite',
    'universite',
    'udemy',
  ],
  'Maaş': ['maaş', 'maas', 'avans'],
  'Serbest Çalışma': ['freelance', 'serbest', 'danışmanlık', 'danismanlik'],
  'Yatırım Geliri': ['temettü', 'temettu', 'faiz', 'hisse'],
  'Kira Geliri': ['kira geliri'],
  'Hediye & Prim': ['prim', 'ikramiye', 'hediye'],
  'Kredi Kartı Ödemesi': ['kredi kartı', 'kredi karti', 'ekstre'],
};

/// Not/başlık metnine göre en uygun kategoriyi önerir; eşleşme yoksa `null` döner.
AddTxCategory? suggestCategoryForNote(
  String note,
  List<AddTxCategory> availableCategories,
) {
  final normalized = _normalizeTurkish(note);
  if (normalized.length < 2) return null;

  final tokens = normalized
      .split(RegExp(r'[\s,.;:!?/\\()\-]+'))
      .where((t) => t.isNotEmpty)
      .toSet();

  for (final entry in _kCategoryKeywordMap.entries) {
    final targetCat = availableCategories.cast<AddTxCategory?>().firstWhere(
          (c) => c != null && c.name == entry.key,
          orElse: () => null,
        );
    if (targetCat == null) continue;

    for (final keyword in entry.value) {
      if (keyword.length <= 3) {
        // Kısa kelimelerde (örn. "su", "bp", "bim") yanlış eşleşmeyi önlemek için tam kelime eşleşmesi kullan
        if (tokens.contains(keyword)) {
          return targetCat;
        }
      } else if (normalized.contains(keyword)) {
        return targetCat;
      }
    }
  }

  return null;
}
