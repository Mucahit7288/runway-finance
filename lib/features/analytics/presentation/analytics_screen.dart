import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../../transactions/presentation/add_transaction_screen.dart';
import '../../transactions/providers/account_provider.dart';
import '../../../widgets/report_export_sheet.dart';
import 'widgets/financial_intelligence_cards.dart';

// ─────────────────────────────────────────────────────────
//  Dönem seçimi state
// ─────────────────────────────────────────────────────────
enum _Period { month, quarter, year }

final _periodProvider = StateProvider<_Period>((_) => _Period.month);

// ═══════════════════════════════════════════════════════════
//  ANA ANALİZ EKRANI — %100 Gerçek Veri (Sıfır Sahte Demo)
// ═══════════════════════════════════════════════════════════
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(capitalProvider);
    final accounts = ref.watch(accountsProvider);
    final totalAccountsBalance = ref.watch(totalAccountsBalanceProvider);
    final period = ref.watch(_periodProvider);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 23, 59, 59);

    late final DateTime periodStart;
    late final DateTime prevStart;
    late final DateTime prevEnd;
    late final int daysInPeriod;
    late final double periodMonths;

    switch (period) {
      case _Period.month:
        periodStart = DateTime(now.year, now.month, 1);
        final prevMonthStart = DateTime(now.year, now.month - 1, 1);
        prevStart = prevMonthStart;
        prevEnd = periodStart.subtract(const Duration(seconds: 1));
        daysInPeriod = max(1, now.day);
        periodMonths = 1.0;
        break;
      case _Period.quarter:
        periodStart = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 89));
        prevEnd = periodStart.subtract(const Duration(seconds: 1));
        prevStart = prevEnd.subtract(const Duration(days: 89));
        daysInPeriod = 90;
        periodMonths = 3.0;
        break;
      case _Period.year:
        periodStart = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 364));
        prevEnd = periodStart.subtract(const Duration(seconds: 1));
        prevStart = prevEnd.subtract(const Duration(days: 364));
        daysInPeriod = 365;
        periodMonths = 12.0;
        break;
    }

    final allTransactions = state.recentTransactions;
    final periodTxs = allTransactions
        .where(
          (t) => !t.date.isBefore(periodStart) && !t.date.isAfter(today),
        )
        .toList();
    final prevTxs = allTransactions
        .where(
          (t) => !t.date.isBefore(prevStart) && !t.date.isAfter(prevEnd),
        )
        .toList();

    final totalSpend = periodTxs.fold(0.0, (s, t) => s + t.amount);
    final prevSpend = prevTxs.fold(0.0, (s, t) => s + t.amount);
    final diff = prevSpend - totalSpend;
    final hasPrevData = prevSpend > 0;
    final changePercent = hasPrevData
        ? ((totalSpend - prevSpend) / prevSpend * 100)
        : 0.0;
    final dailyAvg = totalSpend / daysInPeriod;

    final budgetTarget = state.monthlySpendingLimit * periodMonths;
    final categoryData = _buildCategoryData(periodTxs, totalSpend);
    final monthlyTrend = _buildMonthlyTrend(allTransactions);

    // Gerçek nakit / bakiye + gerçek günlük ortalama harcama hızı
    final availableBalance =
        accounts.isNotEmpty ? totalAccountsBalance : state.remainingCapital;
    final last30Start = DateTime(now.year, now.month, now.day)
        .subtract(const Duration(days: 29));
    final last30Spend = allTransactions
        .where((t) => !t.date.isBefore(last30Start))
        .fold(0.0, (s, t) => s + t.amount);
    final avgMonthlyBurn = last30Spend;
    final double? monthsLeft = (availableBalance > 0 && avgMonthlyBurn > 0)
        ? (availableBalance / avgMonthlyBurn).clamp(0.0, 24.0)
        : null;
    final isSafe = !state.isOverBudgetToday &&
        state.currentMonthTotalExpense <= state.monthlySpendingLimit;

    final insights = _buildInsights(state, periodTxs, totalSpend, isSafe);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(context, ref),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Dönem Filtresi
              _PeriodSelector(),
              const SizedBox(height: 16),

              if (allTransactions.isEmpty) ...[
                const _AnalyticsEmptyState(),
                const SizedBox(height: 16),
                _BurnRateCard(
                  monthsLeft: monthsLeft,
                  availableBalance: availableBalance,
                  isSafe: isSafe,
                ),
              ] else ...[
                // 2. Toplam Harcama Hero Kartı
                _SpendingHeroCard(
                  totalSpend: totalSpend,
                  diff: diff,
                  hasPrevData: hasPrevData,
                  changePercent: changePercent,
                  dailyAvg: dailyAvg,
                  budgetTarget: budgetTarget,
                  period: period,
                ),
                const SizedBox(height: 16),

                // 3. Harcama Dağılımı (Kategori)
                _CategoryBreakdownCard(categories: categoryData),
                const SizedBox(height: 16),

                // 4. Aylık Harcama Eğilimi (Line Chart)
                _MonthlyTrendCard(monthlyData: monthlyTrend),
                const SizedBox(height: 16),

                // 5. Burn Rate
                _BurnRateCard(
                  monthsLeft: monthsLeft,
                  availableBalance: availableBalance,
                  isSafe: isSafe,
                ),
                const SizedBox(height: 16),

                // 6. Finansal Zeka
                const FinancialIntelligenceSection(),
                const SizedBox(height: 16),

                // 7. Finansal İçgörüler
                _InsightsSection(insights: insights),
              ],
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, WidgetRef ref) {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: const Text(
        'Analiz',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.ios_share_outlined,
            size: 20,
            color: AppColors.onSurface,
          ),
          tooltip: 'Rapor Dışa Aktar',
          onPressed: () => ReportExportSheet.show(context, ref),
        ),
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

  // ── Gerçek Veri Hesaplamaları ─────────────────────────────

  List<_CategoryItem> _buildCategoryData(
    List<TransactionEntry> transactions,
    double total,
  ) {
    final map = <String, double>{};
    for (final t in transactions) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    if (map.isEmpty || total <= 0) return const [];

    final sorted = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    const colors = [
      AppColors.onSurface,
      AppColors.secondary,
      AppColors.onSurfaceVariant,
      AppColors.outline,
      AppColors.outlineVariant,
    ];
    final items = <_CategoryItem>[];
    double otherTotal = 0;
    for (int i = 0; i < sorted.length; i++) {
      if (i < 4) {
        items.add(
          _CategoryItem(
            sorted[i].key,
            sorted[i].value,
            sorted[i].value / total,
            colors[i],
          ),
        );
      } else {
        otherTotal += sorted[i].value;
      }
    }
    if (otherTotal > 0) {
      items.add(
        _CategoryItem(
          'Diğer',
          otherTotal,
          otherTotal / total,
          colors[4],
        ),
      );
    }
    return items;
  }

  List<_MonthPoint> _buildMonthlyTrend(List<TransactionEntry> transactions) {
    final now = DateTime.now();
    const monthLabels = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];

    final result = <_MonthPoint>[];
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final total = transactions
          .where((t) => t.date.year == month.year && t.date.month == month.month)
          .fold(0.0, (s, t) => s + t.amount);
      result.add(_MonthPoint(monthLabels[month.month - 1], total, i == 0));
    }
    return result;
  }

  List<_Insight> _buildInsights(
    CapitalState state,
    List<TransactionEntry> periodTxs,
    double totalSpend,
    bool isSafe,
  ) {
    final insights = <_Insight>[];

    // 1. En yüksek kategori içgörüsü
    if (periodTxs.isNotEmpty && totalSpend > 0) {
      final map = <String, double>{};
      for (final t in periodTxs) {
        map[t.category] = (map[t.category] ?? 0) + t.amount;
      }
      final top = map.entries.reduce((a, b) => a.value >= b.value ? a : b);
      final pct = ((top.value / totalSpend) * 100).round();
      insights.add(
        _Insight(
          icon: Icons.pie_chart_outline,
          title: 'En Yüksek Kalem: ${top.key}',
          badge: '%$pct Pay',
          badgeGreen: pct < 45,
          body:
              'Seçili dönemde ${CalculationUtils.formatCurrency(top.value)} harcayarak toplam giderinizin %$pct kadarını bu kategoride yaptınız.',
        ),
      );
    }

    // 2. Aylık bütçe limiti durumu
    final monthRatio = state.monthlyLimitProgress;
    final monthSpent = state.currentMonthTotalExpense;
    final monthLimit = state.monthlySpendingLimit;
    if (monthSpent > monthLimit) {
      insights.add(
        _Insight(
          icon: Icons.warning_amber_rounded,
          title: 'Aylık Bütçe Aşıldı',
          badge: 'Uyarı',
          badgeGreen: false,
          body:
              'Bu ay ${CalculationUtils.formatCurrency(monthSpent - monthLimit)} tutarında limit aşımı görünüyor.',
        ),
      );
    } else {
      final remainingBudget = monthLimit - monthSpent;
      insights.add(
        _Insight(
          icon: Icons.savings_outlined,
          title: 'Aylık Bütçe Dengesi',
          badge: isSafe ? 'Dengede' : 'Dikkat',
          badgeGreen: isSafe,
          body:
              'Aylık limitinizin %${(monthRatio * 100).round()} kadarı kullanıldı. Kalan bütçe: ${CalculationUtils.formatCurrency(remainingBudget)}.',
        ),
      );
    }

    // 3. Gece yarısı dürtüsel harcama uyarısı
    final impulseCount = periodTxs
        .where((t) => t.date.hour >= 0 && t.date.hour < 5)
        .length;
    if (impulseCount > 0) {
      insights.add(
        _Insight(
          icon: Icons.nights_stay_outlined,
          title: 'Gece Yarısı Harcamaları',
          badge: '$impulseCount İşlem',
          badgeGreen: false,
          body:
              'Gece 00:00-05:00 saatleri arasında $impulseCount plansız harcama tespit edildi.',
        ),
      );
    }

    return insights;
  }
}

// ── Boş Durum Kartı ───────────────────────────────────────────────────────────

class _AnalyticsEmptyState extends StatelessWidget {
  const _AnalyticsEmptyState();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.surfaceVariant.withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceContainerHigh,
            ),
            child: const Icon(
              Icons.insights_outlined,
              size: 28,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'Henüz Analiz Edilecek İşlem Yok',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'İlk gelir veya giderinizi eklediğinizde kategori dağılımı, aylık eğilim ve tasarruf içgörüleri gerçek verilerle burada görünecek.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppColors.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.onSurface,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AddTransactionScreen(
                    initialType: TxType.expense,
                  ),
                  fullscreenDialog: true,
                ),
              );
            },
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'İlk İşlemi Ekle',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Veri sınıfları ────────────────────────────────────────────────────────────

class _CategoryItem {
  final String name;
  final double amount;
  final double ratio;
  final Color color;
  const _CategoryItem(this.name, this.amount, this.ratio, this.color);
}

class _MonthPoint {
  final String label;
  final double amount;
  final bool isCurrent;
  const _MonthPoint(this.label, this.amount, this.isCurrent);
}

class _Insight {
  final IconData icon;
  final String title;
  final String badge;
  final bool badgeGreen;
  final String body;
  const _Insight({
    required this.icon,
    required this.title,
    required this.badge,
    required this.badgeGreen,
    required this.body,
  });
}

// ── 1. Dönem Seçici ───────────────────────────────────────────────────────────

class _PeriodSelector extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_periodProvider);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        children: [
          _PeriodBtn(
            label: 'Bu Ay',
            selected: selected == _Period.month,
            onTap: () => ref.read(_periodProvider.notifier).state = _Period.month,
          ),
          _PeriodBtn(
            label: 'Son 3 Ay',
            selected: selected == _Period.quarter,
            onTap: () =>
                ref.read(_periodProvider.notifier).state = _Period.quarter,
          ),
          _PeriodBtn(
            label: 'Yıllık',
            selected: selected == _Period.year,
            onTap: () =>
                ref.read(_periodProvider.notifier).state = _Period.year,
          ),
        ],
      ),
    );
  }
}

class _PeriodBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PeriodBtn({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.surfaceContainerLowest : Colors.transparent,
            borderRadius: BorderRadius.circular(50),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: selected ? AppColors.onSurface : AppColors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

// ── 2. Harcama Hero Kartı ─────────────────────────────────────────────────────

class _SpendingHeroCard extends StatelessWidget {
  final double totalSpend;
  final double diff;
  final bool hasPrevData;
  final double changePercent;
  final double dailyAvg;
  final double budgetTarget;
  final _Period period;

  const _SpendingHeroCard({
    required this.totalSpend,
    required this.diff,
    required this.hasPrevData,
    required this.changePercent,
    required this.dailyAvg,
    required this.budgetTarget,
    required this.period,
  });

  @override
  Widget build(BuildContext context) {
    final periodLabel = period == _Period.month
        ? 'Bu Ayki Harcama'
        : period == _Period.quarter
            ? '3 Aylık Harcama'
            : 'Yıllık Harcama';

    final isBetter = diff >= 0;
    final diffText = CalculationUtils.formatCurrency(diff.abs());
    final sign = changePercent > 0 ? '+' : '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  periodLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.8,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ),
              if (hasPrevData) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isBetter
                        ? AppColors.secondaryFixed.withValues(alpha: 0.5)
                        : AppColors.errorContainer.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isBetter ? Icons.trending_down : Icons.trending_up,
                        size: 14,
                        color: isBetter
                            ? AppColors.onSecondaryContainer
                            : AppColors.error,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '$sign%${changePercent.abs().toStringAsFixed(1)}',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isBetter
                              ? AppColors.onSecondaryContainer
                              : AppColors.error,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),

          Text(
            CalculationUtils.formatCurrency(totalSpend),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.8,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(height: 4),

          if (hasPrevData)
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
                children: [
                  const TextSpan(text: 'Önceki döneme kıyasla '),
                  TextSpan(
                    text: '$diffText ${isBetter ? 'daha az' : 'daha fazla'}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                  const TextSpan(text: ' harcadınız.'),
                ],
              ),
            )
          else
            const Text(
              'Önceki dönem kaydı oluştuğunda karşılaştırma gösterilir.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          const SizedBox(height: 16),

          Row(
            children: [
              Expanded(
                child: Row(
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
                    Flexible(
                      child: Text(
                        'Günlük Ort: ${CalculationUtils.formatCurrency(dailyAvg)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Hedef: ${CalculationUtils.formatCurrency(budgetTarget)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurfaceVariant,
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

// ── 3. Kategori Dağılımı ──────────────────────────────────────────────────────

class _CategoryBreakdownCard extends StatelessWidget {
  final List<_CategoryItem> categories;
  const _CategoryBreakdownCard({required this.categories});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Harcama Dağılımı',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'KATEGORİYE GÖRE BÜTÇE',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.donut_small_outlined,
                size: 22,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (categories.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Seçili dönemde kategori harcaması bulunmuyor.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            )
          else ...[
            _SegmentedBar(categories: categories),
            const SizedBox(height: 16),
            ...categories.map((cat) => _CategoryRow(item: cat)),
          ],
        ],
      ),
    );
  }
}

class _SegmentedBar extends StatelessWidget {
  final List<_CategoryItem> categories;
  const _SegmentedBar({required this.categories});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(
        height: 12,
        child: Row(
          children: categories.map((cat) {
            return Flexible(
              flex: (cat.ratio * 100).round().clamp(1, 100),
              child: Container(color: cat.color),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final _CategoryItem item;
  const _CategoryRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final pct = (item.ratio * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: item.color,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.onSurface,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            CalculationUtils.formatCurrency(item.amount),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.onSurface,
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 38,
            child: Text(
              '%$pct',
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── 4. Aylık Trend (Line Chart) ───────────────────────────────────────────────

class _MonthlyTrendCard extends StatelessWidget {
  final List<_MonthPoint> monthlyData;
  const _MonthlyTrendCard({required this.monthlyData});

  @override
  Widget build(BuildContext context) {
    final rangeLabel = monthlyData.length >= 2
        ? '${monthlyData.first.label} - ${monthlyData.last.label}'
        : '';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Aylık Harcama Eğilimi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'SON 6 AY',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_outlined,
                      size: 16, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(
                    rangeLabel,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          SizedBox(
            height: 144,
            width: double.infinity,
            child: CustomPaint(
              painter: _LineChartPainter(data: monthlyData),
            ),
          ),
          const SizedBox(height: 8),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: monthlyData.map((p) {
              return Text(
                p.label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: p.isCurrent ? FontWeight.w700 : FontWeight.w500,
                  color: p.isCurrent
                      ? AppColors.onSurface
                      : AppColors.onSurfaceVariant,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ── Line Chart CustomPainter ──────────────────────────────────────────────────

class _LineChartPainter extends CustomPainter {
  final List<_MonthPoint> data;
  const _LineChartPainter({required this.data});

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;

    final maxY = data.map((d) => d.amount).fold(0.0, max);
    final minY = data.map((d) => d.amount).fold(double.infinity, min);
    final range = maxY - minY;

    final points = <Offset>[];
    for (int i = 0; i < data.length; i++) {
      final x = size.width * i / (data.length - 1);
      final normalizedY = range > 0 ? (data[i].amount - minY) / range : 0.1;
      final y = size.height * 0.9 - normalizedY * size.height * 0.8;
      points.add(Offset(x, y));
    }

    final avgY =
        points.map((p) => p.dy).fold(0.0, (s, y) => s + y) / points.length;
    final dashPaint = Paint()
      ..color = AppColors.surfaceContainer
      ..strokeWidth = 1;
    double dashX = 0;
    while (dashX < size.width) {
      canvas.drawLine(Offset(dashX, avgY), Offset(dashX + 4, avgY), dashPaint);
      dashX += 7;
    }

    final areaPath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final cpX = (prev.dx + curr.dx) / 2;
      areaPath.cubicTo(cpX, prev.dy, cpX, curr.dy, curr.dx, curr.dy);
    }
    areaPath
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();

    final areaGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        AppColors.onSurface.withValues(alpha: 0.06),
        AppColors.onSurface.withValues(alpha: 0.00),
      ],
    );
    canvas.drawPath(
      areaPath,
      Paint()
        ..shader = areaGradient.createShader(
          Rect.fromLTWH(0, 0, size.width, size.height),
        ),
    );

    final linePath = Path()..moveTo(points.first.dx, points.first.dy);
    for (int i = 1; i < points.length; i++) {
      final prev = points[i - 1];
      final curr = points[i];
      final cpX = (prev.dx + curr.dx) / 2;
      linePath.cubicTo(cpX, prev.dy, cpX, curr.dy, curr.dx, curr.dy);
    }

    final linePaint = Paint()
      ..color = AppColors.onSurface
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(linePath, linePaint);

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final isLast = i == points.length - 1;
      if (isLast) {
        canvas.drawCircle(p, 5, Paint()..color = AppColors.onSurface);
        canvas.drawCircle(p, 3, Paint()..color = Colors.white);
      } else {
        canvas.drawCircle(p, 4, Paint()..color = Colors.white);
        canvas.drawCircle(
          p,
          4,
          Paint()
            ..color = AppColors.onSurface
            ..strokeWidth = 2
            ..style = PaintingStyle.stroke,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => old.data != data;
}

// ── 5. Burn Rate Kartı ────────────────────────────────────────────────────────

class _BurnRateCard extends StatelessWidget {
  final double? monthsLeft;
  final double availableBalance;
  final bool isSafe;

  const _BurnRateCard({
    required this.monthsLeft,
    required this.availableBalance,
    required this.isSafe,
  });

  @override
  Widget build(BuildContext context) {
    final burnPercent = monthsLeft != null
        ? (monthsLeft! / 12.0).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.hourglass_bottom_outlined,
                  size: 20,
                  color: isSafe ? AppColors.secondary : AppColors.error,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nakit Akışı & Burn Rate',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Text(
                      'Mevcut harcama hızına göre',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isSafe
                      ? AppColors.secondaryFixed
                      : AppColors.errorContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isSafe ? 'GÜVENLİ' : 'RİSKLİ',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: isSafe ? AppColors.secondary : AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (monthsLeft != null)
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.onSurface,
                  height: 1.5,
                ),
                children: [
                  const TextSpan(text: 'Mevcut harcama hızıyla '),
                  TextSpan(
                    text: '${monthsLeft!.toStringAsFixed(1)} ay',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' yetecek nakitiniz var.'),
                ],
              ),
            )
          else
            Text(
              availableBalance <= 0
                  ? 'Henüz aktif bakiye tanımlanmadı (${CalculationUtils.formatCurrency(0)}).'
                  : 'Son 30 günde harcama kaydı olmadığından tükenme hızı henüz hesaplanmadı.',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          const SizedBox(height: 14),

          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: burnPercent,
              minHeight: 10,
              backgroundColor: AppColors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(
                isSafe ? AppColors.secondary : AppColors.error,
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '0 Ay',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              Text(
                '12+ Ay',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── 6. Finansal İçgörüler ─────────────────────────────────────────────────────

class _InsightsSection extends StatelessWidget {
  final List<_Insight> insights;
  const _InsightsSection({required this.insights});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Expanded(
              child: Text(
                'Finansal İçgörüler',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ),
            SizedBox(width: 8),
            Text(
              'AKILLI ÖNERİ',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: AppColors.secondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        ...insights.map((ins) => _InsightCard(insight: ins)),
      ],
    );
  }
}

class _InsightCard extends StatelessWidget {
  final _Insight insight;
  const _InsightCard({required this.insight});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(insight.icon, size: 20, color: AppColors.onSurface),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        insight.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurface,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: insight.badgeGreen
                            ? AppColors.secondaryFixed.withValues(alpha: 0.4)
                            : AppColors.surfaceContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        insight.badge,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: insight.badgeGreen
                              ? AppColors.onSecondaryContainer
                              : AppColors.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  insight.body,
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
