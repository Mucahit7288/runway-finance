import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/debt_repository.dart';
import 'package:leita_wallet/data/repositories/subscription_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/services/encrypted_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<bool> _canOpenNativeSqlite() async {
  final db = NativeDatabase.memory();
  try {
    await db.ensureOpen(_NoopQueryExecutorUser());
    await db.close();
    return true;
  } catch (_) {
    try {
      await db.close();
    } catch (_) {}
    return false;
  }
}

class _NoopQueryExecutorUser extends QueryExecutorUser {
  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const service = EncryptedBackupService.instance;

  group('EncryptedBackupService kriptografi (PBKDF2 + AES-256-GCM)', () {
    test(
        'encryptPayload -> decryptPayload round-trip Türkçe karakterlerle çalışır',
        () {
      final originalPayload = <String, dynamic>{
        'version': 1,
        'exportedAt': '2026-12-01T20:00:00.000Z',
        'accounts': [
          {
            'id': 1,
            'name': 'İş Bankası Maaş',
            'type': 'bankAccount',
            'balance': 42500.75,
            'iban': 'TR120006400000112345678901',
            'isActive': true,
            'createdAt': '2026-12-01T10:00:00.000Z',
          }
        ],
        'notes': 'Şükrü Çağrı Öğüt — ₺1.250,50 harcama',
      };

      final encrypted =
          service.encryptPayload(originalPayload, 'GucluSifre!2026');
      final envelope = jsonDecode(encrypted) as Map<String, dynamic>;

      expect(envelope['format'], EncryptedBackupService.backupFormat);
      expect(envelope['kdf'], EncryptedBackupService.kdfName);
      expect(envelope['iterations'], 50000);
      expect(envelope['cipher'], EncryptedBackupService.cipherName);
      expect(envelope['salt'], isA<String>());
      expect(envelope['nonce'], isA<String>());
      expect(envelope['ciphertext'], isA<String>());
      expect(envelope['createdAt'], isA<String>());

      // Rastgele tuz ve nonce üretildiğini doğrula
      final encryptedAgain =
          service.encryptPayload(originalPayload, 'GucluSifre!2026');
      final envelope2 = jsonDecode(encryptedAgain) as Map<String, dynamic>;
      expect(envelope2['salt'], isNot(equals(envelope['salt'])));
      expect(envelope2['nonce'], isNot(equals(envelope['nonce'])));
      expect(envelope2['ciphertext'], isNot(equals(envelope['ciphertext'])));

      final decrypted = service.decryptPayload(encrypted, 'GucluSifre!2026');
      expect(decrypted, equals(originalPayload));
    });

    test('yanlış şifre ile decryptPayload BackupException fırlatır', () {
      final encrypted = service.encryptPayload(
        {'version': 1, 'accounts': []},
        'DogruSifre123',
      );

      expect(
        () => service.decryptPayload(encrypted, 'YanlisSifre123'),
        throwsA(isA<BackupException>()),
      );
    });

    test('değiştirilmiş ciphertext (MAC hatası) BackupException fırlatır', () {
      final encrypted = service.encryptPayload(
        {
          'version': 1,
          'accounts': [
            {'id': 1, 'name': 'Nakit'}
          ]
        },
        'GizliAnahtar99',
      );

      final envelope = jsonDecode(encrypted) as Map<String, dynamic>;
      final cipherBytes = base64Decode(envelope['ciphertext'] as String);
      cipherBytes[cipherBytes.length - 1] ^= 0xFF; // Son MAC baytını boz
      envelope['ciphertext'] = base64Encode(cipherBytes);

      expect(
        () => service.decryptPayload(jsonEncode(envelope), 'GizliAnahtar99'),
        throwsA(isA<BackupException>()),
      );
    });

    test('değiştirilmiş nonce BackupException fırlatır', () {
      final encrypted = service.encryptPayload(
        {'version': 1, 'debts': []},
        'GizliAnahtar99',
      );

      final envelope = jsonDecode(encrypted) as Map<String, dynamic>;
      final nonceBytes = base64Decode(envelope['nonce'] as String);
      nonceBytes[0] ^= 0x01;
      envelope['nonce'] = base64Encode(nonceBytes);

      expect(
        () => service.decryptPayload(jsonEncode(envelope), 'GizliAnahtar99'),
        throwsA(isA<BackupException>()),
      );
    });

    test('bozuk veya geçersiz JSON yedek içeriği BackupException fırlatır', () {
      expect(
        () => service.decryptPayload('bu bir json degil {{{', 'Sifre123'),
        throwsA(isA<BackupException>()),
      );

      expect(
        () => service.decryptPayload('', 'Sifre123'),
        throwsA(isA<BackupException>()),
      );

      expect(
        () => service.decryptPayload(
          jsonEncode({'format': 'yanlis_format', 'ciphertext': 'AA=='}),
          'Sifre123',
        ),
        throwsA(isA<BackupException>()),
      );

      expect(
        () => service.decryptPayload(
          jsonEncode({
            'format': EncryptedBackupService.backupFormat,
            'kdf': EncryptedBackupService.kdfName,
            'iterations': 50000,
            'cipher': EncryptedBackupService.cipherName,
            'salt': '%%%gecersiz-base64%%%',
            'nonce': base64Encode(List.filled(12, 1)),
            'ciphertext': base64Encode(List.filled(24, 2)),
          }),
          'Sifre123',
        ),
        throwsA(isA<BackupException>()),
      );
    });

    test('boş veya 4 karakterden kısa şifre reddedilir', () {
      expect(
        () => service.encryptPayload({'version': 1}, ''),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => service.encryptPayload({'version': 1}, '123'),
        throwsA(isA<BackupException>()),
      );

      final validEncrypted = service.encryptPayload({'version': 1}, '1234');
      expect(
        () => service.decryptPayload(validEncrypted, ''),
        throwsA(isA<BackupException>()),
      );
      expect(
        () => service.decryptPayload(validEncrypted, 'abc'),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('Saf serileştirme ve merge/dedup mantığı', () {
    test('imza ve tekilleştirme yardımcıları tutarlı anahtarlar üretir', () {
      expect(
        EncryptedBackupService.normalizeKey('  Yemek   Ve  Kahve '),
        'yemek ve kahve',
      );
      expect(
        EncryptedBackupService.normalizeKey('  Sigara  '),
        'sigara',
      );
      expect(
        EncryptedBackupService.normalizeIban('tr12 0006 4000 1234'),
        'TR12000640001234',
      );
      expect(
        EncryptedBackupService.buildAccountSignature(
          '  Garanti  BBVA ',
          'bankAccount',
        ),
        EncryptedBackupService.buildAccountSignature(
          'garanti bbva',
          'BANKACCOUNT',
        ),
      );

      final dt = DateTime.utc(2026, 12, 1, 14, 30, 0);
      final dtWithMillis = DateTime.utc(2026, 12, 1, 14, 30, 0, 450);
      expect(
        EncryptedBackupService.buildTransactionSignature(
          amount: 150.5,
          categoryId: 2,
          date: dt,
          note: '  Kahve   molası ',
          isIncome: false,
          isImpulse: false,
        ),
        EncryptedBackupService.buildTransactionSignature(
          amount: 150.50,
          categoryId: 2,
          date: dtWithMillis,
          note: 'kahve molası',
          isIncome: false,
          isImpulse: false,
        ),
      );

      expect(
        EncryptedBackupService.buildDebtSignature(
          personName: ' Ahmet  Yılmaz ',
          amount: 500,
          isDebt: true,
          dueDate: dt,
        ),
        EncryptedBackupService.buildDebtSignature(
          personName: 'ahmet yılmaz',
          amount: 500.0,
          isDebt: true,
          dueDate: dtWithMillis,
        ),
      );
    });

    test('remapDisabledReminderIds ve mergeDisabledReminderIds doğru birleştirir',
        () {
      final remapped = EncryptedBackupService.remapDisabledReminderIds(
        ['1', '2', '99', '2'],
        {1: 10, 2: 20},
      );
      expect(remapped, ['10', '20', '99']);

      final merged = EncryptedBackupService.mergeDisabledReminderIds(
        ['5', '10'],
        remapped,
      );
      expect(merged, ['10', '20', '5', '99']);
    });

    test('buildExportSummaryFromPayload tüm tablo sayaçlarını doğru hesaplar',
        () {
      final summary = EncryptedBackupService.buildExportSummaryFromPayload({
        'accounts': [
          {'id': 1},
          {'id': 2},
        ],
        'categories': [
          {'id': 1},
        ],
        'transactions': [
          {'id': 1},
          {'id': 2},
          {'id': 3},
        ],
        'capitalInflows': [
          {'id': 1},
        ],
        'subscriptions': [
          {'id': 1},
        ],
        'subscriptionMeta': [
          {'subscriptionId': 1},
        ],
        'subscriptionPayments': [
          {'subscriptionId': 1, 'year': 2026, 'month': 12},
        ],
        'debts': [
          {'id': 1},
          {'id': 2},
        ],
        'quickActions': [
          {'id': 1},
        ],
      });

      expect(summary.accountsCount, 2);
      expect(summary.categoriesCount, 1);
      expect(summary.transactionsCount, 3);
      expect(summary.capitalInflowsCount, 1);
      expect(summary.subscriptionsCount, 1);
      expect(summary.subscriptionMetasCount, 1);
      expect(summary.subscriptionPaymentsCount, 1);
      expect(summary.debtsCount, 2);
      expect(summary.quickActionsCount, 1);
      expect(summary.totalRecords, 11);
    });
  });

  group('Veritabanı dışa aktarım ve geri yükleme (AppDatabase)', () {
    late Directory tempRoot;
    late Directory docsDir;
    late Directory exportDir;

    const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

    setUp(() async {
      tempRoot = Directory.systemTemp.createTempSync('leita_backup_db_test_');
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

      SharedPreferences.setMockInitialValues({});
    });

    tearDown(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(pathProviderChannel, null);
      if (tempRoot.existsSync()) {
        try {
          tempRoot.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    test(
      'NativeDatabase.memory() desteği ve tam exportToMap / exportToFile / replace / merge akışı',
      () async {
        final sqliteSupported = await _canOpenNativeSqlite();
        expect(sqliteSupported, isTrue);

        // 1. Kaynak DB'yi doldur
        SharedPreferences.setMockInitialValues({
          EncryptedBackupService.prefDailyLimit: 1750.0,
          EncryptedBackupService.prefMonthlyLimit: 32000.0,
          EncryptedBackupService.prefDisabledSubReminders: ['1'],
          EncryptedBackupService.prefThemeMode: 'dark',
          EncryptedBackupService.prefLanguage: 'tr',
          'security_pin_hash': 'gizli_pin_hash_yedeklenmemeli',
          'gemini_api_key': 'gizli_api_key_yedeklenmemeli',
        });

        final sourceDb = AppDatabase();
        try {
          final accRepo = AccountRepository(sourceDb);
          final capRepo = CapitalRepository(sourceDb);
          final txRepo = TransactionRepository(sourceDb);
          final subRepo = SubscriptionRepository(sourceDb);
          final debtRepo = DebtRepository(sourceDb);

          final bankAcc = await accRepo.insertAccount(
            name: 'Ziraat Bankası',
            type: 'bankAccount',
            balance: 18500.0,
            iban: 'TR330001000000000000000001',
          );
          await capRepo.addCapitalInflow(
            50000.0,
            DateTime(2027, 1, 15),
          );
          await txRepo.addExpense(
            categoryName: 'Yemek',
            amount: 245.5,
            note: 'Akşam yemeği',
          );
          await txRepo.addExpense(
            categoryName: 'Özel Kategori',
            amount: 90.0,
            note: 'Yeni kategori testi',
          );
          final sub = await subRepo.addSubscription(
            name: 'Spotify Duo',
            amount: 139.99,
            paymentDay: 12,
            categoryName: 'Eğlence',
            accountId: bankAcc.id,
            accountName: bankAcc.name,
            emoji: '🎵',
          );
          await subRepo.recordPayment(
            subscriptionId: sub.id,
            year: 2026,
            month: 12,
            amount: 139.99,
            accountId: bankAcc.id,
          );
          final debt = await debtRepo.addDebt(
            personName: 'Mehmet Demir',
            amount: 1200.0,
            isDebt: false,
            dueDate: DateTime(2026, 12, 25),
          );
          await debtRepo.toggleSettled(debt.id, false);

          // 2. exportToMap ve güvenli SharedPreferences filtresi
          final exportedMap = await service.exportToMap(sourceDb);
          expect((exportedMap['accounts'] as List).length, 1);
          expect((exportedMap['categories'] as List).length, 9);
          expect((exportedMap['transactions'] as List).length, 2);
          expect((exportedMap['capitalInflows'] as List).length, 1);
          expect((exportedMap['subscriptions'] as List).length, 1);
          expect((exportedMap['subscriptionMeta'] as List).length, 1);
          expect((exportedMap['subscriptionPayments'] as List).length, 1);
          expect((exportedMap['debts'] as List).length, 1);
          expect((exportedMap['quickActions'] as List).length, 4);

          final prefsMap = exportedMap['preferences'] as Map<String, dynamic>;
          expect(prefsMap[EncryptedBackupService.prefDailyLimit], 1750.0);
          expect(prefsMap[EncryptedBackupService.prefMonthlyLimit], 32000.0);
          expect(
            prefsMap[EncryptedBackupService.prefDisabledSubReminders],
            ['1'],
          );
          expect(prefsMap.containsKey('security_pin_hash'), isFalse);
          expect(prefsMap.containsKey('gemini_api_key'), isFalse);

          // 3. exportToFile
          final exportResult =
              await service.exportToFile(sourceDb, 'YedekSifresi#42');
          expect(exportResult.file.existsSync(), isTrue);
          expect(
            exportResult.file.path,
            matches(RegExp(r'leita_yedek_\d{8}_\d{4}\.leitabackup$')),
          );
          expect(exportResult.summary.accountsCount, 1);
          expect(exportResult.summary.transactionsCount, 2);
          expect(exportResult.summary.subscriptionsCount, 1);
          expect(exportResult.summary.debtsCount, 1);

          final backupContent = await exportResult.file.readAsString();

          // 4. Yanlış şifre DB'ye dokunmadan hata vermeli
          await expectLater(
            () => service.restoreFromContent(
              db: sourceDb,
              content: backupContent,
              passphrase: 'HataliSifre99',
              mode: BackupRestoreMode.replace,
            ),
            throwsA(isA<BackupException>()),
          );
          expect((await accRepo.getAllAccounts()).length, 1);
          expect((await txRepo.getAllTransactions()).length, 2);

          // 5. MERGE modu: aynı yedeği mevcut DB'ye tekrar yükle -> mükerrer kayıt oluşmamalı
          final dedupMergeSummary = await service.restoreFromContent(
            db: sourceDb,
            content: backupContent,
            passphrase: 'YedekSifresi#42',
            mode: BackupRestoreMode.merge,
          );
          expect(dedupMergeSummary.accountsCount, 0);
          expect(dedupMergeSummary.categoriesCount, 0);
          expect(dedupMergeSummary.transactionsCount, 0);
          expect(dedupMergeSummary.subscriptionsCount, 0);
          expect(dedupMergeSummary.subscriptionMetasCount, 0);
          expect(dedupMergeSummary.subscriptionPaymentsCount, 0);
          expect(dedupMergeSummary.debtsCount, 0);
          expect((await accRepo.getAllAccounts()).length, 1);
          expect((await txRepo.getAllTransactions()).length, 2);
          expect((await subRepo.getAllSubscriptions()).length, 1);

          // 6. Mevcut DB'ye yeni kayıt ekle, sonra MERGE ile yedeği yükle -> mevcut veri korunmalı
          await accRepo.insertAccount(
            name: 'Nakit Cüzdan',
            type: 'cash',
            balance: 750.0,
          );
          await debtRepo.addDebt(
            personName: 'Ayşe Kaya',
            amount: 300.0,
            isDebt: true,
          );
          await service.restoreFromContent(
            db: sourceDb,
            content: backupContent,
            passphrase: 'YedekSifresi#42',
            mode: BackupRestoreMode.merge,
          );
          expect((await accRepo.getAllAccounts()).length, 2);
          expect((await debtRepo.getAllDebts()).length, 2);

          // 7. REPLACE modu: mevcut ekstra kayıtları silip yedeği birebir yüklemeli
          SharedPreferences.setMockInitialValues({});
          final replaceSummary = await service.restoreFromContent(
            db: sourceDb,
            content: backupContent,
            passphrase: 'YedekSifresi#42',
            mode: BackupRestoreMode.replace,
          );
          expect(replaceSummary.accountsCount, 1);
          expect(replaceSummary.categoriesCount, 9);
          expect(replaceSummary.transactionsCount, 2);
          expect(replaceSummary.capitalInflowsCount, 1);
          expect(replaceSummary.subscriptionsCount, 1);
          expect(replaceSummary.subscriptionMetasCount, 1);
          expect(replaceSummary.subscriptionPaymentsCount, 1);
          expect(replaceSummary.debtsCount, 1);
          expect(replaceSummary.quickActionsCount, 4);

          final restoredAccounts = await accRepo.getAllAccounts();
          expect(restoredAccounts.length, 1);
          expect(restoredAccounts.first.name, 'Ziraat Bankası');
          expect(restoredAccounts.first.balance, 18500.0);

          final restoredDebts = await debtRepo.getAllDebts();
          expect(restoredDebts.length, 1);
          expect(restoredDebts.first.personName, 'Mehmet Demir');
          expect(restoredDebts.first.isSettled, isTrue);

          final restoredPaid =
              await subRepo.getPaidSubscriptionIdsForMonth(2026, 12);
          expect(restoredPaid, contains(sub.id));

          final restoredPrefs = await SharedPreferences.getInstance();
          expect(
            restoredPrefs.getDouble(EncryptedBackupService.prefDailyLimit),
            1750.0,
          );
          expect(
            restoredPrefs.getDouble(EncryptedBackupService.prefMonthlyLimit),
            32000.0,
          );
          expect(
            restoredPrefs
                .getStringList(EncryptedBackupService.prefDisabledSubReminders),
            ['1'],
          );
        } finally {
          await sourceDb.close();
        }
      },
    );

    test(
      'Farklı veritabanına merge yaparken ID çakışmalarını ve ilişkileri yeniden eşler',
      () async {
        // 1. Kaynak DB'de ID=1 hesap, ID=1 abonelik, ödeme ve disabled reminder=['1'] oluştur
        SharedPreferences.setMockInitialValues({
          EncryptedBackupService.prefDisabledSubReminders: ['1'],
        });
        final sourceDb = AppDatabase();
        late String backupContent;
        try {
          final accRepo = AccountRepository(sourceDb);
          final subRepo = SubscriptionRepository(sourceDb);
          final txRepo = TransactionRepository(sourceDb);

          final srcAcc = await accRepo.insertAccount(
            name: 'Enpara',
            type: 'bankAccount',
            balance: 9200.0,
          );
          final srcSub = await subRepo.addSubscription(
            name: 'YouTube Premium',
            amount: 79.99,
            paymentDay: 5,
            categoryName: 'Eğlence',
            accountId: srcAcc.id,
            accountName: srcAcc.name,
            emoji: '▶️',
          );
          await subRepo.recordPayment(
            subscriptionId: srcSub.id,
            year: 2026,
            month: 11,
            amount: 79.99,
            accountId: srcAcc.id,
          );
          await txRepo.addExpense(
            categoryName: 'Hobi',
            amount: 450.0,
            note: 'Kitap',
          );

          final map = await service.exportToMap(sourceDb);
          backupContent = service.encryptPayload(map, 'CrossDbPass!1');
        } finally {
          await sourceDb.close();
        }

        // 2. Hedef DB için farklı dizin ve çakışan ID=1 kayıtları oluştur
        final targetDocsDir =
            Directory('${tempRoot.path}${Platform.pathSeparator}docs_target')
              ..createSync(recursive: true);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(pathProviderChannel, (call) async {
          if (call.method == 'getApplicationDocumentsDirectory') {
            return targetDocsDir.path;
          }
          if (call.method == 'getTemporaryDirectory') {
            return exportDir.path;
          }
          return tempRoot.path;
        });

        SharedPreferences.setMockInitialValues({
          EncryptedBackupService.prefDailyLimit: 2200.0,
          EncryptedBackupService.prefDisabledSubReminders: ['1'],
        });

        final targetDb = AppDatabase();
        try {
          final accRepo = AccountRepository(targetDb);
          final subRepo = SubscriptionRepository(targetDb);
          final txRepo = TransactionRepository(targetDb);

          final existingAcc = await accRepo.insertAccount(
            name: 'Cüzdan',
            type: 'cash',
            balance: 500.0,
          );
          final existingSub = await subRepo.addSubscription(
            name: 'Ev İnterneti',
            amount: 550.0,
            paymentDay: 1,
            categoryName: 'Fatura',
            accountId: existingAcc.id,
            accountName: existingAcc.name,
            emoji: '🌐',
          );
          expect(existingAcc.id, 1);
          expect(existingSub.id, 1);

          final mergeSummary = await service.restoreFromContent(
            db: targetDb,
            content: backupContent,
            passphrase: 'CrossDbPass!1',
            mode: BackupRestoreMode.merge,
          );

          expect(mergeSummary.accountsCount, 1);
          expect(mergeSummary.categoriesCount, 1); // 'Hobi' eklendi
          expect(mergeSummary.transactionsCount, 1);
          expect(mergeSummary.subscriptionsCount, 1);
          expect(mergeSummary.subscriptionMetasCount, 1);
          expect(mergeSummary.subscriptionPaymentsCount, 1);

          final allAccs = await accRepo.getAllAccounts();
          expect(allAccs.map((a) => a.name).toList(), ['Cüzdan', 'Enpara']);
          final enpara = allAccs.firstWhere((a) => a.name == 'Enpara');
          expect(enpara.id, 2);

          final allSubs = await subRepo.getAllSubscriptions();
          expect(
            allSubs.map((s) => s.name).toList(),
            ['Ev İnterneti', 'YouTube Premium'],
          );
          final ytSub = allSubs.firstWhere((s) => s.name == 'YouTube Premium');
          expect(ytSub.id, 2);

          // Meta ve ödeme kayıtları yeni ID'ye (2) eşlenmiş olmalı
          final metas = await subRepo.getAllSubscriptionMetas();
          expect(metas[ytSub.id]?.accountId, enpara.id);
          expect(metas[ytSub.id]?.emoji, '▶️');

          final paidNov =
              await subRepo.getPaidSubscriptionIdsForMonth(2026, 11);
          expect(paidNov, contains(ytSub.id));

          final allTxs = await txRepo.getAllTransactions();
          expect(allTxs.length, 1);
          expect(allTxs.first.category.name, 'Hobi');
          expect(allTxs.first.transaction.amount, 450.0);

          // Mevcut günlük limit korunmuş, reminder ID'leri ['1', '2'] olarak birleşmiş olmalı
          final prefs = await SharedPreferences.getInstance();
          expect(
            prefs.getDouble(EncryptedBackupService.prefDailyLimit),
            2200.0,
          );
          expect(
            prefs.getStringList(
              EncryptedBackupService.prefDisabledSubReminders,
            ),
            ['1', '2'],
          );
        } finally {
          await targetDb.close();
        }
      },
    );
  });
}
