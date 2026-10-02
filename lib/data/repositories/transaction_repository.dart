import 'package:drift/drift.dart';
import '../database/app_database.dart';

class TransactionWithCategory {
  final Transaction transaction;
  final Category category;

  TransactionWithCategory({
    required this.transaction,
    required this.category,
  });
}

class TransactionRepository {
  final AppDatabase db;

  TransactionRepository(this.db);

  /// Tüm harcama/gelir kayıtlarını getirir (son eklenen en üstte)
  Future<List<TransactionWithCategory>> getAllTransactions() async {
    final query = db.select(db.transactions).join([
      innerJoin(
        db.categories,
        db.categories.id.equalsExp(db.transactions.categoryId),
      ),
    ])
      ..orderBy([
        OrderingTerm(
          expression: db.transactions.date,
          mode: OrderingMode.desc,
        )
      ]);

    final rows = await query.get();
    return rows.map((row) {
      return TransactionWithCategory(
        transaction: row.readTable(db.transactions),
        category: row.readTable(db.categories),
      );
    }).toList();
  }

  /// Yeni harcama ekler ve veritabanına kaydeder
  Future<TransactionWithCategory> addExpense({
    required String categoryName,
    required double amount,
    String? note,
  }) async {
    final now = DateTime.now();

    // Kategoriyi bul veya oluştur
    final catList = await (db.select(db.categories)
          ..where((tbl) => tbl.name.equals(categoryName))
          ..limit(1))
        .get();

    Category cat;
    if (catList.isNotEmpty) {
      cat = catList.first;
    } else {
      final catId = await db.into(db.categories).insert(
            CategoriesCompanion.insert(
              name: categoryName,
              icon: 'shopping_cart',
              colorHex: '#607D8B',
            ),
          );
      cat = await (db.select(db.categories)
            ..where((tbl) => tbl.id.equals(catId)))
          .getSingle();
    }

    // Dürtüsel harcama hesabı (00:00 - 05:00)
    final isImpulse = now.hour >= 0 && now.hour < 5;

    final id = await db.into(db.transactions).insert(
          TransactionsCompanion.insert(
            amount: amount,
            categoryId: cat.id,
            note: Value(note),
            date: now,
            isIncome: const Value(false),
            isImpulse: Value(isImpulse),
          ),
        );

    final tx = await (db.select(db.transactions)
          ..where((tbl) => tbl.id.equals(id)))
        .getSingle();

    return TransactionWithCategory(transaction: tx, category: cat);
  }

  /// Veritabanındaki varsayılan hızlı aksiyon butonlarını getirir
  Future<List<QuickAction>> getQuickActions() async {
    final list = await db.select(db.quickActions).get();
    if (list.isNotEmpty) return list;

    // Boşsa ilk seeding yap
    final cats = await db.select(db.categories).get();
    Category? find(String name) {
      try {
        return cats.firstWhere((c) => c.name == name);
      } catch (_) {
        return null;
      }
    }

    final sigara = find('Sigara');
    final yemek = find('Yemek');
    final ulasim = find('Ulaşım');

    if (sigara != null) {
      await db.into(db.quickActions).insert(
            QuickActionsCompanion.insert(
              title: 'Sigara',
              amount: 110.0,
              categoryId: sigara.id,
            ),
          );
    }
    if (ulasim != null) {
      await db.into(db.quickActions).insert(
            QuickActionsCompanion.insert(
              title: 'Otobüs',
              amount: 20.0,
              categoryId: ulasim.id,
            ),
          );
    }
    if (yemek != null) {
      await db.into(db.quickActions).insert(
            QuickActionsCompanion.insert(
              title: 'Kahve',
              amount: 60.0,
              categoryId: yemek.id,
            ),
          );
      await db.into(db.quickActions).insert(
            QuickActionsCompanion.insert(
              title: 'Yemek',
              amount: 150.0,
              categoryId: yemek.id,
            ),
          );
    }

    return db.select(db.quickActions).get();
  }

  /// İşlemi veritabanından siler
  Future<void> deleteTransaction(int id) async {
    await (db.delete(db.transactions)..where((tbl) => tbl.id.equals(id))).go();
  }

  /// İşlem notunu günceller
  Future<void> updateTransactionNote(int id, String? note) async {
    await (db.update(db.transactions)..where((tbl) => tbl.id.equals(id)))
        .write(TransactionsCompanion(note: Value(note)));
  }
}
