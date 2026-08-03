import 'package:drift/drift.dart';
import '../database/app_database.dart';

class CapitalRepository {
  final AppDatabase db;

  CapitalRepository(this.db);

  /// Aktif sermaye girişini getirir (yoksa null döner)
  Future<CapitalInflow?> getActiveCapital() async {
    final activeList = await (db.select(db.capitalInflows)
          ..where((tbl) => tbl.isActive.equals(true))
          ..limit(1))
        .get();

    if (activeList.isNotEmpty) {
      return activeList.first;
    }
    return null;
  }

  /// Yeni toplu sermaye girişi ekler veya mevcut sermayeyi günceller
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {
    final active = await getActiveCapital();
    final now = DateTime.now();

    if (active == null) {
      final defaultTarget = targetDate ?? DateTime(now.year, now.month + 1, 1);
      await db.into(db.capitalInflows).insert(
            CapitalInflowsCompanion.insert(
              totalAmount: amount,
              remainingAmount: amount,
              receivedDate: now,
              targetEndDate: Value(defaultTarget),
              isActive: const Value(true),
            ),
          );
    } else {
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
}
