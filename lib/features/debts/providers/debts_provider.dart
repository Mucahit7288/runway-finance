import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/database_provider.dart';
import '../../../data/repositories/debt_repository.dart';
import '../../../services/cloud_sync_service.dart';

// ─────────────────────────────────────────────────────────
//  Model
// ─────────────────────────────────────────────────────────
class DebtItem {
  final String id;
  final String personName;
  final double amount;
  final bool isDebt;
  final DateTime? dueDate;
  final String? note;
  final bool isSettled;

  const DebtItem({
    required this.id,
    required this.personName,
    required this.amount,
    required this.isDebt,
    this.dueDate,
    this.note,
    this.isSettled = false,
  });

  int? get daysUntilDue {
    if (dueDate == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(dueDate!.year, dueDate!.month, dueDate!.day);
    return target.difference(today).inDays;
  }

  DebtItem copyWith({
    String? id,
    String? personName,
    double? amount,
    bool? isDebt,
    DateTime? dueDate,
    String? note,
    bool? isSettled,
  }) {
    return DebtItem(
      id: id ?? this.id,
      personName: personName ?? this.personName,
      amount: amount ?? this.amount,
      isDebt: isDebt ?? this.isDebt,
      dueDate: dueDate ?? this.dueDate,
      note: note ?? this.note,
      isSettled: isSettled ?? this.isSettled,
    );
  }
}

class DebtsState {
  final List<DebtItem> items;
  final bool isLoading;

  const DebtsState({
    required this.items,
    this.isLoading = false,
  });

  double get totalReceivable => items
      .where((d) => !d.isDebt && !d.isSettled)
      .fold(0.0, (sum, d) => sum + d.amount);

  double get totalPayable => items
      .where((d) => d.isDebt && !d.isSettled)
      .fold(0.0, (sum, d) => sum + d.amount);

  double get netBalance => totalReceivable - totalPayable;

  int get activeCount => items.where((d) => !d.isSettled).length;

  factory DebtsState.initial() {
    return const DebtsState(items: [], isLoading: true);
  }
}

// ─────────────────────────────────────────────────────────
//  NOTIFIER (Drift SQLite persistence)
// ─────────────────────────────────────────────────────────
class DebtsNotifier extends StateNotifier<DebtsState> {
  final DebtRepository _debtRepo;

  DebtsNotifier(this._debtRepo) : super(DebtsState.initial()) {
    _loadFromDatabase();
  }

  Future<void> _loadFromDatabase() async {
    try {
      final dbDebts = await _debtRepo.getAllDebts();
      final items = dbDebts.map((d) {
        return DebtItem(
          id: d.id.toString(),
          personName: d.personName,
          amount: d.amount,
          isDebt: d.isDebt,
          dueDate: d.dueDate,
          isSettled: d.isSettled,
        );
      }).toList();

      state = DebtsState(items: items, isLoading: false);
    } catch (_) {
      state = const DebtsState(items: [], isLoading: false);
    }
  }

  Future<void> addDebt(DebtItem item) async {
    final created = await _debtRepo.addDebt(
      personName: item.personName,
      amount: item.amount,
      isDebt: item.isDebt,
      dueDate: item.dueDate,
    );

    final newItem = item.copyWith(id: created.id.toString());
    state = DebtsState(
      items: [newItem, ...state.items],
      isLoading: false,
    );
  }

  Future<void> toggleSettled(String id) async {
    final intId = int.tryParse(id);
    final target = state.items.where((d) => d.id == id).firstOrNull;

    if (intId != null && target != null) {
      await _debtRepo.toggleSettled(intId, target.isSettled);
    }

    state = DebtsState(
      items: state.items.map((d) {
        if (d.id == id) {
          return d.copyWith(isSettled: !d.isSettled);
        }
        return d;
      }).toList(),
      isLoading: false,
    );
  }

  Future<void> reload() => _loadFromDatabase();

  Future<void> deleteDebt(String id) async {
    final intId = int.tryParse(id);
    if (intId != null) {
      await _debtRepo.deleteDebt(intId);
      await CloudSyncService.markDeleted('debts', intId);
    }

    state = DebtsState(
      items: state.items.where((d) => d.id != id).toList(),
      isLoading: false,
    );
  }
}

// ─────────────────────────────────────────────────────────
//  PROVIDER
// ─────────────────────────────────────────────────────────
final debtsProvider =
    StateNotifierProvider<DebtsNotifier, DebtsState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return DebtsNotifier(DebtRepository(db));
});
