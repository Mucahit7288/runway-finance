import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../data/subscription_brand_catalog.dart';

// ═══════════════════════════════════════════════════════════
//  Popüler Servis Modeli
// ═══════════════════════════════════════════════════════════
class PopularService {
  final String name;
  final String shortLabel;
  final String subLabel;
  final String category;
  final double monthlyPrice;
  final IconData icon;
  final Color iconColor;
  final String? iconKey;
  final String? colorHex;

  const PopularService({
    required this.name,
    required this.shortLabel,
    required this.subLabel,
    required this.category,
    required this.monthlyPrice,
    required this.icon,
    required this.iconColor,
    this.iconKey,
    this.colorHex,
  });

  factory PopularService.fromPreset(SubscriptionBrandPreset preset) {
    return PopularService(
      name: preset.name,
      shortLabel: preset.shortLabel,
      subLabel: preset.subLabel,
      category: preset.category,
      monthlyPrice: preset.defaultPrice,
      icon: preset.icon,
      iconColor: preset.color,
      iconKey: preset.iconKey,
      colorHex: preset.colorHex,
    );
  }

  String get emoji {
    if (name.contains('Spotify')) return '🎵';
    if (name.contains('Netflix')) return '🎬';
    if (name.contains('YouTube')) return '▶️';
    if (name.contains('Claude')) return '🧠';
    if (name.contains('ChatGPT')) return '🤖';
    if (name.contains('Vodafone') || name.contains('Turkcell')) return '📡';
    if (name.contains('Telekom')) return '🌐';
    if (name.contains('iCloud') || name.contains('Google One')) return '☁️';
    if (name.contains('MACFit')) return '💪';
    if (name.contains('Kira')) return '🏠';
    return '📦';
  }
}

const popularServices = [
  PopularService(
    name: 'Spotify',
    shortLabel: 'Spotify',
    subLabel: 'Müzik',
    category: 'Müzik & Yayın',
    monthlyPrice: 89.99,
    icon: Icons.graphic_eq,
    iconColor: Color(0xFF1DB954),
    iconKey: 'music',
    colorHex: '#1DB954',
  ),
  PopularService(
    name: 'Netflix',
    shortLabel: 'Netflix',
    subLabel: 'Dizi & Film',
    category: 'Film & Dizi',
    monthlyPrice: 149.99,
    icon: Icons.movie,
    iconColor: Color(0xFFE50914),
    iconKey: 'movie',
    colorHex: '#E50914',
  ),
  PopularService(
    name: 'YouTube Premium',
    shortLabel: 'YouTube',
    subLabel: 'Premium',
    category: 'Video & Eğlence',
    monthlyPrice: 79.99,
    icon: Icons.play_circle_filled,
    iconColor: Color(0xFFFF0000),
    iconKey: 'play',
    colorHex: '#FF0000',
  ),
  PopularService(
    name: 'Claude Pro',
    shortLabel: 'Claude',
    subLabel: 'Pro',
    category: 'Yapay Zeka',
    monthlyPrice: 699.00,
    icon: Icons.psychology_alt_outlined,
    iconColor: Color(0xFFD97757),
    iconKey: 'claude',
    colorHex: '#D97757',
  ),
  PopularService(
    name: 'Vodafone',
    shortLabel: 'Vodafone',
    subLabel: 'Mobil',
    category: 'Fatura',
    monthlyPrice: 349.00,
    icon: Icons.cell_tower,
    iconColor: Color(0xFFE60000),
    iconKey: 'telecom',
    colorHex: '#E60000',
  ),
  PopularService(
    name: 'ChatGPT Plus',
    shortLabel: 'ChatGPT',
    subLabel: 'Plus',
    category: 'Yapay Zeka',
    monthlyPrice: 649.00,
    icon: Icons.auto_awesome,
    iconColor: Color(0xFF10A37F),
    iconKey: 'ai',
    colorHex: '#10A37F',
  ),
  PopularService(
    name: 'Apple iCloud+',
    shortLabel: 'iCloud+',
    subLabel: 'Depolama',
    category: 'Bulut & Depolama',
    monthlyPrice: 39.99,
    icon: Icons.cloud,
    iconColor: Color(0xFF3B82F6),
    iconKey: 'cloud',
    colorHex: '#3B82F6',
  ),
  PopularService(
    name: 'Turkcell',
    shortLabel: 'Turkcell',
    subLabel: 'Mobil',
    category: 'Fatura',
    monthlyPrice: 399.00,
    icon: Icons.signal_cellular_alt,
    iconColor: Color(0xFFF5B800),
    iconKey: 'signal',
    colorHex: '#F5B800',
  ),
  PopularService(
    name: 'Amazon Prime',
    shortLabel: 'Prime',
    subLabel: 'Alışveriş',
    category: 'Alışveriş',
    monthlyPrice: 39.00,
    icon: Icons.local_shipping_outlined,
    iconColor: Color(0xFF00A8E1),
    iconKey: 'shopping',
    colorHex: '#00A8E1',
  ),
  PopularService(
    name: 'MACFit Spor',
    shortLabel: 'MACFit',
    subLabel: 'Kulüp',
    category: 'Spor & Sağlık',
    monthlyPrice: 850.00,
    icon: Icons.fitness_center,
    iconColor: Color(0xFFF97316),
    iconKey: 'fitness',
    colorHex: '#F97316',
  ),
];

// ── 1. Popüler Servis Karuzeli ─────────────────────────────────────────────────

class AddSubServiceCarousel extends StatelessWidget {
  final PopularService? selected;
  final bool isCustom;
  final ValueChanged<PopularService> onSelect;
  final VoidCallback onCustom;

  const AddSubServiceCarousel({
    super.key,
    required this.selected,
    required this.isCustom,
    required this.onSelect,
    required this.onCustom,
  });

  void _openAllBrandsModal(BuildContext context) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _AllSubscriptionBrandsSheet(
        selectedName: selected?.name,
        onSelectBrand: (preset) {
          Navigator.of(sheetContext).pop();
          onSelect(PopularService.fromPreset(preset));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Başlık satırı
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'HIZLI SEÇİM (POPÜLER SERVİSLER)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                  color: context.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _openAllBrandsModal(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Tümünü Gör',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.accentGreen,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        Icons.chevron_right,
                        size: 15,
                        color: context.accentGreen,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Yatay kaydırılabilir servis listesi
        SizedBox(
          height: 70,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.zero,
            children: [
              ...popularServices.map((svc) {
                final isSelected = selected?.name == svc.name;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: _ServicePill(
                    service: svc,
                    isSelected: isSelected,
                    onTap: () => onSelect(svc),
                  ),
                );
              }),
              // Özel Servis
              _CustomServicePill(
                isSelected: isCustom,
                onTap: onCustom,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ServicePill extends StatelessWidget {
  final PopularService service;
  final bool isSelected;
  final VoidCallback onTap;

  const _ServicePill({
    required this.service,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brandColor = service.iconColor == AppColors.onSurface
        ? context.textPrimary
        : service.iconColor;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? context.primaryButtonBg : context.cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? context.primaryButtonBg
                : brandColor.withValues(alpha: context.isDark ? 0.22 : 0.14),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isSelected ? 0.12 : 0.04),
              blurRadius: isSelected ? 10 : 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Renkli marka ikon kutusu
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: isSelected
                    ? context.primaryButtonFg.withValues(alpha: 0.15)
                    : brandColor.withValues(
                        alpha: context.isDark ? 0.20 : 0.12,
                      ),
                borderRadius: BorderRadius.circular(8),
                border: isSelected
                    ? null
                    : Border.all(
                        color: brandColor.withValues(alpha: 0.24),
                        width: 1,
                      ),
              ),
              child: Icon(
                service.icon,
                size: 16,
                color: isSelected ? context.primaryButtonFg : brandColor,
              ),
            ),
            const SizedBox(width: 8),
            // Ad + alt etiket
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  service.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isSelected
                        ? context.primaryButtonFg
                        : context.textPrimary,
                  ),
                ),
                Text(
                  service.subLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isSelected
                        ? context.primaryButtonFg.withValues(alpha: 0.72)
                        : context.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomServicePill extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onTap;

  const _CustomServicePill({required this.isSelected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? context.primaryButtonBg : context.surfaceLowColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.add_circle_outlined,
              size: 18,
              color: isSelected ? context.primaryButtonFg : context.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              'Özel Servis',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color:
                    isSelected ? context.primaryButtonFg : context.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllSubscriptionBrandsSheet extends StatefulWidget {
  final String? selectedName;
  final ValueChanged<SubscriptionBrandPreset> onSelectBrand;

  const _AllSubscriptionBrandsSheet({
    required this.selectedName,
    required this.onSelectBrand,
  });

  @override
  State<_AllSubscriptionBrandsSheet> createState() =>
      _AllSubscriptionBrandsSheetState();
}

class _AllSubscriptionBrandsSheetState
    extends State<_AllSubscriptionBrandsSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<SubscriptionBrandPreset> get _filteredBrands {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return kSubscriptionBrands;
    return kSubscriptionBrands.where((b) {
      return b.name.toLowerCase().contains(q) ||
          b.shortLabel.toLowerCase().contains(q) ||
          b.subLabel.toLowerCase().contains(q) ||
          b.category.toLowerCase().contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredBrands;
    final sheetHeight = MediaQuery.sizeOf(context).height * 0.78;

    return Container(
      height: sheetHeight,
      decoration: BoxDecoration(
        color: context.bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: context.borderSubtle,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tüm Servisler',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: context.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${kSubscriptionBrands.length} popüler marka ve fatura şablonu',
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: context.textMuted),
                  tooltip: 'Kapat',
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Container(
              decoration: BoxDecoration(
                color: context.cardColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: context.isDark
                      ? context.borderSubtle
                      : AppColors.surfaceVariant,
                ),
              ),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (val) => setState(() => _query = val),
                style: TextStyle(fontSize: 14, color: context.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Servis ara (YouTube, Claude, Vodafone...)',
                  hintStyle: TextStyle(fontSize: 13, color: context.textMuted),
                  prefixIcon: Icon(
                    Icons.search,
                    size: 20,
                    color: context.textMuted,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          icon: Icon(
                            Icons.clear,
                            size: 18,
                            color: context.textMuted,
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Aramanızla eşleşen servis bulunamadı.',
                        style: TextStyle(
                          fontSize: 14,
                          color: context.textMuted,
                        ),
                      ),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
                    physics: const BouncingScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 86,
                    ),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final brand = filtered[index];
                      final isSelected = widget.selectedName == brand.name;
                      return Material(
                        color: context.cardColor,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () => widget.onSelectBrand(brand),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? brand.color
                                    : (context.isDark
                                        ? context.borderSubtle
                                        : AppColors.surfaceVariant),
                                width: isSelected ? 1.5 : 1,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: brand.color.withValues(
                                      alpha: context.isDark ? 0.22 : 0.13,
                                    ),
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color:
                                          brand.color.withValues(alpha: 0.28),
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(
                                    brand.icon,
                                    size: 20,
                                    color: brand.color,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        brand.shortLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: context.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        brand.subLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: context.textMuted,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        CalculationUtils.formatCurrency(
                                          brand.defaultPrice,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: brand.color,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
