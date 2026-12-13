import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/subscription_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/dashboard/presentation/dashboard_screen.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/subscriptions/providers/subscriptions_provider.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _FakeAuthNotifier({String name = 'Mucahit Yılmaz'})
      : super(UserProfile(name: name, isLoggedIn: true));

  @override
  Future<void> loginWithCredentials({
    required String email,
    required String password,
  }) async {}

  @override
  Future<GoogleAuthActionResult> loginWithGoogle() async =>
      const GoogleAuthActionResult(success: false, cancelled: true);

  @override
  Future<GoogleAuthActionResult> loginWithEmailPassword({
    required String email,
    required String password,
  }) async =>
      const GoogleAuthActionResult(success: true);

  @override
  Future<GoogleAuthActionResult> registerWithEmailPassword({
    required String name,
    required String email,
    required String password,
    String? profileImagePath,
  }) async =>
      const GoogleAuthActionResult(success: true);

  @override
  Future<void> logout() async {}

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? profileImagePath,
  }) async {}

  @override
  Future<void> setGeminiApiKey(String apiKey) async {}

  @override
  Future<void> updateProfile({
    String? name,
    String? email,
    String? profileImagePath,
    bool clearImage = false,
  }) async {}
}

class _FakeAccountRepository implements AccountRepository {
  final List<AccountItem> items;

  _FakeAccountRepository(this.items);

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
  Future<AccountItem> insertAccount({
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> updateAccount({
    required int id,
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) async {}

  @override
  Future<void> deleteAccount(int id) async {}
}

class _FakeCapitalRepository implements CapitalRepository {
  double capital;

  _FakeCapitalRepository({this.capital = 10000.0});

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<CapitalInflow?> getActiveCapital() async {
    return CapitalInflow(
      id: 1,
      totalAmount: capital,
      remainingAmount: capital,
      receivedDate: DateTime(2026, 11, 1),
      targetEndDate: DateTime.now().add(const Duration(days: 15)),
      isActive: true,
    );
  }

  @override
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {
    capital += amount;
  }
}

class _FakeTransactionRepository implements TransactionRepository {
  final List<TransactionWithCategory> _txs;
  int _nextId = 100;

  _FakeTransactionRepository([List<TransactionWithCategory>? initial])
      : _txs = List.of(initial ?? const []);

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<TransactionWithCategory>> getAllTransactions() async =>
      List.of(_txs);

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
      icon: 'shopping_cart',
      colorHex: '#607D8B',
      isDefault: false,
    );
    final tx = Transaction(
      id: id,
      amount: amount,
      categoryId: id,
      note: note,
      date: DateTime.now(),
      isIncome: false,
      isImpulse: false,
    );
    final item = TransactionWithCategory(transaction: tx, category: cat);
    _txs.insert(0, item);
    return item;
  }

  @override
  Future<void> deleteTransaction(int id) async {
    _txs.removeWhere((e) => e.transaction.id == id);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSubscriptionRepository implements SubscriptionRepository {
  final List<Subscription> subs;
  final Map<int, SubscriptionMeta> metas;
  final Set<int> paidIds;

  _FakeSubscriptionRepository({
    required this.subs,
    this.metas = const {},
    Set<int>? paidIds,
  }) : paidIds = Set.of(paidIds ?? const {});

  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<Subscription>> getAllSubscriptions() async =>
      subs.where((s) => s.isActive).toList();

  @override
  Future<Map<int, SubscriptionMeta>> getAllSubscriptionMetas() async =>
      Map.of(metas);

  @override
  Future<Set<int>> getPaidSubscriptionIdsForMonth(int year, int month) async =>
      Set.of(paidIds);

  @override
  Future<bool> recordPayment({
    required int subscriptionId,
    required int year,
    required int month,
    required double amount,
    int? accountId,
  }) async {
    if (paidIds.contains(subscriptionId)) return false;
    paidIds.add(subscriptionId);
    return true;
  }

  @override
  Future<SubscriptionPaymentRecord?> revertPayment({
    required int subscriptionId,
    required int year,
    required int month,
  }) async {
    if (!paidIds.remove(subscriptionId)) return null;
    final sub = subs.firstWhere((s) => s.id == subscriptionId);
    return SubscriptionPaymentRecord(
      subscriptionId: subscriptionId,
      year: year,
      month: month,
      amount: sub.amount,
      accountId: metas[subscriptionId]?.accountId,
      paidAt: DateTime.now(),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TransactionWithCategory _makeTx({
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
      isIncome: false,
      isImpulse: date.hour >= 0 && date.hour < 5,
    ),
    category: Category(
      id: id,
      name: category,
      icon: 'receipt',
      colorHex: '#607D8B',
      isDefault: false,
    ),
  );
}

int _dayOffsetFromToday(int daysAhead) {
  return DateTime.now().add(Duration(days: daysAhead)).day;
}

Widget _buildDashboardHost({
  Key? scopeKey,
  required List<Override> overrides,
  double textScale = 1.0,
  Size size = const Size(360, 780),
}) {
  return ProviderScope(
    key: scopeKey,
    overrides: overrides,
    child: MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: const DashboardScreen(),
      ),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'renders all 7 minimalist sections at 360x780 with TextScaler 1.25 and zero overflow errors',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final now = DateTime.now();
      final nightTxDate = DateTime(now.year, now.month, now.day, 2, 15);
      final morningTxDate = DateTime(now.year, now.month, now.day, 10, 30);

      final accountRepo = _FakeAccountRepository([
        AccountItem(
          id: 1,
          name: 'Akbank Vadesiz',
          type: 'bank',
          balance: 12500.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);
      final capitalRepo = _FakeCapitalRepository(capital: 20000.0);
      final txRepo = _FakeTransactionRepository([
        _makeTx(
          id: 1,
          category: 'Market',
          amount: 340.50,
          date: nightTxDate,
          note:
              'Gece yarısı çok uzun isimli süpermarket ve atıştırmalık siparişi notu',
        ),
        _makeTx(
          id: 2,
          category: 'Kahve',
          amount: 95.0,
          date: morningTxDate,
          note: 'Sabah kahvesi',
        ),
      ]);
      final subRepo = _FakeSubscriptionRepository(
        subs: [
          Subscription(
            id: 10,
            name: 'Netflix Ultra HD Aile Planı',
            amount: 229.99,
            paymentDay: _dayOffsetFromToday(1),
            categoryId: 1,
            isActive: true,
          ),
        ],
        metas: {
          10: const SubscriptionMeta(
            subscriptionId: 10,
            accountId: 1,
            accountName: 'Akbank Vadesiz',
          ),
        },
      );

      final capitalNotifier = CapitalNotifier(capitalRepo, txRepo);
      final accountsNotifier = AccountsNotifier(accountRepo);
      final subsNotifier = SubscriptionsNotifier(subRepo);

      await tester.pumpWidget(
        _buildDashboardHost(
          textScale: 1.25,
          overrides: [
            authProvider.overrideWith(
              (_) => _FakeAuthNotifier(name: 'Uzun İsimli Kullanıcı Deneme'),
            ),
            capitalProvider.overrideWith((_) => capitalNotifier),
            accountsProvider.overrideWith((_) => accountsNotifier),
            subscriptionsProvider.overrideWith((_) => subsNotifier),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Header, Hero, Quick Actions, Budget & Health, Insight, Upcoming Bills, Recent Transactions
      expect(find.text('TOPLAM VARLIK'), findsOneWidget);
      expect(find.text('Para Ekle'), findsOneWidget);
      expect(find.text('Gider Ekle'), findsOneWidget);
      expect(find.text('Transfer'), findsOneWidget);
      expect(find.text('Sesli / AI'), findsOneWidget);
      expect(find.text('Bütçe & Sağlık'), findsOneWidget);
      expect(find.text('AI'), findsOneWidget);
      expect(find.text('Yaklaşan Ödemeler'), findsOneWidget);
      expect(find.text('Son İşlemler'), findsOneWidget);
      expect(find.text('🌙 Dürtüsel'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'displays totalAccountsBalance when accounts exist, and remainingCapital when accounts are empty',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final capitalRepo = _FakeCapitalRepository(capital: 10000.0);
      final txRepo = _FakeTransactionRepository([
        _makeTx(
          id: 1,
          category: 'Yemek',
          amount: 1500.0,
          date: DateTime.now(),
          note: 'Akşam yemeği',
        ),
      ]);

      // Case 1: Accounts non-empty -> 12.500,00 ₺ (8.000 + 4.500), NOT 8.500,00 ₺
      final accountsRepoWithItems = _FakeAccountRepository([
        AccountItem(
          id: 1,
          name: 'Akbank',
          type: 'bank',
          balance: 8000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
        AccountItem(
          id: 2,
          name: 'Nakit',
          type: 'cash',
          balance: 4500.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);

      await tester.pumpWidget(
        _buildDashboardHost(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            capitalProvider
                .overrideWith((_) => CapitalNotifier(capitalRepo, txRepo)),
            accountsProvider
                .overrideWith((_) => AccountsNotifier(accountsRepoWithItems)),
            subscriptionsProvider.overrideWith(
              (_) => SubscriptionsNotifier(
                _FakeSubscriptionRepository(subs: const []),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('12.500,00 ₺'), findsOneWidget);
      expect(find.text('8.500,00 ₺'), findsNothing);

      // Case 2: Accounts empty -> falls back to capitalState.remainingCapital (8.500,00 ₺)
      final emptyAccountsRepo = _FakeAccountRepository([]);
      await tester.pumpWidget(
        _buildDashboardHost(
          scopeKey: UniqueKey(),
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            capitalProvider
                .overrideWith((_) => CapitalNotifier(capitalRepo, txRepo)),
            accountsProvider
                .overrideWith((_) => AccountsNotifier(emptyAccountsRepo)),
            subscriptionsProvider.overrideWith(
              (_) => SubscriptionsNotifier(
                _FakeSubscriptionRepository(subs: const []),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('8.500,00 ₺'), findsOneWidget);
    },
  );

  testWidgets(
    'Gizle/Göster toggle masks both hero balance and cash flow amounts',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final capitalRepo = _FakeCapitalRepository(capital: 10000.0);
      final txRepo = _FakeTransactionRepository([
        _makeTx(
          id: 1,
          category: 'Market',
          amount: 500.0,
          date: DateTime.now(),
          note: 'Alışveriş',
        ),
      ]);
      final accountsRepo = _FakeAccountRepository([
        AccountItem(
          id: 1,
          name: 'Akbank',
          type: 'bank',
          balance: 7250.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);

      await tester.pumpWidget(
        _buildDashboardHost(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            capitalProvider
                .overrideWith((_) => CapitalNotifier(capitalRepo, txRepo)),
            accountsProvider.overrideWith((_) => AccountsNotifier(accountsRepo)),
            subscriptionsProvider.overrideWith(
              (_) => SubscriptionsNotifier(
                _FakeSubscriptionRepository(subs: const []),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('7.250,00 ₺'), findsOneWidget);
      expect(find.text('10.000,00 ₺'), findsOneWidget);
      expect(find.text('Gizle'), findsOneWidget);

      await tester.tap(find.text('Gizle'));
      await tester.pumpAndSettle();

      expect(find.text('Göster'), findsOneWidget);
      expect(find.text('₺ ••••••••'), findsOneWidget);
      expect(find.text('••••'), findsNWidgets(2));
      expect(find.text('7.250,00 ₺'), findsNothing);
      expect(find.text('10.000,00 ₺'), findsNothing);

      await tester.tap(find.text('Göster'));
      await tester.pumpAndSettle();

      expect(find.text('7.250,00 ₺'), findsOneWidget);
    },
  );

  testWidgets(
    'UpcomingBillsPreview sorts nearest unpaid active subscriptions and Öde deducts balances',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final accountRepo = _FakeAccountRepository([
        AccountItem(
          id: 1,
          name: 'Akbank',
          type: 'bank',
          balance: 5000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);
      final capitalRepo = _FakeCapitalRepository(capital: 5000.0);
      final txRepo = _FakeTransactionRepository();
      final subRepo = _FakeSubscriptionRepository(
        subs: [
          Subscription(
            id: 1,
            name: 'Uzak Fatura',
            amount: 300.0,
            paymentDay: _dayOffsetFromToday(10),
            categoryId: 1,
            isActive: true,
          ),
          Subscription(
            id: 2,
            name: 'Netflix',
            amount: 200.0,
            paymentDay: _dayOffsetFromToday(1),
            categoryId: 1,
            isActive: true,
          ),
          Subscription(
            id: 3,
            name: 'Spotify',
            amount: 60.0,
            paymentDay: _dayOffsetFromToday(3),
            categoryId: 1,
            isActive: true,
          ),
          Subscription(
            id: 4,
            name: 'Ödenmiş İnternet',
            amount: 400.0,
            paymentDay: _dayOffsetFromToday(0),
            categoryId: 1,
            isActive: true,
          ),
        ],
        metas: {
          2: const SubscriptionMeta(
            subscriptionId: 2,
            accountId: 1,
            accountName: 'Akbank',
          ),
        },
        paidIds: {4},
      );

      final capitalNotifier = CapitalNotifier(capitalRepo, txRepo);
      final accountsNotifier = AccountsNotifier(accountRepo);
      final subsNotifier = SubscriptionsNotifier(subRepo);

      await tester.pumpWidget(
        _buildDashboardHost(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            capitalProvider.overrideWith((_) => capitalNotifier),
            accountsProvider.overrideWith((_) => accountsNotifier),
            subscriptionsProvider.overrideWith((_) => subsNotifier),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Shows 2 nearest unpaid (Netflix & Spotify), excludes paid & 3rd farthest
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.text('Spotify'), findsOneWidget);
      expect(find.text('Uzak Fatura'), findsNothing);
      expect(find.text('Ödenmiş İnternet'), findsNothing);

      // Tap "Öde" on the first item (Netflix: 200 TL)
      await tester.ensureVisible(find.text('Öde').first);
      await tester.tap(find.text('Öde').first);
      await tester.pump(const Duration(milliseconds: 300));

      expect(accountsNotifier.state.first.balance, 4800.0);
      expect(capitalNotifier.state.totalSpentAllTime, 200.0);
      expect(
        find.text('Netflix ödendi olarak işaretlendi (200,00 ₺)'),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      // Netflix is now paid, so Uzak Fatura slides into the 2-item preview
      expect(find.text('Uzak Fatura'), findsOneWidget);
    },
  );

  testWidgets(
    'Sesli / AI opens AiQuickEntrySheet and Düzenle updates spending limits',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final capitalNotifier = CapitalNotifier(
        _FakeCapitalRepository(capital: 10000.0),
        _FakeTransactionRepository(),
      );

      await tester.pumpWidget(
        _buildDashboardHost(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            capitalProvider.overrideWith((_) => capitalNotifier),
            accountsProvider.overrideWith(
              (_) => AccountsNotifier(_FakeAccountRepository([])),
            ),
            subscriptionsProvider.overrideWith(
              (_) => SubscriptionsNotifier(
                _FakeSubscriptionRepository(subs: const []),
              ),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap Sesli / AI quick action
      await tester.tap(find.text('Sesli / AI'));
      await tester.pumpAndSettle();

      expect(find.text('Yapay Zeka & Hızlı Giriş'), findsOneWidget);
      expect(find.text('Sesli Harcama Girişi'), findsOneWidget);
      expect(find.text('Galeriden Ekran Görüntüsü / Fiş Tara'), findsOneWidget);
      expect(find.text('Banka SMS Metni Simüle Et'), findsOneWidget);

      // Dismiss sheet
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // 2. Tap Düzenle on BudgetHealthCard
      await tester.ensureVisible(find.text('Düzenle'));
      await tester.tap(find.text('Düzenle'));
      await tester.pumpAndSettle();

      expect(find.text('Bütçe & Harcama Limitleri'), findsOneWidget);
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), '1500');
      await tester.enterText(textFields.at(1), '30000');
      await tester.tap(find.text('Limitleri Kaydet'));
      await tester.pumpAndSettle();

      expect(capitalNotifier.state.dailySpendingLimit, 1500.0);
      expect(capitalNotifier.state.monthlySpendingLimit, 30000.0);
    },
  );
}
