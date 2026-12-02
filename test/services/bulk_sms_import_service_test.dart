import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/theme/app_theme.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:leita_wallet/services/bulk_sms_import_service.dart';
import 'package:leita_wallet/widgets/bulk_sms_import_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
      targetEndDate: DateTime(2026, 12, 31),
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

void main() {
  final service = BulkSmsImportService.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('BulkSmsImportService.parseBulkText', () {
    test('parses multi-SMS batch across banks and skips OTP/promo messages',
        () async {
      const bulkSms = '''
Garanti BBVA: **** 1234 nolu kartınızla MİGROS işyerinden 485,90 TL harcama yapılmıştır.

Ziraat Bankası Bankkartınız ile SHELL işyerinden 1.250,00 TL tutarında harcama yapılmıştır.

Enpara.com: Trendyol harcamanız için 649,50 TL kartınızdan çekilmiştir.

Papara Card ile Spotify işyerinden 99,99 TL harcama yaptınız.

Garanti BBVA hesabınıza FAST ile 5.000,00 TL geldi. Gönderen: Ahmet Yılmaz

Garanti BBVA: Tek kullanımlık doğrulama kodunuz 482910. Kimseyle paylaşmayın.

Akbank: Müjde! 5.000 TL varan bonus fırsatı için hemen başvurun!
''';

      final entries = await service.parseBulkText(bulkSms);

      expect(entries, hasLength(5));

      expect(entries[0].bankName, 'Garanti BBVA');
      expect(entries[0].merchant, 'Migros');
      expect(entries[0].amount, 485.90);
      expect(entries[0].isIncome, isFalse);
      expect(entries[0].sourceType, 'sms');

      expect(entries[1].bankName, 'Ziraat Bankası');
      expect(entries[1].merchant, 'Shell Akaryakıt');
      expect(entries[1].amount, 1250.00);
      expect(entries[1].isIncome, isFalse);

      expect(entries[2].bankName, 'Enpara');
      expect(entries[2].merchant, 'Trendyol');
      expect(entries[2].amount, 649.50);
      expect(entries[2].isIncome, isFalse);

      expect(entries[3].bankName, 'Papara');
      expect(entries[3].merchant, 'Dijital Abonelik');
      expect(entries[3].amount, 99.99);
      expect(entries[3].isIncome, isFalse);

      expect(entries[4].bankName, 'Garanti BBVA');
      expect(entries[4].merchant, 'Ahmet Yılmaz');
      expect(entries[4].amount, 5000.00);
      expect(entries[4].isIncome, isTrue);
      expect(entries[4].isRefund, isFalse);
    });

    test('parses tabular Turkish bank statement rows and ignores headers/balances',
        () async {
      const statementText = '''
Tarih | Açıklama | Tutar | Bakiye
01.12.2026 MIGROS JET ISTANBUL -485,90 TL
02/12/2026 FAST GELEN - AHMET YILMAZ +5.000,00 TL
29.11.2026 NETFLIX.COM 229,99 TRY
Shell Akaryakıt 1.250,00 ₺
03.12.2026;STARBUCKS KADIKOY;-145.50
Toplam Bakiye: 24.500,00 TL
Kullanılabilir Limit: 50.000,00 TL
OTP şifreniz: 741852
''';

      final entries = await service.parseBulkText(statementText);

      expect(entries, hasLength(5));

      expect(entries[0].amount, 485.90);
      expect(entries[0].isIncome, isFalse);
      expect(entries[0].category, 'Market & Gıda');
      expect(entries[0].sourceType, 'statement');

      expect(entries[1].amount, 5000.00);
      expect(entries[1].isIncome, isTrue);
      expect(entries[1].sourceType, 'statement');

      expect(entries[2].amount, 229.99);
      expect(entries[2].isIncome, isFalse);
      expect(entries[2].category, 'Eğlence & Sosyal');
      expect(entries[2].sourceType, 'statement');

      expect(entries[3].amount, 1250.00);
      expect(entries[3].isIncome, isFalse);

      expect(entries[4].amount, 145.50);
      expect(entries[4].isIncome, isFalse);
      expect(entries[4].category, 'Market & Gıda');
      expect(entries[4].sourceType, 'statement');
    });

    test('collapses duplicate entries within one paste while preserving distinct rows',
        () async {
      const duplicatedPaste = '''
01.12.2026 MIGROS JET ISTANBUL -485,90 TL
01.12.2026 MIGROS JET ISTANBUL -485,90 TL
02.12.2026 MIGROS JET ISTANBUL -120,00 TL
Garanti BBVA: **** 1234 nolu kartınızla MİGROS işyerinden 485,90 TL harcama yapılmıştır.
Garanti BBVA: **** 1234 nolu kartınızla MİGROS işyerinden 485,90 TL harcama yapılmıştır.
''';

      final entries = await service.parseBulkText(duplicatedPaste);

      // Duplicate statement row (-485.90) collapsed to 1, distinct (-120.00) kept,
      // and duplicate Garanti BBVA SMS (485.90) collapsed to 1 -> total 3 distinct entries.
      expect(entries, hasLength(3));
      expect(entries.map((e) => e.amount).toList(), [485.90, 120.00, 485.90]);
    });
  });

  group('BulkSmsImportSheet widget flow (360x640 Light & Dark)', () {
    for (final entry in [
      (label: 'Light', theme: AppTheme.lightTheme),
      (label: 'Dark', theme: AppTheme.darkTheme),
    ]) {
      testWidgets(
          'analyzes, unchecks 1 item, imports only selected items in ${entry.label} theme without overflow',
          (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final capitalRepo = _FakeCapitalRepository(capital: 10000.0);
        final txRepo = _FakeTransactionRepository();
        final accountRepo = _FakeAccountRepository([
          AccountItem(
            id: 1,
            name: 'Garanti BBVA Vadesiz',
            type: 'Banka Hesabı',
            balance: 8000.0,
            createdAt: DateTime(2026, 11, 1),
          ),
        ]);

        final capitalNotifier = CapitalNotifier(capitalRepo, txRepo);
        final accountsNotifier = AccountsNotifier(accountRepo);

        final container = ProviderContainer(
          overrides: [
            capitalProvider.overrideWith((_) => capitalNotifier),
            accountsProvider.overrideWith((_) => accountsNotifier),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: entry.theme,
              home: const Scaffold(
                body: BulkSmsImportSheet(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        const sampleInput = '''
Garanti BBVA: **** 1234 nolu kartınızla MİGROS işyerinden 400,00 TL harcama yapılmıştır.
02/12/2026 FAST GELEN - AHMET YILMAZ +1.500,00 TL
29.11.2026 NETFLIX.COM 200,00 TRY
Doğrulama kodunuz: 123456. Kimseyle paylaşmayın.
''';

        await tester.enterText(find.byType(TextField), sampleInput);
        await tester.pump();

        await tester.tap(find.text('Analiz Et'));
        await tester.pumpAndSettle();

        expect(find.text('3 işlem bulundu'), findsOneWidget);
        expect(find.byType(CheckboxListTile), findsNWidgets(3));
        expect(find.text('Seçilenleri İçe Aktar (3)'), findsOneWidget);

        // Uncheck the third item (NETFLIX.COM 200,00 TRY)
        final checkboxes = find.byType(CheckboxListTile);
        await tester.ensureVisible(checkboxes.at(2));
        await tester.tap(checkboxes.at(2));
        await tester.pumpAndSettle();

        expect(find.text('Seçilenleri İçe Aktar (2)'), findsOneWidget);

        final importButton = find.text('Seçilenleri İçe Aktar (2)');
        await tester.ensureVisible(importButton);
        await tester.tap(importButton);
        await tester.pumpAndSettle();

        // Only Migros (400 expense) and FAST GELEN (+1500 income) should be persisted
        final capState = container.read(capitalProvider);
        expect(capState.totalSpentAllTime, 400.0);
        expect(capState.recentTransactions, hasLength(1));
        expect(capState.recentTransactions.first.note,
            contains('Toplu İçe Aktarım'));
        expect(capState.totalCapital, 11500.0);

        final accState = container.read(accountsProvider);
        // 8000 - 400 + 1500 = 9100
        expect(accState.first.balance, 9100.0);

        expect(
          find.text('2 işlem başarıyla içe aktarıldı'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('shows empty state message when no transactions match at 360x640',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final capitalNotifier = CapitalNotifier(
        _FakeCapitalRepository(),
        _FakeTransactionRepository(),
      );
      final accountsNotifier = AccountsNotifier(_FakeAccountRepository([]));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            capitalProvider.overrideWith((_) => capitalNotifier),
            accountsProvider.overrideWith((_) => accountsNotifier),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: BulkSmsImportSheet(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(TextField),
        'Tek kullanımlık doğrulama kodunuz: 998877',
      );
      await tester.tap(find.text('Analiz Et'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Eşleşen finansal işlem bulunamadı. Örnek: Migros 450,00 TL harcama.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('BulkSmsImportSheet.show opens modal and closes after import',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final capitalNotifier = CapitalNotifier(
        _FakeCapitalRepository(capital: 5000.0),
        _FakeTransactionRepository(),
      );
      final accountsNotifier = AccountsNotifier(_FakeAccountRepository([]));

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            capitalProvider.overrideWith((_) => capitalNotifier),
            accountsProvider.overrideWith((_) => accountsNotifier),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => BulkSmsImportSheet.show(ctx),
                  child: const Text('Aç'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Aç'));
      await tester.pumpAndSettle();

      expect(find.byType(BulkSmsImportSheet), findsOneWidget);

      await tester.enterText(
        find.byType(TextField),
        '01.12.2026 MIGROS JET ISTANBUL -250,00 TL',
      );
      await tester.tap(find.text('Analiz Et'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Seçilenleri İçe Aktar (1)'));
      await tester.tap(find.text('Seçilenleri İçe Aktar (1)'));
      await tester.pumpAndSettle();

      expect(find.byType(BulkSmsImportSheet), findsNothing);
      expect(find.text('1 işlem başarıyla içe aktarıldı'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
