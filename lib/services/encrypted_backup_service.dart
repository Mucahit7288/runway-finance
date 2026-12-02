import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pointycastle/export.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';

/// Yedek geri yükleme stratejisi.
enum BackupRestoreMode {
  /// Mevcut verileri silmeden yalnızca eksik kayıtları ekler.
  merge,

  /// Mevcut yerel verileri temizleyip yedekteki verileri birebir yükler.
  replace,
}

/// Şifreli yedekleme ve geri yükleme sırasında oluşan hatalar.
class BackupException implements Exception {
  final String message;
  final Object? cause;

  const BackupException(this.message, [this.cause]);

  @override
  String toString() => 'BackupException: $message';
}

/// Dışa aktarılan yedek verisinin özet sayaçları.
class BackupExportSummary {
  final int accountsCount;
  final int categoriesCount;
  final int transactionsCount;
  final int capitalInflowsCount;
  final int subscriptionsCount;
  final int subscriptionMetasCount;
  final int subscriptionPaymentsCount;
  final int debtsCount;
  final int quickActionsCount;

  const BackupExportSummary({
    this.accountsCount = 0,
    this.categoriesCount = 0,
    this.transactionsCount = 0,
    this.capitalInflowsCount = 0,
    this.subscriptionsCount = 0,
    this.subscriptionMetasCount = 0,
    this.subscriptionPaymentsCount = 0,
    this.debtsCount = 0,
    this.quickActionsCount = 0,
  });

  int get totalRecords =>
      accountsCount +
      categoriesCount +
      transactionsCount +
      capitalInflowsCount +
      subscriptionsCount +
      debtsCount +
      quickActionsCount;
}

/// Dosyaya dışa aktarma işleminin sonucu.
class BackupExportResult {
  final File file;
  final BackupExportSummary summary;

  const BackupExportResult({
    required this.file,
    required this.summary,
  });
}

/// Geri yükleme sonrası eklenen/geri yüklenen kayıt sayaçları.
class BackupRestoreSummary {
  final int accountsCount;
  final int categoriesCount;
  final int transactionsCount;
  final int capitalInflowsCount;
  final int subscriptionsCount;
  final int subscriptionMetasCount;
  final int subscriptionPaymentsCount;
  final int debtsCount;
  final int quickActionsCount;
  final int preferencesCount;

  const BackupRestoreSummary({
    this.accountsCount = 0,
    this.categoriesCount = 0,
    this.transactionsCount = 0,
    this.capitalInflowsCount = 0,
    this.subscriptionsCount = 0,
    this.subscriptionMetasCount = 0,
    this.subscriptionPaymentsCount = 0,
    this.debtsCount = 0,
    this.quickActionsCount = 0,
    this.preferencesCount = 0,
  });
}

/// PBKDF2-HMAC-SHA256 + AES-256-GCM şifreli yerel yedekleme ve geri yükleme servisi.
class EncryptedBackupService {
  const EncryptedBackupService();
  static const EncryptedBackupService instance = EncryptedBackupService();

  static const String backupFormat = 'leita_encrypted_backup_v1';
  static const String kdfName = 'PBKDF2-HMAC-SHA256';
  static const String cipherName = 'AES-256-GCM';
  static const int pbkdf2Iterations = 50000;
  static const int saltLength = 16;
  static const int nonceLength = 12;
  static const int keyLengthBytes = 32;
  static const int macSizeBits = 128;
  static const int minPassphraseLength = 4;
  static const int payloadSchemaVersion = 1;

  // SharedPreferences güvenli anahtarları
  static const String prefDailyLimit = 'budget_daily_spending_limit';
  static const String prefMonthlyLimit = 'budget_monthly_spending_limit';
  static const String prefDisabledSubReminders = 'sub_reminder_disabled_ids';
  static const String prefThemeMode = 'app_theme_mode';
  static const String prefLanguage = 'app_language';
  static const String prefCategoryBudgets = 'leita_category_budgets_v1';

  static const List<String> _knownPayloadKeys = [
    'version',
    'accounts',
    'categories',
    'transactions',
    'capitalInflows',
    'subscriptions',
    'subscriptionMeta',
    'subscriptionPayments',
    'debts',
    'quickActions',
    'preferences',
  ];

  // ─────────────────────────────────────────────────────────
  //  KRİPTOGRAFİ (PBKDF2 + AES-256-GCM)
  // ─────────────────────────────────────────────────────────

  void _validatePassphrase(String passphrase) {
    if (passphrase.isEmpty) {
      throw const BackupException('Yedek şifresi boş olamaz.');
    }
    if (passphrase.length < minPassphraseLength) {
      throw const BackupException(
        'Yedek şifresi en az $minPassphraseLength karakter olmalıdır.',
      );
    }
  }

  Uint8List _randomBytes(int length) {
    final rng = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes;
  }

  Uint8List _deriveKey(String passphrase, Uint8List salt, int iterations) {
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, iterations, keyLengthBytes));
    return derivator.process(Uint8List.fromList(utf8.encode(passphrase)));
  }

  /// Verilen JSON uyumlu haritayı PBKDF2 + AES-256-GCM ile şifreleyip zarf JSON'a dönüştürür.
  String encryptPayload(Map<String, dynamic> payload, String passphrase) {
    _validatePassphrase(passphrase);

    final salt = _randomBytes(saltLength);
    final nonce = _randomBytes(nonceLength);
    final key = _deriveKey(passphrase, salt, pbkdf2Iterations);

    final plaintext = Uint8List.fromList(utf8.encode(jsonEncode(payload)));
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        true,
        AEADParameters(KeyParameter(key), macSizeBits, nonce, Uint8List(0)),
      );
    final ciphertext = cipher.process(plaintext);

    final envelope = <String, dynamic>{
      'format': backupFormat,
      'kdf': kdfName,
      'iterations': pbkdf2Iterations,
      'cipher': cipherName,
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'ciphertext': base64Encode(ciphertext),
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    };

    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  /// Şifreli yedek zarfını doğrular, anahtarı türetir ve AES-256-GCM MAC kontrolüyle çözer.
  Map<String, dynamic> decryptPayload(String backupContent, String passphrase) {
    _validatePassphrase(passphrase);

    if (backupContent.trim().isEmpty) {
      throw const BackupException('Yedek dosyası içeriği boş.');
    }

    final dynamic decodedEnvelope;
    try {
      decodedEnvelope = jsonDecode(backupContent);
    } on FormatException catch (e) {
      throw BackupException(
        'Yedek dosyası geçerli bir JSON formatında değil.',
        e,
      );
    }

    if (decodedEnvelope is! Map<String, dynamic>) {
      throw const BackupException('Yedek dosyası yapısı geçersiz.');
    }

    if (decodedEnvelope['format'] != backupFormat) {
      throw const BackupException(
        'Desteklenmeyen veya geçersiz yedek dosyası formatı.',
      );
    }
    if (decodedEnvelope['kdf'] != kdfName ||
        decodedEnvelope['cipher'] != cipherName) {
      throw const BackupException(
        'Yedek dosyasının şifreleme algoritması desteklenmiyor.',
      );
    }

    final iterations = decodedEnvelope['iterations'];
    if (iterations is! int || iterations <= 0 || iterations > 1000000) {
      throw const BackupException(
        'Yedek dosyası anahtar türetme parametreleri geçersiz.',
      );
    }

    final salt = _decodeBase64Field(decodedEnvelope['salt'], 'salt');
    final nonce = _decodeBase64Field(decodedEnvelope['nonce'], 'nonce');
    final ciphertext =
        _decodeBase64Field(decodedEnvelope['ciphertext'], 'ciphertext');

    if (salt.length < 8 ||
        nonce.length != nonceLength ||
        ciphertext.length < macSizeBits ~/ 8) {
      throw const BackupException(
        'Yedek dosyası şifreli alanları bozulmuş veya eksik.',
      );
    }

    final key = _deriveKey(passphrase, salt, iterations);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(KeyParameter(key), macSizeBits, nonce, Uint8List(0)),
      );

    final Uint8List plaintextBytes;
    try {
      plaintextBytes = cipher.process(ciphertext);
    } on InvalidCipherTextException catch (e) {
      throw BackupException(
        'Şifre hatalı veya yedek dosyası bozulmuş.',
        e,
      );
    } on ArgumentError catch (e) {
      throw BackupException(
        'Şifre hatalı veya yedek dosyası bozulmuş.',
        e,
      );
    } on StateError catch (e) {
      throw BackupException(
        'Şifre hatalı veya yedek dosyası bozulmuş.',
        e,
      );
    }

    final String plaintextJson;
    try {
      plaintextJson = utf8.decode(plaintextBytes);
    } on FormatException catch (e) {
      throw BackupException('Çözülen yedek verisi okunamadı.', e);
    }

    final dynamic decodedPayload;
    try {
      decodedPayload = jsonDecode(plaintextJson);
    } on FormatException catch (e) {
      throw BackupException('Çözülen yedek verisi geçersiz JSON.', e);
    }

    if (decodedPayload is! Map<String, dynamic>) {
      throw const BackupException('Çözülen yedek verisi beklenen formatta değil.');
    }

    return decodedPayload;
  }

  Uint8List _decodeBase64Field(dynamic value, String fieldName) {
    if (value is! String || value.isEmpty) {
      throw BackupException('Yedek dosyasında "$fieldName" alanı eksik.');
    }
    try {
      return Uint8List.fromList(base64Decode(value));
    } on FormatException catch (e) {
      throw BackupException(
        'Yedek dosyasındaki "$fieldName" alanı bozulmuş.',
        e,
      );
    }
  }

  // ─────────────────────────────────────────────────────────
  //  VERİTABANI SERİLEŞTİRME & DIŞA AKTARMA
  // ─────────────────────────────────────────────────────────

  Future<void> _ensureCustomTables(AppDatabase db) async {
    await db.customStatement('''
      CREATE TABLE IF NOT EXISTS accounts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        balance REAL NOT NULL DEFAULT 0.0,
        iban TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');
    await db.customStatement('''
      CREATE TABLE IF NOT EXISTS subscription_meta (
        subscription_id INTEGER PRIMARY KEY,
        account_id INTEGER,
        account_name TEXT,
        emoji TEXT,
        icon_key TEXT,
        color_hex TEXT
      )
    ''');
    for (final alterSql in const [
      'ALTER TABLE subscription_meta ADD COLUMN icon_key TEXT',
      'ALTER TABLE subscription_meta ADD COLUMN color_hex TEXT',
    ]) {
      try {
        await db.customStatement(alterSql);
      } catch (_) {}
    }
    await db.customStatement('''
      CREATE TABLE IF NOT EXISTS subscription_payments (
        subscription_id INTEGER NOT NULL,
        year INTEGER NOT NULL,
        month INTEGER NOT NULL,
        amount REAL NOT NULL,
        account_id INTEGER,
        paid_at TEXT NOT NULL,
        PRIMARY KEY (subscription_id, year, month)
      )
    ''');
  }

  Future<SharedPreferences?> _resolvePrefs(SharedPreferences? override) async {
    if (override != null) return override;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  /// Tüm yerel SQLite tablolarını ve güvenli SharedPreferences ayarlarını haritaya aktarır.
  Future<Map<String, dynamic>> exportToMap(
    AppDatabase db, {
    SharedPreferences? prefs,
  }) async {
    await _ensureCustomTables(db);

    final accountRows = await db.customSelect(
      'SELECT id, name, type, balance, iban, is_active, created_at FROM accounts ORDER BY id ASC',
    ).get();
    final categoriesList = await (db.select(db.categories)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final inflowsList = await (db.select(db.capitalInflows)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final txList = await (db.select(db.transactions)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final quickList = await (db.select(db.quickActions)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final subsList = await (db.select(db.subscriptions)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
    final subMetaRows = await db.customSelect(
      'SELECT subscription_id, account_id, account_name, emoji, icon_key, color_hex FROM subscription_meta ORDER BY subscription_id ASC',
    ).get();
    final subPaymentRows = await db.customSelect(
      'SELECT subscription_id, year, month, amount, account_id, paid_at FROM subscription_payments ORDER BY year ASC, month ASC, subscription_id ASC',
    ).get();
    final debtsList = await (db.select(db.debts)
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();

    final resolvedPrefs = await _resolvePrefs(prefs);
    final exportedPrefs = _readSafePreferences(resolvedPrefs);

    return <String, dynamic>{
      'version': payloadSchemaVersion,
      'dbSchemaVersion': db.schemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'accounts': accountRows.map(serializeAccountRow).toList(),
      'categories': categoriesList.map(serializeCategory).toList(),
      'capitalInflows': inflowsList.map(serializeCapitalInflow).toList(),
      'transactions': txList.map(serializeTransaction).toList(),
      'quickActions': quickList.map(serializeQuickAction).toList(),
      'subscriptions': subsList.map(serializeSubscription).toList(),
      'subscriptionMeta': subMetaRows.map(serializeSubscriptionMetaRow).toList(),
      'subscriptionPayments':
          subPaymentRows.map(serializeSubscriptionPaymentRow).toList(),
      'debts': debtsList.map(serializeDebt).toList(),
      'preferences': exportedPrefs,
    };
  }

  static Future<String> _runEncryptIsolate(
    Map<String, dynamic> payload,
    String passphrase,
  ) {
    return Isolate.run(() => _encryptPayloadInIsolate((payload, passphrase)));
  }

  static Future<Map<String, dynamic>> _runDecryptIsolate(
    String content,
    String passphrase,
  ) {
    return Isolate.run(() => _decryptPayloadInIsolate((content, passphrase)));
  }

  static String _encryptPayloadInIsolate(
    (Map<String, dynamic> payload, String passphrase) args,
  ) {
    try {
      return instance.encryptPayload(args.$1, args.$2);
    } on BackupException catch (e) {
      throw BackupException(e.message);
    }
  }

  static Map<String, dynamic> _decryptPayloadInIsolate(
    (String content, String passphrase) args,
  ) {
    try {
      return instance.decryptPayload(args.$1, args.$2);
    } on BackupException catch (e) {
      throw BackupException(e.message);
    }
  }

  /// Veritabanını şifreleyip `<tempDir>/leita_yedek_YYYYMMDD_HHmm.leitabackup` dosyasına yazar.
  Future<BackupExportResult> exportToFile(
    AppDatabase db,
    String passphrase, {
    Directory? directory,
    SharedPreferences? prefs,
  }) async {
    _validatePassphrase(passphrase);

    final payload = await exportToMap(db, prefs: prefs);
    final encryptedContent = await _runEncryptIsolate(payload, passphrase);

    final targetDir = directory ?? await getTemporaryDirectory();
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }

    final timestamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final fileName = 'leita_yedek_$timestamp.leitabackup';
    final file = File(p.join(targetDir.path, fileName));
    await file.writeAsString(encryptedContent, flush: true);

    final summary = buildExportSummaryFromPayload(payload);
    return BackupExportResult(file: file, summary: summary);
  }

  // ─────────────────────────────────────────────────────────
  //  GERİ YÜKLEME (REPLACE & MERGE)
  // ─────────────────────────────────────────────────────────

  /// Şifreli yedek içeriğini çözer ve seçilen moda göre veritabanına geri yükler.
  ///
  /// Şifre çözme ve şema doğrulama başarısız olursa veritabanına hiç dokunulmaz.
  Future<BackupRestoreSummary> restoreFromContent({
    required AppDatabase db,
    required String content,
    required String passphrase,
    BackupRestoreMode mode = BackupRestoreMode.merge,
    SharedPreferences? prefs,
  }) async {
    // 1. Önce şifre çöz ve yükü doğrula (DB'ye dokunmadan)
    _validatePassphrase(passphrase);
    final payload = await _runDecryptIsolate(content, passphrase);
    _validateBackupPayload(payload);

    final accounts = _readMapList(payload, 'accounts');
    final categories = _readMapList(payload, 'categories');
    final inflows = _readMapList(payload, 'capitalInflows');
    final transactions = _readMapList(payload, 'transactions');
    final quickActions = _readMapList(payload, 'quickActions');
    final subscriptions = _readMapList(payload, 'subscriptions');
    final subMetas = _readMapList(payload, 'subscriptionMeta');
    final subPayments = _readMapList(payload, 'subscriptionPayments');
    final debts = _readMapList(payload, 'debts');
    final backupPrefs = _readPreferencesMap(payload);

    late BackupRestoreSummary summary;
    late Map<int, int> subscriptionIdMap;

    // 2. Atomik veritabanı işlemi
    await db.transaction(() async {
      await _ensureCustomTables(db);

      if (mode == BackupRestoreMode.replace) {
        final result = await _restoreReplace(
          db: db,
          accounts: accounts,
          categories: categories,
          inflows: inflows,
          transactions: transactions,
          quickActions: quickActions,
          subscriptions: subscriptions,
          subMetas: subMetas,
          subPayments: subPayments,
          debts: debts,
        );
        summary = result.summary;
        subscriptionIdMap = result.subscriptionIdMap;
      } else {
        final result = await _restoreMerge(
          db: db,
          accounts: accounts,
          categories: categories,
          inflows: inflows,
          transactions: transactions,
          quickActions: quickActions,
          subscriptions: subscriptions,
          subMetas: subMetas,
          subPayments: subPayments,
          debts: debts,
        );
        summary = result.summary;
        subscriptionIdMap = result.subscriptionIdMap;
      }
    });

    // 3. Transaction başarılı olduktan sonra güvenli tercihleri güncelle
    final resolvedPrefs = await _resolvePrefs(prefs);
    final prefsRestored = await _restorePreferences(
      prefs: resolvedPrefs,
      backupPrefs: backupPrefs,
      mode: mode,
      subscriptionIdMap: subscriptionIdMap,
    );

    return BackupRestoreSummary(
      accountsCount: summary.accountsCount,
      categoriesCount: summary.categoriesCount,
      transactionsCount: summary.transactionsCount,
      capitalInflowsCount: summary.capitalInflowsCount,
      subscriptionsCount: summary.subscriptionsCount,
      subscriptionMetasCount: summary.subscriptionMetasCount,
      subscriptionPaymentsCount: summary.subscriptionPaymentsCount,
      debtsCount: summary.debtsCount,
      quickActionsCount: summary.quickActionsCount,
      preferencesCount: prefsRestored,
    );
  }

  Future<_TxRestoreResult> _restoreReplace({
    required AppDatabase db,
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> categories,
    required List<Map<String, dynamic>> inflows,
    required List<Map<String, dynamic>> transactions,
    required List<Map<String, dynamic>> quickActions,
    required List<Map<String, dynamic>> subscriptions,
    required List<Map<String, dynamic>> subMetas,
    required List<Map<String, dynamic>> subPayments,
    required List<Map<String, dynamic>> debts,
  }) async {
    // Çocuk tablolardan ebeveyn tablolara doğru temizle
    await db.customUpdate('DELETE FROM subscription_payments');
    await db.customUpdate('DELETE FROM subscription_meta');
    await db.delete(db.transactions).go();
    await db.delete(db.quickActions).go();
    await db.delete(db.subscriptions).go();
    await db.delete(db.debts).go();
    await db.delete(db.capitalInflows).go();
    await db.delete(db.categories).go();
    await db.customUpdate('DELETE FROM accounts');

    final validCategoryIds = <int>{};
    var catCount = 0;
    for (final raw in categories) {
      final id = _asInt(raw['id']);
      final name = _asNonEmptyString(raw['name'], 'Diğer');
      final icon = _asNonEmptyString(raw['icon'], 'more_horiz');
      final colorHex = _asNonEmptyString(raw['colorHex'], '#607D8B');
      final isDefault = _asBool(raw['isDefault'], false);

      final insertedId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              id: id != null ? Value(id) : const Value.absent(),
              name: name,
              icon: icon,
              colorHex: colorHex,
              isDefault: Value(isDefault),
            ),
          );
      validCategoryIds.add(insertedId);
      catCount++;
    }

    Future<int> ensureFallbackCategoryId() async {
      if (validCategoryIds.isNotEmpty) return validCategoryIds.first;
      final createdId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              name: 'Diğer',
              icon: 'more_horiz',
              colorHex: '#607D8B',
              isDefault: const Value(true),
            ),
          );
      validCategoryIds.add(createdId);
      return createdId;
    }

    var accCount = 0;
    for (final raw in accounts) {
      final id = _asInt(raw['id']);
      final name = _asNonEmptyString(raw['name'], 'Hesap');
      final type = _asNonEmptyString(raw['type'], 'bankAccount');
      final balance = _asDouble(raw['balance'], 0.0);
      final iban = raw['iban'] as String?;
      final isActive = _asBool(raw['isActive'], true) ? 1 : 0;
      final createdAt = _asIsoDateString(raw['createdAt']);

      if (id != null) {
        await db.customInsert(
          'INSERT INTO accounts (id, name, type, balance, iban, is_active, created_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
          variables: [
            Variable.withInt(id),
            Variable.withString(name),
            Variable.withString(type),
            Variable.withReal(balance),
            iban != null ? Variable.withString(iban) : const Variable(null),
            Variable.withInt(isActive),
            Variable.withString(createdAt),
          ],
        );
      } else {
        await db.customInsert(
          'INSERT INTO accounts (name, type, balance, iban, is_active, created_at) VALUES (?, ?, ?, ?, ?, ?)',
          variables: [
            Variable.withString(name),
            Variable.withString(type),
            Variable.withReal(balance),
            iban != null ? Variable.withString(iban) : const Variable(null),
            Variable.withInt(isActive),
            Variable.withString(createdAt),
          ],
        );
      }
      accCount++;
    }

    var inflowCount = 0;
    for (final raw in inflows) {
      final id = _asInt(raw['id']);
      await db.into(db.capitalInflows).insert(
            CapitalInflowsCompanion.insert(
              id: id != null ? Value(id) : const Value.absent(),
              totalAmount: _asDouble(raw['totalAmount'], 0.0),
              remainingAmount: _asDouble(raw['remainingAmount'], 0.0),
              receivedDate: _asDateTime(raw['receivedDate']) ?? DateTime.now(),
              targetEndDate: Value(_asDateTime(raw['targetEndDate'])),
              isActive: Value(_asBool(raw['isActive'], true)),
            ),
          );
      inflowCount++;
    }

    var txCount = 0;
    for (final raw in transactions) {
      final id = _asInt(raw['id']);
      final rawCatId = _asInt(raw['categoryId']);
      final catId = (rawCatId != null && validCategoryIds.contains(rawCatId))
          ? rawCatId
          : await ensureFallbackCategoryId();

      await db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              id: id != null ? Value(id) : const Value.absent(),
              amount: _asDouble(raw['amount'], 0.0),
              categoryId: catId,
              note: Value(raw['note'] as String?),
              date: _asDateTime(raw['date']) ?? DateTime.now(),
              isIncome: Value(_asBool(raw['isIncome'], false)),
              isImpulse: Value(_asBool(raw['isImpulse'], false)),
            ),
          );
      txCount++;
    }

    var quickCount = 0;
    for (final raw in quickActions) {
      final id = _asInt(raw['id']);
      final rawCatId = _asInt(raw['categoryId']);
      final catId = (rawCatId != null && validCategoryIds.contains(rawCatId))
          ? rawCatId
          : await ensureFallbackCategoryId();

      await db.into(db.quickActions).insert(
            QuickActionsCompanion.insert(
              id: id != null ? Value(id) : const Value.absent(),
              title: _asNonEmptyString(raw['title'], 'Hızlı İşlem'),
              amount: _asDouble(raw['amount'], 0.0),
              categoryId: catId,
              sortOrder: Value(_asInt(raw['sortOrder']) ?? 0),
            ),
          );
      quickCount++;
    }

    final subIdMap = <int, int>{};
    var subCount = 0;
    for (final raw in subscriptions) {
      final id = _asInt(raw['id']);
      final rawCatId = _asInt(raw['categoryId']);
      final catId = (rawCatId != null && validCategoryIds.contains(rawCatId))
          ? rawCatId
          : await ensureFallbackCategoryId();

      final insertedId = await db.into(db.subscriptions).insert(
            SubscriptionsCompanion.insert(
              id: id != null ? Value(id) : const Value.absent(),
              name: _asNonEmptyString(raw['name'], 'Abonelik'),
              amount: _asDouble(raw['amount'], 0.0),
              paymentDay: (_asInt(raw['paymentDay']) ?? 1).clamp(1, 31),
              categoryId: catId,
              isActive: Value(_asBool(raw['isActive'], true)),
            ),
          );
      if (id != null) {
        subIdMap[id] = insertedId;
      }
      subCount++;
    }

    var subMetaCount = 0;
    for (final raw in subMetas) {
      final subId = _asInt(raw['subscriptionId']);
      if (subId == null) continue;
      final accountId = _asInt(raw['accountId']);
      final accountName = raw['accountName'] as String?;
      final emoji = raw['emoji'] as String?;
      final iconKey = raw['iconKey'] as String?;
      final colorHex = raw['colorHex'] as String?;

      await db.customInsert(
        'INSERT OR REPLACE INTO subscription_meta (subscription_id, account_id, account_name, emoji, icon_key, color_hex) VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(subId),
          accountId != null
              ? Variable.withInt(accountId)
              : const Variable(null),
          accountName != null
              ? Variable.withString(accountName)
              : const Variable(null),
          emoji != null ? Variable.withString(emoji) : const Variable(null),
          iconKey != null ? Variable.withString(iconKey) : const Variable(null),
          colorHex != null
              ? Variable.withString(colorHex)
              : const Variable(null),
        ],
      );
      subMetaCount++;
    }

    var subPaymentCount = 0;
    for (final raw in subPayments) {
      final subId = _asInt(raw['subscriptionId']);
      final year = _asInt(raw['year']);
      final month = _asInt(raw['month']);
      if (subId == null || year == null || month == null) continue;
      final accountId = _asInt(raw['accountId']);
      final amount = _asDouble(raw['amount'], 0.0);
      final paidAt = _asIsoDateString(raw['paidAt']);

      await db.customInsert(
        'INSERT OR REPLACE INTO subscription_payments (subscription_id, year, month, amount, account_id, paid_at) VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(subId),
          Variable.withInt(year),
          Variable.withInt(month),
          Variable.withReal(amount),
          accountId != null
              ? Variable.withInt(accountId)
              : const Variable(null),
          Variable.withString(paidAt),
        ],
      );
      subPaymentCount++;
    }

    var debtCount = 0;
    for (final raw in debts) {
      final id = _asInt(raw['id']);
      await db.into(db.debts).insert(
            DebtsCompanion.insert(
              id: id != null ? Value(id) : const Value.absent(),
              personName: _asNonEmptyString(raw['personName'], 'Kişi'),
              amount: _asDouble(raw['amount'], 0.0),
              isDebt: _asBool(raw['isDebt'], true),
              dueDate: Value(_asDateTime(raw['dueDate'])),
              isSettled: Value(_asBool(raw['isSettled'], false)),
            ),
          );
      debtCount++;
    }

    return _TxRestoreResult(
      summary: BackupRestoreSummary(
        accountsCount: accCount,
        categoriesCount: catCount,
        transactionsCount: txCount,
        capitalInflowsCount: inflowCount,
        subscriptionsCount: subCount,
        subscriptionMetasCount: subMetaCount,
        subscriptionPaymentsCount: subPaymentCount,
        debtsCount: debtCount,
        quickActionsCount: quickCount,
      ),
      subscriptionIdMap: subIdMap,
    );
  }

  Future<_TxRestoreResult> _restoreMerge({
    required AppDatabase db,
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> categories,
    required List<Map<String, dynamic>> inflows,
    required List<Map<String, dynamic>> transactions,
    required List<Map<String, dynamic>> quickActions,
    required List<Map<String, dynamic>> subscriptions,
    required List<Map<String, dynamic>> subMetas,
    required List<Map<String, dynamic>> subPayments,
    required List<Map<String, dynamic>> debts,
  }) async {
    // 1. Kategorileri birleştir (isme göre eşleştir)
    final existingCategories = await db.select(db.categories).get();
    final catByName = <String, int>{
      for (final c in existingCategories) normalizeKey(c.name): c.id,
    };
    final categoryIdMap = <int, int>{};

    var catCount = 0;
    for (final raw in categories) {
      final backupId = _asInt(raw['id']);
      final name = _asNonEmptyString(raw['name'], 'Diğer');
      final key = normalizeKey(name);

      int resolvedId;
      if (catByName.containsKey(key)) {
        resolvedId = catByName[key]!;
      } else {
        resolvedId = await db.into(db.categories).insert(
              CategoriesCompanion.insert(
                name: name,
                icon: _asNonEmptyString(raw['icon'], 'more_horiz'),
                colorHex: _asNonEmptyString(raw['colorHex'], '#607D8B'),
                isDefault: Value(_asBool(raw['isDefault'], false)),
              ),
            );
        catByName[key] = resolvedId;
        catCount++;
      }

      if (backupId != null) {
        categoryIdMap[backupId] = resolvedId;
      }
    }

    Future<int> resolveCategoryId(int? backupCatId) async {
      if (backupCatId != null && categoryIdMap.containsKey(backupCatId)) {
        return categoryIdMap[backupCatId]!;
      }
      final fallback = catByName['diğer'] ??
          catByName['diger'] ??
          (catByName.isNotEmpty ? catByName.values.first : null);
      if (fallback != null) return fallback;

      final createdId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              name: 'Diğer',
              icon: 'more_horiz',
              colorHex: '#607D8B',
              isDefault: const Value(true),
            ),
          );
      catByName['diğer'] = createdId;
      return createdId;
    }

    // 2. Hesapları birleştir (ad+tür veya IBAN'a göre eşleştir)
    final existingAccountRows = await db.customSelect(
      'SELECT id, name, type, balance, iban, is_active, created_at FROM accounts ORDER BY id ASC',
    ).get();
    final accountByNameType = <String, int>{};
    final accountByIban = <String, int>{};

    for (final r in existingAccountRows) {
      final id = r.data['id'] as int;
      final name = r.data['name'] as String;
      final type = r.data['type'] as String;
      final iban = r.data['iban'] as String?;
      final isActive = (r.data['is_active'] as int? ?? 1) == 1;
      if (isActive) {
        accountByNameType[buildAccountSignature(name, type)] = id;
        final normalizedIban = normalizeIban(iban);
        if (normalizedIban.isNotEmpty) {
          accountByIban[normalizedIban] = id;
        }
      }
    }

    final accountIdMap = <int, int>{};
    var accCount = 0;
    for (final raw in accounts) {
      final backupId = _asInt(raw['id']);
      final name = _asNonEmptyString(raw['name'], 'Hesap');
      final type = _asNonEmptyString(raw['type'], 'bankAccount');
      final balance = _asDouble(raw['balance'], 0.0);
      final iban = raw['iban'] as String?;
      final isActive = _asBool(raw['isActive'], true);
      final createdAt = _asIsoDateString(raw['createdAt']);

      final sig = buildAccountSignature(name, type);
      final normIban = normalizeIban(iban);

      int? existingId;
      if (isActive) {
        if (normIban.isNotEmpty && accountByIban.containsKey(normIban)) {
          existingId = accountByIban[normIban];
        } else if (accountByNameType.containsKey(sig)) {
          existingId = accountByNameType[sig];
        }
      }

      if (existingId != null) {
        if (backupId != null) {
          accountIdMap[backupId] = existingId;
        }
        continue;
      }

      final insertedId = await db.customInsert(
        'INSERT INTO accounts (name, type, balance, iban, is_active, created_at) VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withString(name),
          Variable.withString(type),
          Variable.withReal(balance),
          iban != null ? Variable.withString(iban) : const Variable(null),
          Variable.withInt(isActive ? 1 : 0),
          Variable.withString(createdAt),
        ],
      );
      if (isActive) {
        accountByNameType[sig] = insertedId;
        if (normIban.isNotEmpty) {
          accountByIban[normIban] = insertedId;
        }
      }
      if (backupId != null) {
        accountIdMap[backupId] = insertedId;
      }
      accCount++;
    }

    // 3. Sermaye girişlerini birleştir
    final existingInflows = await db.select(db.capitalInflows).get();
    final inflowSignatures = <String>{
      for (final c in existingInflows)
        buildCapitalInflowSignature(
          totalAmount: c.totalAmount,
          remainingAmount: c.remainingAmount,
          receivedDate: c.receivedDate,
        ),
    };
    var hasActiveInflow = existingInflows.any((c) => c.isActive);

    var inflowCount = 0;
    for (final raw in inflows) {
      final totalAmount = _asDouble(raw['totalAmount'], 0.0);
      final remainingAmount = _asDouble(raw['remainingAmount'], 0.0);
      final receivedDate = _asDateTime(raw['receivedDate']) ?? DateTime.now();
      final targetEndDate = _asDateTime(raw['targetEndDate']);
      final backupIsActive = _asBool(raw['isActive'], true);

      final sig = buildCapitalInflowSignature(
        totalAmount: totalAmount,
        remainingAmount: remainingAmount,
        receivedDate: receivedDate,
      );
      if (inflowSignatures.contains(sig)) continue;

      final effectiveActive = backupIsActive && !hasActiveInflow;
      if (effectiveActive) hasActiveInflow = true;

      await db.into(db.capitalInflows).insert(
            CapitalInflowsCompanion.insert(
              totalAmount: totalAmount,
              remainingAmount: remainingAmount,
              receivedDate: receivedDate,
              targetEndDate: Value(targetEndDate),
              isActive: Value(effectiveActive),
            ),
          );
      inflowSignatures.add(sig);
      inflowCount++;
    }

    // 4. İşlemleri birleştir (tutar + kategori + tarih + not + yön imzası ile)
    final existingTxs = await db.select(db.transactions).get();
    final txSignatures = <String>{
      for (final t in existingTxs)
        buildTransactionSignature(
          amount: t.amount,
          categoryId: t.categoryId,
          date: t.date,
          note: t.note,
          isIncome: t.isIncome,
          isImpulse: t.isImpulse,
        ),
    };

    var txCount = 0;
    for (final raw in transactions) {
      final amount = _asDouble(raw['amount'], 0.0);
      final catId = await resolveCategoryId(_asInt(raw['categoryId']));
      final note = raw['note'] as String?;
      final date = _asDateTime(raw['date']) ?? DateTime.now();
      final isIncome = _asBool(raw['isIncome'], false);
      final isImpulse = _asBool(raw['isImpulse'], false);

      final sig = buildTransactionSignature(
        amount: amount,
        categoryId: catId,
        date: date,
        note: note,
        isIncome: isIncome,
        isImpulse: isImpulse,
      );
      if (txSignatures.contains(sig)) continue;

      await db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              amount: amount,
              categoryId: catId,
              note: Value(note),
              date: date,
              isIncome: Value(isIncome),
              isImpulse: Value(isImpulse),
            ),
          );
      txSignatures.add(sig);
      txCount++;
    }

    // 5. Hızlı aksiyonları birleştir (başlığa göre)
    final existingQuick = await db.select(db.quickActions).get();
    final quickTitles = <String>{
      for (final q in existingQuick) normalizeKey(q.title),
    };

    var quickCount = 0;
    for (final raw in quickActions) {
      final title = _asNonEmptyString(raw['title'], 'Hızlı İşlem');
      final key = normalizeKey(title);
      if (quickTitles.contains(key)) continue;

      final catId = await resolveCategoryId(_asInt(raw['categoryId']));
      await db.into(db.quickActions).insert(
            QuickActionsCompanion.insert(
              title: title,
              amount: _asDouble(raw['amount'], 0.0),
              categoryId: catId,
              sortOrder: Value(_asInt(raw['sortOrder']) ?? 0),
            ),
          );
      quickTitles.add(key);
      quickCount++;
    }

    // 6. Abonelikleri birleştir (ad + aktiflik veya ad+tutar+gün ile)
    final existingSubs = await db.select(db.subscriptions).get();
    final subByName = <String, int>{
      for (final s in existingSubs)
        if (s.isActive) normalizeKey(s.name): s.id,
    };
    final subByExactSig = <String, int>{
      for (final s in existingSubs)
        buildSubscriptionSignature(
          name: s.name,
          amount: s.amount,
          paymentDay: s.paymentDay,
          isActive: s.isActive,
        ): s.id,
    };

    final subIdMap = <int, int>{};
    var subCount = 0;
    for (final raw in subscriptions) {
      final backupId = _asInt(raw['id']);
      final name = _asNonEmptyString(raw['name'], 'Abonelik');
      final amount = _asDouble(raw['amount'], 0.0);
      final paymentDay = (_asInt(raw['paymentDay']) ?? 1).clamp(1, 31);
      final isActive = _asBool(raw['isActive'], true);

      final exactSig = buildSubscriptionSignature(
        name: name,
        amount: amount,
        paymentDay: paymentDay,
        isActive: isActive,
      );
      final nameKey = normalizeKey(name);

      int? matchedId = subByExactSig[exactSig];
      if (matchedId == null && isActive) {
        matchedId = subByName[nameKey];
      }

      if (matchedId != null) {
        if (backupId != null) {
          subIdMap[backupId] = matchedId;
        }
        continue;
      }

      final catId = await resolveCategoryId(_asInt(raw['categoryId']));
      final insertedId = await db.into(db.subscriptions).insert(
            SubscriptionsCompanion.insert(
              name: name,
              amount: amount,
              paymentDay: paymentDay,
              categoryId: catId,
              isActive: Value(isActive),
            ),
          );
      subByExactSig[exactSig] = insertedId;
      if (isActive) {
        subByName[nameKey] = insertedId;
      }
      if (backupId != null) {
        subIdMap[backupId] = insertedId;
      }
      subCount++;
    }

    // 7. subscription_meta birleştir
    final existingMetaRows = await db.customSelect(
      'SELECT subscription_id FROM subscription_meta',
    ).get();
    final existingMetaSubIds = existingMetaRows
        .map((r) => r.data['subscription_id'] as int)
        .toSet();

    var subMetaCount = 0;
    for (final raw in subMetas) {
      final backupSubId = _asInt(raw['subscriptionId']);
      if (backupSubId == null) continue;
      final targetSubId = subIdMap[backupSubId];
      if (targetSubId == null || existingMetaSubIds.contains(targetSubId)) {
        continue;
      }

      final backupAccountId = _asInt(raw['accountId']);
      final resolvedAccountId = _remapOptionalAccountId(
        backupAccountId,
        accountIdMap,
      );
      final accountName = raw['accountName'] as String?;
      final emoji = raw['emoji'] as String?;
      final iconKey = raw['iconKey'] as String?;
      final colorHex = raw['colorHex'] as String?;

      await db.customInsert(
        'INSERT INTO subscription_meta (subscription_id, account_id, account_name, emoji, icon_key, color_hex) VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(targetSubId),
          resolvedAccountId != null
              ? Variable.withInt(resolvedAccountId)
              : const Variable(null),
          accountName != null
              ? Variable.withString(accountName)
              : const Variable(null),
          emoji != null ? Variable.withString(emoji) : const Variable(null),
          iconKey != null ? Variable.withString(iconKey) : const Variable(null),
          colorHex != null
              ? Variable.withString(colorHex)
              : const Variable(null),
        ],
      );
      existingMetaSubIds.add(targetSubId);
      subMetaCount++;
    }

    // 8. subscription_payments birleştir (PK: subscription_id, year, month)
    final existingPaymentRows = await db.customSelect(
      'SELECT subscription_id, year, month FROM subscription_payments',
    ).get();
    final existingPaymentKeys = <String>{
      for (final r in existingPaymentRows)
        '${r.data['subscription_id']}|${r.data['year']}|${r.data['month']}',
    };

    var subPaymentCount = 0;
    for (final raw in subPayments) {
      final backupSubId = _asInt(raw['subscriptionId']);
      final year = _asInt(raw['year']);
      final month = _asInt(raw['month']);
      if (backupSubId == null || year == null || month == null) continue;

      final targetSubId = subIdMap[backupSubId];
      if (targetSubId == null) continue;

      final pk = '$targetSubId|$year|$month';
      if (existingPaymentKeys.contains(pk)) continue;

      final backupAccountId = _asInt(raw['accountId']);
      final resolvedAccountId = _remapOptionalAccountId(
        backupAccountId,
        accountIdMap,
      );
      final amount = _asDouble(raw['amount'], 0.0);
      final paidAt = _asIsoDateString(raw['paidAt']);

      await db.customInsert(
        'INSERT INTO subscription_payments (subscription_id, year, month, amount, account_id, paid_at) VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(targetSubId),
          Variable.withInt(year),
          Variable.withInt(month),
          Variable.withReal(amount),
          resolvedAccountId != null
              ? Variable.withInt(resolvedAccountId)
              : const Variable(null),
          Variable.withString(paidAt),
        ],
      );
      existingPaymentKeys.add(pk);
      subPaymentCount++;
    }

    // 9. Borç ve alacakları birleştir
    final existingDebts = await db.select(db.debts).get();
    final debtSignatures = <String>{
      for (final d in existingDebts)
        buildDebtSignature(
          personName: d.personName,
          amount: d.amount,
          isDebt: d.isDebt,
          dueDate: d.dueDate,
        ),
    };

    var debtCount = 0;
    for (final raw in debts) {
      final personName = _asNonEmptyString(raw['personName'], 'Kişi');
      final amount = _asDouble(raw['amount'], 0.0);
      final isDebt = _asBool(raw['isDebt'], true);
      final dueDate = _asDateTime(raw['dueDate']);
      final isSettled = _asBool(raw['isSettled'], false);

      final sig = buildDebtSignature(
        personName: personName,
        amount: amount,
        isDebt: isDebt,
        dueDate: dueDate,
      );
      if (debtSignatures.contains(sig)) continue;

      await db.into(db.debts).insert(
            DebtsCompanion.insert(
              personName: personName,
              amount: amount,
              isDebt: isDebt,
              dueDate: Value(dueDate),
              isSettled: Value(isSettled),
            ),
          );
      debtSignatures.add(sig);
      debtCount++;
    }

    return _TxRestoreResult(
      summary: BackupRestoreSummary(
        accountsCount: accCount,
        categoriesCount: catCount,
        transactionsCount: txCount,
        capitalInflowsCount: inflowCount,
        subscriptionsCount: subCount,
        subscriptionMetasCount: subMetaCount,
        subscriptionPaymentsCount: subPaymentCount,
        debtsCount: debtCount,
        quickActionsCount: quickCount,
      ),
      subscriptionIdMap: subIdMap,
    );
  }

  int? _remapOptionalAccountId(int? backupAccountId, Map<int, int> map) {
    if (backupAccountId == null || backupAccountId == 0) return backupAccountId;
    return map[backupAccountId] ?? backupAccountId;
  }

  // ─────────────────────────────────────────────────────────
  //  SHARED PREFERENCES YARDIMCILARI
  // ─────────────────────────────────────────────────────────

  Map<String, dynamic> _readSafePreferences(SharedPreferences? prefs) {
    if (prefs == null) return <String, dynamic>{};

    final out = <String, dynamic>{};
    final dailyLimit = prefs.getDouble(prefDailyLimit);
    if (dailyLimit != null) out[prefDailyLimit] = dailyLimit;

    final monthlyLimit = prefs.getDouble(prefMonthlyLimit);
    if (monthlyLimit != null) out[prefMonthlyLimit] = monthlyLimit;

    final disabledIds = prefs.getStringList(prefDisabledSubReminders);
    if (disabledIds != null) out[prefDisabledSubReminders] = disabledIds;

    final themeMode = prefs.getString(prefThemeMode);
    if (themeMode != null) out[prefThemeMode] = themeMode;

    final lang = prefs.getString(prefLanguage);
    if (lang != null) out[prefLanguage] = lang;

    final categoryBudgets = prefs.getString(prefCategoryBudgets);
    if (categoryBudgets != null) out[prefCategoryBudgets] = categoryBudgets;

    return out;
  }

  Future<int> _restorePreferences({
    required SharedPreferences? prefs,
    required Map<String, dynamic> backupPrefs,
    required BackupRestoreMode mode,
    required Map<int, int> subscriptionIdMap,
  }) async {
    if (prefs == null || backupPrefs.isEmpty) return 0;

    var restored = 0;

    Future<void> setDoublePref(String key) async {
      final raw = backupPrefs[key];
      if (raw is! num) return;
      if (mode == BackupRestoreMode.replace || !prefs.containsKey(key)) {
        await prefs.setDouble(key, raw.toDouble());
        restored++;
      }
    }

    Future<void> setStringPref(String key) async {
      final raw = backupPrefs[key];
      if (raw is! String || raw.isEmpty) return;
      if (mode == BackupRestoreMode.replace || !prefs.containsKey(key)) {
        await prefs.setString(key, raw);
        restored++;
      }
    }

    await setDoublePref(prefDailyLimit);
    await setDoublePref(prefMonthlyLimit);
    await setStringPref(prefThemeMode);
    await setStringPref(prefLanguage);
    await setStringPref(prefCategoryBudgets);

    final rawDisabled = backupPrefs[prefDisabledSubReminders];
    if (rawDisabled is List) {
      final backupIds = rawDisabled.whereType<String>().toList();
      final remapped = remapDisabledReminderIds(backupIds, subscriptionIdMap);
      if (mode == BackupRestoreMode.replace) {
        await prefs.setStringList(prefDisabledSubReminders, remapped);
        restored++;
      } else {
        final existing = prefs.getStringList(prefDisabledSubReminders) ?? [];
        final merged = mergeDisabledReminderIds(existing, remapped);
        await prefs.setStringList(prefDisabledSubReminders, merged);
        restored++;
      }
    }

    return restored;
  }

  // ─────────────────────────────────────────────────────────
  //  SAF SERİLEŞTİRME & TEKİLLEŞTİRME YARDIMCILARI
  // ─────────────────────────────────────────────────────────

  static Map<String, dynamic> serializeAccountRow(QueryRow row) {
    return <String, dynamic>{
      'id': row.data['id'] as int,
      'name': row.data['name'] as String,
      'type': row.data['type'] as String,
      'balance': (row.data['balance'] as num).toDouble(),
      'iban': row.data['iban'] as String?,
      'isActive': (row.data['is_active'] as int? ?? 1) == 1,
      'createdAt': row.data['created_at'] as String,
    };
  }

  static Map<String, dynamic> serializeCategory(Category c) {
    return <String, dynamic>{
      'id': c.id,
      'name': c.name,
      'icon': c.icon,
      'colorHex': c.colorHex,
      'isDefault': c.isDefault,
    };
  }

  static Map<String, dynamic> serializeCapitalInflow(CapitalInflow c) {
    return <String, dynamic>{
      'id': c.id,
      'totalAmount': c.totalAmount,
      'remainingAmount': c.remainingAmount,
      'receivedDate': c.receivedDate.toIso8601String(),
      'targetEndDate': c.targetEndDate?.toIso8601String(),
      'isActive': c.isActive,
    };
  }

  static Map<String, dynamic> serializeTransaction(Transaction t) {
    return <String, dynamic>{
      'id': t.id,
      'amount': t.amount,
      'categoryId': t.categoryId,
      'note': t.note,
      'date': t.date.toIso8601String(),
      'isIncome': t.isIncome,
      'isImpulse': t.isImpulse,
    };
  }

  static Map<String, dynamic> serializeQuickAction(QuickAction q) {
    return <String, dynamic>{
      'id': q.id,
      'title': q.title,
      'amount': q.amount,
      'categoryId': q.categoryId,
      'sortOrder': q.sortOrder,
    };
  }

  static Map<String, dynamic> serializeSubscription(Subscription s) {
    return <String, dynamic>{
      'id': s.id,
      'name': s.name,
      'amount': s.amount,
      'paymentDay': s.paymentDay,
      'categoryId': s.categoryId,
      'isActive': s.isActive,
    };
  }

  static Map<String, dynamic> serializeSubscriptionMetaRow(QueryRow row) {
    return <String, dynamic>{
      'subscriptionId': row.data['subscription_id'] as int,
      'accountId': row.data['account_id'] as int?,
      'accountName': row.data['account_name'] as String?,
      'emoji': row.data['emoji'] as String?,
      'iconKey': row.data['icon_key'] as String?,
      'colorHex': row.data['color_hex'] as String?,
    };
  }

  static Map<String, dynamic> serializeSubscriptionPaymentRow(QueryRow row) {
    return <String, dynamic>{
      'subscriptionId': row.data['subscription_id'] as int,
      'year': row.data['year'] as int,
      'month': row.data['month'] as int,
      'amount': (row.data['amount'] as num).toDouble(),
      'accountId': row.data['account_id'] as int?,
      'paidAt': row.data['paid_at'] as String,
    };
  }

  static Map<String, dynamic> serializeDebt(Debt d) {
    return <String, dynamic>{
      'id': d.id,
      'personName': d.personName,
      'amount': d.amount,
      'isDebt': d.isDebt,
      'dueDate': d.dueDate?.toIso8601String(),
      'isSettled': d.isSettled,
    };
  }

  static BackupExportSummary buildExportSummaryFromPayload(
    Map<String, dynamic> payload,
  ) {
    int countOf(String key) {
      final list = payload[key];
      return list is List ? list.length : 0;
    }

    return BackupExportSummary(
      accountsCount: countOf('accounts'),
      categoriesCount: countOf('categories'),
      transactionsCount: countOf('transactions'),
      capitalInflowsCount: countOf('capitalInflows'),
      subscriptionsCount: countOf('subscriptions'),
      subscriptionMetasCount: countOf('subscriptionMeta'),
      subscriptionPaymentsCount: countOf('subscriptionPayments'),
      debtsCount: countOf('debts'),
      quickActionsCount: countOf('quickActions'),
    );
  }

  @visibleForTesting
  static String normalizeKey(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  @visibleForTesting
  static String normalizeIban(String? iban) {
    if (iban == null) return '';
    return iban.replaceAll(RegExp(r'\s+'), '').toUpperCase();
  }

  @visibleForTesting
  static String buildAccountSignature(String name, String type) {
    return '${normalizeKey(name)}|${normalizeKey(type)}';
  }

  @visibleForTesting
  static String buildCapitalInflowSignature({
    required double totalAmount,
    required double remainingAmount,
    required DateTime receivedDate,
  }) {
    final epochSeconds = receivedDate.toUtc().millisecondsSinceEpoch ~/ 1000;
    return '${totalAmount.toStringAsFixed(2)}|'
        '${remainingAmount.toStringAsFixed(2)}|'
        '$epochSeconds';
  }

  @visibleForTesting
  static String buildTransactionSignature({
    required double amount,
    required int categoryId,
    required DateTime date,
    required String? note,
    required bool isIncome,
    required bool isImpulse,
  }) {
    final normNote = normalizeKey(note ?? '');
    final epochSeconds = date.toUtc().millisecondsSinceEpoch ~/ 1000;
    return '${amount.toStringAsFixed(2)}|$categoryId|'
        '$epochSeconds|$normNote|$isIncome|$isImpulse';
  }

  @visibleForTesting
  static String buildSubscriptionSignature({
    required String name,
    required double amount,
    required int paymentDay,
    required bool isActive,
  }) {
    return '${normalizeKey(name)}|${amount.toStringAsFixed(2)}|$paymentDay|$isActive';
  }

  @visibleForTesting
  static String buildDebtSignature({
    required String personName,
    required double amount,
    required bool isDebt,
    required DateTime? dueDate,
  }) {
    final dueKey = dueDate != null
        ? (dueDate.toUtc().millisecondsSinceEpoch ~/ 1000).toString()
        : '';
    return '${normalizeKey(personName)}|${amount.toStringAsFixed(2)}|$isDebt|$dueKey';
  }

  @visibleForTesting
  static List<String> remapDisabledReminderIds(
    List<String> backupIds,
    Map<int, int> subscriptionIdMap,
  ) {
    final seen = <String>{};
    final result = <String>[];
    for (final rawId in backupIds) {
      final parsed = int.tryParse(rawId.trim());
      final mapped = (parsed != null && subscriptionIdMap.containsKey(parsed))
          ? subscriptionIdMap[parsed]!.toString()
          : rawId.trim();
      if (mapped.isNotEmpty && seen.add(mapped)) {
        result.add(mapped);
      }
    }
    return result;
  }

  @visibleForTesting
  static List<String> mergeDisabledReminderIds(
    List<String> existing,
    List<String> incoming,
  ) {
    final merged = <String>{...existing, ...incoming};
    final sorted = merged.toList()..sort();
    return sorted;
  }

  // ─────────────────────────────────────────────────────────
  //  DOĞRULAMA & TİP DÖNÜŞÜM YARDIMCILARI
  // ─────────────────────────────────────────────────────────

  void _validateBackupPayload(Map<String, dynamic> payload) {
    final hasKnownKey = _knownPayloadKeys.any(payload.containsKey);
    if (!hasKnownKey) {
      throw const BackupException(
        'Yedek dosyası geçerli Leita cüzdan verisi içermiyor.',
      );
    }

    for (final key in const [
      'accounts',
      'categories',
      'transactions',
      'capitalInflows',
      'subscriptions',
      'subscriptionMeta',
      'subscriptionPayments',
      'debts',
      'quickActions',
    ]) {
      final val = payload[key];
      if (val == null) continue;
      if (val is! List) {
        throw BackupException('Yedek dosyasında "$key" listesi geçersiz.');
      }
      for (final item in val) {
        if (item is! Map) {
          throw BackupException(
            'Yedek dosyasında "$key" öğelerinden biri geçersiz.',
          );
        }
      }
    }
  }

  List<Map<String, dynamic>> _readMapList(
    Map<String, dynamic> payload,
    String key,
  ) {
    final val = payload[key];
    if (val is! List) return const <Map<String, dynamic>>[];
    return val
        .whereType<Map>()
        .map((m) => Map<String, dynamic>.from(m))
        .toList();
  }

  Map<String, dynamic> _readPreferencesMap(Map<String, dynamic> payload) {
    final val = payload['preferences'];
    if (val is Map) return Map<String, dynamic>.from(val);
    return const <String, dynamic>{};
  }

  int? _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  double _asDouble(dynamic value, double fallback) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  bool _asBool(dynamic value, bool fallback) {
    if (value is bool) return value;
    if (value is int) return value != 0;
    return fallback;
  }

  String _asNonEmptyString(dynamic value, String fallback) {
    if (value is String && value.trim().isNotEmpty) return value;
    return fallback;
  }

  DateTime? _asDateTime(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  String _asIsoDateString(dynamic value) {
    if (value is String && DateTime.tryParse(value) != null) {
      return value;
    }
    return DateTime.now().toIso8601String();
  }
}

class _TxRestoreResult {
  final BackupRestoreSummary summary;
  final Map<int, int> subscriptionIdMap;

  const _TxRestoreResult({
    required this.summary,
    required this.subscriptionIdMap,
  });
}
