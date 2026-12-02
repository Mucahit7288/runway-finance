import 'package:flutter/material.dart';

/// Önceden tanımlı abonelik marka/servis şablonu.
class SubscriptionBrandPreset {
  final String name;
  final String shortLabel;
  final String subLabel;
  final String category;
  final double defaultPrice;
  final String iconKey;
  final String colorHex;
  final IconData icon;
  final Color color;
  final List<String> aliases;

  const SubscriptionBrandPreset({
    required this.name,
    required this.shortLabel,
    required this.subLabel,
    required this.category,
    required this.defaultPrice,
    required this.iconKey,
    required this.colorHex,
    required this.icon,
    required this.color,
    this.aliases = const [],
  });
}

/// Çözümlenmiş abonelik ikon & renk stili.
typedef SubscriptionResolvedStyle = ({
  IconData icon,
  Color color,
  String iconKey,
  String colorHex,
});

const String kDefaultSubscriptionIconKey = 'subscriptions';
const String kDefaultSubscriptionColorHex = '#6366F1';
const Color kDefaultSubscriptionColor = Color(0xFF6366F1);

/// Popüler Türk ve global abonelik markaları kataloğu (18 servis).
const List<SubscriptionBrandPreset> kSubscriptionBrands = [
  SubscriptionBrandPreset(
    name: 'YouTube Premium',
    shortLabel: 'YouTube',
    subLabel: 'Premium',
    category: 'Video & Eğlence',
    defaultPrice: 79.99,
    iconKey: 'play',
    colorHex: '#FF0000',
    icon: Icons.play_circle_filled,
    color: Color(0xFFFF0000),
    aliases: ['youtube', 'yt premium'],
  ),
  SubscriptionBrandPreset(
    name: 'Spotify',
    shortLabel: 'Spotify',
    subLabel: 'Müzik',
    category: 'Müzik & Yayın',
    defaultPrice: 89.99,
    iconKey: 'music',
    colorHex: '#1DB954',
    icon: Icons.graphic_eq,
    color: Color(0xFF1DB954),
    aliases: ['spotify'],
  ),
  SubscriptionBrandPreset(
    name: 'Claude Pro',
    shortLabel: 'Claude',
    subLabel: 'Pro',
    category: 'Yapay Zeka',
    defaultPrice: 699.00,
    iconKey: 'claude',
    colorHex: '#D97757',
    icon: Icons.psychology_alt_outlined,
    color: Color(0xFFD97757),
    aliases: ['claude', 'anthropic'],
  ),
  SubscriptionBrandPreset(
    name: 'ChatGPT Plus',
    shortLabel: 'ChatGPT',
    subLabel: 'Plus',
    category: 'Yapay Zeka',
    defaultPrice: 649.00,
    iconKey: 'ai',
    colorHex: '#10A37F',
    icon: Icons.auto_awesome,
    color: Color(0xFF10A37F),
    aliases: ['chatgpt', 'openai', 'gpt'],
  ),
  SubscriptionBrandPreset(
    name: 'Netflix',
    shortLabel: 'Netflix',
    subLabel: 'Dizi & Film',
    category: 'Film & Dizi',
    defaultPrice: 149.99,
    iconKey: 'movie',
    colorHex: '#E50914',
    icon: Icons.movie,
    color: Color(0xFFE50914),
    aliases: ['netflix'],
  ),
  SubscriptionBrandPreset(
    name: 'Vodafone',
    shortLabel: 'Vodafone',
    subLabel: 'Mobil',
    category: 'Fatura',
    defaultPrice: 349.00,
    iconKey: 'telecom',
    colorHex: '#E60000',
    icon: Icons.cell_tower,
    color: Color(0xFFE60000),
    aliases: ['vodafone'],
  ),
  SubscriptionBrandPreset(
    name: 'Turkcell',
    shortLabel: 'Turkcell',
    subLabel: 'Mobil',
    category: 'Fatura',
    defaultPrice: 399.00,
    iconKey: 'signal',
    colorHex: '#F5B800',
    icon: Icons.signal_cellular_alt,
    color: Color(0xFFF5B800),
    aliases: ['turkcell', 'superonline'],
  ),
  SubscriptionBrandPreset(
    name: 'Türk Telekom',
    shortLabel: 'Türk Telekom',
    subLabel: 'İnternet',
    category: 'Fatura',
    defaultPrice: 429.00,
    iconKey: 'wifi',
    colorHex: '#005BAC',
    icon: Icons.wifi,
    color: Color(0xFF005BAC),
    aliases: ['turk telekom', 'türk telekom', 'ttnet', 'internet'],
  ),
  SubscriptionBrandPreset(
    name: 'Amazon Prime',
    shortLabel: 'Prime',
    subLabel: 'Alışveriş',
    category: 'Alışveriş',
    defaultPrice: 39.00,
    iconKey: 'shopping',
    colorHex: '#00A8E1',
    icon: Icons.local_shipping_outlined,
    color: Color(0xFF00A8E1),
    aliases: ['amazon', 'prime'],
  ),
  SubscriptionBrandPreset(
    name: 'Disney+',
    shortLabel: 'Disney+',
    subLabel: 'Dizi & Film',
    category: 'Film & Dizi',
    defaultPrice: 134.99,
    iconKey: 'star',
    colorHex: '#1E40AF',
    icon: Icons.auto_fix_high,
    color: Color(0xFF1E40AF),
    aliases: ['disney'],
  ),
  SubscriptionBrandPreset(
    name: 'Exxen',
    shortLabel: 'Exxen',
    subLabel: 'Yayın',
    category: 'Film & Dizi',
    defaultPrice: 160.90,
    iconKey: 'tv',
    colorHex: '#EAB308',
    icon: Icons.live_tv,
    color: Color(0xFFEAB308),
    aliases: ['exxen', 'blutv', 'gain', 'tod'],
  ),
  SubscriptionBrandPreset(
    name: 'Apple iCloud+',
    shortLabel: 'iCloud+',
    subLabel: 'Depolama',
    category: 'Bulut & Depolama',
    defaultPrice: 39.99,
    iconKey: 'cloud',
    colorHex: '#3B82F6',
    icon: Icons.cloud,
    color: Color(0xFF3B82F6),
    aliases: ['icloud', 'apple'],
  ),
  SubscriptionBrandPreset(
    name: 'Google One',
    shortLabel: 'Google One',
    subLabel: 'Bulut',
    category: 'Bulut & Depolama',
    defaultPrice: 49.99,
    iconKey: 'cloud_done',
    colorHex: '#4285F4',
    icon: Icons.cloud_done_outlined,
    color: Color(0xFF4285F4),
    aliases: ['google one', 'google drive'],
  ),
  SubscriptionBrandPreset(
    name: 'PlayStation Plus',
    shortLabel: 'PS Plus',
    subLabel: 'Oyun',
    category: 'Oyun',
    defaultPrice: 240.00,
    iconKey: 'gaming',
    colorHex: '#00439C',
    icon: Icons.sports_esports,
    color: Color(0xFF00439C),
    aliases: ['playstation', 'ps plus', 'psn'],
  ),
  SubscriptionBrandPreset(
    name: 'Xbox Game Pass',
    shortLabel: 'Game Pass',
    subLabel: 'Oyun',
    category: 'Oyun',
    defaultPrice: 209.00,
    iconKey: 'gamepad',
    colorHex: '#107C10',
    icon: Icons.gamepad_outlined,
    color: Color(0xFF107C10),
    aliases: ['xbox', 'game pass'],
  ),
  SubscriptionBrandPreset(
    name: 'MACFit Spor',
    shortLabel: 'MACFit',
    subLabel: 'Kulüp',
    category: 'Spor & Sağlık',
    defaultPrice: 850.00,
    iconKey: 'fitness',
    colorHex: '#F97316',
    icon: Icons.fitness_center,
    color: Color(0xFFF97316),
    aliases: ['macfit', 'spor', 'gym', 'fitness'],
  ),
  SubscriptionBrandPreset(
    name: 'Kira & Aidat',
    shortLabel: 'Kira',
    subLabel: 'Konut',
    category: 'Konut & Kira',
    defaultPrice: 15000.00,
    iconKey: 'home',
    colorHex: '#8B5CF6',
    icon: Icons.home_outlined,
    color: Color(0xFF8B5CF6),
    aliases: ['kira', 'aidat', 'konut', 'yurt'],
  ),
  SubscriptionBrandPreset(
    name: 'Elektrik / Su / Gaz',
    shortLabel: 'Faturalar',
    subLabel: 'Enerji',
    category: 'Fatura',
    defaultPrice: 750.00,
    iconKey: 'bolt',
    colorHex: '#0EA5E9',
    icon: Icons.bolt_outlined,
    color: Color(0xFF0EA5E9),
    aliases: ['elektrik', 'su', 'dogalgaz', 'doğalgaz', 'gaz', 'fatura'],
  ),
];

/// Kullanıcıların özel abonelikler için seçebileceği ikon haritası.
const Map<String, IconData> kSubscriptionIconOptions = {
  'subscriptions': Icons.subscriptions_outlined,
  'play': Icons.play_circle_filled,
  'music': Icons.graphic_eq,
  'claude': Icons.psychology_alt_outlined,
  'ai': Icons.auto_awesome,
  'movie': Icons.movie,
  'telecom': Icons.cell_tower,
  'signal': Icons.signal_cellular_alt,
  'wifi': Icons.wifi,
  'shopping': Icons.local_shipping_outlined,
  'star': Icons.auto_fix_high,
  'tv': Icons.live_tv,
  'cloud': Icons.cloud,
  'cloud_done': Icons.cloud_done_outlined,
  'gaming': Icons.sports_esports,
  'gamepad': Icons.gamepad_outlined,
  'fitness': Icons.fitness_center,
  'home': Icons.home_outlined,
  'bolt': Icons.bolt_outlined,
};

/// Canlı renk paleti (12 renk).
const List<String> kSubscriptionColorPalette = [
  '#FF0000',
  '#1DB954',
  '#D97757',
  '#10A37F',
  '#005BAC',
  '#F5B800',
  '#8B5CF6',
  '#EC4899',
  '#0EA5E9',
  '#F97316',
  '#6366F1',
  '#14B8A6',
];

String _normalizeTr(String input) {
  return input
      .trim()
      .toLowerCase()
      .replaceAll('İ', 'i')
      .replaceAll('ı', 'i')
      .replaceAll('ü', 'u')
      .replaceAll('ö', 'o')
      .replaceAll('ş', 's')
      .replaceAll('ç', 'c')
      .replaceAll('ğ', 'g');
}

/// `#RRGGBB` veya `#AARRGGBB` hex stringini [Color] değerine çevirir.
Color colorFromHex(
  String hex, {
  Color fallback = kDefaultSubscriptionColor,
}) {
  final cleaned = hex.trim().replaceFirst('#', '');
  if (cleaned.length == 6) {
    final value = int.tryParse('FF$cleaned', radix: 16);
    if (value != null) return Color(value);
  } else if (cleaned.length == 8) {
    final value = int.tryParse(cleaned, radix: 16);
    if (value != null) return Color(value);
  }
  return fallback;
}

/// [Color] değerini `#RRGGBB` formatında hex stringe çevirir.
String colorToHex(Color color) {
  final rgb = color.toARGB32() & 0x00FFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

/// Abonelik adını kataloğumuzdaki bilinen markalarla eşleştirir.
SubscriptionBrandPreset? matchSubscriptionBrand(String name) {
  final normalized = _normalizeTr(name);
  if (normalized.isEmpty) return null;

  for (final brand in kSubscriptionBrands) {
    final brandNorm = _normalizeTr(brand.name);
    if (normalized == brandNorm || normalized.contains(brandNorm)) {
      return brand;
    }
    for (final alias in brand.aliases) {
      if (normalized.contains(_normalizeTr(alias))) {
        return brand;
      }
    }
  }
  return null;
}

/// Öncelik sırası: açık `iconKey`/`colorHex` -> bilinen marka eşleşmesi -> varsayılan stil.
SubscriptionResolvedStyle resolveSubscriptionStyle({
  required String name,
  String? iconKey,
  String? colorHex,
}) {
  final matched = matchSubscriptionBrand(name);

  final trimmedIconKey = iconKey?.trim();
  final resolvedIconKey = (trimmedIconKey != null &&
          trimmedIconKey.isNotEmpty &&
          kSubscriptionIconOptions.containsKey(trimmedIconKey))
      ? trimmedIconKey
      : (matched?.iconKey ?? kDefaultSubscriptionIconKey);

  final resolvedIcon = kSubscriptionIconOptions[resolvedIconKey] ??
      matched?.icon ??
      Icons.subscriptions_outlined;

  final trimmedColorHex = colorHex?.trim();
  final hasExplicitColor =
      trimmedColorHex != null && trimmedColorHex.isNotEmpty;
  final resolvedColorHex = hasExplicitColor
      ? trimmedColorHex
      : (matched?.colorHex ?? kDefaultSubscriptionColorHex);
  final resolvedColor = colorFromHex(
    resolvedColorHex,
    fallback: matched?.color ?? kDefaultSubscriptionColor,
  );

  return (
    icon: resolvedIcon,
    color: resolvedColor,
    iconKey: resolvedIconKey,
    colorHex: colorToHex(resolvedColor),
  );
}
