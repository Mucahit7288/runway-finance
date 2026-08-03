import 'package:drift/drift.dart';
import '../database/app_database.dart';

class DebtRepository {
  final AppDatabase db;

  DebtRepository(this.db);

  /// Tüm borç/alacak kayıtlarını getirir (boşsa tohumlar)
  Future<List<Debt>> getAllDebts() async {
    final list = await db.select(db.debts).get();
    if (list.isNotEmpty) return list;

    final now = DateTime.now();
    final defaults = [
      DebtsCompanion.insert(
        personName: 'Ahmet Yılmaz',
        amount: 450.0,
        isDebt: false, // Alacak
        dueDate: Value(now.add(const Duration(days: 5))),
      ),
      DebtsCompanion.insert(
        personName: 'Berk Kaya',
        amount: 300.0,
        isDebt: true, // Borç
        dueDate: Value(now.add(const Duration(days: 12))),
      ),
      DebtsCompanion.insert(
        personName: 'Zeynep Demir',
        amount: 1200.0,
        isDebt: false, // Alacak
        dueDate: Value(now.subtract(const Duration(days: 2))),
      ),
    ];

    for (final d in defaults) {
      await db.into(db.debts).insert(d);
    }

    return db.select(db.debts).get();
  }

  /// Yeni borç/alacak kaydı ekler
  Future<Debt> addDebt({
    required String personName,
    required double amount,
    required bool isDebt,
    DateTime? dueDate,
  }) async {
    final id = await db.into(db.debts).insert(
          DebtsCompanion.insert(
            personName: personName,
            amount: amount,
            isDebt: isDebt,
            dueDate: Value(dueDate),
            isSettled: const Value(false),
          ),
        );

    return (await (db.select(db.debts)..where((tbl) => tbl.id.equals(id)))
        .getSingle());
  }

  /// Durumunu (kapandı / açık) günceller
  Future<void> toggleSettled(int id, bool currentStatus) async {
    await (db.update(db.debts)..where((tbl) => tbl.id.equals(id)))
        .write(DebtsCompanion(isSettled: Value(!currentStatus)));
  }

  /// Kaydı siler
  Future<void> deleteDebt(int id) async {
    await (db.delete(db.debts)..where((tbl) => tbl.id.equals(id))).go();
  }
}
