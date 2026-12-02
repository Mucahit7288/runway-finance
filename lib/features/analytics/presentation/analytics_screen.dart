import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../widgets/report_export_sheet.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../settings/presentation/profile_security_screen.dart';
import '../../transactions/presentation/add_transaction_screen.dart';
import '../../transactions/providers/account_provider.dart';
import 'widgets/analytics_charts_section.dart';
import 'widgets/category_budgets_card.dart';
import 'widgets/financial_intelligence_cards.dart';

// ─────────────────────────────────────────────────────────
//  Dönem seçimi state
// ─────────────────────────────────────────────────────────
final _periodProvider =
    StateProvider<AnalyticsPeriod>((_) => AnalyticsPeriod.month);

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
      case AnalyticsPeriod.month:
        periodStart = DateTime(now.year, now.month, 1);
        final prevMonthStart = DateTime(now.year, now.month - 1, 1);
        prevStart = prevMonthStart;
        prevEnd = periodStart.subtract(const Duration(seconds: 1));
        daysInPeriod = max(1, now.day);
        periodMonths = 1.0;
        break;
      case AnalyticsPeriod.quarter:
        periodStart = DateTime(now.year, now.month, now.day)
            .subtract(const Duration(days: 89));
        prevEnd = periodStart.subtract(const Duration(seconds: 1));
        prevStart = prevEnd.subtract(const Duration(days: 89));
        daysInPeriod = 90;
        periodMonths = 3.0;
        break;
      case AnalyticsPeriod.year:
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
    final categoryData = _buildCategoryData(context, periodTxs, totalSpend);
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
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context, ref),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Dönem Filtresi
              AnalyticsPeriodSelector(
                selected: period,
                onChanged: (next) =>
                    ref.read(_periodProvider.notifier).state = next,
              ),
              const SizedBox(height: 16),

              if (allTransactions.isEmpty) ...[
                const _AnalyticsEmptyState(),
                const SizedBox(height: 16),
                BurnRateCard(
                  monthsLeft: monthsLeft,
                  availableBalance: availableBalance,
                  isSafe: isSafe,
                ),
                const SizedBox(height: 16),
                const CategoryBudgetsCard(),
              ] else ...[
                // 2. Toplam Harcama Hero Kartı
                SpendingHeroCard(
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
                CategoryBreakdownCard(categories: categoryData),
                const SizedBox(height: 16),

                // 4. Aylık Harcama Eğilimi (Line Chart)
                MonthlyTrendCard(monthlyData: monthlyTrend),
                const SizedBox(height: 16),

                // 5. Burn Rate
                BurnRateCard(
                  monthsLeft: monthsLeft,
                  availableBalance: availableBalance,
                  isSafe: isSafe,
                ),
                const SizedBox(height: 16),

                // 6. Finansal Zeka
                const FinancialIntelligenceSection(),
                const SizedBox(height: 16),

                // 7. Kategori Bütçeleri
                const CategoryBudgetsCard(),
                const SizedBox(height: 16),

                // 8. Finansal İçgörüler
                AnalyticsInsightsSection(insights: insights),
              ],
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, WidgetRef ref) {
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Text(
        'Analiz',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.ios_share_outlined,
            size: 20,
            color: context.textPrimary,
          ),
          tooltip: 'Rapor Dışa Aktar',
          onPressed: () => ReportExportSheet.show(context, ref),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: IconButton(
            tooltip: 'Profil ve Güvenlik',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
              );
            },
            icon: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.primaryButtonBg,
              ),
              child: Icon(
                Icons.person,
                size: 18,
                color: context.primaryButtonFg,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Gerçek Veri Hesaplamaları ─────────────────────────────

  List<AnalyticsCategoryItem> _buildCategoryData(
    BuildContext context,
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
    final colors = [
      context.textPrimary,
      context.accentGreen,
      context.textMuted,
      AppColors.outline,
      context.borderSubtle,
    ];
    final items = <AnalyticsCategoryItem>[];
    double otherTotal = 0;
    for (int i = 0; i < sorted.length; i++) {
      if (i < 4) {
        items.add(
          AnalyticsCategoryItem(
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
        AnalyticsCategoryItem(
          'Diğer',
          otherTotal,
          otherTotal / total,
          colors[4],
        ),
      );
    }
    return items;
  }

  List<AnalyticsMonthPoint> _buildMonthlyTrend(
    List<TransactionEntry> transactions,
  ) {
    final now = DateTime.now();
    const monthLabels = [
      'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];

    final result = <AnalyticsMonthPoint>[];
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final total = transactions
          .where((t) => t.date.year == month.year && t.date.month == month.month)
          .fold(0.0, (s, t) => s + t.amount);
      result.add(
        AnalyticsMonthPoint(monthLabels[month.month - 1], total, i == 0),
      );
    }
    return result;
  }

  List<AnalyticsInsight> _buildInsights(
    CapitalState state,
    List<TransactionEntry> periodTxs,
    double totalSpend,
    bool isSafe,
  ) {
    final insights = <AnalyticsInsight>[];

    // 1. En yüksek kategori içgörüsü
    if (periodTxs.isNotEmpty && totalSpend > 0) {
      final map = <String, double>{};
      for (final t in periodTxs) {
        map[t.category] = (map[t.category] ?? 0) + t.amount;
      }
      final top = map.entries.reduce((a, b) => a.value >= b.value ? a : b);
      final pct = ((top.value / totalSpend) * 100).round();
      insights.add(
        AnalyticsInsight(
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
        AnalyticsInsight(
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
        AnalyticsInsight(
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
        AnalyticsInsight(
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
        color: context.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (context.isDark
                  ? context.borderSubtle
                  : AppColors.surfaceVariant)
              .withValues(alpha: 0.7),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.isDark
                  ? context.surfaceMidColor
                  : AppColors.surfaceContainerHigh,
            ),
            child: Icon(
              Icons.insights_outlined,
              size: 28,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Henüz Analiz Edilecek İşlem Yok',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'İlk gelir veya giderinizi eklediğinizde kategori dağılımı, aylık eğilim ve tasarruf içgörüleri gerçek verilerle burada görünecek.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: context.textMuted,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.primaryButtonBg,
              foregroundColor: context.primaryButtonFg,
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
