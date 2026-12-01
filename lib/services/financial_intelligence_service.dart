import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/dashboard/providers/capital_provider.dart';
import '../features/subscriptions/providers/subscriptions_provider.dart';
import '../features/transactions/providers/account_provider.dart';

// ─────────────────────────────────────────────────────────
//  DOMAIN MODELS
// ─────────────────────────────────────────────────────────

/// End-of-month cash balance outlook classification.
enum ForecastStatus {
  comfortable('Rahat'),
  tight('Sıkışık'),
  deficit('Açık Riski');

  final String label;
  const ForecastStatus(this.label);
}

/// Capital health classification in Turkish.
enum HealthGrade {
  excellent('Mükemmel'),
  good('İyi'),
  improvable('Geliştirilebilir'),
  critical('Kritik');

  final String label;
  const HealthGrade(this.label);
}

/// Candidate recurring expense detected from historical transactions.
@immutable
class RecurringExpenseCandidate {
  final String displayName;
  final String category;
  final double averageAmount;
  final double latestAmount;
  final int occurrenceCount;
  final double averageIntervalDays;
  final DateTime lastDate;
  final DateTime estimatedNextDate;
  final int suggestedPaymentDay;
  final double confidence;

  const RecurringExpenseCandidate({
    required this.displayName,
    required this.category,
    required this.averageAmount,
    required this.latestAmount,
    required this.occurrenceCount,
    required this.averageIntervalDays,
    required this.lastDate,
    required this.estimatedNextDate,
    required this.suggestedPaymentDay,
    required this.confidence,
  });
}

/// Rolling burn-rate and end-of-month balance projection.
@immutable
class CashForecast {
  final double currentBalance;
  final double avgDailyBurn;
  final int remainingDaysInMonth;
  final double projectedVariableSpend;
  final double pendingSubscriptionsTotal;
  final int pendingSubscriptionsCount;
  final double projectedEndOfMonthBalance;
  final ForecastStatus status;
  final int? daysUntilZero;

  const CashForecast({
    required this.currentBalance,
    required this.avgDailyBurn,
    required this.remainingDaysInMonth,
    required this.projectedVariableSpend,
    required this.pendingSubscriptionsTotal,
    required this.pendingSubscriptionsCount,
    required this.projectedEndOfMonthBalance,
    required this.status,
    required this.daysUntilZero,
  });
}

/// Late-night (23:00–04:00) impulse spending breakdown.
@immutable
class NightImpulseAnalysis {
  final int nightTransactionCount;
  final int totalTransactionCount;
  final double nightTotalAmount;
  final double totalSpend;
  final double percentageOfTotalSpend;
  final double nightAverageAmount;
  final String? topImpulseCategory;
  final Map<String, double> categoryBreakdown;

  const NightImpulseAnalysis({
    required this.nightTransactionCount,
    required this.totalTransactionCount,
    required this.nightTotalAmount,
    required this.totalSpend,
    required this.percentageOfTotalSpend,
    required this.nightAverageAmount,
    required this.topImpulseCategory,
    required this.categoryBreakdown,
  });

  bool get hasNightImpulse => nightTransactionCount > 0;
}

/// Composite 0–100 financial health score with Turkish grade & advice.
@immutable
class CapitalHealthScore {
  final int score;
  final double disciplineScore;
  final double runwayScore;
  final double impulseScore;
  final double runwayMonths;
  final HealthGrade gradeLevel;
  final String grade;
  final List<String> recommendations;

  const CapitalHealthScore({
    required this.score,
    required this.disciplineScore,
    required this.runwayScore,
    required this.impulseScore,
    required this.runwayMonths,
    required this.gradeLevel,
    required this.grade,
    required this.recommendations,
  });
}

/// Result of simulating a percentage cut in a spending category.
@immutable
class SavingsSimulationResult {
  final String category;
  final double reductionPercent;
  final double averageMonthlySpend;
  final double projectedMonthlySpend;
  final double monthlySavings;
  final double threeMonthSavings;
  final double yearlySavings;
  final double totalCategorySpend;
  final int monthsAnalyzed;
  final int transactionCount;

  const SavingsSimulationResult({
    required this.category,
    required this.reductionPercent,
    required this.averageMonthlySpend,
    required this.projectedMonthlySpend,
    required this.monthlySavings,
    required this.threeMonthSavings,
    required this.yearlySavings,
    required this.totalCategorySpend,
    required this.monthsAnalyzed,
    required this.transactionCount,
  });
}

/// Single expense transaction flagged as unusually high for its category.
@immutable
class TransactionAnomaly {
  final TransactionEntry transaction;
  final double categoryAverage;
  final double multiplier;
  final double excessAmount;

  const TransactionAnomaly({
    required this.transaction,
    required this.categoryAverage,
    required this.multiplier,
    required this.excessAmount,
  });
}

/// Active subscription whose current price exceeds its recorded previous price.
@immutable
class SubscriptionPriceHike {
  final SubscriptionItem subscription;
  final double previousAmount;
  final double currentAmount;
  final double increaseAmount;
  final double increasePercent;

  const SubscriptionPriceHike({
    required this.subscription,
    required this.previousAmount,
    required this.currentAmount,
    required this.increaseAmount,
    required this.increasePercent,
  });
}

/// Combined spending anomalies and subscription price-hike alerts.
@immutable
class AnomalyDetectionResult {
  final List<TransactionAnomaly> transactionAnomalies;
  final List<SubscriptionPriceHike> priceHikes;

  const AnomalyDetectionResult({
    required this.transactionAnomalies,
    required this.priceHikes,
  });

  int get totalAlertsCount => transactionAnomalies.length + priceHikes.length;
  bool get hasAlerts => totalAlertsCount > 0;
}

/// Unified intelligence snapshot consumed by the UI and Riverpod providers.
@immutable
class FinancialIntelligenceReport {
  final double currentBalance;
  final double monthlyEstimatedSpend;
  final List<RecurringExpenseCandidate> recurringCandidates;
  final CashForecast forecast;
  final NightImpulseAnalysis nightImpulse;
  final CapitalHealthScore healthScore;
  final AnomalyDetectionResult anomalies;
  final List<String> topCategories;
  final SavingsSimulationResult? defaultSimulation;

  const FinancialIntelligenceReport({
    required this.currentBalance,
    required this.monthlyEstimatedSpend,
    required this.recurringCandidates,
    required this.forecast,
    required this.nightImpulse,
    required this.healthScore,
    required this.anomalies,
    required this.topCategories,
    required this.defaultSimulation,
  });
}

// ─────────────────────────────────────────────────────────
//  FINANCIAL INTELLIGENCE ENGINE
// ─────────────────────────────────────────────────────────

/// Pure, deterministic financial analytics and intelligence engine.
class FinancialIntelligenceService {
  const FinancialIntelligenceService();

  static const double _comfortableMinBuffer = 500.0;
  static const double _emergencyRunwayTargetMonths = 3.0;

  /// Normalizes labels with Turkish-aware folding, stripping symbols/emojis.
  static String normalizeLabel(String raw) {
    final lower = raw.replaceAll('\u0130', 'i').toLowerCase().replaceAll('\u0307', '');
    final cleaned = lower.replaceAll(RegExp(r'[^a-z0-9çğıöşü\s]'), ' ');
    return cleaned.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Detects recurring expenses (~20–40 day cadence, <= 20% amount variance)
  /// that are not already tracked in active [existingSubscriptions].
  static List<RecurringExpenseCandidate> detectRecurringExpenses(
    List<TransactionEntry> transactions, {
    List<SubscriptionItem> existingSubscriptions = const [],
    int minOccurrences = 2,
    double minIntervalDays = 20.0,
    double maxIntervalDays = 40.0,
    double maxAmountVariationRatio = 0.20,
  }) {
    if (transactions.isEmpty || minOccurrences < 2) {
      return const [];
    }

    final activeSubNames = existingSubscriptions
        .where((s) => s.isActive)
        .map((s) => normalizeLabel(s.name))
        .where((name) => name.isNotEmpty)
        .toSet();

    final grouped = <String, List<TransactionEntry>>{};
    for (final tx in transactions) {
      if (tx.amount <= 0) continue;
      final noteKey = tx.note != null ? normalizeLabel(tx.note!) : '';
      final categoryKey = normalizeLabel(tx.category);
      final groupKey = noteKey.isNotEmpty ? noteKey : categoryKey;
      if (groupKey.isEmpty) continue;

      if (_matchesActiveSubscription(
        txLabel: groupKey,
        txCategory: categoryKey,
        activeSubNames: activeSubNames,
      )) {
        continue;
      }

      grouped.putIfAbsent(groupKey, () => []).add(tx);
    }

    final candidates = <RecurringExpenseCandidate>[];
    for (final entry in grouped.entries) {
      final group = [...entry.value]..sort((a, b) => a.date.compareTo(b.date));
      if (group.length < minOccurrences) continue;

      var intervalSum = 0.0;
      for (var i = 1; i < group.length; i++) {
        intervalSum += group[i].date.difference(group[i - 1].date).inMinutes / 1440.0;
      }
      final avgInterval = intervalSum / (group.length - 1);
      if (avgInterval < minIntervalDays || avgInterval > maxIntervalDays) {
        continue;
      }

      var minAmount = group.first.amount;
      var maxAmount = group.first.amount;
      var amountSum = 0.0;
      for (final tx in group) {
        amountSum += tx.amount;
        if (tx.amount < minAmount) minAmount = tx.amount;
        if (tx.amount > maxAmount) maxAmount = tx.amount;
      }
      final avgAmount = amountSum / group.length;
      if (avgAmount <= 0) continue;

      final variationRatio = (maxAmount - minAmount) / avgAmount;
      if (variationRatio > maxAmountVariationRatio) continue;

      final latest = group.last;
      final rawNote = latest.note?.trim() ?? '';
      final displayName = rawNote.isNotEmpty ? rawNote : latest.category.trim();

      final cadenceScore = (1.0 - ((avgInterval - 30.0).abs() / 15.0)).clamp(0.0, 1.0);
      final amountScore = (1.0 - (variationRatio / max(0.01, maxAmountVariationRatio))).clamp(0.0, 1.0);
      final occurrenceScore = ((group.length - 1) / 3.0).clamp(0.0, 1.0);
      final confidence = (0.4 * cadenceScore + 0.35 * amountScore + 0.25 * occurrenceScore).clamp(0.0, 1.0);

      candidates.add(
        RecurringExpenseCandidate(
          displayName: displayName,
          category: latest.category,
          averageAmount: avgAmount,
          latestAmount: latest.amount,
          occurrenceCount: group.length,
          averageIntervalDays: avgInterval,
          lastDate: latest.date,
          estimatedNextDate: latest.date.add(Duration(days: avgInterval.round())),
          suggestedPaymentDay: latest.date.day.clamp(1, 31),
          confidence: confidence,
        ),
      );
    }

    candidates.sort((a, b) {
      final confCmp = b.confidence.compareTo(a.confidence);
      if (confCmp != 0) return confCmp;
      return b.averageAmount.compareTo(a.averageAmount);
    });
    return List.unmodifiable(candidates);
  }

  static bool _matchesActiveSubscription({
    required String txLabel,
    required String txCategory,
    required Set<String> activeSubNames,
  }) {
    for (final subName in activeSubNames) {
      if (txLabel == subName || txCategory == subName) return true;
      if (subName.length >= 3 && txLabel.contains(subName)) return true;
      if (txLabel.length >= 3 && subName.contains(txLabel)) return true;
    }
    return false;
  }

  /// Computes rolling daily burn rate and projected end-of-month cash balance.
  static CashForecast computeForecast({
    required double currentBalance,
    required List<TransactionEntry> transactions,
    List<SubscriptionItem> subscriptions = const [],
    DateTime? referenceDate,
    int burnWindowDays = 30,
  }) {
    final now = referenceDate ?? DateTime.now();
    final safeWindowDays = max(1, burnWindowDays);
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final remainingDays = (daysInMonth - now.day).clamp(0, 31);

    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    final windowStart = todayStart.subtract(Duration(days: safeWindowDays - 1));

    var windowSpend = 0.0;
    DateTime? earliestDay;
    for (final tx in transactions) {
      if (tx.amount <= 0) continue;
      if (tx.date.isBefore(windowStart) || tx.date.isAfter(todayEnd)) continue;
      windowSpend += tx.amount;
      final txDay = DateTime(tx.date.year, tx.date.month, tx.date.day);
      if (earliestDay == null || txDay.isBefore(earliestDay)) {
        earliestDay = txDay;
      }
    }

    final effectiveBurnDays = earliestDay == null
        ? 0
        : (todayStart.difference(earliestDay).inDays + 1).clamp(1, safeWindowDays);
    final avgDailyBurn = effectiveBurnDays > 0 ? windowSpend / effectiveBurnDays : 0.0;

    var pendingSubscriptionsTotal = 0.0;
    var pendingSubscriptionsCount = 0;
    for (final sub in subscriptions) {
      if (!sub.isActive || sub.isPaidThisMonth || sub.amount <= 0) continue;
      final effectiveDay = sub.paymentDay.clamp(1, daysInMonth);
      if (effectiveDay >= now.day && effectiveDay <= daysInMonth) {
        pendingSubscriptionsTotal += sub.amount;
        pendingSubscriptionsCount++;
      }
    }

    final projectedVariableSpend = avgDailyBurn * remainingDays;
    final projectedEndOfMonthBalance =
        currentBalance - projectedVariableSpend - pendingSubscriptionsTotal;

    final ForecastStatus status;
    if (projectedEndOfMonthBalance < 0) {
      status = ForecastStatus.deficit;
    } else {
      final comfortableThreshold = max(
        _comfortableMinBuffer,
        max(avgDailyBurn * 5.0, currentBalance * 0.10),
      );
      status = projectedEndOfMonthBalance >= comfortableThreshold
          ? ForecastStatus.comfortable
          : ForecastStatus.tight;
    }

    final int? daysUntilZero;
    if (currentBalance <= 0) {
      daysUntilZero = 0;
    } else if (avgDailyBurn > 0) {
      daysUntilZero = (currentBalance / avgDailyBurn).floor();
    } else {
      daysUntilZero = null;
    }

    return CashForecast(
      currentBalance: currentBalance,
      avgDailyBurn: avgDailyBurn,
      remainingDaysInMonth: remainingDays,
      projectedVariableSpend: projectedVariableSpend,
      pendingSubscriptionsTotal: pendingSubscriptionsTotal,
      pendingSubscriptionsCount: pendingSubscriptionsCount,
      projectedEndOfMonthBalance: projectedEndOfMonthBalance,
      status: status,
      daysUntilZero: daysUntilZero,
    );
  }

  /// Analyzes late-night impulse spending occurring between 23:00 and 04:00.
  static NightImpulseAnalysis analyzeNightImpulse(
    List<TransactionEntry> transactions,
  ) {
    var totalTransactionCount = 0;
    var totalSpend = 0.0;
    var nightCount = 0;
    var nightTotal = 0.0;
    final categoryTotals = <String, double>{};
    final categoryCounts = <String, int>{};

    for (final tx in transactions) {
      if (tx.amount <= 0) continue;
      totalTransactionCount++;
      totalSpend += tx.amount;

      final hour = tx.date.hour;
      if (hour >= 23 || hour < 4) {
        nightCount++;
        nightTotal += tx.amount;
        final cat = tx.category.trim().isEmpty ? 'Diğer' : tx.category.trim();
        categoryTotals[cat] = (categoryTotals[cat] ?? 0.0) + tx.amount;
        categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
      }
    }

    String? topCategory;
    if (categoryTotals.isNotEmpty) {
      final sortedEntries = categoryTotals.entries.toList()
        ..sort((a, b) {
          final amountCmp = b.value.compareTo(a.value);
          if (amountCmp != 0) return amountCmp;
          final countCmp = (categoryCounts[b.key] ?? 0).compareTo(categoryCounts[a.key] ?? 0);
          if (countCmp != 0) return countCmp;
          return a.key.compareTo(b.key);
        });
      topCategory = sortedEntries.first.key;
    }

    final percentage =
        totalSpend > 0 ? ((nightTotal / totalSpend) * 100.0).clamp(0.0, 100.0) : 0.0;
    final nightAvg = nightCount > 0 ? nightTotal / nightCount : 0.0;

    return NightImpulseAnalysis(
      nightTransactionCount: nightCount,
      totalTransactionCount: totalTransactionCount,
      nightTotalAmount: nightTotal,
      totalSpend: totalSpend,
      percentageOfTotalSpend: percentage,
      nightAverageAmount: nightAvg,
      topImpulseCategory: topCategory,
      categoryBreakdown: Map.unmodifiable(categoryTotals),
    );
  }

  /// Computes a 0–100 Capital Health Score across discipline, runway, and impulse control.
  static CapitalHealthScore computeHealthScore({
    required double totalBalance,
    required double monthlyIncomeOrCapital,
    required double monthlyEstimatedSpend,
    required List<TransactionEntry> transactions,
    double? monthlyLimit,
  }) {
    final safeSpend = max(0.0, monthlyEstimatedSpend);
    final budgetBase = monthlyIncomeOrCapital > 0
        ? monthlyIncomeOrCapital
        : (monthlyLimit != null && monthlyLimit > 0 ? monthlyLimit : 0.0);

    // 1. Income/Expense discipline (up to 40 pts)
    final double disciplineScore;
    if (budgetBase <= 0) {
      disciplineScore = 0.0;
    } else {
      final spendRatio = safeSpend / budgetBase;
      if (spendRatio <= 0.50) {
        disciplineScore = 40.0;
      } else if (spendRatio <= 0.80) {
        disciplineScore = 32.0 + ((0.80 - spendRatio) / 0.30) * 8.0;
      } else if (spendRatio <= 1.00) {
        disciplineScore = 15.0 + ((1.00 - spendRatio) / 0.20) * 17.0;
      } else if (spendRatio < 1.30) {
        disciplineScore = ((1.30 - spendRatio) / 0.30) * 15.0;
      } else {
        disciplineScore = 0.0;
      }
    }

    // 2. Emergency runway ratio vs 3-month benchmark (up to 35 pts)
    final double runwayMonths;
    final double runwayScore;
    if (totalBalance <= 0) {
      runwayMonths = 0.0;
      runwayScore = 0.0;
    } else if (safeSpend <= 0) {
      runwayMonths = _emergencyRunwayTargetMonths;
      runwayScore = 35.0;
    } else {
      runwayMonths = totalBalance / safeSpend;
      runwayScore =
          (runwayMonths / _emergencyRunwayTargetMonths).clamp(0.0, 1.0) * 35.0;
    }

    // 3. Impulse control (non-late-night ratio, up to 25 pts)
    final nightAnalysis = analyzeNightImpulse(transactions);
    final double impulseScore;
    if (nightAnalysis.totalSpend <= 0) {
      impulseScore = 25.0;
    } else {
      final nonImpulseRatio =
          (1.0 - (nightAnalysis.percentageOfTotalSpend / 100.0)).clamp(0.0, 1.0);
      impulseScore = nonImpulseRatio * 25.0;
    }

    final score = (disciplineScore + runwayScore + impulseScore).round().clamp(0, 100);
    final HealthGrade gradeLevel;
    if (score >= 80) {
      gradeLevel = HealthGrade.excellent;
    } else if (score >= 60) {
      gradeLevel = HealthGrade.good;
    } else if (score >= 40) {
      gradeLevel = HealthGrade.improvable;
    } else {
      gradeLevel = HealthGrade.critical;
    }

    final recommendations = <String>[];
    if (disciplineScore < 25.0) {
      recommendations.add(
        budgetBase <= 0
            ? 'Gelir veya aylık bütçe hedefi tanımlayarak harcama disiplininizi takip edin.'
            : 'Aylık harcamalarınız bütçe sınırına yaklaşıyor veya aşıyor; sabit dışı giderleri azaltın.',
      );
    }
    if (runwayScore < 20.0) {
      recommendations.add(
        'Acil durum tamponunuz 3 aylık gider hedefinin altında (${runwayMonths.toStringAsFixed(1)} ay); düzenli nakit yedeği ayırın.',
      );
    }
    if (impulseScore < 20.0) {
      final topCatSuffix = nightAnalysis.topImpulseCategory != null
          ? ' (özellikle ${nightAnalysis.topImpulseCategory})'
          : '';
      recommendations.add(
        '23:00–04:00 arası gece harcamalarınız toplam giderin %${nightAnalysis.percentageOfTotalSpend.toStringAsFixed(0)}\'ini oluşturuyor$topCatSuffix; gece alımlarında 24 saat kuralı uygulayın.',
      );
    }
    if (recommendations.isEmpty) {
      recommendations.add(
        'Finansal sağlığınız dengeli görünüyor; mevcut tasarruf ve nakit tamponu disiplininizi koruyun.',
      );
    }

    return CapitalHealthScore(
      score: score,
      disciplineScore: disciplineScore,
      runwayScore: runwayScore,
      impulseScore: impulseScore,
      runwayMonths: runwayMonths,
      gradeLevel: gradeLevel,
      grade: gradeLevel.label,
      recommendations: List.unmodifiable(recommendations),
    );
  }

  /// Simulates 1-month, 3-month, and 12-month savings from cutting a category.
  static SavingsSimulationResult simulateCategoryReduction({
    required List<TransactionEntry> transactions,
    required String category,
    double reductionPercent = 20.0,
  }) {
    final trimmedCategory = category.trim();
    final targetKey = normalizeLabel(trimmedCategory);
    final clampedPercent = reductionPercent.clamp(0.0, 100.0).toDouble();

    final activeMonths = <String>{};
    var totalCategorySpend = 0.0;
    var matchingCount = 0;

    for (final tx in transactions) {
      if (tx.amount <= 0) continue;
      activeMonths.add('${tx.date.year}-${tx.date.month}');
      if (targetKey.isNotEmpty && normalizeLabel(tx.category) == targetKey) {
        totalCategorySpend += tx.amount;
        matchingCount++;
      }
    }

    final monthsAnalyzed = max(1, activeMonths.length);
    final averageMonthlySpend =
        matchingCount > 0 ? totalCategorySpend / monthsAnalyzed : 0.0;
    final monthlySavings = averageMonthlySpend * (clampedPercent / 100.0);
    final projectedMonthlySpend = averageMonthlySpend - monthlySavings;

    return SavingsSimulationResult(
      category: trimmedCategory,
      reductionPercent: clampedPercent,
      averageMonthlySpend: averageMonthlySpend,
      projectedMonthlySpend: projectedMonthlySpend,
      monthlySavings: monthlySavings,
      threeMonthSavings: monthlySavings * 3.0,
      yearlySavings: monthlySavings * 12.0,
      totalCategorySpend: totalCategorySpend,
      monthsAnalyzed: monthsAnalyzed,
      transactionCount: matchingCount,
    );
  }

  /// Flags single transactions > 1.8x their category average (>= 3 samples & >= 100 TL)
  /// and active subscription price hikes where current > previous * 1.05.
  static AnomalyDetectionResult detectAnomaliesAndPriceHikes({
    required List<TransactionEntry> transactions,
    List<SubscriptionItem> subscriptions = const [],
    Map<String, double> previousSubscriptionAmounts = const {},
    double anomalyMultiplier = 1.8,
    int minCategorySamples = 3,
    double minAnomalyAmount = 100.0,
    double priceHikeThresholdMultiplier = 1.05,
  }) {
    final grouped = <String, List<TransactionEntry>>{};
    for (final tx in transactions) {
      if (tx.amount <= 0) continue;
      final catKey = normalizeLabel(tx.category);
      if (catKey.isEmpty) continue;
      grouped.putIfAbsent(catKey, () => []).add(tx);
    }

    final txAnomalies = <TransactionAnomaly>[];
    for (final group in grouped.values) {
      if (group.length < minCategorySamples) continue;
      final sum = group.fold<double>(0.0, (acc, tx) => acc + tx.amount);
      final avg = sum / group.length;
      if (avg <= 0) continue;

      for (final tx in group) {
        if (tx.amount >= minAnomalyAmount && tx.amount > avg * anomalyMultiplier) {
          txAnomalies.add(
            TransactionAnomaly(
              transaction: tx,
              categoryAverage: avg,
              multiplier: tx.amount / avg,
              excessAmount: tx.amount - avg,
            ),
          );
        }
      }
    }

    txAnomalies.sort((a, b) => b.multiplier.compareTo(a.multiplier));

    final priceHikes = <SubscriptionPriceHike>[];
    for (final sub in subscriptions) {
      if (!sub.isActive || sub.amount <= 0) continue;
      final previous = previousSubscriptionAmounts[sub.id];
      if (previous == null || previous <= 0) continue;
      if (sub.amount > previous * priceHikeThresholdMultiplier) {
        final increase = sub.amount - previous;
        final increasePercent = (increase / previous) * 100.0;
        priceHikes.add(
          SubscriptionPriceHike(
            subscription: sub,
            previousAmount: previous,
            currentAmount: sub.amount,
            increaseAmount: increase,
            increasePercent: increasePercent,
          ),
        );
      }
    }

    priceHikes.sort((a, b) => b.increasePercent.compareTo(a.increasePercent));

    return AnomalyDetectionResult(
      transactionAnomalies: List.unmodifiable(txAnomalies),
      priceHikes: List.unmodifiable(priceHikes),
    );
  }

  /// Builds the full [FinancialIntelligenceReport] deterministically from state.
  static FinancialIntelligenceReport buildReport({
    required CapitalState capitalState,
    required List<AccountItem> accounts,
    required SubscriptionsState subscriptionsState,
    Map<String, double> previousSubscriptionAmounts = const {},
    DateTime? referenceDate,
  }) {
    final now = referenceDate ?? DateTime.now();
    final transactions = capitalState.recentTransactions;
    final subscriptions = subscriptionsState.items;

    final currentBalance = accounts.isNotEmpty
        ? accounts.fold<double>(0.0, (sum, a) => sum + a.balance)
        : capitalState.remainingCapital;

    final forecast = computeForecast(
      currentBalance: currentBalance,
      transactions: transactions,
      subscriptions: subscriptions,
      referenceDate: now,
    );

    final todayStart = DateTime(now.year, now.month, now.day);
    final todayEnd = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    final rollingStart = todayStart.subtract(const Duration(days: 29));

    var rolling30DaySpend = 0.0;
    var currentMonthSpend = 0.0;
    final categoryTotals = <String, double>{};

    for (final tx in transactions) {
      if (tx.amount <= 0) continue;
      if (!tx.date.isBefore(rollingStart) && !tx.date.isAfter(todayEnd)) {
        rolling30DaySpend += tx.amount;
      }
      if (tx.date.year == now.year && tx.date.month == now.month) {
        currentMonthSpend += tx.amount;
      }
      final cat = tx.category.trim();
      if (cat.isNotEmpty) {
        categoryTotals[cat] = (categoryTotals[cat] ?? 0.0) + tx.amount;
      }
    }

    final monthlyEstimatedSpend = max(
      rolling30DaySpend,
      currentMonthSpend + forecast.pendingSubscriptionsTotal,
    );

    final recurringCandidates = detectRecurringExpenses(
      transactions,
      existingSubscriptions: subscriptions,
    );

    final nightImpulse = analyzeNightImpulse(transactions);

    final healthScore = computeHealthScore(
      totalBalance: currentBalance,
      monthlyIncomeOrCapital: capitalState.totalCapital,
      monthlyEstimatedSpend: monthlyEstimatedSpend,
      transactions: transactions,
      monthlyLimit: capitalState.monthlySpendingLimit,
    );

    final anomalies = detectAnomaliesAndPriceHikes(
      transactions: transactions,
      subscriptions: subscriptions,
      previousSubscriptionAmounts: previousSubscriptionAmounts,
    );

    final sortedCats = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final topCategories = List<String>.unmodifiable(sortedCats.map((e) => e.key));

    final defaultSimulation = topCategories.isNotEmpty
        ? simulateCategoryReduction(
            transactions: transactions,
            category: topCategories.first,
            reductionPercent: 20.0,
          )
        : null;

    return FinancialIntelligenceReport(
      currentBalance: currentBalance,
      monthlyEstimatedSpend: monthlyEstimatedSpend,
      recurringCandidates: recurringCandidates,
      forecast: forecast,
      nightImpulse: nightImpulse,
      healthScore: healthScore,
      anomalies: anomalies,
      topCategories: topCategories,
      defaultSimulation: defaultSimulation,
    );
  }
}

// ─────────────────────────────────────────────────────────
//  SUBSCRIPTION PRICE HISTORY TRACKER (SharedPreferences)
// ─────────────────────────────────────────────────────────

@immutable
class _PriceRecord {
  final double previous;
  final double lastSeen;

  const _PriceRecord({required this.previous, required this.lastSeen});

  Map<String, dynamic> toJson() => {
        'previous': previous,
        'lastSeen': lastSeen,
      };

  static _PriceRecord? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final prev = (raw['previous'] as num?)?.toDouble();
    final seen = (raw['lastSeen'] as num?)?.toDouble();
    if (prev == null || seen == null) return null;
    return _PriceRecord(previous: prev, lastSeen: seen);
  }
}

/// Persists baseline subscription amounts to detect price hikes across restarts.
class SubscriptionPriceHistoryNotifier
    extends StateNotifier<Map<String, double>> {
  static const String _prefsKey = 'fi_subscription_price_history_v1';

  final Map<String, _PriceRecord> _records = {};
  bool _loaded = false;
  List<SubscriptionItem> _pendingItems = const [];

  SubscriptionPriceHistoryNotifier() : super(const {}) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final parsed = _PriceRecord.fromJson(entry.value);
            if (parsed != null) {
              _records[entry.key.toString()] = parsed;
            }
          }
        }
      }
    } catch (_) {
      // Gracefully operate in-memory if SharedPreferences is unavailable (e.g. tests).
    } finally {
      _loaded = true;
      if (_pendingItems.isNotEmpty && mounted) {
        await recordSubscriptions(_pendingItems);
      } else if (mounted) {
        _emitPreviousMap();
      }
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        _records.map((key, value) => MapEntry(key, value.toJson())),
      );
      await prefs.setString(_prefsKey, encoded);
    } catch (_) {
      // Ignore storage errors silently in headless/test environments.
    }
  }

  void _emitPreviousMap() {
    if (!mounted) return;
    state = Map.unmodifiable(
      _records.map((key, value) => MapEntry(key, value.previous)),
    );
  }

  /// Updates tracked subscription prices and persists any changes.
  Future<void> recordSubscriptions(List<SubscriptionItem> items) async {
    if (!_loaded) {
      _pendingItems = items;
      return;
    }

    var changed = false;
    for (final sub in items) {
      if (sub.amount <= 0) continue;
      final existing = _records[sub.id];
      if (existing == null) {
        _records[sub.id] = _PriceRecord(
          previous: sub.amount,
          lastSeen: sub.amount,
        );
        changed = true;
      } else if ((sub.amount - existing.lastSeen).abs() > 0.001) {
        _records[sub.id] = _PriceRecord(
          previous: existing.lastSeen,
          lastSeen: sub.amount,
        );
        changed = true;
      }
    }

    if (changed) {
      _emitPreviousMap();
      await _save();
    }
  }

  /// Marks a price hike as acknowledged so its baseline resets to the current price.
  Future<void> acknowledgePriceHike(String subscriptionId) async {
    final existing = _records[subscriptionId];
    if (existing == null) return;
    _records[subscriptionId] = _PriceRecord(
      previous: existing.lastSeen,
      lastSeen: existing.lastSeen,
    );
    _emitPreviousMap();
    await _save();
  }
}

// ─────────────────────────────────────────────────────────
//  RIVERPOD PROVIDERS
// ─────────────────────────────────────────────────────────

final subscriptionPriceHistoryProvider = StateNotifierProvider<
    SubscriptionPriceHistoryNotifier, Map<String, double>>((ref) {
  return SubscriptionPriceHistoryNotifier();
});

/// Reactive Financial Intelligence report derived from capital, accounts, and subscriptions.
final financialIntelligenceProvider =
    Provider<FinancialIntelligenceReport>((ref) {
  final capitalState = ref.watch(capitalProvider);
  final accounts = ref.watch(accountsProvider);
  final subscriptionsState = ref.watch(subscriptionsProvider);
  final previousAmounts = ref.watch(subscriptionPriceHistoryProvider);

  // Sync subscription baselines asynchronously without mutating state during build.
  final priceHistoryNotifier =
      ref.read(subscriptionPriceHistoryProvider.notifier);
  if (!subscriptionsState.isLoading && subscriptionsState.items.isNotEmpty) {
    Future.microtask(() {
      if (priceHistoryNotifier.mounted) {
        priceHistoryNotifier.recordSubscriptions(subscriptionsState.items);
      }
    });
  }

  return FinancialIntelligenceService.buildReport(
    capitalState: capitalState,
    accounts: accounts,
    subscriptionsState: subscriptionsState,
    previousSubscriptionAmounts: previousAmounts,
  );
});
