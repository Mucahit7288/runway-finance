import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';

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
        color: AppColors.surfaceContainerLowest,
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
          const Row(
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
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(width: 8),
              Icon(Icons.verified, size: 16, color: AppColors.secondary),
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

          Container(height: 1, color: AppColors.surfaceContainer),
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
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outlined,
                  size: 18,
                  color: AppColors.onSurface,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Abonelik yenilenme günü geldiğinde işlem otomatik kaydedilir ve aylık bütçe grafiğiniz güncellenir.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.onSurface,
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
              color: AppColors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.onSurface),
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
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.onSurfaceVariant,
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
                    ? AppColors.onSurface
                    : AppColors.surfaceContainerHighest,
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
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    boxShadow: [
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
