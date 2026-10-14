import 'package:flutter/material.dart';
import 'package:drift/drift.dart';
import '../database/app_database.dart';

/// Cüzdandaki hesap türleri
enum AccountType {
  bankAccount('Banka Hesabı', Icons.account_balance_outlined),
  creditCard('Kredi Kartı', Icons.credit_card_outlined),
  cash('Nakit Cüzdan', Icons.payments_outlined),
  investment('Yatırım Hesabı', Icons.trending_up_outlined);

  final String label;
  final IconData icon;
  const AccountType(this.label, this.icon);

  static AccountType fromString(String val) {
    for (final t in AccountType.values) {
      if (t.label.toLowerCase() == val.toLowerCase() ||
          t.name.toLowerCase() == val.toLowerCase()) {
        return t;
      }
    }
    return AccountType.bankAccount;
  }
}

/// Hesap Veri Modeli
class AccountItem {
  final int id;
  final String name;
  final String type;
  final double balance;
  final String? iban;
  final bool isActive;
  final DateTime createdAt;

  const AccountItem({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    this.iban,
    this.isActive = true,
    required this.createdAt,
  });

  AccountType get accountType => AccountType.fromString(type);
  IconData get icon => accountType.icon;

  AccountItem copyWith({
    int? id,
    String? name,
    String? type,
    double? balance,
    String? iban,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return AccountItem(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      iban: iban ?? this.iban,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory AccountItem.fromRow(Map<String, dynamic> row) {
    return AccountItem(
      id: row['id'] as int,
      name: row['name'] as String,
      type: row['type'] as String,
      balance: (row['balance'] as num).toDouble(),
      iban: row['iban'] as String?,
      isActive: (row['is_active'] as int? ?? 1) == 1,
      createdAt: row['created_at'] != null
          ? DateTime.tryParse(row['created_at'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

/// Hesap CRUD ve Yerel Depolama (SQLite)
class AccountRepository {
  final AppDatabase db;
  bool _initialized = false;

  AccountRepository(this.db);

  Future<void> _ensureTable() async {
    if (_initialized) return;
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
    _initialized = true;
  }

  /// Tüm aktif hesapları getirir
  Future<List<AccountItem>> getAllAccounts() async {
    await _ensureTable();
    final rows = await db.customSelect(
      'SELECT id, name, type, balance, iban, is_active, created_at FROM accounts WHERE is_active = 1 ORDER BY id ASC',
    ).get();

    return rows.map((r) => AccountItem.fromRow(r.data)).toList();
  }

  /// Yeni hesap ekler
  Future<AccountItem> insertAccount({
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) async {
    await _ensureTable();
    final now = DateTime.now().toIso8601String();
    final id = await db.customInsert(
      'INSERT INTO accounts (name, type, balance, iban, is_active, created_at) VALUES (?, ?, ?, ?, 1, ?)',
      variables: [
        Variable.withString(name),
        Variable.withString(type),
        Variable.withReal(balance),
        Variable.withString(iban ?? ''),
        Variable.withString(now),
      ],
    );

    return AccountItem(
      id: id,
      name: name,
      type: type,
      balance: balance,
      iban: iban,
      isActive: true,
      createdAt: DateTime.now(),
    );
  }

  /// Var olan hesabı günceller
  Future<void> updateAccount({
    required int id,
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) async {
    await _ensureTable();
    await db.customUpdate(
      'UPDATE accounts SET name = ?, type = ?, balance = ?, iban = ? WHERE id = ?',
      variables: [
        Variable.withString(name),
        Variable.withString(type),
        Variable.withReal(balance),
        Variable.withString(iban ?? ''),
        Variable.withInt(id),
      ],
    );
  }

  /// Bakiye güncelleme (para düşme veya ekleme)
  Future<void> updateBalance(int id, double newBalance) async {
    await _ensureTable();
    await db.customUpdate(
      'UPDATE accounts SET balance = ? WHERE id = ?',
      variables: [
        Variable.withReal(newBalance),
        Variable.withInt(id),
      ],
    );
  }

  /// Hesabı siler (soft delete)
  Future<void> deleteAccount(int id) async {
    await _ensureTable();
    await db.customUpdate(
      'UPDATE accounts SET is_active = 0 WHERE id = ?',
      variables: [Variable.withInt(id)],
    );
  }
}
