import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import 'notifications_models.dart';

// ── Üst Okunmamış Bar ─────────────────────────────────────────────────────────

class NotificationsTopBar extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onMarkAll;

  const NotificationsTopBar({
    super.key,
    required this.unreadCount,
    required this.onMarkAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              if (unreadCount > 0)
                const SizedBox(
                  width: 12,
                  height: 12,
                  child: NotificationsPulsingDot(),
                )
              else
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.secondary,
                  ),
                ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  unreadCount > 0
                      ? '$unreadCount okunmamış bildirim'
                      : 'Tüm bildirimler okundu',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: unreadCount > 0
                        ? AppColors.onSurface
                        : AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 0,
          child: GestureDetector(
            onTap: onMarkAll,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.done_all,
                    size: 15,
                    color: AppColors.onSurfaceVariant,
                  ),
                  SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Tümünü Okundu Say',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.3,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Animasyonlu kırmızı nokta ─────────────────────────────────────────────────

class NotificationsPulsingDot extends StatefulWidget {
  const NotificationsPulsingDot({super.key});

  @override
  State<NotificationsPulsingDot> createState() =>
      _NotificationsPulsingDotState();
}

class _NotificationsPulsingDotState extends State<NotificationsPulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _scale,
      builder: (_, child) => Transform.scale(
        scale: _scale.value,
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.error.withValues(alpha: 0.4),
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.error,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Filtre Pilleri ────────────────────────────────────────────────────────────

class NotificationsFilterPills extends StatelessWidget {
  final NotifFilter current;
  final int totalCount;
  final int criticalCount;
  final int reminderCount;
  final ValueChanged<NotifFilter> onChanged;

  const NotificationsFilterPills({
    super.key,
    required this.current,
    required this.totalCount,
    required this.criticalCount,
    required this.reminderCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterPill(
            label: 'Tümü',
            count: '$totalCount',
            isSelected: current == NotifFilter.all,
            countBg: AppColors.surfaceContainerLowest.withValues(alpha: 0.25),
            countColor: Colors.white,
            onTap: () => onChanged(NotifFilter.all),
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'Kritik & Uyarılar',
            count: '$criticalCount',
            isSelected: current == NotifFilter.critical,
            countBg: AppColors.errorContainer,
            countColor: AppColors.error,
            onTap: () => onChanged(NotifFilter.critical),
          ),
          const SizedBox(width: 8),
          _FilterPill(
            label: 'Hatırlatıcılar',
            count: '$reminderCount',
            isSelected: current == NotifFilter.reminder,
            countBg: AppColors.surfaceContainerHighest,
            countColor: AppColors.onSurfaceVariant,
            onTap: () => onChanged(NotifFilter.reminder),
          ),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final String count;
  final bool isSelected;
  final Color countBg;
  final Color countColor;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.countBg,
    required this.countColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.onSurface
              : AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withValues(alpha: 0.2)
                    : countBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                count,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : countColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Bölüm Başlığı ─────────────────────────────────────────────────────────────

class NotificationsSectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String badge;
  final bool showBadge;

  const NotificationsSectionHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.badge = '',
    required this.showBadge,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.outlineVariant,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (showBadge) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.errorContainer,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              badge,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Tercihler Giriş Kartı ─────────────────────────────────────────────────────

class NotificationsPreferencesEntryCard extends StatelessWidget {
  final VoidCallback onTap;

  const NotificationsPreferencesEntryCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.tune, size: 22, color: AppColors.onSurface),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bildirim Tercihleri',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Bütçe eşikleri, harcama uyarıları ve kanallar',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                size: 24,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
