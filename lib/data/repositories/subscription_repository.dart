import 'package:drift/drift.dart';
import '../database/app_database.dart';

class SubscriptionMeta {
  final int subscriptionId;
  final int? accountId;
  final String? accountName;
  final String emoji;
  final String? iconKey;
  final String? colorHex;

  const SubscriptionMeta({
    required this.subscriptionId,
    this.accountId,
    this.accountName,
    this.emoji = '📄',
    this.iconKey,
    this.colorHex,
  });
}

class SubscriptionPaymentRecord {
  final int subscriptionId;
  final int year;
  final int month;
  final double amount;
  final int? accountId;
  final DateTime paidAt;

  const SubscriptionPaymentRecord({
    required this.subscriptionId,
    required this.year,
    required this.month,
    required this.amount,
    this.accountId,
    required this.paidAt,
  });
}

class SubscriptionRepository {
  final AppDatabase db;
  bool _tablesEnsured = false;

  SubscriptionRepository(this.db);

  Future<void> _ensureTables() async {
    if (_tablesEnsured) return;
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
    try {
      await db.customStatement(
        'ALTER TABLE subscription_meta ADD COLUMN icon_key TEXT',
      );
    } catch (_) {}
    try {
      await db.customStatement(
        'ALTER TABLE subscription_meta ADD COLUMN color_hex TEXT',
      );
    } catch (_) {}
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
    _tablesEnsured = true;
  }

  /// Kategori ID -> Ad eşlemesini döner
  Future<Map<int, String>> getCategoryNamesById() async {
    final cats = await db.select(db.categories).get();
    return {for (final c in cats) c.id: c.name};
  }

  /// Tüm aktif abonelikleri veritabanından çeker
  Future<List<Subscription>> getAllSubscriptions() async {
    await _ensureTables();
    return (db.select(db.subscriptions)
          ..where((tbl) => tbl.isActive.equals(true)))
        .get();
  }

  /// Abonelik meta verilerini getirir (hesap, emoji, ikon ve renk)
  Future<Map<int, SubscriptionMeta>> getAllSubscriptionMetas() async {
    await _ensureTables();
    final rows = await db.customSelect(
      'SELECT subscription_id, account_id, account_name, emoji, icon_key, color_hex FROM subscription_meta',
    ).get();

    final map = <int, SubscriptionMeta>{};
    for (final r in rows) {
      final subId = r.data['subscription_id'] as int;
      final rawIconKey = (r.data['icon_key'] as String?)?.trim();
      final rawColorHex = (r.data['color_hex'] as String?)?.trim();
      map[subId] = SubscriptionMeta(
        subscriptionId: subId,
        accountId: r.data['account_id'] as int?,
        accountName: r.data['account_name'] as String?,
        emoji: r.data['emoji'] as String? ?? '📄',
        iconKey: (rawIconKey != null && rawIconKey.isNotEmpty)
            ? rawIconKey
            : null,
        colorHex: (rawColorHex != null && rawColorHex.isNotEmpty)
            ? rawColorHex
            : null,
      );
    }
    return map;
  }

  /// Belirli ay için ödenmiş abonelik ID'lerini döner
  Future<Set<int>> getPaidSubscriptionIdsForMonth(int year, int month) async {
    await _ensureTables();
    final rows = await db.customSelect(
      'SELECT subscription_id FROM subscription_payments WHERE year = ? AND month = ?',
      variables: [Variable.withInt(year), Variable.withInt(month)],
    ).get();

    return rows.map((r) => r.data['subscription_id'] as int).toSet();
  }

  /// Yeni abonelik ekler (opsiyonel hesap, emoji, ikon ve renk ile)
  Future<Subscription> addSubscription({
    required String name,
    required double amount,
    required int paymentDay,
    required String categoryName,
    int? accountId,
    String? accountName,
    String? emoji,
    String? iconKey,
    String? colorHex,
  }) async {
    await _ensureTables();
    final cats = await db.select(db.categories).get();
    final cat = cats.where((c) => c.name == categoryName).firstOrNull ??
        cats.where((c) => c.name == 'Fatura').firstOrNull;
    final categoryId = cat?.id ?? (cats.isNotEmpty ? cats.first.id : 1);

    final id = await db.into(db.subscriptions).insert(
          SubscriptionsCompanion.insert(
            name: name,
            amount: amount,
            paymentDay: paymentDay,
            categoryId: categoryId,
            isActive: const Value(true),
          ),
        );

    // Meta kaydet
    await db.customInsert(
      'INSERT OR REPLACE INTO subscription_meta (subscription_id, account_id, account_name, emoji, icon_key, color_hex) VALUES (?, ?, ?, ?, ?, ?)',
      variables: [
        Variable.withInt(id),
        Variable.withInt(accountId ?? 0),
        Variable.withString(accountName ?? ''),
        Variable.withString(emoji ?? '📄'),
        Variable.withString(iconKey ?? ''),
        Variable.withString(colorHex ?? ''),
      ],
    );

    return (await (db.select(db.subscriptions)
          ..where((tbl) => tbl.id.equals(id)))
        .getSingle());
  }

  /// Abonelik verilerini veritabanında günceller
  Future<void> updateSubscription({
    required int id,
    required String name,
    required double amount,
    required int paymentDay,
    required String categoryName,
    int? accountId,
    String? accountName,
    String? emoji,
    String? iconKey,
    String? colorHex,
  }) async {
    await _ensureTables();
    final cats = await db.select(db.categories).get();
    final cat = cats.where((c) => c.name == categoryName).firstOrNull ??
        cats.where((c) => c.name == 'Fatura').firstOrNull;
    final categoryId = cat?.id ?? (cats.isNotEmpty ? cats.first.id : 1);

    await (db.update(db.subscriptions)..where((tbl) => tbl.id.equals(id)))
        .write(
      SubscriptionsCompanion(
        name: Value(name),
        amount: Value(amount),
        paymentDay: Value(paymentDay),
        categoryId: Value(categoryId),
      ),
    );

    if (accountId != null ||
        accountName != null ||
        emoji != null ||
        iconKey != null ||
        colorHex != null) {
      await db.customInsert(
        'INSERT OR REPLACE INTO subscription_meta (subscription_id, account_id, account_name, emoji, icon_key, color_hex) VALUES (?, ?, ?, ?, ?, ?)',
        variables: [
          Variable.withInt(id),
          Variable.withInt(accountId ?? 0),
          Variable.withString(accountName ?? ''),
          Variable.withString(emoji ?? '📄'),
          Variable.withString(iconKey ?? ''),
          Variable.withString(colorHex ?? ''),
        ],
      );
    }
  }

  /// Aboneliği siler / pasife alır
  Future<void> deleteSubscription(int id) async {
    await _ensureTables();
    await (db.update(db.subscriptions)..where((tbl) => tbl.id.equals(id)))
        .write(const SubscriptionsCompanion(isActive: Value(false)));
  }

  /// Aboneliği bu ay için ödendi olarak kaydeder (Zaten ödenmişse false döner - mükerrer engeli)
  Future<bool> recordPayment({
    required int subscriptionId,
    required int year,
    required int month,
    required double amount,
    int? accountId,
  }) async {
    await _ensureTables();
    // Önce zaten ödenmiş mi kontrol et
    final existing = await db.customSelect(
      'SELECT subscription_id FROM subscription_payments WHERE subscription_id = ? AND year = ? AND month = ?',
      variables: [
        Variable.withInt(subscriptionId),
        Variable.withInt(year),
        Variable.withInt(month),
      ],
    ).get();

    if (existing.isNotEmpty) {
      return false; // Zaten ödenmiş, mükerrer çekim engellendi!
    }

    final now = DateTime.now().toIso8601String();
    await db.customInsert(
      'INSERT INTO subscription_payments (subscription_id, year, month, amount, account_id, paid_at) VALUES (?, ?, ?, ?, ?, ?)',
      variables: [
        Variable.withInt(subscriptionId),
        Variable.withInt(year),
        Variable.withInt(month),
        Variable.withReal(amount),
        Variable.withInt(accountId ?? 0),
        Variable.withString(now),
      ],
    );
    return true;
  }

  /// Abonelik ödemesini geri alır (Ödenmedi yapar ve iade için kayıt bilgilerini döner)
  Future<SubscriptionPaymentRecord?> revertPayment({
    required int subscriptionId,
    required int year,
    required int month,
  }) async {
    await _ensureTables();
    final rows = await db.customSelect(
      'SELECT subscription_id, year, month, amount, account_id, paid_at FROM subscription_payments WHERE subscription_id = ? AND year = ? AND month = ?',
      variables: [
        Variable.withInt(subscriptionId),
        Variable.withInt(year),
        Variable.withInt(month),
      ],
    ).get();

    if (rows.isEmpty) return null;

    final data = rows.first.data;
    final record = SubscriptionPaymentRecord(
      subscriptionId: data['subscription_id'] as int,
      year: data['year'] as int,
      month: data['month'] as int,
      amount: (data['amount'] as num).toDouble(),
      accountId: () {
        final acc = data['account_id'] as int?;
        return (acc != null && acc != 0) ? acc : null;
      }(),
      paidAt: DateTime.tryParse(data['paid_at'] as String) ?? DateTime.now(),
    );

    await db.customUpdate(
      'DELETE FROM subscription_payments WHERE subscription_id = ? AND year = ? AND month = ?',
      variables: [
        Variable.withInt(subscriptionId),
        Variable.withInt(year),
        Variable.withInt(month),
      ],
    );

    return record;
  }
}
