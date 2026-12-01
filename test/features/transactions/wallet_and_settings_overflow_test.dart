import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/debt_repository.dart';
import 'package:leita_wallet/data/repositories/subscription_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/auth/providers/security_lock_provider.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/debts/providers/debts_provider.dart';
import 'package:leita_wallet/features/settings/presentation/settings_screen.dart';
import 'package:leita_wallet/features/subscriptions/providers/subscriptions_provider.dart';
import 'package:leita_wallet/features/transactions/presentation/transactions_screen.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _FakeAuthNotifier()
      : super(const UserProfile(
          name: 'Mucahit Yılmaz Çok Uzun Kullanıcı Adı',
          email: 'mucahit.uzun.adres@leitawallet.app',
          isLoggedIn: true,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSecurityLockNotifier extends StateNotifier<SecurityLockState>
    implements SecurityLockNotifier {
  _FakeSecurityLockNotifier(super.initialState);

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeCapitalRepository implements CapitalRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<CapitalInflow?> getActiveCapital() async => CapitalInflow(
        id: 1,
        totalAmount: 45000,
        remainingAmount: 32500,
        receivedDate: DateTime(2026, 11, 1),
        targetEndDate: DateTime.now().add(const Duration(days: 15)),
        isActive: true,
      );

  @override
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {}
}

class _FakeTransactionRepository implements TransactionRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<TransactionWithCategory>> getAllTransactions() async => [
        TransactionWithCategory(
          transaction: Transaction(
            id: 1,
            amount: 1245.50,
            categoryId: 1,
            date: DateTime(2026, 11, 20, 14, 30),
            isIncome: false,
            isImpulse: false,
            note: 'Süpermarket Haftalık Alışveriş ve Ev İhtiyaçları',
          ),
          category: const Category(
            id: 1,
            name: 'Market',
            icon: 'shopping_cart',
            colorHex: '#4F46E5',
            isDefault: true,
          ),
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccountRepository implements AccountRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<AccountItem>> getAllAccounts() async => [
        AccountItem(
          id: 1,
          name: 'Akbank Maaş ve Günlük Banka Hesabı',
          type: 'bankAccount',
          balance: 48750.25,
          iban: 'TR120004600123456789012345',
          isActive: true,
          createdAt: DateTime(2026, 1, 1),
        ),
        AccountItem(
          id: 2,
          name: 'Garanti BBVA Bonus Platinum Kredi Kartı',
          type: 'creditCard',
          balance: -6420.75,
          isActive: true,
          createdAt: DateTime(2026, 1, 2),
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSubscriptionRepository implements SubscriptionRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<Subscription>> getAllSubscriptions() async => [
        Subscription(
          id: 1,
          name: 'Netflix Ultra HD Aile Aboneliği',
          amount: 349.90,
          paymentDay: DateTime.now().add(const Duration(days: 2)).day,
          categoryId: 1,
          isActive: true,
        ),
      ];

  @override
  Future<Map<int, SubscriptionMeta>> getAllSubscriptionMetas() async => {};

  @override
  Future<Set<int>> getPaidSubscriptionIdsForMonth(int year, int month) async =>
      {};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDebtRepository implements DebtRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<Debt>> getAllDebts() async => [
        Debt(
          id: 1,
          personName: 'Mehmet Uzunsoyadıoğlu Ticaret',
          amount: 12500.50,
          isDebt: false,
          dueDate: DateTime.now().add(const Duration(days: 4)),
          isSettled: false,
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Widget _wrapAt360x780({
  Key? scopeKey,
  required List<Override> overrides,
  required Widget child,
}) {
  return ProviderScope(
    key: scopeKey,
    overrides: overrides,
    child: MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 780),
          textScaler: TextScaler.linear(1.25),
        ),
        child: child,
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'capital_daily_limit': 1000.0,
      'capital_monthly_limit': 25000.0,
    });
  });

  testWidgets(
      'TransactionsScreen (Wallet) renders all tabs without overflow at 360x780 @ 1.25x',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final capNotifier = CapitalNotifier(
      _FakeCapitalRepository(),
      _FakeTransactionRepository(),
    );
    final accNotifier = AccountsNotifier(_FakeAccountRepository());
    final subNotifier = SubscriptionsNotifier(_FakeSubscriptionRepository());
    final debtNotifier = DebtsNotifier(_FakeDebtRepository());

    await tester.pumpWidget(
      _wrapAt360x780(
        overrides: [
          authProvider.overrideWith((_) => _FakeAuthNotifier()),
          capitalProvider.overrideWith((_) => capNotifier),
          accountsProvider.overrideWith((_) => accNotifier),
          subscriptionsProvider.overrideWith((_) => subNotifier),
          debtsProvider.overrideWith((_) => debtNotifier),
        ],
        child: const TransactionsScreen(),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey(1)), findsWidgets);

    // İşlem Geçmişi sekmesine geç
    await tester.tap(find.text('İşlem Geçmişi'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Market'), findsWidgets);

    // Genel Bakış sekmesine geri dön
    await tester.tap(find.text('Genel Bakış'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'SettingsScreen renders dynamic securityLockProvider status without overflow at 360x780 @ 1.25x',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final capNotifier = CapitalNotifier(
      _FakeCapitalRepository(),
      _FakeTransactionRepository(),
    );
    final accNotifier = AccountsNotifier(_FakeAccountRepository());

    await tester.pumpWidget(
      _wrapAt360x780(
        scopeKey: const ValueKey('settings_locked'),
        overrides: [
          authProvider.overrideWith((_) => _FakeAuthNotifier()),
          capitalProvider.overrideWith((_) => capNotifier),
          accountsProvider.overrideWith((_) => accNotifier),
          securityLockProvider.overrideWith(
            (_) => _FakeSecurityLockNotifier(
              const SecurityLockState(
                isInitialized: true,
                biometricEnabled: false,
                pinEnabled: true,
                hasPin: true,
              ),
            ),
          ),
        ],
        child: const SettingsScreen(),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('PIN Kilidi Aktif'), findsOneWidget);

    // Kilitsiz durumda dinamik uyarı banner'ı gösterilmeli
    final unlockedCapNotifier = CapitalNotifier(
      _FakeCapitalRepository(),
      _FakeTransactionRepository(),
    );
    final unlockedAccNotifier = AccountsNotifier(_FakeAccountRepository());

    await tester.pumpWidget(
      _wrapAt360x780(
        scopeKey: const ValueKey('settings_unlocked'),
        overrides: [
          authProvider.overrideWith((_) => _FakeAuthNotifier()),
          capitalProvider.overrideWith((_) => unlockedCapNotifier),
          accountsProvider.overrideWith((_) => unlockedAccNotifier),
          securityLockProvider.overrideWith(
            (_) => _FakeSecurityLockNotifier(
              const SecurityLockState(
                isInitialized: true,
                biometricEnabled: false,
                pinEnabled: false,
                hasPin: false,
              ),
            ),
          ),
        ],
        child: const SettingsScreen(),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.text('Uygulama Kilidi Kapalı — Güvenlik için açın'),
      findsOneWidget,
    );
  });
}
