import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/subscriptions/providers/subscriptions_provider.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:leita_wallet/services/financial_intelligence_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

TransactionEntry _tx({
  String id = '1',
  required String category,
  required double amount,
  required DateTime date,
  String? note,
}) {
  return TransactionEntry(
    id: id,
    category: category,
    amount: amount,
    date: date,
    note: note,
  );
}

SubscriptionItem _sub({
  String id = 's1',
  required String name,
  String category = 'Fatura',
  required double amount,
  int paymentDay = 15,
  bool isActive = true,
  bool isPaidThisMonth = false,
}) {
  return SubscriptionItem(
    id: id,
    name: name,
    emoji: '📄',
    category: category,
    amount: amount,
    paymentDay: paymentDay,
    isActive: isActive,
    isPaidThisMonth: isPaidThisMonth,
  );
}

class _TestCapitalNotifier extends StateNotifier<CapitalState>
    implements CapitalNotifier {
  _TestCapitalNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestAccountsNotifier extends StateNotifier<List<AccountItem>>
    implements AccountsNotifier {
  _TestAccountsNotifier(super.state);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestSubscriptionsNotifier extends StateNotifier<SubscriptionsState>
    implements SubscriptionsNotifier {
  _TestSubscriptionsNotifier(super.state);

  void setItems(List<SubscriptionItem> items) {
    state = SubscriptionsState(items: items, isLoading: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('detectRecurringExpenses', () {
    test('returns empty list for empty transactions or single occurrences', () {
      expect(
        FinancialIntelligenceService.detectRecurringExpenses(const []),
        isEmpty,
      );

      final single = [
        _tx(
          category: 'Eğlence',
          amount: 199.90,
          date: DateTime(2026, 3, 10),
          note: 'Netflix',
        ),
      ];
      expect(
        FinancialIntelligenceService.detectRecurringExpenses(single),
        isEmpty,
      );
    });

    test('detects monthly recurring bills across normalized labels', () {
      final txs = [
        _tx(
          id: '1',
          category: 'Eğlence',
          amount: 199.0,
          date: DateTime(2026, 1, 15),
          note: 'Netflix!',
        ),
        _tx(
          id: '2',
          category: 'Eğlence',
          amount: 210.0,
          date: DateTime(2026, 2, 14),
          note: '  netflix ',
        ),
        _tx(
          id: '3',
          category: 'Fatura',
          amount: 450.0,
          date: DateTime(2026, 1, 20),
          note: 'İnternet',
        ),
        _tx(
          id: '4',
          category: 'Fatura',
          amount: 450.0,
          date: DateTime(2026, 2, 20),
          note: 'İNTERNET',
        ),
      ];

      final candidates =
          FinancialIntelligenceService.detectRecurringExpenses(txs);

      expect(candidates, hasLength(2));
      final names = candidates.map((c) => c.displayName.toLowerCase()).toList();
      expect(names.any((n) => n.contains('netflix')), isTrue);
      expect(names.any((n) => n.contains('nternet')), isTrue);

      final internet =
          candidates.firstWhere((c) => c.averageAmount == 450.0);
      expect(internet.occurrenceCount, 2);
      expect(internet.averageIntervalDays, 31.0);
      expect(internet.suggestedPaymentDay, 20);
      expect(internet.estimatedNextDate, DateTime(2026, 3, 23));
    });

    test('rejects intervals outside 20-40 days or amount variation > 20%', () {
      final txs = [
        // Daily coffee (interval 1 day -> excluded)
        _tx(
          id: 'c1',
          category: 'Kahve',
          amount: 80.0,
          date: DateTime(2026, 3, 1),
        ),
        _tx(
          id: 'c2',
          category: 'Kahve',
          amount: 80.0,
          date: DateTime(2026, 3, 2),
        ),
        // Too wide interval (60 days -> excluded)
        _tx(
          id: 'w1',
          category: 'Bakım',
          amount: 500.0,
          date: DateTime(2026, 1, 1),
          note: 'Berber',
        ),
        _tx(
          id: 'w2',
          category: 'Bakım',
          amount: 500.0,
          date: DateTime(2026, 3, 2),
          note: 'Berber',
        ),
        // High amount variance: (300 - 100) / 200 = 100% > 20% -> excluded
        _tx(
          id: 'v1',
          category: 'Market',
          amount: 100.0,
          date: DateTime(2026, 1, 10),
          note: 'Migros',
        ),
        _tx(
          id: 'v2',
          category: 'Market',
          amount: 300.0,
          date: DateTime(2026, 2, 10),
          note: 'Migros',
        ),
      ];

      expect(
        FinancialIntelligenceService.detectRecurringExpenses(txs),
        isEmpty,
      );
    });

    test('excludes active subscriptions but keeps inactive subscriptions', () {
      final txs = [
        _tx(
          id: 'n1',
          category: 'Eğlence',
          amount: 199.0,
          date: DateTime(2026, 1, 10),
          note: 'Netflix',
        ),
        _tx(
          id: 'n2',
          category: 'Eğlence',
          amount: 199.0,
          date: DateTime(2026, 2, 10),
          note: 'Netflix',
        ),
        _tx(
          id: 's1',
          category: 'Müzik',
          amount: 59.99,
          date: DateTime(2026, 1, 12),
          note: 'Spotify',
        ),
        _tx(
          id: 's2',
          category: 'Müzik',
          amount: 59.99,
          date: DateTime(2026, 2, 12),
          note: 'Spotify',
        ),
      ];

      final subs = [
        _sub(id: '1', name: 'Netflix', amount: 199.0, isActive: true),
        _sub(id: '2', name: 'Spotify', amount: 59.99, isActive: false),
      ];

      final candidates = FinancialIntelligenceService.detectRecurringExpenses(
        txs,
        existingSubscriptions: subs,
      );

      expect(candidates, hasLength(1));
      expect(candidates.first.displayName, 'Spotify');
    });
  });

  group('computeForecast', () {
    test('handles zero balance, zero burn rate, and empty inputs safely', () {
      final forecast = FinancialIntelligenceService.computeForecast(
        currentBalance: 0.0,
        transactions: const [],
        subscriptions: const [],
        referenceDate: DateTime(2026, 4, 15),
      );

      expect(forecast.avgDailyBurn, 0.0);
      expect(forecast.remainingDaysInMonth, 15);
      expect(forecast.pendingSubscriptionsTotal, 0.0);
      expect(forecast.projectedEndOfMonthBalance, 0.0);
      expect(forecast.status, ForecastStatus.tight);
      expect(forecast.daysUntilZero, 0);
    });

    test('computes comfortable forecast with pending unpaid subscriptions', () {
      // April has 30 days. Reference date is April 20 -> 10 remaining days.
      final refDate = DateTime(2026, 4, 20);
      // 10 days of transactions (April 11..20) totaling 1000 TL -> avgDailyBurn = 100/day
      final txs = List.generate(
        10,
        (i) => _tx(
          id: 't$i',
          category: 'Yemek',
          amount: 100.0,
          date: DateTime(2026, 4, 11 + i, 13, 0),
        ),
      );

      final subs = [
        // Due April 25, active & unpaid -> counted (300 TL)
        _sub(
          id: '1',
          name: 'İnternet',
          amount: 300.0,
          paymentDay: 25,
          isActive: true,
          isPaidThisMonth: false,
        ),
        // Already paid -> ignored
        _sub(
          id: '2',
          name: 'Netflix',
          amount: 200.0,
          paymentDay: 28,
          isActive: true,
          isPaidThisMonth: true,
        ),
        // Earlier in month (day 5) -> not remaining before month end
        _sub(
          id: '3',
          name: 'Eski Fatura',
          amount: 400.0,
          paymentDay: 5,
          isActive: true,
          isPaidThisMonth: false,
        ),
        // Inactive -> ignored
        _sub(
          id: '4',
          name: 'Pasif',
          amount: 500.0,
          paymentDay: 29,
          isActive: false,
          isPaidThisMonth: false,
        ),
      ];

      final forecast = FinancialIntelligenceService.computeForecast(
        currentBalance: 5000.0,
        transactions: txs,
        subscriptions: subs,
        referenceDate: refDate,
      );

      expect(forecast.avgDailyBurn, closeTo(100.0, 0.001));
      expect(forecast.remainingDaysInMonth, 10);
      expect(forecast.projectedVariableSpend, closeTo(1000.0, 0.001));
      expect(forecast.pendingSubscriptionsTotal, closeTo(300.0, 0.001));
      expect(forecast.pendingSubscriptionsCount, 1);
      // 5000 - (100 * 10) - 300 = 3700
      expect(forecast.projectedEndOfMonthBalance, closeTo(3700.0, 0.001));
      expect(forecast.status, ForecastStatus.comfortable);
      expect(forecast.daysUntilZero, 50);
    });

    test('flags deficit when projected balance drops below zero', () {
      final refDate = DateTime(2026, 5, 10); // May has 31 days -> 21 remaining
      final txs = [
        _tx(
          id: '1',
          category: 'Alışveriş',
          amount: 1000.0,
          date: DateTime(2026, 5, 1),
        ),
      ];
      // Span: May 1..May 10 = 10 days -> avgDailyBurn = 100/day -> 21 * 100 = 2100
      final forecast = FinancialIntelligenceService.computeForecast(
        currentBalance: 1500.0,
        transactions: txs,
        subscriptions: [
          _sub(id: '1', name: 'Kira', amount: 500.0, paymentDay: 20),
        ],
        referenceDate: refDate,
      );

      // 1500 - 2100 - 500 = -1100
      expect(forecast.projectedEndOfMonthBalance, closeTo(-1100.0, 0.001));
      expect(forecast.status, ForecastStatus.deficit);
    });
  });

  group('analyzeNightImpulse', () {
    test('returns zeros and null top category for empty transactions', () {
      final result =
          FinancialIntelligenceService.analyzeNightImpulse(const []);
      expect(result.nightTransactionCount, 0);
      expect(result.totalTransactionCount, 0);
      expect(result.nightTotalAmount, 0.0);
      expect(result.totalSpend, 0.0);
      expect(result.percentageOfTotalSpend, 0.0);
      expect(result.topImpulseCategory, isNull);
      expect(result.hasNightImpulse, isFalse);
    });

    test('accurately classifies 23:00-03:59 hours and excludes 04:00 & 22:59',
        () {
      final txs = [
        // Included: 23:00
        _tx(
          id: '1',
          category: 'Yemek',
          amount: 200.0,
          date: DateTime(2026, 3, 10, 23, 0),
        ),
        // Included: 00:30
        _tx(
          id: '2',
          category: 'Alışveriş',
          amount: 300.0,
          date: DateTime(2026, 3, 11, 0, 30),
        ),
        // Included: 03:59
        _tx(
          id: '3',
          category: 'Yemek',
          amount: 200.0,
          date: DateTime(2026, 3, 11, 3, 59),
        ),
        // Excluded: 04:00
        _tx(
          id: '4',
          category: 'Ulaşım',
          amount: 100.0,
          date: DateTime(2026, 3, 11, 4, 0),
        ),
        // Excluded: 22:59
        _tx(
          id: '5',
          category: 'Kahve',
          amount: 200.0,
          date: DateTime(2026, 3, 11, 22, 59),
        ),
      ];

      final result = FinancialIntelligenceService.analyzeNightImpulse(txs);

      expect(result.nightTransactionCount, 3);
      expect(result.totalTransactionCount, 5);
      expect(result.nightTotalAmount, closeTo(700.0, 0.001));
      expect(result.totalSpend, closeTo(1000.0, 0.001));
      expect(result.percentageOfTotalSpend, closeTo(70.0, 0.001));
      // Yemek = 200 + 200 = 400 vs Alışveriş = 300
      expect(result.topImpulseCategory, 'Yemek');
      expect(result.hasNightImpulse, isTrue);
    });
  });

  group('computeHealthScore', () {
    test('returns Mükemmel (80-100) when discipline, runway, and impulse are strong',
        () {
      final txs = [
        _tx(
          id: '1',
          category: 'Market',
          amount: 3000.0,
          date: DateTime(2026, 3, 10, 14, 0),
        ),
      ];

      final health = FinancialIntelligenceService.computeHealthScore(
        totalBalance: 30000.0,
        monthlyIncomeOrCapital: 20000.0,
        monthlyEstimatedSpend: 8000.0, // 40% of capital, 3.75 mo runway
        transactions: txs,
      );

      expect(health.score, 100);
      expect(health.disciplineScore, 40.0);
      expect(health.runwayScore, 35.0);
      expect(health.impulseScore, 25.0);
      expect(health.gradeLevel, HealthGrade.excellent);
      expect(health.grade, 'Mükemmel');
      expect(health.recommendations, isNotEmpty);
    });

    test('returns Kritik and actionable Turkish recommendations when metrics are weak',
        () {
      final txs = [
        _tx(
          id: '1',
          category: 'Eğlence',
          amount: 9000.0,
          date: DateTime(2026, 3, 10, 1, 15), // late night 90%
        ),
        _tx(
          id: '2',
          category: 'Market',
          amount: 1000.0,
          date: DateTime(2026, 3, 10, 12, 0),
        ),
      ];

      final health = FinancialIntelligenceService.computeHealthScore(
        totalBalance: 500.0,
        monthlyIncomeOrCapital: 5000.0,
        monthlyEstimatedSpend: 10000.0, // 200% spend ratio
        transactions: txs,
      );

      expect(health.score, inInclusiveRange(0, 39));
      expect(health.disciplineScore, 0.0);
      expect(health.gradeLevel, HealthGrade.critical);
      expect(health.grade, 'Kritik');
      expect(health.recommendations.length, greaterThanOrEqualTo(2));
    });

    test('handles zero spend and zero balance without division errors', () {
      final zeroAll = FinancialIntelligenceService.computeHealthScore(
        totalBalance: 0.0,
        monthlyIncomeOrCapital: 0.0,
        monthlyEstimatedSpend: 0.0,
        transactions: const [],
      );
      expect(zeroAll.score, 25); // 0 discipline + 0 runway + 25 no-impulse
      expect(zeroAll.runwayMonths, 0.0);
      expect(zeroAll.grade, 'Kritik');

      final zeroSpendPositiveBalance =
          FinancialIntelligenceService.computeHealthScore(
        totalBalance: 10000.0,
        monthlyIncomeOrCapital: 10000.0,
        monthlyEstimatedSpend: 0.0,
        transactions: const [],
      );
      expect(zeroSpendPositiveBalance.score, 100);
      expect(zeroSpendPositiveBalance.grade, 'Mükemmel');
    });
  });

  group('simulateCategoryReduction', () {
    test('calculates monthly, 3-month, and 12-month savings and clamps percent',
        () {
      final txs = [
        _tx(
          id: '1',
          category: 'Kahve',
          amount: 600.0,
          date: DateTime(2026, 1, 5),
        ),
        _tx(
          id: '2',
          category: 'Kahve',
          amount: 900.0,
          date: DateTime(2026, 2, 12),
        ),
        _tx(
          id: '3',
          category: 'Yemek',
          amount: 1200.0,
          date: DateTime(2026, 3, 8),
        ),
      ];

      // 3 distinct months (Jan, Feb, Mar); total Kahve = 1500 -> avg = 500/mo
      final sim = FinancialIntelligenceService.simulateCategoryReduction(
        transactions: txs,
        category: 'kahve',
        reductionPercent: 20.0,
      );

      expect(sim.monthsAnalyzed, 3);
      expect(sim.transactionCount, 2);
      expect(sim.averageMonthlySpend, closeTo(500.0, 0.001));
      expect(sim.monthlySavings, closeTo(100.0, 0.001));
      expect(sim.projectedMonthlySpend, closeTo(400.0, 0.001));
      expect(sim.threeMonthSavings, closeTo(300.0, 0.001));
      expect(sim.yearlySavings, closeTo(1200.0, 0.001));

      // Clamping checks (< 0 -> 0, > 100 -> 100)
      final clampedLow =
          FinancialIntelligenceService.simulateCategoryReduction(
        transactions: txs,
        category: 'Kahve',
        reductionPercent: -25.0,
      );
      expect(clampedLow.reductionPercent, 0.0);
      expect(clampedLow.monthlySavings, 0.0);

      final clampedHigh =
          FinancialIntelligenceService.simulateCategoryReduction(
        transactions: txs,
        category: 'Kahve',
        reductionPercent: 180.0,
      );
      expect(clampedHigh.reductionPercent, 100.0);
      expect(clampedHigh.yearlySavings, closeTo(6000.0, 0.001));
    });

    test('returns zeros when category has no transactions', () {
      final emptySim = FinancialIntelligenceService.simulateCategoryReduction(
        transactions: const [],
        category: 'Yemek',
      );
      expect(emptySim.averageMonthlySpend, 0.0);
      expect(emptySim.monthlySavings, 0.0);
      expect(emptySim.threeMonthSavings, 0.0);
      expect(emptySim.yearlySavings, 0.0);
    });
  });

  group('detectAnomaliesAndPriceHikes', () {
    test('flags transactions > 1.8x category average with >= 3 samples and >= 100 TL',
        () {
      final txs = [
        // Market: [100, 100, 100, 500] -> avg = 200, 1.8x = 360 -> 500 flagged
        _tx(
          id: 'm1',
          category: 'Market',
          amount: 100.0,
          date: DateTime(2026, 3, 1),
        ),
        _tx(
          id: 'm2',
          category: 'Market',
          amount: 100.0,
          date: DateTime(2026, 3, 2),
        ),
        _tx(
          id: 'm3',
          category: 'Market',
          amount: 100.0,
          date: DateTime(2026, 3, 3),
        ),
        _tx(
          id: 'm4',
          category: 'Market',
          amount: 500.0,
          date: DateTime(2026, 3, 4),
        ),
        // Kahve: [20, 20, 90] -> avg = 43.33, 90 > 78 BUT < 100 TL -> NOT flagged
        _tx(
          id: 'k1',
          category: 'Kahve',
          amount: 20.0,
          date: DateTime(2026, 3, 1),
        ),
        _tx(
          id: 'k2',
          category: 'Kahve',
          amount: 20.0,
          date: DateTime(2026, 3, 2),
        ),
        _tx(
          id: 'k3',
          category: 'Kahve',
          amount: 90.0,
          date: DateTime(2026, 3, 3),
        ),
        // Ulaşım: only 2 samples (< 3) -> NOT flagged
        _tx(
          id: 'u1',
          category: 'Ulaşım',
          amount: 50.0,
          date: DateTime(2026, 3, 1),
        ),
        _tx(
          id: 'u2',
          category: 'Ulaşım',
          amount: 400.0,
          date: DateTime(2026, 3, 2),
        ),
      ];

      final result = FinancialIntelligenceService.detectAnomaliesAndPriceHikes(
        transactions: txs,
      );

      expect(result.transactionAnomalies, hasLength(1));
      expect(result.transactionAnomalies.first.transaction.id, 'm4');
      expect(result.transactionAnomalies.first.categoryAverage, closeTo(200.0, 0.001));
      expect(result.transactionAnomalies.first.multiplier, closeTo(2.5, 0.001));
      expect(result.priceHikes, isEmpty);
      expect(result.hasAlerts, isTrue);
    });

    test('flags active subscription price hikes > 5% over previous amount', () {
      final subs = [
        _sub(id: 'sub1', name: 'Netflix', amount: 250.0, isActive: true),
        _sub(id: 'sub2', name: 'Spotify', amount: 105.0, isActive: true), // exactly +5% -> not > 1.05
        _sub(id: 'sub3', name: 'Eski', amount: 300.0, isActive: false), // inactive -> ignored
      ];

      final result = FinancialIntelligenceService.detectAnomaliesAndPriceHikes(
        transactions: const [],
        subscriptions: subs,
        previousSubscriptionAmounts: const {
          'sub1': 200.0, // +25%
          'sub2': 100.0, // +5% (boundary)
          'sub3': 100.0,
        },
      );

      expect(result.priceHikes, hasLength(1));
      final hike = result.priceHikes.first;
      expect(hike.subscription.id, 'sub1');
      expect(hike.previousAmount, 200.0);
      expect(hike.currentAmount, 250.0);
      expect(hike.increaseAmount, closeTo(50.0, 0.001));
      expect(hike.increasePercent, closeTo(25.0, 0.001));
    });
  });

  group('financialIntelligenceProvider & SubscriptionPriceHistoryNotifier', () {
    test('reactively computes report from capital, accounts, and subscriptions',
        () async {
      final now = DateTime.now();
      final subsNotifier = _TestSubscriptionsNotifier(
        SubscriptionsState(
          items: [
            _sub(
              id: 'sub_netflix',
              name: 'Netflix',
              amount: 200.0,
              paymentDay: 28,
              isPaidThisMonth: false,
            ),
          ],
          isLoading: false,
        ),
      );

      final capitalState = CapitalState(
        totalCapital: 25000.0,
        fixedMonthlyExpenses: 5000.0,
        targetDate: DateTime(now.year, now.month + 1, 1),
        totalSpentAllTime: 3000.0,
        todaySpent: 150.0,
        carryOverBalance: 0.0,
        quickOptions: const [],
        recentTransactions: [
          _tx(
            id: '1',
            category: 'Market',
            amount: 1000.0,
            date: DateTime(now.year, now.month, 1, 14, 0),
          ),
          _tx(
            id: '2',
            category: 'Yemek',
            amount: 500.0,
            date: DateTime(now.year, now.month, 2, 23, 30),
          ),
        ],
        isLoading: false,
      );

      final accounts = [
        AccountItem(
          id: 1,
          name: 'Vadesiz',
          type: 'Banka Hesabı',
          balance: 18000.0,
          createdAt: now,
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          capitalProvider.overrideWith((ref) => _TestCapitalNotifier(capitalState)),
          accountsProvider.overrideWith((ref) => _TestAccountsNotifier(accounts)),
          subscriptionsProvider.overrideWith((ref) => subsNotifier),
        ],
      );
      addTearDown(container.dispose);

      final initialReport = container.read(financialIntelligenceProvider);
      expect(initialReport.currentBalance, 18000.0);
      expect(initialReport.nightImpulse.nightTransactionCount, 1);
      expect(initialReport.topCategories.first, 'Market');
      expect(initialReport.defaultSimulation?.category, 'Market');
      expect(initialReport.anomalies.priceHikes, isEmpty);

      // Let initial price baseline settle, then raise subscription price by 50%
      await Future<void>.delayed(const Duration(milliseconds: 20));
      subsNotifier.setItems([
        _sub(
          id: 'sub_netflix',
          name: 'Netflix',
          amount: 300.0,
          paymentDay: 28,
          isPaidThisMonth: false,
        ),
      ]);
      // Trigger provider read and microtask sync
      container.read(financialIntelligenceProvider);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final updatedReport = container.read(financialIntelligenceProvider);
      expect(updatedReport.anomalies.priceHikes, hasLength(1));
      expect(updatedReport.anomalies.priceHikes.first.previousAmount, 200.0);
      expect(updatedReport.anomalies.priceHikes.first.currentAmount, 300.0);
    });
  });
}
