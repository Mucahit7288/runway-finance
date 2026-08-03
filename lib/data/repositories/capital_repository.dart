import 'package:drift/drift.dart';
import '../database/app_database.dart';

class CapitalRepository {
  final AppDatabase db;

  CapitalRepository(this.db);

  /// Aktif sermaye girişini getirir veya hiç yoksa ilk varsayılan sermayeyi tohumlar (seed).
  Future<CapitalInflow> getOrCreateActiveCapital() async {
    final activeList = await (db.select(db.capitalInflows)
          ..where((tbl) => tbl.isActive.equals(true))
          ..limit(1))
        .get();

    if (activeList.isNotEmpty) {
      return activeList.first;
    }

    // İlk kez çalıştırıldığında varsayılan sermaye tohumlama (48.500 ₺)
    final now = DateTime.now();
    final defaultTarget = DateTime(now.year, now.month + 1, 1);
    final id = await db.into(db.capitalInflows).insert(
          CapitalInflowsCompanion.insert(
            totalAmount: 48500.0,
            remainingAmount: 48500.0,
            receivedDate: now,
            targetEndDate: Value(defaultTarget),
            isActive: const Value(true),
          ),
        );

    return (await (db.select(db.capitalInflows)
          ..where((tbl) => tbl.id.equals(id)))
        .getSingle());
  }

  /// Yeni toplu sermaye girişi ekler
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {
    final active = await getOrCreateActiveCapital();
    final newTotal = active.totalAmount + amount;
    final newRemaining = active.remainingAmount + amount;

    await (db.update(db.capitalInflows)
          ..where((tbl) => tbl.id.equals(active.id)))
        .write(
      CapitalInflowsCompanion(
        totalAmount: Value(newTotal),
        remainingAmount: Value(newRemaining),
        targetEndDate: Value(targetDate ?? active.targetEndDate),
      ),
    );
  }
}
