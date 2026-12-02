import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/theme/app_theme.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/debt_repository.dart';
import 'package:leita_wallet/data/repositories/subscription_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/auth/presentation/login_screen.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/dashboard/presentation/notifications_screen.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/debts/presentation/debts_screen.dart';
import 'package:leita_wallet/features/debts/providers/debts_provider.dart';
import 'package:leita_wallet/features/settings/presentation/profile_security_screen.dart';
import 'package:leita_wallet/features/subscriptions/presentation/add_subscription_screen.dart';
import 'package:leita_wallet/features/subscriptions/providers/subscriptions_provider.dart';
import 'package:leita_wallet/features/transactions/presentation/add_transaction_screen.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _StubAuthNotifier()
      : super(const UserProfile(
          name: 'QA Koyu Tema',
          email: 'darkqa@leitawallet.app',
          isLoggedIn: true,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeCapitalRepository implements CapitalRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<CapitalInflow?> getActiveCapital() async => CapitalInflow(
        id: 1,
        totalAmount: 18000,
        remainingAmount: 18000,
        receivedDate: DateTime(2026, 12, 1),
        targetEndDate: DateTime(2026, 12, 31),
        isActive: true,
      );

  @override
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {}
}

class _FakeTransactionRepository implements TransactionRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<TransactionWithCategory>> getAllTransactions() async => const [];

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
          name: 'Garanti BBVA',
          type: 'bank',
          balance: 14000,
          createdAt: DateTime(2026, 12, 1),
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSubscriptionRepository implements SubscriptionRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<Subscription>> getAllSubscriptions() async => const [];

  @override
  Future<Map<int, SubscriptionMeta>> getAllSubscriptionMetas() async =>
      const {};

  @override
  Future<Set<int>> getPaidSubscriptionIdsForMonth(int year, int month) async =>
      const {};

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
          personName: 'Ahmet Yılmaz',
          amount: 1200,
          isDebt: false,
          dueDate: DateTime(2026, 12, 15),
          isSettled: false,
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<Override> _overrides() {
  final capRepo = _FakeCapitalRepository();
  final txRepo = _FakeTransactionRepository();
  final accRepo = _FakeAccountRepository();
  final subRepo = _FakeSubscriptionRepository();
  final debtRepo = _FakeDebtRepository();

  return [
    authProvider.overrideWith((_) => _StubAuthNotifier()),
    capitalProvider.overrideWith((_) => CapitalNotifier(capRepo, txRepo)),
    accountsProvider.overrideWith((_) => AccountsNotifier(accRepo)),
    subscriptionsProvider.overrideWith((_) => SubscriptionsNotifier(subRepo)),
    debtsProvider.overrideWith((_) => DebtsNotifier(debtRepo)),
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Secondary screens Dark Mode at 360x640 (zero overflow / exceptions)',
      () {
    Future<void> pumpDark(
      WidgetTester tester,
      Widget screen, {
      bool settle = true,
    }) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        ProviderScope(
          overrides: _overrides(),
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: screen,
          ),
        ),
      );
      if (settle) {
        await tester.pumpAndSettle();
      } else {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(tester.takeException(), isNull);
    }

    testWidgets('AddTransactionScreen renders in Dark Mode at 360x640',
        (tester) async {
      await pumpDark(tester, const AddTransactionScreen());
      expect(find.byType(AddTransactionScreen), findsOneWidget);
    });

    testWidgets('DebtsScreen renders in Dark Mode at 360x640', (tester) async {
      await pumpDark(tester, const DebtsScreen());
      expect(find.text('Ahmet Yılmaz'), findsOneWidget);
    });

    testWidgets('NotificationsScreen renders in Dark Mode at 360x640',
        (tester) async {
      await pumpDark(tester, const NotificationsScreen(), settle: false);
      expect(find.byType(NotificationsScreen), findsOneWidget);
    });

    testWidgets('AddSubscriptionScreen renders in Dark Mode at 360x640',
        (tester) async {
      await pumpDark(tester, const AddSubscriptionScreen());
      expect(find.byType(AddSubscriptionScreen), findsOneWidget);
    });

    testWidgets('LoginScreen renders in Dark Mode at 360x640', (tester) async {
      await pumpDark(tester, const LoginScreen());
      expect(find.byType(LoginScreen), findsOneWidget);
    });

    testWidgets('ProfileSecurityScreen renders in Dark Mode at 360x640',
        (tester) async {
      await pumpDark(tester, const ProfileSecurityScreen());
      expect(find.text('QA Koyu Tema'), findsWidgets);
    });
  });
}
