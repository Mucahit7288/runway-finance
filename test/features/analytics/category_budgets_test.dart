import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/theme/app_theme.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/analytics/presentation/widgets/category_budgets_card.dart';
import 'package:leita_wallet/features/analytics/providers/category_budget_provider.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/services/encrypted_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCapitalRepository implements CapitalRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<CapitalInflow?> getActiveCapital() async => null;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CategoryBudgetNotifier persistence & tolerance', () {
    test('persists limits to SharedPreferences and reloads them cleanly',
        () async {
      final notifier = CategoryBudgetNotifier();
      await notifier.setLimit('Market & Gıda', 3000.0);
      await notifier.setLimit('Yemek', 1500.0);

      expect(notifier.state, {'Market & Gıda': 3000.0, 'Yemek': 1500.0});

      final prefs = await SharedPreferences.getInstance();
      final stored =
          prefs.getString(EncryptedBackupService.prefCategoryBudgets);
      expect(stored, isNotNull);
      expect(jsonDecode(stored!), {'Market & Gıda': 3000.0, 'Yemek': 1500.0});

      final reloadedNotifier = CategoryBudgetNotifier();
      await reloadedNotifier.reload();
      expect(
        reloadedNotifier.state,
        {'Market & Gıda': 3000.0, 'Yemek': 1500.0},
      );

      await reloadedNotifier.removeLimit('Yemek');
      expect(reloadedNotifier.state, {'Market & Gıda': 3000.0});
    });

    test('handles corrupted or non-map JSON safely without throwing',
        () async {
      SharedPreferences.setMockInitialValues({
        EncryptedBackupService.prefCategoryBudgets: '{corrupted-json:::',
      });

      final brokenNotifier = CategoryBudgetNotifier();
      await brokenNotifier.reload();
      expect(brokenNotifier.state, isEmpty);

      SharedPreferences.setMockInitialValues({
        EncryptedBackupService.prefCategoryBudgets: '[1, 2, 3]',
      });
      await brokenNotifier.reload();
      expect(brokenNotifier.state, isEmpty);

      SharedPreferences.setMockInitialValues({
        EncryptedBackupService.prefCategoryBudgets: jsonEncode({
          'Market & Gıda': 2000,
          'Geçersiz': 'abc',
          'Negatif': -100,
        }),
      });
      await brokenNotifier.reload();
      expect(brokenNotifier.state, {'Market & Gıda': 2000.0});
    });
  });

  group('computeCategoryBudgetStatuses', () {
    test(
        'computes ok/warning/exceeded levels, excludes income and other months, matches flexibly, and sorts by ratio descending',
        () {
      final now = DateTime(2026, 12, 15, 14, 0);
      final budgets = <String, double>{
        'Market & Gıda': 2000.0, // 1000 -> 0.50 -> ok
        'Yemek': 1000.0, // 800 -> 0.80 -> warning
        'Ulaşım & Yakıt': 500.0, // 600 -> 1.20 -> exceeded
      };

      final txs = <TransactionEntry>[
        // Flexible first-word match: 'Market' -> 'Market & Gıda'
        TransactionEntry(
          id: '1',
          category: 'Market',
          amount: 600.0,
          date: DateTime(2026, 12, 2),
        ),
        // Case-insensitive exact match
        TransactionEntry(
          id: '2',
          category: '  market & gıda ',
          amount: 400.0,
          date: DateTime(2026, 12, 5),
        ),
        // Warning range (80%)
        TransactionEntry(
          id: '3',
          category: 'Yemek',
          amount: 800.0,
          date: DateTime(2026, 12, 8),
        ),
        // Exceeded range (120%)
        TransactionEntry(
          id: '4',
          category: 'Ulaşım',
          amount: 600.0,
          date: DateTime(2026, 12, 10),
        ),
        // Income categories must be skipped
        TransactionEntry(
          id: '5',
          category: 'Maaş',
          amount: 45000.0,
          date: DateTime(2026, 12, 1),
        ),
        TransactionEntry(
          id: '6',
          category: 'Gelir',
          amount: 5000.0,
          date: DateTime(2026, 12, 4),
        ),
        // Previous month transaction must be ignored
        TransactionEntry(
          id: '7',
          category: 'Market & Gıda',
          amount: 9999.0,
          date: DateTime(2026, 11, 20),
        ),
      ];

      final statuses = computeCategoryBudgetStatuses(budgets, txs, now: now);
      expect(statuses.length, 3);

      // Sorted by ratio descending: Ulaşım (1.20) -> Yemek (0.80) -> Market & Gıda (0.50)
      expect(statuses[0].category, 'Ulaşım & Yakıt');
      expect(statuses[0].spent, 600.0);
      expect(statuses[0].ratio, closeTo(1.2, 0.0001));
      expect(statuses[0].remaining, -100.0);
      expect(statuses[0].level, CategoryBudgetLevel.exceeded);

      expect(statuses[1].category, 'Yemek');
      expect(statuses[1].spent, 800.0);
      expect(statuses[1].ratio, closeTo(0.8, 0.0001));
      expect(statuses[1].level, CategoryBudgetLevel.warning);

      expect(statuses[2].category, 'Market & Gıda');
      expect(statuses[2].spent, 1000.0);
      expect(statuses[2].ratio, closeTo(0.5, 0.0001));
      expect(statuses[2].level, CategoryBudgetLevel.ok);
    });
  });

  group('EncryptedBackupService prefCategoryBudgets backup & restore', () {
    late Directory tempRoot;
    late Directory docsDir;
    late Directory exportDir;
    const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('leita_cat_budget_bkp_');
      docsDir = Directory('${tempRoot.path}${Platform.pathSeparator}docs')
        ..createSync(recursive: true);
      exportDir = Directory('${tempRoot.path}${Platform.pathSeparator}export')
        ..createSync(recursive: true);

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, (call) async {
        if (call.method == 'getApplicationDocumentsDirectory') {
          return docsDir.path;
        }
        if (call.method == 'getTemporaryDirectory') {
          return exportDir.path;
        }
        return tempRoot.path;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      if (tempRoot.existsSync()) {
        try {
          tempRoot.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    test(
        'preserves prefCategoryBudgets in replace mode and skips overwrite in merge mode when already present',
        () async {
      final originalBudgetsJson = jsonEncode({
        'Market & Gıda': 3500.0,
        'Yemek': 1200.0,
      });

      SharedPreferences.setMockInitialValues({
        EncryptedBackupService.prefCategoryBudgets: originalBudgetsJson,
      });

      const service = EncryptedBackupService.instance;
      final sourceDb = AppDatabase();
      late String encryptedContent;
      try {
        final exportedMap = await service.exportToMap(sourceDb);
        final exportedPrefs =
            exportedMap['preferences'] as Map<String, dynamic>?;
        expect(
          exportedPrefs?[EncryptedBackupService.prefCategoryBudgets],
          originalBudgetsJson,
        );
        encryptedContent = service.encryptPayload(exportedMap, 'TestPass#2026');
      } finally {
        await sourceDb.close();
      }

      final existingBudgetsJson = jsonEncode({'Fatura & Hizmet': 900.0});
      SharedPreferences.setMockInitialValues({
        EncryptedBackupService.prefCategoryBudgets: existingBudgetsJson,
      });

      final targetDb = AppDatabase();
      try {
        // Merge mode: existing prefCategoryBudgets must NOT be overwritten
        await service.restoreFromContent(
          db: targetDb,
          content: encryptedContent,
          passphrase: 'TestPass#2026',
          mode: BackupRestoreMode.merge,
        );
        final prefsAfterMerge = await SharedPreferences.getInstance();
        expect(
          prefsAfterMerge.getString(EncryptedBackupService.prefCategoryBudgets),
          existingBudgetsJson,
        );

        // Replace mode: backup prefCategoryBudgets must overwrite existing
        await service.restoreFromContent(
          db: targetDb,
          content: encryptedContent,
          passphrase: 'TestPass#2026',
          mode: BackupRestoreMode.replace,
        );
        final prefsAfterReplace = await SharedPreferences.getInstance();
        expect(
          prefsAfterReplace
              .getString(EncryptedBackupService.prefCategoryBudgets),
          originalBudgetsJson,
        );
      } finally {
        await targetDb.close();
      }
    });
  });

  group('CategoryBudgetsCard widget flow (360x640 Light & Dark)', () {
    Future<void> pumpCard(
      WidgetTester tester, {
      required ThemeData theme,
      List<TransactionWithCategory> transactions = const [],
    }) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final capNotifier = CapitalNotifier(
        _FakeCapitalRepository(),
        _FakeTransactionRepository(transactions),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            capitalProvider.overrideWith((_) => capNotifier),
          ],
          child: MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: EdgeInsets.all(20),
                  child: CategoryBudgetsCard(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
        'Light theme 360x640: empty state -> add 2.500 ₺ limit -> renders bar & badge -> edit & remove',
        (tester) async {
      final now = DateTime.now();
      final txs = [
        TransactionWithCategory(
          transaction: Transaction(
            id: 1,
            amount: 2000.0,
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
      ];

      await pumpCard(tester, theme: AppTheme.lightTheme, transactions: txs);

      expect(find.text('Kategori Bütçeleri'), findsOneWidget);
      expect(find.text('İlk Limiti Belirle'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open sheet via CTA button
      await tester.tap(find.text('İlk Limiti Belirle'));
      await tester.pumpAndSettle();

      // Pick '2.500 ₺' quick chip and save
      await tester.tap(find.text('2.500 ₺'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      // 2000 / 2500 = 80% warning badge + progress bar rendered
      expect(find.text('Market & Gıda'), findsOneWidget);
      expect(find.text('%80'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Tap row to edit -> remove limit
      await tester.tap(find.text('Market & Gıda'));
      await tester.pumpAndSettle();

      expect(find.text('Limiti Kaldır'), findsOneWidget);
      await tester.tap(find.text('Limiti Kaldır'));
      await tester.pumpAndSettle();

      expect(find.text('İlk Limiti Belirle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Dark theme 360x640: exceeded & ok rows and bottom sheet render with zero overflow',
        (tester) async {
      final now = DateTime.now();
      SharedPreferences.setMockInitialValues({
        EncryptedBackupService.prefCategoryBudgets: jsonEncode({
          'Market & Gıda': 1000.0,
          'Yemek': 2500.0,
        }),
      });

      final txs = [
        TransactionWithCategory(
          transaction: Transaction(
            id: 1,
            amount: 1350.0,
            categoryId: 1,
            note: 'Süpermarket',
            date: now,
            isIncome: false,
            isImpulse: false,
          ),
          category: const Category(
            id: 1,
            name: 'Market',
            icon: 'shopping_cart',
            colorHex: '#006C49',
            isDefault: true,
          ),
        ),
        TransactionWithCategory(
          transaction: Transaction(
            id: 2,
            amount: 500.0,
            categoryId: 2,
            note: 'Öğle yemeği',
            date: now,
            isIncome: false,
            isImpulse: false,
          ),
          category: const Category(
            id: 2,
            name: 'Yemek',
            icon: 'restaurant',
            colorHex: '#FF5722',
            isDefault: true,
          ),
        ),
      ];

      await pumpCard(tester, theme: AppTheme.darkTheme, transactions: txs);

      expect(find.text('Market & Gıda'), findsOneWidget);
      expect(find.text('LİMİT AŞILDI'), findsOneWidget);
      expect(find.text('Yemek'), findsOneWidget);
      expect(find.text('%20'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      // Open 'Limit Ekle' sheet in dark mode and select '2.500 ₺'
      await tester.tap(find.text('Limit Ekle'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eğlence & Sosyal'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2.500 ₺'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kaydet'));
      await tester.pumpAndSettle();

      expect(find.text('Eğlence & Sosyal'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
