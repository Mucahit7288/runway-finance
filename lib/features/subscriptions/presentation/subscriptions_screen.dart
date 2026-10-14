import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../providers/subscriptions_provider.dart';
import '../../transactions/providers/account_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import 'add_subscription_screen.dart';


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

// ═══════════════════════════════════════════════════════════
//  ANA EKRAN
// ═══════════════════════════════════════════════════════════
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(subscriptionsProvider);
    final activeItems = state.items.where((s) => s.isActive).toList()
      ..sort((a, b) => a.paymentDay.compareTo(b.paymentDay));
    final allItems = state.items.toList()
      ..sort((a, b) => a.paymentDay.compareTo(b.paymentDay));

    // Yaklaşan ödemeler (7 gün içinde)
    final upcomingCount =
        activeItems.where((s) => s.daysUntilPayment <= 7).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Özet Kartı
              _SummaryCard(
                state: state,
                upcomingCount: upcomingCount,
              ),
              const SizedBox(height: 16),

              // 2. Yeni Abonelik Ekle Butonu
              _AddButton(onTap: () => _showAddSheet(context)),
              const SizedBox(height: 20),

              // 3. Bölüm başlığı
              _SectionHeader(activeCount: state.activeCount),
              const SizedBox(height: 10),

              // 4. Abonelik Listesi
              if (allItems.isEmpty)
                _EmptyState(onAdd: () => _showAddSheet(context))
              else
                _SubscriptionList(
                  items: allItems,
                  onEdit: (item) => _showAddSheet(context, itemToEdit: item),
                ),
              const SizedBox(height: 16),

              // 5. Tasarruf İpucu Kartı
              _InsightCard(state: state),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: const Text(
        'Abonelik',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
              );
            },
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.onSurface,
              ),
              child: const Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  void _showAddSheet(BuildContext context, {SubscriptionItem? itemToEdit}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddSubscriptionScreen(itemToEdit: itemToEdit),
        fullscreenDialog: true,
      ),
    );
  }
}

// ── Özet Kartı ────────────────────────────────────────────────────────────────

class _SummaryCard extends StatelessWidget {
  final SubscriptionsState state;
  final int upcomingCount;

  const _SummaryCard({required this.state, required this.upcomingCount});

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

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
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
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'AYLIK TOPLAM ABONELİK',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.8,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        CalculationUtils.formatCurrency(total),
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 32,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.8,
                          color: AppColors.onSurface,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text(
                        '/ ay',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceContainerLow,
                ),
                child: const Icon(
                  Icons.calendar_month_outlined,
                  size: 20,
                  color: AppColors.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Yaklaşan ödeme uyarısı + aktif sayı
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Yeşil uyarı pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      upcomingCount > 0
                          ? 'Bu hafta $upcomingCount yaklaşan ödeme'
                          : 'Bu hafta yaklaşan ödeme yok',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$active Aktif',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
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
                    child: Container(color: AppColors.onSurface),
                  ),
                  Flexible(
                    flex: (remainRatio * 100).round().clamp(0, 100),
                    child: Container(color: AppColors.onSurfaceVariant),
                  ),
                  Flexible(
                    flex: (inactiveRatio * 100).round().clamp(0, 100),
                    child: Container(color: AppColors.outlineVariant),
                  ),
                  // Doldurucu
                  Flexible(
                    flex: (100 -
                            (paidRatio * 100).round() -
                            (remainRatio * 100).round() -
                            (inactiveRatio * 100).round())
                        .clamp(0, 100),
                    child: Container(color: AppColors.surfaceContainer),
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
                  iconColor: AppColors.secondary,
                  label: 'Bu Ay Ödenen',
                  value: CalculationUtils.formatCurrency(paid),
                  valueColor: AppColors.secondary,
                ),
              ),
              Container(
                height: 32,
                width: 1,
                color: AppColors.surfaceVariant,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 14),
                  child: _MiniStat(
                    icon: Icons.schedule_outlined,
                    iconColor: AppColors.warning,
                    label: 'Kalan Ödeme',
                    value: CalculationUtils.formatCurrency(remaining),
                    valueColor: remaining > 0
                        ? AppColors.warning
                        : AppColors.onSurfaceVariant,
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
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ── Yeni Abonelik Ekle Butonu ─────────────────────────────────────────────────

class _AddButton extends StatelessWidget {
  final VoidCallback onTap;
  const _AddButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.onSurface,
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
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.add, size: 20, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Yeni Abonelik Ekle',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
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

class _SectionHeader extends StatelessWidget {
  final int activeCount;
  const _SectionHeader({required this.activeCount});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            'Aktif Abonelikler',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const Text(
            'Otomatik Yenileme',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Abonelik Listesi ──────────────────────────────────────────────────────────

class _SubscriptionList extends ConsumerWidget {
  final List<SubscriptionItem> items;
  final void Function(SubscriptionItem) onEdit;

  const _SubscriptionList({required this.items, required this.onEdit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: items
          .map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _SubscriptionCard(
                  item: item,
                  onEdit: () => onEdit(item),
                  ref: ref,
                  context: context,
                ),
              ))
          .toList(),
    );
  }
}

// ── Abonelik Kartı ────────────────────────────────────────────────────────────

class _SubscriptionCard extends StatelessWidget {
  final SubscriptionItem item;
  final VoidCallback onEdit;
  final WidgetRef ref;
  final BuildContext context;

  const _SubscriptionCard({
    required this.item,
    required this.onEdit,
    required this.ref,
    required this.context,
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

    return GestureDetector(
      onLongPress: onEdit,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: item.isActive ? 1.0 : 0.5,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPaid
                  ? AppColors.secondary.withValues(alpha: 0.25)
                  : (isUpcoming
                      ? AppColors.warning.withValues(alpha: 0.3)
                      : AppColors.surfaceVariant),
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
                  color: AppColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _iconForSubscription(item.name),
                  size: 22,
                  color: AppColors.onSurface,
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
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Yaklaşan ödeme noktası
                        if (isUpcoming)
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.secondary,
                            ),
                          ),
                        // Ödendi rozeti
                        if (isPaid)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.secondaryFixed,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'Ödendi',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: AppColors.onSurface,
                              ),
                            ),
                          ),
                        // Kategori etiketi
                        if (item.category.isNotEmpty && !isPaid) ...[
                          const SizedBox(width: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.category.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      _renewalLabel(),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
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
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const Text(
                    'aylık',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.onSurfaceVariant,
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
              ),
              duration: const Duration(seconds: 2),
              backgroundColor: AppColors.secondary,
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
          color: item.isPaidThisMonth
              ? AppColors.onSurface
              : AppColors.surfaceContainerHigh,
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
                  color: Colors.white,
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

class _EmptyState extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyState({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.subscriptions_outlined,
              size: 36,
              color: AppColors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Henüz abonelik eklenmedi',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Netflix, Spotify veya kira gibi\nsabit giderlerini ekleyebilirsin.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.onSurface,
              foregroundColor: Colors.white,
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
    );
  }
}

// ── Tasarruf İpucu Kartı ──────────────────────────────────────────────────────

class _InsightCard extends StatelessWidget {
  final SubscriptionsState state;
  const _InsightCard({required this.state});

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
        color: AppColors.surfaceContainerLowest,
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
              color: AppColors.surfaceContainer,
            ),
            child: const Icon(
              Icons.lightbulb_outline,
              size: 18,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'ABONELİK İPUCU',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Tasarruf',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  tipBody,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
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
