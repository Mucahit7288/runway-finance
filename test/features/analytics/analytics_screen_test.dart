import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/analytics/presentation/analytics_screen.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCapitalRepository implements CapitalRepository {
  final double capital;
  _FakeCapitalRepository(this.capital);

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<CapitalInflow?> getActiveCapital() async => CapitalInflow(
        id: 1,
        totalAmount: capital,
        remainingAmount: capital,
        receivedDate: DateTime(2026, 11, 1),
        targetEndDate: DateTime.now().add(const Duration(days: 15)),
        isActive: true,
      );

  @override
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {}
}

class _FakeTransactionRepository implements TransactionRepository {
  final List<TransactionWithCategory> items;
  _FakeTransactionRepository(this.items);

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<TransactionWithCategory>> getAllTransactions() async => items;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccountRepository implements AccountRepository {
  final List<AccountItem> accounts;
  _FakeAccountRepository(this.accounts);

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<AccountItem>> getAllAccounts() async => accounts;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'capital_daily_limit': 1000.0,
      'capital_monthly_limit': 25000.0,
    });
  });

  testWidgets('AnalyticsScreen renders clean Empty State with zero fake 18450 demo text',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final capNotifier = CapitalNotifier(
      _FakeCapitalRepository(0),
      _FakeTransactionRepository(const []),
    );
    final accNotifier = AccountsNotifier(_FakeAccountRepository(const []));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          capitalProvider.overrideWith((_) => capNotifier),
          accountsProvider.overrideWith((_) => accNotifier),
        ],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.25)),
            child: AnalyticsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Henüz Analiz Edilecek İşlem Yok'), findsOneWidget);
    expect(find.textContaining('18.450'), findsNothing);
    expect(find.textContaining('18450'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AnalyticsScreen computes real category totals with zero overflow at 360x780',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime.now();
    final txs = [
      TransactionWithCategory(
        transaction: Transaction(
          id: 1,
          amount: 1200.0,
          categoryId: 1,
          note: 'Migros',
          date: now,
          isIncome: false,
          isImpulse: false,
        ),
        category: const Category(
          id: 1,
          name: 'Market & Gıda',
          icon: 'shopping_cart',
          colorHex: '#006C49',
          isDefault: true,
        ),
      ),
      TransactionWithCategory(
        transaction: Transaction(
          id: 2,
          amount: 800.0,
          categoryId: 2,
          note: 'Benzin',
          date: now,
          isIncome: false,
          isImpulse: false,
        ),
        category: const Category(
          id: 2,
          name: 'Ulaşım & Yakıt',
          icon: 'directions_car',
          colorHex: '#191C1E',
          isDefault: true,
        ),
      ),
    ];

    final capNotifier = CapitalNotifier(
      _FakeCapitalRepository(10000),
      _FakeTransactionRepository(txs),
    );
    final accNotifier = AccountsNotifier(_FakeAccountRepository(const []));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          capitalProvider.overrideWith((_) => capNotifier),
          accountsProvider.overrideWith((_) => accNotifier),
        ],
        child: const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(1.25)),
            child: AnalyticsScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('2.000,00'), findsWidgets);
    expect(find.text('Market & Gıda'), findsOneWidget);
    expect(find.text('Ulaşım & Yakıt'), findsOneWidget);
    expect(find.textContaining('18.450'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
