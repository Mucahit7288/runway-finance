import 'package:drift/drift.dart';
import '../database/app_database.dart';

class SubscriptionRepository {
  final AppDatabase db;

  SubscriptionRepository(this.db);

  /// Tüm aktif abonelikleri veritabanından çeker
  Future<List<Subscription>> getAllSubscriptions() async {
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

  /// Abonelik verilerini veritabanında günceller
  Future<void> updateSubscription({
    required int id,
    required String name,
    required double amount,
    required int paymentDay,
    required String categoryName,
  }) async {
    final cats = await db.select(db.categories).get();
    final cat = cats.where((c) => c.name == categoryName).firstOrNull;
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
  }

  /// Aboneliği siler / pasife alır
  Future<void> deleteSubscription(int id) async {
    await (db.update(db.subscriptions)..where((tbl) => tbl.id.equals(id)))
        .write(const SubscriptionsCompanion(isActive: Value(false)));
  }
}
