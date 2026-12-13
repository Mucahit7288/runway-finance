import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:leita_wallet/services/sms_expense_detector.dart';
import 'package:leita_wallet/widgets/sms_expense_prompt_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _FakeAuthNotifier()
      : super(const UserProfile(name: 'Test', isLoggedIn: true));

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
      targetEndDate: DateTime(2026, 12, 1),
      isActive: true,
    );
  }

  @override
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {
    capital += amount;
  }
}

class _FakeTransactionRepository implements TransactionRepository {
  final List<TransactionWithCategory> _txs = [];
  int _nextId = 1;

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

class _SlowFakeAccountRepository extends _FakeAccountRepository {
  final Duration delay;
  int updateCallCount = 0;

  _SlowFakeAccountRepository(
    super.items, {
    this.delay = const Duration(milliseconds: 50),
  });

  @override
  Future<void> updateBalance(int accountId, double newBalance) async {
    updateCallCount++;
    await Future<void>.delayed(delay);
    await super.updateBalance(accountId, newBalance);
  }
}

class _SlowFirstGetAccountRepository extends _FakeAccountRepository {
  final Duration firstGetDelay;
  final Duration subsequentGetDelay;
  final Duration updateDelay;
  int getCalls = 0;

  _SlowFirstGetAccountRepository(
    super.items, {
    this.firstGetDelay = const Duration(milliseconds: 150),
    this.subsequentGetDelay = const Duration(milliseconds: 10),
    this.updateDelay = const Duration(milliseconds: 10),
  });

  @override
  Future<List<AccountItem>> getAllAccounts() async {
    getCalls++;
    final snapshot = items.map((e) => e.copyWith()).toList();
    final d = getCalls == 1 ? firstGetDelay : subsequentGetDelay;
    await Future<void>.delayed(d);
    return snapshot;
  }

  @override
  Future<void> updateBalance(int accountId, double newBalance) async {
    await Future<void>.delayed(updateDelay);
    await super.updateBalance(accountId, newBalance);
  }
}

class _SlowInitialCapitalRepository extends _FakeCapitalRepository {
  final Duration delay;

  _SlowInitialCapitalRepository({
    super.capital,
    this.delay = const Duration(milliseconds: 80),
  });

  @override
  Future<CapitalInflow?> getActiveCapital() async {
    await Future<void>.delayed(delay);
    return super.getActiveCapital();
  }
}

class _SlowInitialTransactionRepository extends _FakeTransactionRepository {
  final Duration delay;

  _SlowInitialTransactionRepository({
    this.delay = const Duration(milliseconds: 80),
  });

  @override
  Future<List<TransactionWithCategory>> getAllTransactions() async {
    await Future<void>.delayed(delay);
    return super.getAllTransactions();
  }
}

class _ControllableAccountRepository extends _FakeAccountRepository {
  Completer<List<AccountItem>>? nextGetCompleter;
  Completer<void>? nextUpdateCompleter;
  int updateBalanceCallCount = 0;
  int updateAccountCallCount = 0;
  int deleteAccountCallCount = 0;

  _ControllableAccountRepository(super.items);

  @override
  Future<List<AccountItem>> getAllAccounts() async {
    final completer = nextGetCompleter;
    if (completer != null) {
      nextGetCompleter = null;
      return completer.future;
    }
    return items.map((e) => e.copyWith()).toList();
  }

  @override
  Future<void> updateBalance(int accountId, double newBalance) async {
    updateBalanceCallCount++;
    final completer = nextUpdateCompleter;
    if (completer != null) {
      nextUpdateCompleter = null;
      await completer.future;
    }
    await super.updateBalance(accountId, newBalance);
  }

  @override
  Future<void> updateAccount({
    required int id,
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) async {
    updateAccountCallCount++;
    await super.updateAccount(
      id: id,
      name: name,
      type: type,
      balance: balance,
      iban: iban,
    );
  }

  @override
  Future<void> deleteAccount(int id) async {
    deleteAccountCallCount++;
    await super.deleteAccount(id);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'showSimulationDialog -> Evet, Hemen İşle works without disposed WidgetRef crash',
    (tester) async {
      final fakeAccountsRepo = _FakeAccountRepository([
        AccountItem(
          id: 1,
          name: 'Akbank Vadesiz',
          type: 'Banka Hesabı',
          balance: 5000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);
      final fakeCapitalRepo = _FakeCapitalRepository(capital: 10000.0);
      final fakeTxRepo = _FakeTransactionRepository();

      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            accountsProvider.overrideWith(
              (_) => AccountsNotifier(fakeAccountsRepo),
            ),
            capitalProvider.overrideWith(
              (_) => CapitalNotifier(fakeCapitalRepo, fakeTxRepo),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (scaffoldCtx) => Center(
                      child: ElevatedButton(
                        onPressed: () =>
                            SmsExpensePromptDialog.showSimulationDialog(
                          scaffoldCtx,
                        ),
                        child: const Text('Simülatörü Aç'),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Simülasyon dialogunu aç (Settings/Dashboard gibi ref geçmeden)
      await tester.tap(find.text('Simülatörü Aç'));
      await tester.pumpAndSettle();
      expect(find.text('SMS Harcama Simülasyonu'), findsOneWidget);

      // 2. "Simüle Et & Analiz Et" butonuna bas (AlertDialog kapanır, bottom sheet açılır)
      await tester.tap(find.text('Simüle Et & Analiz Et'));
      await tester.pumpAndSettle();

      expect(find.text('💬 SMS ile Gider Algılandı!'), findsOneWidget);
      expect(find.text('Migros'), findsOneWidget);
      expect(find.text('Evet, Hemen İşle'), findsOneWidget);

      // 3. "Evet, Hemen İşle" butonuna bas — disposed ref hatası olmamalı!
      await tester.tap(find.text('Evet, Hemen İşle'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // Hesap bakiyesi 5000 - 645.50 = 4354.50 olmalı
      final accounts = container.read(accountsProvider);
      expect(accounts.first.balance, closeTo(4354.50, 0.001));

      // CapitalNotifier gideri ve son işlem güncellenmeli
      final capital = container.read(capitalProvider);
      expect(capital.todaySpent, closeTo(645.50, 0.001));
      expect(capital.totalSpentAllTime, closeTo(645.50, 0.001));
      expect(capital.recentTransactions.length, 1);
      expect(capital.recentTransactions.first.amount, closeTo(645.50, 0.001));

      // Bottom sheet kapanmış ve onay SnackBar'ı görünmüş olmalı
      expect(find.text('Evet, Hemen İşle'), findsNothing);
      expect(find.textContaining('Migros harcaması'), findsOneWidget);

      // Simülasyon olduğu için günlük tekilleştirme kaydına eklenmemiş olmalı
      const defaultSms =
          'Akbank kartınız ile MİGROS TİCARET A.Ş. işyerinden 645,50 TL harcama yapılmıştır.';
      expect(
        await SmsExpenseDetector.instance.isProcessedToday(defaultSms),
        isFalse,
      );
    },
  );

  testWidgets(
    'show() matches account bidirectionally and marks real SMS processed today',
    (tester) async {
      final fakeAccountsRepo = _FakeAccountRepository([
        AccountItem(
          id: 7,
          name: 'Garanti',
          type: 'Banka Hesabı',
          balance: 3000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
        AccountItem(
          id: 8,
          name: 'Nakit',
          type: 'Nakit Cüzdan',
          balance: 500.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);
      final fakeCapitalRepo = _FakeCapitalRepository(capital: 8000.0);
      final fakeTxRepo = _FakeTransactionRepository();

      final realExpense = ParsedSmsExpense(
        bankName: 'Garanti BBVA',
        merchant: 'Shell Akaryakıt',
        amount: 1250.0,
        category: 'Ulaşım',
        date: DateTime(2026, 11, 30),
        rawText:
            'Garanti BBVA kartınız ile SHELL işyerinden 1.250 TL harcama yapılmıştır.',
        note: 'Garanti BBVA - Shell Akaryakıt (Otomatik SMS)',
      );

      var onProcessedCalled = false;
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            accountsProvider.overrideWith(
              (_) => AccountsNotifier(fakeAccountsRepo),
            ),
            capitalProvider.overrideWith(
              (_) => CapitalNotifier(fakeCapitalRepo, fakeTxRepo),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (scaffoldCtx) => Center(
                      child: ElevatedButton(
                        onPressed: () => SmsExpensePromptDialog.show(
                          scaffoldCtx,
                          null,
                          realExpense,
                          alreadyProcessedToday: true,
                          onProcessed: () => onProcessedCalled = true,
                        ),
                        child: const Text('Prompt Aç'),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Prompt Aç'));
      await tester.pumpAndSettle();

      expect(find.textContaining('bugün daha önce işlenmiş'), findsOneWidget);
      await tester.tap(find.text('Evet, Hemen İşle'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(onProcessedCalled, isTrue);

      final accounts = container.read(accountsProvider);
      expect(accounts.firstWhere((a) => a.id == 7).balance, closeTo(1750.0, 0.001));
      expect(accounts.firstWhere((a) => a.id == 8).balance, closeTo(500.0, 0.001));

      expect(
        await SmsExpenseDetector.instance.isProcessedToday(realExpense.rawText),
        isTrue,
      );
      expect(find.textContaining('Shell Akaryakıt harcaması'), findsOneWidget);
    },
  );

  testWidgets(
    'same-frame double-tap and barrier tap while submitting only process expense once',
    (tester) async {
      final slowAccountsRepo = _SlowFakeAccountRepository(
        [
          AccountItem(
            id: 10,
            name: 'Akbank Vadesiz',
            type: 'Banka Hesabı',
            balance: 2000.0,
            createdAt: DateTime(2026, 11, 1),
          ),
        ],
        delay: const Duration(milliseconds: 50),
      );
      final fakeCapitalRepo = _FakeCapitalRepository(capital: 5000.0);
      final fakeTxRepo = _FakeTransactionRepository();

      final expense = ParsedSmsExpense(
        bankName: 'Akbank',
        merchant: 'Migros',
        amount: 250.0,
        category: 'Market',
        date: DateTime(2026, 11, 30),
        rawText: 'Akbank kartınız ile MİGROS işyerinden 250,00 TL harcama.',
        note: 'Akbank - Migros (Otomatik SMS)',
      );

      var onProcessedCount = 0;
      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            accountsProvider.overrideWith(
              (_) => AccountsNotifier(slowAccountsRepo),
            ),
            capitalProvider.overrideWith(
              (_) => CapitalNotifier(fakeCapitalRepo, fakeTxRepo),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              return MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (scaffoldCtx) => Center(
                      child: ElevatedButton(
                        onPressed: () => SmsExpensePromptDialog.show(
                          scaffoldCtx,
                          null,
                          expense,
                          onProcessed: () => onProcessedCount++,
                        ),
                        child: const Text('Prompt Aç'),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Prompt Aç'));
      await tester.pumpAndSettle();

      final submitBtn = find.text('Evet, Hemen İşle');
      expect(submitBtn, findsOneWidget);

      // Aynı frame içinde iki kez hızlı dokunuş (setSheetState henüz rebuild etmeden)
      await tester.tap(submitBtn);
      await tester.tap(submitBtn);
      await tester.pump();

      // İşlem sürerken dış alana (barrier) dokunuş sheet'i kapatmamalı
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(find.text('💬 SMS ile Gider Algılandı!'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(slowAccountsRepo.updateCallCount, 1);
      expect(fakeTxRepo._txs.length, 1);
      expect(onProcessedCount, 1);

      final accounts = container.read(accountsProvider);
      expect(accounts.first.balance, closeTo(1750.0, 0.001));
    },
  );

  testWidgets(
    'slow constructor getAllAccounts() never overwrites deducted balance on lazy AccountsNotifier init',
    (tester) async {
      final slowFirstRepo = _SlowFirstGetAccountRepository(
        [
          AccountItem(
            id: 21,
            name: 'Akbank Vadesiz',
            type: 'Banka Hesabı',
            balance: 2000.0,
            createdAt: DateTime(2026, 11, 1),
          ),
        ],
        firstGetDelay: const Duration(milliseconds: 150),
        subsequentGetDelay: const Duration(milliseconds: 10),
        updateDelay: const Duration(milliseconds: 10),
      );
      final fakeCapitalRepo = _FakeCapitalRepository(capital: 5000.0);
      final fakeTxRepo = _FakeTransactionRepository();

      final expense = ParsedSmsExpense(
        bankName: 'Akbank',
        merchant: 'Migros',
        amount: 250.0,
        category: 'Market',
        date: DateTime(2026, 11, 30),
        rawText: 'Akbank kartınız ile MİGROS işyerinden 250,00 TL harcama.',
        note: 'Akbank - Migros (Otomatik SMS)',
      );

      late ProviderContainer container;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((_) => _FakeAuthNotifier()),
            accountsProvider.overrideWith(
              (_) => AccountsNotifier(slowFirstRepo),
            ),
            capitalProvider.overrideWith(
              (_) => CapitalNotifier(fakeCapitalRepo, fakeTxRepo),
            ),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              container = ProviderScope.containerOf(context);
              // accountsProvider burada bilerek okunmuyor (soğuk başlangıç simülasyonu)
              return MaterialApp(
                home: Scaffold(
                  body: Builder(
                    builder: (scaffoldCtx) => Center(
                      child: ElevatedButton(
                        onPressed: () => SmsExpensePromptDialog.show(
                          scaffoldCtx,
                          null,
                          expense,
                        ),
                        child: const Text('Prompt Aç'),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Prompt Aç'));
      await tester.pumpAndSettle();

      // Sheet açıldığında accountsProvider henüz okunmadığı için hemen Evet'e bas
      await tester.tap(find.text('Evet, Hemen İşle'));
      // İlk 150ms'lik constructor yüklemesi + sonraki adımların tamamlanmasını bekle
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final accounts = container.read(accountsProvider);
      expect(accounts, hasLength(1));
      expect(accounts.first.balance, closeTo(1750.0, 0.001));
    },
  );

  test(
    'AccountsNotifier constructor slow load never overwrites concurrent loadAccounts + deduct/refund',
    () async {
      final slowFirstRepo = _SlowFirstGetAccountRepository(
        [
          AccountItem(
            id: 30,
            name: 'Akbank Vadesiz',
            type: 'Banka Hesabı',
            balance: 2000.0,
            createdAt: DateTime(2026, 11, 1),
          ),
        ],
        firstGetDelay: const Duration(milliseconds: 150),
        subsequentGetDelay: const Duration(milliseconds: 10),
        updateDelay: const Duration(milliseconds: 10),
      );

      final container = ProviderContainer(
        overrides: [
          accountsProvider.overrideWith((_) => AccountsNotifier(slowFirstRepo)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(accountsProvider.notifier);
      await Future.wait([
        notifier.loadAccounts(),
        notifier.deductFromAccount(30, 250.0),
        notifier.deductFromAccount(30, 100.0),
      ]);
      expect(
        container.read(accountsProvider).single.balance,
        closeTo(1650.0, 0.001),
      );

      await notifier.refundToAccount(30, 50.0);
      expect(
        container.read(accountsProvider).single.balance,
        closeTo(1700.0, 0.001),
      );
    },
  );

  test(
    'CapitalNotifier addCapitalInflow, deleteTransaction, and refundExpense await initial load',
    () async {
      final slowCapitalRepo = _SlowInitialCapitalRepository(
        capital: 10000.0,
        delay: const Duration(milliseconds: 80),
      );
      final slowTxRepo = _SlowInitialTransactionRepository(
        delay: const Duration(milliseconds: 80),
      );
      await slowTxRepo.addExpense(
        categoryName: 'Market',
        amount: 300.0,
        note: 'Seed (Akbank)',
      );

      final container = ProviderContainer(
        overrides: [
          capitalProvider.overrideWith(
            (_) => CapitalNotifier(slowCapitalRepo, slowTxRepo),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(capitalProvider.notifier);
      await notifier.addCapitalInflow(1000.0);
      expect(
        container.read(capitalProvider).totalCapital,
        closeTo(11000.0, 0.001),
      );
      expect(container.read(capitalProvider).todaySpent, closeTo(300.0, 0.001));

      await notifier.refundExpense(amount: 300.0, noteSubstring: 'Seed');
      expect(container.read(capitalProvider).todaySpent, closeTo(0.0, 0.001));
      expect(container.read(capitalProvider).recentTransactions, isEmpty);
    },
  );

  test(
    'AccountsNotifier concurrent loadAccounts() during in-flight mutation never overwrites state with stale snapshot',
    () async {
      final repo = _ControllableAccountRepository([
        AccountItem(
          id: 40,
          name: 'Akbank Vadesiz',
          type: 'Banka Hesabı',
          balance: 2000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);

      final container = ProviderContainer(
        overrides: [
          accountsProvider.overrideWith((_) => AccountsNotifier(repo)),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(accountsProvider.notifier);
      await notifier.loadAccounts();
      expect(container.read(accountsProvider).single.balance, closeTo(2000.0, 0.001));

      // Senaryo A: loadAccounts() mutasyon sürerken başlar, mutasyon bittikten SONRA eski snapshot ile döner
      final update1 = Completer<void>();
      final get1 = Completer<List<AccountItem>>();
      repo.nextUpdateCompleter = update1;
      repo.nextGetCompleter = get1;

      final deduct1 = notifier.deductFromAccount(40, 250.0);
      await Future<void>.delayed(Duration.zero);
      final reload1 = notifier.loadAccounts();

      update1.complete();
      await deduct1;
      expect(container.read(accountsProvider).single.balance, closeTo(1750.0, 0.001));

      get1.complete([
        AccountItem(
          id: 40,
          name: 'Akbank Vadesiz',
          type: 'Banka Hesabı',
          balance: 2000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);
      await reload1;
      expect(
        container.read(accountsProvider).single.balance,
        closeTo(1750.0, 0.001),
      );

      // Senaryo B: loadAccounts() mutasyon sürerken başlar ve mutasyon bitmeden ÖNCE eski snapshot ile döner
      final update2 = Completer<void>();
      final get2 = Completer<List<AccountItem>>();
      repo.nextUpdateCompleter = update2;
      repo.nextGetCompleter = get2;

      final deduct2 = notifier.deductFromAccount(40, 100.0);
      await Future<void>.delayed(Duration.zero);
      final reload2 = notifier.loadAccounts();

      get2.complete([
        AccountItem(
          id: 40,
          name: 'Akbank Vadesiz',
          type: 'Banka Hesabı',
          balance: 2000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);
      await reload2;
      expect(
        container.read(accountsProvider).single.balance,
        closeTo(1750.0, 0.001),
      );

      update2.complete();
      await deduct2;
      expect(
        container.read(accountsProvider).single.balance,
        closeTo(1650.0, 0.001),
      );
    },
  );

  test(
    'CapitalNotifier concurrent setSpendingLimits preserves both daily and monthly updates',
    () async {
      final container = ProviderContainer(
        overrides: [
          capitalProvider.overrideWith(
            (_) => CapitalNotifier(
              _FakeCapitalRepository(capital: 10000.0),
              _FakeTransactionRepository(),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(capitalProvider.notifier);
      await Future.wait([
        notifier.setSpendingLimits(daily: 500.0),
        notifier.setSpendingLimits(monthly: 12000.0),
      ]);

      final state = container.read(capitalProvider);
      expect(state.dailySpendingLimit, closeTo(500.0, 0.001));
      expect(state.monthlySpendingLimit, closeTo(12000.0, 0.001));

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getDouble('budget_daily_spending_limit'), closeTo(500.0, 0.001));
      expect(prefs.getDouble('budget_monthly_spending_limit'), closeTo(12000.0, 0.001));
    },
  );

  test(
    'CapitalNotifier disposed during initial load or mutation does not throw StateError',
    () async {
      final slowCapitalRepo = _SlowInitialCapitalRepository(
        capital: 10000.0,
        delay: const Duration(milliseconds: 50),
      );
      final slowTxRepo = _SlowInitialTransactionRepository(
        delay: const Duration(milliseconds: 50),
      );

      final container = ProviderContainer(
        overrides: [
          capitalProvider.overrideWith(
            (_) => CapitalNotifier(slowCapitalRepo, slowTxRepo),
          ),
        ],
      );

      final notifier = container.read(capitalProvider.notifier);
      final pendingLimit = notifier.setSpendingLimits(daily: 750.0);
      container.dispose();
      await pendingLimit;
    },
  );

  test(
    'AccountsNotifier disposed during initial load does not throw StateError in deduct/refund/update/delete',
    () async {
      final repo = _ControllableAccountRepository([
        AccountItem(
          id: 50,
          name: 'Akbank Vadesiz',
          type: 'Banka Hesabı',
          balance: 2000.0,
          createdAt: DateTime(2026, 11, 1),
        ),
      ]);
      final initialLoadCompleter = Completer<List<AccountItem>>();
      repo.nextGetCompleter = initialLoadCompleter;

      final container = ProviderContainer(
        overrides: [
          accountsProvider.overrideWith((_) => AccountsNotifier(repo)),
        ],
      );

      final notifier = container.read(accountsProvider.notifier);
      final pendingDeduct = notifier.deductFromAccount(50, 250.0);
      final pendingRefund = notifier.refundToAccount(50, 100.0);
      final pendingUpdate = notifier.updateAccount(
        id: 50,
        name: 'Akbank Güncel',
        type: 'Banka Hesabı',
        balance: 3000.0,
      );
      final pendingDelete = notifier.deleteAccount(50);

      container.dispose();
      initialLoadCompleter.complete(repo.items);

      await Future.wait([
        pendingDeduct,
        pendingRefund,
        pendingUpdate,
        pendingDelete,
      ]);

      expect(repo.updateBalanceCallCount, 0);
      expect(repo.updateAccountCallCount, 0);
      expect(repo.deleteAccountCallCount, 0);
    },
  );
}
