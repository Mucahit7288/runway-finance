import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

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

  const PopularService({
    required this.name,
    required this.shortLabel,
    required this.subLabel,
    required this.category,
    required this.monthlyPrice,
    required this.icon,
    required this.iconColor,
  });

  String get emoji {
    if (name.contains('Spotify')) return '🎵';
    if (name.contains('Netflix')) return '🎬';
    if (name.contains('YouTube')) return '▶️';
    if (name.contains('iCloud')) return '☁️';
    if (name.contains('ChatGPT')) return '🤖';
    if (name.contains('MACFit')) return '💪';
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
    iconColor: AppColors.secondaryContainer,
  ),
  PopularService(
    name: 'Netflix',
    shortLabel: 'Netflix',
    subLabel: 'Dizi & Film',
    category: 'Film & Dizi',
    monthlyPrice: 149.99,
    icon: Icons.movie,
    iconColor: Color(0xFFF23D5C),
  ),
  PopularService(
    name: 'YouTube Premium',
    shortLabel: 'YouTube',
    subLabel: 'Premium',
    category: 'Video & Eğlence',
    monthlyPrice: 79.99,
    icon: Icons.play_circle,
    iconColor: AppColors.error,
  ),
  PopularService(
    name: 'Apple iCloud+',
    shortLabel: 'iCloud+',
    subLabel: 'Depolama',
    category: 'Bulut & Depolama',
    monthlyPrice: 39.99,
    icon: Icons.cloud,
    iconColor: Color(0xFF565E74),
  ),
  PopularService(
    name: 'ChatGPT Plus',
    shortLabel: 'ChatGPT',
    subLabel: 'Plus',
    category: 'Yapay Zeka',
    monthlyPrice: 649.00,
    icon: Icons.auto_awesome,
    iconColor: AppColors.secondary,
  ),
  PopularService(
    name: 'MACFit Spor',
    shortLabel: 'MACFit',
    subLabel: 'Kulüp',
    category: 'Spor & Sağlık',
    monthlyPrice: 850.00,
    icon: Icons.fitness_center,
    iconColor: AppColors.onSurface,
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
                final isSelected = selected == svc;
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
    final effectiveIconColor = isSelected
        ? context.primaryButtonFg
        : (service.iconColor == AppColors.onSurface
            ? context.textPrimary
            : service.iconColor);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? context.primaryButtonBg : context.cardColor,
          borderRadius: BorderRadius.circular(12),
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
            // İkon kutusu
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: isSelected
                    ? context.primaryButtonFg.withValues(alpha: 0.15)
                    : context.surfaceLowColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                service.icon,
                size: 16,
                color: effectiveIconColor,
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
                        ? context.primaryButtonFg.withValues(alpha: 0.7)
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
