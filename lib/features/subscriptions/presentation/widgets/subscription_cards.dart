import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../dashboard/providers/capital_provider.dart';
import '../../../transactions/providers/account_provider.dart';
import '../../providers/subscriptions_provider.dart';

IconData _iconForSubscription(String name) {
  final n = name.toLowerCase();
  if (n.contains('netflix')) return Icons.movie_outlined;
  if (n.contains('spotify')) return Icons.graphic_eq;
  if (n.contains('youtube')) return Icons.play_circle_outline;
  if (n.contains('icloud') || n.contains('cloud')) return Icons.cloud_outlined;
  if (n.contains('spor') || n.contains('macfit') || n.contains('gym')) {
    return Icons.fitness_center_outlined;
  }
  if (n.contains('kira') || n.contains('konut')) return Icons.home_outlined;
  if (n.contains('telefon') || n.contains('internet')) return Icons.wifi_outlined;
  if (n.contains('fatura') || n.contains('elektrik') || n.contains('su')) {
    return Icons.bolt_outlined;
  }
  return Icons.subscriptions_outlined;
}

// ── Özet Kartı ────────────────────────────────────────────────────────────────

class SubscriptionSummaryCard extends StatelessWidget {
  final SubscriptionsState state;
  final int upcomingCount;

  const SubscriptionSummaryCard({
    super.key,
    required this.state,
    required this.upcomingCount,
  });

  @override
  Widget build(BuildContext context) {
    final total = state.totalMonthly;
    final paid = state.paidThisMonth;
    final remaining = state.remainingThisMonth;
    final active = state.activeCount;
    final all = state.items.length;

    // Dağılım oranları
    final paidRatio = total > 0 ? (paid / total).clamp(0.0, 1.0) : 0.0;
    final remainRatio = total > 0 ? (remaining / total).clamp(0.0, 1.0) : 0.0;
    final inactiveRatio = all > 0
        ? ((all - active) / all.clamp(1, 99)).clamp(0.0, 1.0)
        : 0.0;

    final dividerColor =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Başlık + Takvim ikonu
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'AYLIK TOPLAM ABONELİK',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.8,
                        color: context.textMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            CalculationUtils.formatCurrency(total),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 32,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.8,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '/ ay',
                          style: TextStyle(
                            fontSize: 14,
                            color: context.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.surfaceLowColor,
                ),
                child: Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: context.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Yaklaşan ödeme uyarısı + aktif sayı
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: context.surfaceLowColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: context.accentGreen,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          upcomingCount > 0
                              ? 'Bu hafta $upcomingCount yaklaşan ödeme'
                              : 'Bu hafta yaklaşan ödeme yok',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: context.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$active Aktif',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: context.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Dağılım bar (paid / remaining / inactive)
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Flexible(
                    flex: (paidRatio * 100).round().clamp(0, 100),
                    child: Container(color: context.textPrimary),
                  ),
                  Flexible(
                    flex: (remainRatio * 100).round().clamp(0, 100),
                    child: Container(color: context.textMuted),
                  ),
                  Flexible(
                    flex: (inactiveRatio * 100).round().clamp(0, 100),
                    child: Container(color: context.borderSubtle),
                  ),
                  // Doldurucu
                  Flexible(
                    flex: (100 -
                            (paidRatio * 100).round() -
                            (remainRatio * 100).round() -
                            (inactiveRatio * 100).round())
                        .clamp(0, 100),
                    child: Container(color: context.surfaceMidColor),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Ödenen / Kalan mini istatistikler
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  icon: Icons.check_circle_outline,
                  iconColor: context.accentGreen,
                  label: 'Bu Ay Ödenen',
                  value: CalculationUtils.formatCurrency(paid),
                  valueColor: context.accentGreen,
                ),
              ),
              Container(
                height: 32,
                width: 1,
                color: dividerColor,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: _MiniStat(
                    icon: Icons.schedule_outlined,
                    iconColor: AppColors.warning,
                    label: 'Kalan Ödeme',
                    value: CalculationUtils.formatCurrency(remaining),
                    valueColor:
                        remaining > 0 ? AppColors.warning : context.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;

  const _MiniStat({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10,
                  color: context.textMuted,
                ),
              ),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: valueColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ── Yeni Abonelik Ekle Butonu ─────────────────────────────────────────────────

class SubscriptionAddButton extends StatelessWidget {
  final VoidCallback onTap;

  const SubscriptionAddButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.primaryButtonBg,
      borderRadius: BorderRadius.circular(50),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(50),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(50),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, size: 20, color: context.primaryButtonFg),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Yeni Abonelik Ekle',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: context.primaryButtonFg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Bölüm Başlığı ─────────────────────────────────────────────────────────────

class SubscriptionSectionHeader extends StatelessWidget {
  final int activeCount;

  const SubscriptionSectionHeader({super.key, required this.activeCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              'Aktif Abonelikler',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              'Otomatik Yenileme',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Abonelik Listesi ──────────────────────────────────────────────────────────

class SubscriptionList extends StatelessWidget {
  final List<SubscriptionItem> items;
  final void Function(SubscriptionItem) onEdit;

  const SubscriptionList({
    super.key,
    required this.items,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: items
          .map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: SubscriptionCard(
                item: item,
                onEdit: () => onEdit(item),
              ),
            ),
          )
          .toList(),
    );
  }
}

// ── Abonelik Kartı ────────────────────────────────────────────────────────────

class SubscriptionCard extends StatelessWidget {
  final SubscriptionItem item;
  final VoidCallback onEdit;

  const SubscriptionCard({
    super.key,
    required this.item,
    required this.onEdit,
  });

  String _renewalLabel() {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final effectiveDay =
        item.paymentDay > daysInMonth ? daysInMonth : item.paymentDay;

    // Ayın ödeme gününü bul
    DateTime nextPayment;
    if (effectiveDay >= now.day) {
      nextPayment = DateTime(now.year, now.month, effectiveDay);
    } else {
      final nextMonth = now.month + 1;
      final nextYear = nextMonth > 12 ? now.year + 1 : now.year;
      final nextMonthNorm = nextMonth > 12 ? 1 : nextMonth;
      final daysInNext = DateTime(nextYear, nextMonthNorm + 1, 0).day;
      final nextEffective =
          item.paymentDay > daysInNext ? daysInNext : item.paymentDay;
      nextPayment = DateTime(nextYear, nextMonthNorm, nextEffective);
    }

    const months = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    return '${nextPayment.day} ${months[nextPayment.month]}\'da yenilenir';
  }

  @override
  Widget build(BuildContext context) {
    final days = item.daysUntilPayment;
    final isUpcoming = days <= 7 && !item.isPaidThisMonth;
    final isPaid = item.isPaidThisMonth;
    final defaultBorder =
        context.isDark ? context.borderSubtle : AppColors.surfaceVariant;
    final iconBg = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;
    final paidBadgeBg = context.isDark
        ? context.accentGreen.withValues(alpha: 0.18)
        : AppColors.secondaryFixed;
    final paidBadgeFg =
        context.isDark ? context.accentGreen : AppColors.onSurface;

    return GestureDetector(
      onLongPress: onEdit,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: item.isActive ? 1.0 : 0.5,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPaid
                  ? context.accentGreen.withValues(alpha: 0.25)
                  : (isUpcoming
                      ? AppColors.warning.withValues(alpha: 0.3)
                      : defaultBorder),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              // İkon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconForSubscription(item.name),
                  size: 22,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(width: 12),

              // Abonelik bilgileri
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Yaklaşan ödeme noktası
                        if (isUpcoming)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.accentGreen,
                            ),
                          ),
                        // Ödendi rozeti
                        if (isPaid)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1,
                            ),
                            decoration: BoxDecoration(
                              color: paidBadgeBg,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Ödendi',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: paidBadgeFg,
                              ),
                            ),
                          ),
                        // Kategori etiketi
                        if (item.category.isNotEmpty && !isPaid) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: iconBg,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                item.category.toUpperCase(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                  color: context.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _renewalLabel(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Tutar + Toggle
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CalculationUtils.formatCurrency(item.amount),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: context.textPrimary,
                    ),
                  ),
                  Text(
                    'aylık',
                    style: TextStyle(
                      fontSize: 11,
                      color: context.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 10),

              // Toggle Switch
              _SubscriptionToggle(item: item),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Toggle Switch ─────────────────────────────────────────────────────────────

class _SubscriptionToggle extends ConsumerWidget {
  final SubscriptionItem item;
  const _SubscriptionToggle({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offTrack = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;

    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        final wasPaid = item.isPaidThisMonth;
        final successOrPaid =
            await ref.read(subscriptionsProvider.notifier).togglePaid(
                  item.id,
                  accountsNotifier: ref.read(accountsProvider.notifier),
                  capitalNotifier: ref.read(capitalProvider.notifier),
                );

        if (!context.mounted) return;

        if (!wasPaid && successOrPaid) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${item.name} ödendi olarak işaretlendi ve bakiyeden düşüldü (${CalculationUtils.formatCurrency(item.amount)})',
                style: TextStyle(
                  color:
                      context.isDark ? const Color(0xFF0E1117) : Colors.white,
                ),
              ),
              duration: const Duration(seconds: 2),
              backgroundColor: context.accentGreen,
            ),
          );
        } else if (wasPaid) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${item.name} ödenmedi olarak işaretlendi ve bakiye iade edildi (${CalculationUtils.formatCurrency(item.amount)})',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 40,
        height: 24,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: item.isPaidThisMonth ? context.primaryButtonBg : offTrack,
        ),
        child: Stack(
          children: [
            AnimatedPositioned(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              left: item.isPaidThisMonth ? 18 : 2,
              top: 2,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.isPaidThisMonth
                      ? context.primaryButtonFg
                      : Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Boş Durum ────────────────────────────────────────────────────────────────

class SubscriptionEmptyState extends StatelessWidget {
  final VoidCallback onAdd;

  const SubscriptionEmptyState({super.key, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final emptyBg = context.isDark
        ? context.surfaceMidColor
        : AppColors.surfaceContainerHigh;

    return SizedBox(
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: emptyBg,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.subscriptions_outlined,
                size: 36,
                color: context.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Henüz abonelik eklenmedi',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: context.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Netflix, Spotify veya kira gibi\nsabit giderlerini ekleyebilirsin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: context.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: context.primaryButtonBg,
                foregroundColor: context.primaryButtonFg,
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(50),
                ),
              ),
              onPressed: onAdd,
              icon: const Icon(Icons.add, size: 18),
              label: const Text(
                'İlk Aboneliğini Ekle',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tasarruf İpucu Kartı ──────────────────────────────────────────────────────

class SubscriptionInsightCard extends StatelessWidget {
  final SubscriptionsState state;

  const SubscriptionInsightCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final unpaidActive = state.items
        .where((s) => s.isActive && !s.isPaidThisMonth)
        .length;
    final potentialSaving =
        state.items.where((s) => s.isActive).fold(0.0, (sum, s) => sum + s.amount);

    String tipBody;
    if (unpaidActive > 0) {
      final savingAmount = (potentialSaving * 0.1).roundToDouble();
      tipBody =
          'Kullanmadığınız $unpaidActive aboneliği iptal ederek yılda '
          '${CalculationUtils.formatCurrency(savingAmount * 12)} tasarruf edebilirsiniz.';
    } else {
      tipBody =
          'Tüm abonelikleriniz ödendi. Aylık toplam '
          '${CalculationUtils.formatCurrency(potentialSaving)} sabit giderinizi takip edin.';
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.surfaceMidColor,
            ),
            child: Icon(
              Icons.lightbulb_outline,
              size: 18,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'ABONELİK İPUCU',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: context.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Tasarruf',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: context.accentGreen,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tipBody,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textMuted,
                    height: 1.5,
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
