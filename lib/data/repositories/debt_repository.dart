import 'package:drift/drift.dart';
import '../database/app_database.dart';

class DebtRepository {
  final AppDatabase db;

  DebtRepository(this.db);

  /// Tüm borç/alacak kayıtlarını getirir
  Future<List<Debt>> getAllDebts() async {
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
