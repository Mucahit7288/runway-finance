import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../core/utils/notification_service.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../providers/subscriptions_provider.dart';

// ─────────────────────────────────────────────────────────
//  Kategori seçenekleri
// ─────────────────────────────────────────────────────────
class _SubCategory {
  final String name;
  final String emoji;
  const _SubCategory(this.name, this.emoji);
}

const List<_SubCategory> _subCategories = [
  _SubCategory('Konut', '🏠'),
  _SubCategory('Fatura', '📄'),
  _SubCategory('Eğlence', '🎵'),
  _SubCategory('Sağlık', '🏋️'),
  _SubCategory('Teknoloji', '📱'),
  _SubCategory('Diğer', '📦'),
];

String _emojiForCat(String category) {
  for (final c in _subCategories) {
    if (c.name == category) return c.emoji;
  }
  return '📦';
}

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
      appBar: _buildAppBar(),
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

  PreferredSizeWidget _buildAppBar() {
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
      ],
    );
  }

  void _showAddSheet(BuildContext context, {SubscriptionItem? itemToEdit}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AddSubscriptionForm(itemToEdit: itemToEdit),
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
      onTap: () {
        HapticFeedback.lightImpact();
        // isPaidThisMonth toggle olarak kullan (ödendi işareti)
        ref.read(subscriptionsProvider.notifier).togglePaid(item.id);

        if (!item.isPaidThisMonth) {
          // Ödendi olarak işaretlenince sermayeden düş
          ref.read(capitalProvider.notifier).addManualExpense(
                category: item.category,
                amount: item.amount,
                note: '${item.emoji} ${item.name} – Aylık abonelik',
              );
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${item.name} ödendi olarak işaretlendi '
                '(${CalculationUtils.formatCurrency(item.amount)})',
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

// ════════════════════════════════════════════════════════════
//  ABONELİK EKLEME / DÜZENLEME BOTTOM SHEET
// ════════════════════════════════════════════════════════════

class _AddSubscriptionForm extends ConsumerStatefulWidget {
  final SubscriptionItem? itemToEdit;
  const _AddSubscriptionForm({this.itemToEdit});

  @override
  ConsumerState<_AddSubscriptionForm> createState() =>
      _AddSubscriptionFormState();
}

class _AddSubscriptionFormState extends ConsumerState<_AddSubscriptionForm> {
  late TextEditingController _nameCtrl;
  late TextEditingController _amountCtrl;
  late String _selectedCategory;
  late int _paymentDay;
  late bool _reminderEnabled;

  bool get isEditing => widget.itemToEdit != null;

  @override
  void initState() {
    super.initState();
    final item = widget.itemToEdit;
    _nameCtrl = TextEditingController(text: item?.name ?? '');
    _amountCtrl = TextEditingController(
      text: item != null ? item.amount.toStringAsFixed(2) : '',
    );
    _selectedCategory = item?.category ?? 'Fatura';
    _paymentDay = item?.paymentDay ?? 15;
    _reminderEnabled = item?.reminderEnabled ?? true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                isEditing ? 'Aboneliği Düzenle' : 'Yeni Abonelik Ekle',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Gider Adı
            _FormLabel('Abonelik Adı'),
            const SizedBox(height: 6),
            _InputField(
              controller: _nameCtrl,
              hint: 'Örn: Netflix, Kira, Spor…',
            ),
            const SizedBox(height: 18),

            // Tutar
            _FormLabel('Aylık Tutar (₺)'),
            const SizedBox(height: 6),
            _InputField(
              controller: _amountCtrl,
              hint: '0,00',
              prefixText: '₺ ',
              keyboard: const TextInputType.numberWithOptions(decimal: true),
              isBold: true,
            ),
            const SizedBox(height: 18),

            // Ödeme Günü
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _FormLabel('Ödeme Günü'),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "Her ayın $_paymentDay'i",
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            SliderTheme(
              data: SliderThemeData(
                activeTrackColor: AppColors.onSurface,
                inactiveTrackColor: AppColors.surfaceContainerHigh,
                thumbColor: AppColors.onSurface,
                overlayColor:
                    AppColors.onSurface.withValues(alpha: 0.08),
                valueIndicatorColor: AppColors.onSurface,
                valueIndicatorTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              child: Slider(
                value: _paymentDay.toDouble(),
                min: 1,
                max: 31,
                divisions: 30,
                label: '$_paymentDay',
                onChanged: (v) =>
                    setState(() => _paymentDay = v.toInt()),
              ),
            ),
            const SizedBox(height: 14),

            // Kategori
            _FormLabel('Kategori'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _subCategories.map((cat) {
                final selected = _selectedCategory == cat.name;
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedCategory = cat.name),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.onSurface
                          : AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? AppColors.onSurface
                            : AppColors.surfaceVariant,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Text(
                      '${cat.emoji} ${cat.name}',
                      style: TextStyle(
                        color: selected
                            ? Colors.white
                            : AppColors.onSurfaceVariant,
                        fontSize: 13,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // Hatırlatıcı
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.surfaceVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    _reminderEnabled
                        ? Icons.notifications_active_outlined
                        : Icons.notifications_off_outlined,
                    color: _reminderEnabled
                        ? AppColors.onSurface
                        : AppColors.onSurfaceVariant,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      '2 gün önce bildirim gönder',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                  Switch(
                    value: _reminderEnabled,
                    onChanged: (v) =>
                        setState(() => _reminderEnabled = v),
                    activeColor: AppColors.onSurface,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Kaydet / Sil Butonları
            Row(
              children: [
                if (isEditing) ...[
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Sil'),
                      onPressed: _onDelete,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.onSurface,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.check_circle_outline, size: 20),
                    label: Text(
                      isEditing ? 'Güncelle' : 'Kaydet',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onPressed: _onSave,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onSave() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showError('Lütfen abonelik adını girin.');
      return;
    }
    final amount =
        double.tryParse(_amountCtrl.text.replaceAll(',', '.'));
    if (amount == null || amount <= 0) {
      _showError('Lütfen geçerli bir tutar girin.');
      return;
    }

    final emoji = _emojiForCat(_selectedCategory);

    if (isEditing) {
      final updated = widget.itemToEdit!.copyWith(
        name: name,
        emoji: emoji,
        category: _selectedCategory,
        amount: amount,
        paymentDay: _paymentDay,
        reminderEnabled: _reminderEnabled,
      );
      await ref
          .read(subscriptionsProvider.notifier)
          .updateSubscription(updated);
    } else {
      final newItem = SubscriptionItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        name: name,
        emoji: emoji,
        category: _selectedCategory,
        amount: amount,
        paymentDay: _paymentDay,
        reminderEnabled: _reminderEnabled,
      );
      await ref
          .read(subscriptionsProvider.notifier)
          .addSubscription(newItem);
    }

    if (_reminderEnabled) {
      final intId =
          int.tryParse(widget.itemToEdit?.id ?? '') ?? 1;
      await NotificationService.scheduleSubscriptionReminder(
        id: intId,
        subscriptionName: name,
        amount: amount,
        paymentDay: _paymentDay,
      );
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          isEditing
              ? '$emoji $name güncellendi!'
              : '$emoji $name eklendi (${CalculationUtils.formatCurrency(amount)}/ay)',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _onDelete() async {
    if (widget.itemToEdit != null) {
      await ref
          .read(subscriptionsProvider.notifier)
          .removeSubscription(widget.itemToEdit!.id);

      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSnackBar(
        SnackBar(
          content: Text('${widget.itemToEdit!.name} aboneliği silindi.'),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }
}

// ── Yardımcı Widgetler ────────────────────────────────────────────────────────

class _FormLabel extends StatelessWidget {
  final String text;
  const _FormLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: AppColors.onSurfaceVariant,
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final String? prefixText;
  final TextInputType? keyboard;
  final bool isBold;

  const _InputField({
    required this.controller,
    required this.hint,
    this.prefixText,
    this.keyboard,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboard,
      style: TextStyle(
        color: AppColors.onSurface,
        fontSize: isBold ? 22 : 15,
        fontWeight: isBold ? FontWeight.w700 : FontWeight.normal,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppColors.outlineVariant),
        prefixText: prefixText,
        prefixStyle: const TextStyle(
          color: AppColors.onSurface,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
        filled: true,
        fillColor: AppColors.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.surfaceVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: AppColors.onSurface, width: 1.5),
        ),
      ),
    );
  }
}



