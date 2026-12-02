import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';
import '../../../../core/utils/calculation_utils.dart';
import '../../../../services/financial_intelligence_service.dart';
import '../../../dashboard/providers/capital_provider.dart';

/// Displays deterministic financial intelligence insights in AnalyticsScreen.
class FinancialIntelligenceSection extends ConsumerWidget {
  const FinancialIntelligenceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(financialIntelligenceProvider);
    final capitalState = ref.watch(capitalProvider);

    final hasAlertsOrRecurring = report.recurringCandidates.isNotEmpty ||
        report.anomalies.hasAlerts;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Finansal Zeka',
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
            Text(
              'AKILLI ANALİZ',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
                color: context.accentGreen,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _HealthScoreCard(health: report.healthScore),
        const SizedBox(height: 16),
        _CashForecastCard(
          forecast: report.forecast,
          nightImpulse: report.nightImpulse,
        ),
        if (hasAlertsOrRecurring) ...[
          const SizedBox(height: 16),
          _AlertsAndRecurringCard(
            recurringCandidates: report.recurringCandidates,
            anomalies: report.anomalies,
          ),
        ],
        const SizedBox(height: 16),
        _SavingsSimulatorCard(
          transactions: capitalState.recentTransactions,
          topCategories: report.topCategories,
        ),
      ],
    );
  }
}

BoxDecoration _cardDecoration(BuildContext context) {
  return BoxDecoration(
    color: context.cardColor,
    borderRadius: BorderRadius.circular(12),
    border: context.isDark ? Border.all(color: context.borderSubtle) : null,
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.03),
        blurRadius: 20,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

// ── Card 1: Sermaye Sağlık Skoru ──────────────────────────────────────────────

class _HealthScoreCard extends StatelessWidget {
  final CapitalHealthScore health;

  const _HealthScoreCard({required this.health});

  Color _gradeColor(BuildContext context, HealthGrade grade) {
    switch (grade) {
      case HealthGrade.excellent:
      case HealthGrade.good:
        return context.accentGreen;
      case HealthGrade.improvable:
        return context.isDark ? AppColors.warning : AppColors.onWarningContainer;
      case HealthGrade.critical:
        return context.accentRed;
    }
  }

  Color _gradeBg(BuildContext context, HealthGrade grade) {
    switch (grade) {
      case HealthGrade.excellent:
      case HealthGrade.good:
        return context.isDark
            ? context.accentGreen.withValues(alpha: 0.18)
            : AppColors.secondaryFixed.withValues(alpha: 0.45);
      case HealthGrade.improvable:
        return AppColors.warning.withValues(alpha: 0.16);
      case HealthGrade.critical:
        return context.isDark
            ? context.accentRed.withValues(alpha: 0.18)
            : AppColors.errorContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _gradeColor(context, health.gradeLevel);
    final badgeTextColor = health.gradeLevel == HealthGrade.improvable
        ? context.textPrimary
        : accent;
    final topRecommendation = health.recommendations.isNotEmpty
        ? health.recommendations.first
        : 'Finansal sağlığınız dengeli görünüyor.';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.health_and_safety_outlined,
                  size: 19,
                  color: health.gradeLevel == HealthGrade.improvable
                      ? context.textPrimary
                      : accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sermaye Sağlık Skoru',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      'Disiplin, tampon ve dürtü dengesi',
                      maxLines: 1,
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
              Flexible(
                flex: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _gradeBg(context, health.gradeLevel),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    health.grade,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: badgeTextColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${health.score}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                '/ 100',
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: context.textMuted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  '${health.runwayMonths.toStringAsFixed(1)} ay acil tampon',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: context.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (health.score / 100.0).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: context.isDark
                  ? context.surfaceMidColor
                  : AppColors.surfaceContainerHigh,
              valueColor: AlwaysStoppedAnimation<Color>(accent),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.surfaceLowColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline,
                  size: 16,
                  color: context.accentGreen,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    topRecommendation,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: context.textPrimary,
                      height: 1.4,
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

// ── Card 2: Ay Sonu Bakiye Tahmini & Nakit Yanma Hızı ─────────────────────────

class _CashForecastCard extends StatelessWidget {
  final CashForecast forecast;
  final NightImpulseAnalysis nightImpulse;

  const _CashForecastCard({
    required this.forecast,
    required this.nightImpulse,
  });

  Color _statusColor(BuildContext context, ForecastStatus status) {
    switch (status) {
      case ForecastStatus.comfortable:
        return context.accentGreen;
      case ForecastStatus.tight:
        return context.isDark ? AppColors.warning : AppColors.onWarningContainer;
      case ForecastStatus.deficit:
        return context.accentRed;
    }
  }

  Color _statusBg(BuildContext context, ForecastStatus status) {
    switch (status) {
      case ForecastStatus.comfortable:
        return context.isDark
            ? context.accentGreen.withValues(alpha: 0.18)
            : AppColors.secondaryFixed.withValues(alpha: 0.45);
      case ForecastStatus.tight:
        return AppColors.warning.withValues(alpha: 0.16);
      case ForecastStatus.deficit:
        return context.isDark
            ? context.accentRed.withValues(alpha: 0.18)
            : AppColors.errorContainer;
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(context, forecast.status);
    final statusTextColor = forecast.status == ForecastStatus.tight
        ? context.textPrimary
        : statusColor;

    final nightSummary = nightImpulse.hasNightImpulse
        ? 'Gece Dürtüsel (23:00–04:00): ${nightImpulse.nightTransactionCount} işlem · ${CalculationUtils.formatCurrency(nightImpulse.nightTotalAmount)} (%${nightImpulse.percentageOfTotalSpend.toStringAsFixed(0)})'
        : 'Gece Dürtüsel (23:00–04:00): Bu dönemde gece harcaması tespit edilmedi.';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.surfaceMidColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.speed_outlined,
                  size: 19,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Ay Sonu Bakiye Tahmini & Nakit Yanma Hızı',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: _statusBg(context, forecast.status),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  forecast.status.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: statusTextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'TAHMİNİ AY SONU BAKİYESİ',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            CalculationUtils.formatCurrency(forecast.projectedEndOfMonthBalance),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
              color: forecast.projectedEndOfMonthBalance < 0
                  ? context.accentRed
                  : context.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Günlük Yanma Hızı',
                  value:
                      '${CalculationUtils.formatCurrency(forecast.avgDailyBurn)}/gün',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  label: 'Bekleyen Abonelik',
                  value: CalculationUtils.formatCurrency(
                    forecast.pendingSubscriptionsTotal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: nightImpulse.hasNightImpulse
                  ? (context.isDark
                      ? context.accentRed.withValues(alpha: 0.16)
                      : AppColors.errorContainer.withValues(alpha: 0.35))
                  : context.surfaceLowColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.nightlight_outlined,
                  size: 16,
                  color: nightImpulse.hasNightImpulse
                      ? context.accentRed
                      : context.textMuted,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    nightSummary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: context.textPrimary,
                      height: 1.35,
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

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: context.surfaceLowColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Card 3: Tekrarlayan Harcama & Anomali / Zam Uyarıları ─────────────────────

class _AlertsAndRecurringCard extends StatelessWidget {
  final List<RecurringExpenseCandidate> recurringCandidates;
  final AnomalyDetectionResult anomalies;

  const _AlertsAndRecurringCard({
    required this.recurringCandidates,
    required this.anomalies,
  });

  @override
  Widget build(BuildContext context) {
    final hikes = anomalies.priceHikes.take(3).toList();
    final txAnomalies = anomalies.transactionAnomalies.take(3).toList();
    final recurring = recurringCandidates.take(3).toList();

    final totalCount = anomalies.totalAlertsCount + recurringCandidates.length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.isDark
                      ? context.accentRed.withValues(alpha: 0.16)
                      : AppColors.errorContainer.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.notifications_active_outlined,
                  size: 19,
                  color: context.accentRed,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tekrarlayan Harcama & Anomali / Zam Uyarıları',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: context.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: context.surfaceMidColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$totalCount Tespit',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final hike in hikes)
            _AlertLine(
              icon: Icons.trending_up_rounded,
              accent: context.accentRed,
              title: 'Zam Uyarısı: ${hike.subscription.name}',
              subtitle:
                  '${CalculationUtils.formatCurrency(hike.previousAmount)} → ${CalculationUtils.formatCurrency(hike.currentAmount)}',
              trailing: '+%${hike.increasePercent.toStringAsFixed(0)}',
            ),
          for (final anomaly in txAnomalies)
            _AlertLine(
              icon: Icons.warning_amber_rounded,
              accent: context.accentRed,
              title: 'Anomali: ${anomaly.transaction.category}',
              subtitle:
                  'Ortalamanın ${anomaly.multiplier.toStringAsFixed(1)}x üzerinde harcama',
              trailing: CalculationUtils.formatCurrency(anomaly.transaction.amount),
            ),
          for (final candidate in recurring)
            _AlertLine(
              icon: Icons.repeat_rounded,
              accent: context.accentGreen,
              title: 'Tekrarlayan: ${candidate.displayName}',
              subtitle:
                  '${candidate.occurrenceCount} kez · ~${candidate.averageIntervalDays.round()} gün arayla',
              trailing: CalculationUtils.formatCurrency(candidate.averageAmount),
            ),
        ],
      ),
    );
  }
}

class _AlertLine extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String trailing;

  const _AlertLine({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: context.surfaceLowColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(icon, size: 17, color: accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: context.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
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
            Flexible(
              flex: 0,
              child: Text(
                trailing,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Card 4: Etkileşimli Tasarruf Simülatörü (What-If) ─────────────────────────

class _SavingsSimulatorCard extends StatefulWidget {
  final List<TransactionEntry> transactions;
  final List<String> topCategories;

  const _SavingsSimulatorCard({
    required this.transactions,
    required this.topCategories,
  });

  @override
  State<_SavingsSimulatorCard> createState() => _SavingsSimulatorCardState();
}

class _SavingsSimulatorCardState extends State<_SavingsSimulatorCard> {
  String? _selectedCategory;
  double _reductionPercent = 20.0;

  @override
  Widget build(BuildContext context) {
    final categories = widget.topCategories.take(6).toList();
    final activeCategory = (categories.contains(_selectedCategory))
        ? _selectedCategory!
        : (categories.isNotEmpty ? categories.first : '');

    final totalSpend = widget.transactions
        .where((t) => t.amount > 0)
        .fold<double>(0.0, (s, t) => s + t.amount);
    final categoryTotals = <String, double>{};
    for (final tx in widget.transactions) {
      if (tx.amount <= 0) continue;
      final cat = tx.category.trim();
      if (cat.isEmpty) continue;
      categoryTotals[cat] = (categoryTotals[cat] ?? 0.0) + tx.amount;
    }

    final simulation = activeCategory.isNotEmpty
        ? FinancialIntelligenceService.simulateCategoryReduction(
            transactions: widget.transactions,
            category: activeCategory,
            reductionPercent: _reductionPercent,
          )
        : null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: context.accentGreen.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: 19,
                  color: context.accentGreen,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Etkileşimli Tasarruf Simülatörü',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                    Text(
                      'Kategori bazlı kesinti senaryosu',
                      maxLines: 1,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: context.isDark
                      ? context.accentGreen.withValues(alpha: 0.18)
                      : AppColors.secondaryFixed.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '%${_reductionPercent.round()}',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.accentGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (categories.isEmpty)
            Text(
              'Simülasyon için kategori harcaması bulunamadı.',
              style: TextStyle(
                fontSize: 13,
                color: context.textMuted,
              ),
            )
          else ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = cat == activeCategory;
                final sharePct = totalSpend > 0
                    ? max(0, ((categoryTotals[cat] ?? 0.0) / totalSpend * 100).round())
                    : 0;
                return ChoiceChip(
                  label: Text(
                    '$cat (%$sharePct)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected
                          ? context.primaryButtonFg
                          : context.textPrimary,
                    ),
                  ),
                  selected: selected,
                  selectedColor: context.primaryButtonBg,
                  backgroundColor: context.surfaceLowColor,
                  side: BorderSide.none,
                  showCheckmark: false,
                  onSelected: (_) {
                    setState(() => _selectedCategory = cat);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Azaltma Oranı',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: context.textMuted,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '%${_reductionPercent.round()} kesinti',
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.accentGreen,
                  ),
                ),
              ],
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: context.accentGreen,
                inactiveTrackColor: context.isDark
                    ? context.surfaceMidColor
                    : AppColors.surfaceContainerHigh,
                thumbColor: context.accentGreen,
                overlayColor: context.accentGreen.withValues(alpha: 0.14),
              ),
              child: Semantics(
                label: 'Azaltma oranı seçici',
                child: Slider(
                  value: _reductionPercent,
                  min: 5,
                  max: 50,
                  divisions: 9,
                  label: '%${_reductionPercent.round()}',
                  semanticFormatterCallback: (v) =>
                      'Yüzde ${v.round()} kesinti',
                  onChanged: (value) {
                    setState(() => _reductionPercent = value);
                  },
                ),
              ),
            ),
            if (simulation != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: _SavingsHorizonTile(
                      label: 'Aylık',
                      amount: CalculationUtils.formatCurrency(
                        simulation.monthlySavings,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SavingsHorizonTile(
                      label: '3 Aylık',
                      amount: CalculationUtils.formatCurrency(
                        simulation.threeMonthSavings,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SavingsHorizonTile(
                      label: '1 Yıllık',
                      amount: CalculationUtils.formatCurrency(
                        simulation.yearlySavings,
                      ),
                      highlighted: true,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SavingsHorizonTile extends StatelessWidget {
  final String label;
  final String amount;
  final bool highlighted;

  const _SavingsHorizonTile({
    required this.label,
    required this.amount,
    this.highlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted
            ? (context.isDark
                ? context.accentGreen.withValues(alpha: 0.16)
                : AppColors.secondaryFixed.withValues(alpha: 0.35))
            : context.surfaceLowColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount,
              maxLines: 1,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: highlighted ? context.accentGreen : context.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
