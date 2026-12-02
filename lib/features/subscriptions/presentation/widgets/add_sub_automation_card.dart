import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme_colors.dart';

// ── 4. Akıllı Takip & Bildirimler Kartı ──────────────────────────────────────

class AddSubAutomationCard extends StatelessWidget {
  final bool reminderEnabled;
  final bool autoLogEnabled;
  final VoidCallback onToggleReminder;
  final VoidCallback onToggleAutoLog;

  const AddSubAutomationCard({
    super.key,
    required this.reminderEnabled,
    required this.autoLogEnabled,
    required this.onToggleReminder,
    required this.onToggleAutoLog,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'AKILLI TAKİP VE BİLDİRİMLER',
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
              Icon(Icons.verified, size: 16, color: context.accentGreen),
            ],
          ),
          const SizedBox(height: 14),

          // Hatırlatıcı toggle
          _ToggleRow(
            icon: Icons.notifications_active_outlined,
            title: 'Yenilemeden 2 gün önce uyar',
            subtitle: 'Ön bildirim ve limit kontrolü',
            value: reminderEnabled,
            onToggle: onToggleReminder,
          ),
          const SizedBox(height: 4),

          Container(height: 1, color: context.surfaceMidColor),
          const SizedBox(height: 4),

          // Otomatik gider toggle
          _ToggleRow(
            icon: Icons.receipt_long_outlined,
            title: 'Otomatik Gider Olarak Kaydet',
            subtitle: 'Hesap bakiyesinden senkron düşer',
            value: autoLogEnabled,
            onToggle: onToggleAutoLog,
          ),
          const SizedBox(height: 12),

          // Bilgi banner
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outlined,
                  size: 18,
                  color: context.textPrimary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Abonelik yenilenme günü geldiğinde işlem otomatik kaydedilir ve aylık bütçe grafiğiniz güncellenir.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: context.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final VoidCallback onToggle;

  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: context.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: context.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: context.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Custom Toggle
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              onToggle();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 24,
              decoration: BoxDecoration(
                color: value
                    ? context.primaryButtonBg
                    : (context.isDark
                        ? context.borderSubtle
                        : Theme.of(context).colorScheme.surfaceContainerHighest),
                borderRadius: BorderRadius.circular(12),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment:
                    value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  margin: const EdgeInsets.all(2),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? context.primaryButtonFg : Colors.white,
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
