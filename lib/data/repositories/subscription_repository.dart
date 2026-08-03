import 'package:drift/drift.dart';
import '../database/app_database.dart';

class SubscriptionRepository {
  final AppDatabase db;

  SubscriptionRepository(this.db);

  /// Tüm abonelikleri veritabanından çeker (yoksa varsayılan seed yapar)
  Future<List<Subscription>> getAllSubscriptions() async {
    final list = await (db.select(db.subscriptions)
          ..where((tbl) => tbl.isActive.equals(true)))
        .get();

    if (list.isNotEmpty) return list;

    // Boşsa ilk seeding yap
    final cats = await db.select(db.categories).get();
    int getCatId(String name) {
      final c = cats.where((c) => c.name == name).firstOrNull;
      return c?.id ?? (cats.isNotEmpty ? cats.first.id : 1);
    }

    final defaultSubs = [
      SubscriptionsCompanion.insert(
        name: 'Yurt / Kira',
        amount: 5500.0,
        paymentDay: 1,
        categoryId: getCatId('Fatura'),
      ),
      SubscriptionsCompanion.insert(
        name: 'Spotify',
        amount: 59.99,
        paymentDay: 10,
        categoryId: getCatId('Eğlence'),
      ),
      SubscriptionsCompanion.insert(
        name: 'Netflix',
        amount: 149.99,
        paymentDay: 15,
        categoryId: getCatId('Eğlence'),
      ),
      SubscriptionsCompanion.insert(
        name: 'İnternet',
        amount: 250.0,
        paymentDay: 20,
        categoryId: getCatId('Fatura'),
      ),
    ];

    for (final s in defaultSubs) {
      await db.into(db.subscriptions).insert(s);
    }

    return (db.select(db.subscriptions)
          ..where((tbl) => tbl.isActive.equals(true)))
        .get();
  }

  /// Yeni abonelik ekler
  Future<Subscription> addSubscription({
    required String name,
    required double amount,
    required int paymentDay,
    required String categoryName,
  }) async {
    final cats = await db.select(db.categories).get();
    final cat = cats.where((c) => c.name == categoryName).firstOrNull;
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

    return (await (db.select(db.subscriptions)
          ..where((tbl) => tbl.id.equals(id)))
        .getSingle());
  }

  /// Abonelik pasife alır veya siler
  Future<void> deleteSubscription(int id) async {
    await (db.update(db.subscriptions)..where((tbl) => tbl.id.equals(id)))
        .write(const SubscriptionsCompanion(isActive: Value(false)));
  }
}
