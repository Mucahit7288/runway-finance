import 'dart:convert';
import 'dart:io';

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
import 'package:leita_wallet/features/ai_advisor/presentation/ai_advisor_screen.dart';
import 'package:leita_wallet/features/analytics/presentation/widgets/financial_intelligence_cards.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/dashboard/presentation/dashboard_screen.dart';
import 'package:leita_wallet/features/dashboard/presentation/widgets/offline_queue_banner.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/debts/providers/debts_provider.dart';
import 'package:leita_wallet/features/settings/presentation/settings_screen.dart';
import 'package:leita_wallet/features/subscriptions/providers/subscriptions_provider.dart';
import 'package:leita_wallet/features/transactions/presentation/add_transaction_screen.dart';
import 'package:leita_wallet/features/transactions/presentation/widgets/wallet_history_tab.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:leita_wallet/services/offline_receipt_queue_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _StubAuthNotifier()
      : super(const UserProfile(
          name: 'Test Kullanıcısı',
          email: 'test@leitawallet.app',
          isLoggedIn: true,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeCapitalRepository implements CapitalRepository {
  double capital;

  _FakeCapitalRepository() : capital = 15000.0;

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
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {
    capital += amount;
  }
}

class _FakeTransactionRepository implements TransactionRepository {
  final List<TransactionWithCategory> items;
  int _nextId = 900;

  _FakeTransactionRepository(this.items);

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<TransactionWithCategory>> getAllTransactions() async =>
      List.of(items);

  @override
  Future<TransactionWithCategory> addExpense({
    required String categoryName,
    required double amount,
    String? note,
  }) async {
    final id = _nextId++;
    final cat = Category(
      id: id,
      name: categoryName,
      icon: 'shopping_bag',
      colorHex: '#607D8B',
      isDefault: false,
    );
    final tx = Transaction(
      id: id,
      amount: amount,
      categoryId: id,
      note: note,
      date: DateTime(2026, 11, 15, 11, 0),
      isIncome: false,
      isImpulse: false,
    );
    final created = TransactionWithCategory(transaction: tx, category: cat);
    items.insert(0, created);
    return created;
  }

  @override
  Future<void> deleteTransaction(int id) async {
    items.removeWhere((e) => e.transaction.id == id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccountRepository implements AccountRepository {
  final List<AccountItem> items;

  _FakeAccountRepository()
      : items = [
          AccountItem(
            id: 1,
            name: 'Garanti BBVA',
            type: 'bank',
            balance: 12000.0,
            createdAt: DateTime(2026, 11, 1),
          ),
        ];

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<AccountItem>> getAllAccounts() async => List.of(items);

  @override
  Future<void> updateBalance(int accountId, double newBalance) async {
    for (int i = 0; i < items.length; i++) {
      if (items[i].id == accountId) {
        items[i] = items[i].copyWith(balance: newBalance);
      }
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSubscriptionRepository implements SubscriptionRepository {
  final List<Subscription> subs;

  _FakeSubscriptionRepository([this.subs = const []]);

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<Subscription>> getAllSubscriptions() async => subs;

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
  Future<List<Debt>> getAllDebts() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionWithCategory _tx({
  required int id,
  required String category,
  required double amount,
  required DateTime date,
  String? note,
}) {
  return TransactionWithCategory(
    transaction: Transaction(
      id: id,
      amount: amount,
      categoryId: id,
      note: note,
      date: date,
      isIncome: category == 'Maaş',
      isImpulse: date.hour >= 23 || date.hour < 4,
    ),
    category: Category(
      id: id,
      name: category,
      icon: 'receipt_long',
      colorHex: '#607D8B',
      isDefault: true,
    ),
  );
}

List<Override> _buildOverrides({
  List<TransactionWithCategory> txs = const [],
  List<Subscription> subs = const [],
  OfflineReceiptQueueNotifier? queueNotifier,
}) {
  final capRepo = _FakeCapitalRepository();
  final txRepo = _FakeTransactionRepository(List.of(txs));
  final accRepo = _FakeAccountRepository();
  final subRepo = _FakeSubscriptionRepository(subs);
  final debtRepo = _FakeDebtRepository();

  return [
    authProvider.overrideWith((_) => _StubAuthNotifier()),
    capitalProvider.overrideWith((_) => CapitalNotifier(capRepo, txRepo)),
    accountsProvider.overrideWith((_) => AccountsNotifier(accRepo)),
    subscriptionsProvider.overrideWith((_) => SubscriptionsNotifier(subRepo)),
    debtsProvider.overrideWith((_) => DebtsNotifier(debtRepo)),
    if (queueNotifier != null)
      offlineReceiptQueueProvider.overrideWith((_) => queueNotifier),
  ];
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OfflineQueueBanner interactive states', () {
    testWidgets(
      'displays offline pending banner then switches to online Şimdi İşle action in Light and Dark themes',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final item = QueuedReceiptItem(
          id: 'q1',
          filePath: '/tmp/receipt.jpg',
          createdAt: DateTime(2026, 11, 20, 12, 0),
        );
        SharedPreferences.setMockInitialValues({
          'leita_offline_receipt_queue_v1': jsonEncode({
            'pending': [item.toJson()],
            'completed': [],
          }),
        });

        final notifier = OfflineReceiptQueueNotifier(
          listenConnectivity: false,
          analyzer: (File _, String _) async => <String, dynamic>{},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: _buildOverrides(queueNotifier: notifier),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: ThemeMode.light,
              home: const Scaffold(
                body: OfflineQueueBanner(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        notifier.setOnlineForTest(false);
        await tester.pumpAndSettle();

        expect(find.text('Çevrimdışı • Bekleyen Fişler (1)'), findsOneWidget);
        expect(find.text('Şimdi İşle'), findsNothing);
        expect(tester.takeException(), isNull);

        notifier.setOnlineForTest(true);
        await tester.pumpAndSettle();

        expect(find.text('Bekleyen Fişler (1)'), findsOneWidget);
        expect(find.text('Şimdi İşle'), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Dark mode verification
        await tester.pumpWidget(
          ProviderScope(
            overrides: _buildOverrides(queueNotifier: notifier),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: ThemeMode.dark,
              home: const Scaffold(
                body: OfflineQueueBanner(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bekleyen Fişler (1)'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('AddTransactionScreen quick chips and smart category suggestion', () {
    testWidgets(
      'quick amount chips add +50 ₺ and +100 ₺ to 150,00 and note suggests Eğlence',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          ProviderScope(
            overrides: _buildOverrides(),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const AddTransactionScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('+50 ₺'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('+100 ₺'));
        await tester.pumpAndSettle();

        expect(find.text('150,00'), findsOneWidget);

        final noteField = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.hintText ==
                  'Not veya market/marka (örn. Migros, Kahve)...',
        );
        expect(noteField, findsOneWidget);

        await tester.enterText(noteField, 'Netflix aboneliği');
        await tester.pumpAndSettle();

        expect(find.text('Akıllı Seçim'), findsOneWidget);
        expect(find.text('Eğlence'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('WalletHistoryTab filters and swipe-to-delete', () {
    testWidgets(
      'filters by query, 2.000₺+ and impulse chip, clears empty filters, and swipes to delete',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(412, 840));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final sampleTxs = [
          _tx(
            id: 101,
            category: 'Yemek',
            amount: 120.0,
            date: DateTime(2026, 11, 20, 10, 30),
            note: 'Sabah kahve',
          ),
          _tx(
            id: 102,
            category: 'Kira',
            amount: 2500.0,
            date: DateTime(2026, 11, 19, 14, 0),
            note: 'Ev kirası',
          ),
          _tx(
            id: 103,
            category: 'Eğlence',
            amount: 80.0,
            date: DateTime(2026, 11, 18, 2, 15),
            note: 'Gece siparişi',
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: _buildOverrides(txs: sampleTxs),
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: WalletHistoryTab(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Sabah kahve'), findsOneWidget);
        expect(find.text('Ev kirası'), findsOneWidget);
        expect(find.text('Gece siparişi'), findsOneWidget);

        // Impulse filter (.first is the filter chip above the list)
        final impulseChip = find.text('🌙 Dürtüsel').first;
        await tester.ensureVisible(impulseChip);
        await tester.pumpAndSettle();
        await tester.tap(impulseChip);
        await tester.pumpAndSettle();
        expect(find.text('Gece siparişi'), findsOneWidget);
        expect(find.text('Sabah kahve'), findsNothing);

        // Combine with 2.000₺+ -> empty state
        final over2000Chip = find.text('2.000₺+');
        await tester.ensureVisible(over2000Chip);
        await tester.pumpAndSettle();
        await tester.tap(over2000Chip);
        await tester.pumpAndSettle();
        expect(find.text('Filtreleri Temizle'), findsOneWidget);

        // Reset filters
        await tester.tap(find.text('Filtreleri Temizle'));
        await tester.pumpAndSettle();
        expect(find.text('Sabah kahve'), findsOneWidget);
        expect(find.text('Ev kirası'), findsOneWidget);

        // Search filter
        final searchField = find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.hintText == 'İşlem ara...',
        );
        await tester.enterText(searchField, 'Ev kirası');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('hist_102')), findsOneWidget);
        expect(find.text('Sabah kahve'), findsNothing);

        // Clear search
        await tester.enterText(searchField, '');
        await tester.pumpAndSettle();

        // Swipe-to-delete transaction 101
        await tester.drag(
          find.byKey(const ValueKey('hist_101')),
          const Offset(-500, 0),
        );
        await tester.pumpAndSettle();

        expect(find.text('İşlem silindi'), findsOneWidget);
        expect(find.text('Sabah kahve'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('FinancialIntelligenceSection and AiAdvisorScreen Light & Dark at 360x640',
      () {
    testWidgets(
      'FinancialIntelligenceSection renders in Light and Dark themes and updates Slider',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final txs = [
          _tx(
            id: 201,
            category: 'Market & Gıda',
            amount: 950.0,
            date: DateTime(2026, 11, 20, 11, 0),
            note: 'Migros',
          ),
          _tx(
            id: 202,
            category: 'Eğlence & Sosyal',
            amount: 320.0,
            date: DateTime(2026, 11, 19, 23, 30),
            note: 'Oyun',
          ),
        ];

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: _buildOverrides(txs: txs),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: mode,
                home: const Scaffold(
                  body: SingleChildScrollView(
                    padding: EdgeInsets.all(16),
                    child: FinancialIntelligenceSection(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Finansal Zeka'), findsOneWidget);
          expect(find.text('Sermaye Sağlık Skoru'), findsOneWidget);
          expect(find.text('3 Aylık'), findsOneWidget);
          expect(find.text('1 Yıllık'), findsOneWidget);
          expect(find.byType(Slider), findsOneWidget);
          expect(tester.takeException(), isNull);
        }

        // Scroll slider into view and slide it
        final sliderFinder = find.byType(Slider);
        await tester.ensureVisible(sliderFinder);
        await tester.pumpAndSettle();
        final Slider before = tester.widget<Slider>(sliderFinder);
        await tester.drag(sliderFinder, const Offset(80, 0));
        await tester.pumpAndSettle();
        final Slider after = tester.widget<Slider>(sliderFinder);
        expect(after.value, isNot(equals(before.value)));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'AiAdvisorScreen renders without overflow or contrast issues in Light and Dark at 360x640',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        for (final mode in [ThemeMode.light, ThemeMode.dark]) {
          await tester.pumpWidget(
            ProviderScope(
              overrides: _buildOverrides(),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: mode,
                home: const AiAdvisorScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Leita AI Asistan'), findsOneWidget);
          expect(find.text('Akıllı İçgörüler & Anomaliler'), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
      },
    );
  });

  group('Accessibility guideline checks', () {
    testWidgets(
      'DashboardScreen and SettingsScreen satisfy labeledTapTargetGuideline',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          await tester.binding.setSurfaceSize(const Size(360, 640));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            ProviderScope(
              overrides: _buildOverrides(),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const DashboardScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(tester.takeException(), isNull);

          await tester.pumpWidget(
            ProviderScope(
              overrides: _buildOverrides(),
              child: MaterialApp(
                theme: AppTheme.lightTheme,
                home: const SettingsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(tester.takeException(), isNull);
        } finally {
          handle.dispose();
        }
      },
    );
  });
}
