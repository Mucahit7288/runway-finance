import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/database_provider.dart';
import '../../../data/repositories/capital_repository.dart';
import '../../../data/repositories/transaction_repository.dart';

// ─────────────────────────────────────────────────────────
//  MODELS
// ─────────────────────────────────────────────────────────
class QuickExpenseOption {
  final String label;
  final double amount;
  final String emoji;

  const QuickExpenseOption({
    required this.label,
    required this.amount,
    required this.emoji,
  });
}

class TransactionEntry {
  final String id;
  final String category;
  final double amount;
  final DateTime date;
  final String? note;

  const TransactionEntry({
    required this.id,
    required this.category,
    required this.amount,
    required this.date,
    this.note,
  });
}

class CapitalState {
  final double totalCapital;
  final double fixedMonthlyExpenses;
  final DateTime targetDate;
  final double totalSpentAllTime;
  final double todaySpent;
  final double carryOverBalance;
  final List<QuickExpenseOption> quickOptions;
  final List<TransactionEntry> recentTransactions;
  final bool isLoading;

  const CapitalState({
    required this.totalCapital,
    required this.fixedMonthlyExpenses,
    required this.targetDate,
    required this.totalSpentAllTime,
    required this.todaySpent,
    required this.carryOverBalance,
    required this.quickOptions,
    required this.recentTransactions,
    this.isLoading = false,
  });

  factory CapitalState.initial() {
    final now = DateTime.now();
    return CapitalState(
      totalCapital: 0,
      fixedMonthlyExpenses: 0,
      targetDate: DateTime(now.year, now.month + 1, 1),
      totalSpentAllTime: 0,
      todaySpent: 0,
      carryOverBalance: 0,
      quickOptions: const [
        QuickExpenseOption(label: 'Sigara', amount: 110, emoji: '🚬'),
        QuickExpenseOption(label: 'Kahve', amount: 60, emoji: '☕'),
        QuickExpenseOption(label: 'Yemek', amount: 150, emoji: '🍔'),
        QuickExpenseOption(label: 'Otobüs', amount: 20, emoji: '🚌'),
      ],
      recentTransactions: const [],
      isLoading: true,
    );
  }

  double get remainingCapital => totalCapital - totalSpentAllTime;

  int get daysLeftToTarget {
    final diff = targetDate.difference(DateTime.now()).inDays;
    return diff < 1 ? 1 : diff;
  }

  double get baseDailyLimit {
    final usable = remainingCapital - fixedMonthlyExpenses;
    if (usable <= 0) return 0;
    return usable / daysLeftToTarget;
  }

  double get todaySafeLimit => max(0, baseDailyLimit + carryOverBalance);

  double get safeDailyLimit => todaySafeLimit;

  bool get isOverBudgetToday => todaySpent > todaySafeLimit;

  double get remainingToday => todaySafeLimit - todaySpent;

  double get burnRatePercent {
    if (todaySafeLimit <= 0) return todaySpent > 0 ? 1 : 0;
    return (todaySpent / todaySafeLimit).clamp(0, 1.5).toDouble();
  }

  CapitalState copyWith({
    double? totalCapital,
    double? fixedMonthlyExpenses,
    DateTime? targetDate,
    double? totalSpentAllTime,
    double? todaySpent,
    double? carryOverBalance,
    List<QuickExpenseOption>? quickOptions,
    List<TransactionEntry>? recentTransactions,
    bool? isLoading,
  }) {
    return CapitalState(
      totalCapital: totalCapital ?? this.totalCapital,
      fixedMonthlyExpenses:
          fixedMonthlyExpenses ?? this.fixedMonthlyExpenses,
      targetDate: targetDate ?? this.targetDate,
      totalSpentAllTime: totalSpentAllTime ?? this.totalSpentAllTime,
      todaySpent: todaySpent ?? this.todaySpent,
      carryOverBalance: carryOverBalance ?? this.carryOverBalance,
      quickOptions: quickOptions ?? this.quickOptions,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

// ─────────────────────────────────────────────────────────
//  NOTIFIER (Drift SQLite persistence)
// ─────────────────────────────────────────────────────────
class CapitalNotifier extends StateNotifier<CapitalState> {
  final CapitalRepository _capitalRepo;
  final TransactionRepository _txRepo;

  CapitalNotifier(this._capitalRepo, this._txRepo)
      : super(CapitalState.initial()) {
    _loadFromDatabase();
  }

  Future<void> _loadFromDatabase() async {
    try {
      final activeInflow = await _capitalRepo.getActiveCapital();
      final txList = await _txRepo.getAllTransactions();

      double totalSpent = 0;
      double todaySpent = 0;
      final now = DateTime.now();

      final entries = txList.map((t) {
        totalSpent += t.transaction.amount;
        if (t.transaction.date.year == now.year &&
            t.transaction.date.month == now.month &&
            t.transaction.date.day == now.day) {
          todaySpent += t.transaction.amount;
        }
        return TransactionEntry(
          id: t.transaction.id.toString(),
          category: t.category.name,
          amount: t.transaction.amount,
          date: t.transaction.date,
          note: t.transaction.note,
        );
      }).toList();

      state = state.copyWith(
        totalCapital: activeInflow?.totalAmount ?? 0,
        targetDate: activeInflow?.targetEndDate ?? state.targetDate,
        totalSpentAllTime: totalSpent,
        todaySpent: todaySpent,
        recentTransactions: entries,
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  Future<void> addQuickExpense(QuickExpenseOption option) async {
    await addManualExpense(category: option.label, amount: option.amount);
  }

  Future<void> addManualExpense({
    required String category,
    required double amount,
    String? note,
  }) async {
    final created = await _txRepo.addExpense(
      categoryName: category,
      amount: amount,
      note: note,
    );

    final entry = TransactionEntry(
      id: created.transaction.id.toString(),
      category: created.category.name,
      amount: created.transaction.amount,
      date: created.transaction.date,
      note: created.transaction.note,
    );

    state = state.copyWith(
      todaySpent: state.todaySpent + amount,
      totalSpentAllTime: state.totalSpentAllTime + amount,
      recentTransactions: [entry, ...state.recentTransactions],
    );
  }

  void rolloverToNextDay() {
    final leftover = state.todaySafeLimit - state.todaySpent;
    state = state.copyWith(
      carryOverBalance: leftover > 0 ? leftover : 0,
      todaySpent: 0,
    );
  }

  Future<void> addCapitalInflow(double amount, {DateTime? newTargetDate}) async {
    await _capitalRepo.addCapitalInflow(amount, newTargetDate);
    state = state.copyWith(
      totalCapital: state.totalCapital + amount,
      targetDate: newTargetDate ?? state.targetDate,
    );
  }

  Future<void> deleteTransaction(String id) async {
    final intId = int.tryParse(id);
    if (intId != null) {
      await _txRepo.deleteTransaction(intId);
    }
    final target = state.recentTransactions.cast<TransactionEntry?>().firstWhere(
          (t) => t?.id == id,
          orElse: () => null,
        );
    if (target == null) return;

    final now = DateTime.now();
    final isToday = target.date.year == now.year &&
        target.date.month == now.month &&
        target.date.day == now.day;

    state = state.copyWith(
      todaySpent: isToday
          ? (state.todaySpent - target.amount).clamp(0.0, double.infinity)
          : state.todaySpent,
      totalSpentAllTime:
          (state.totalSpentAllTime - target.amount).clamp(0.0, double.infinity),
      recentTransactions:
          state.recentTransactions.where((t) => t.id != id).toList(),
    );
  }

  Future<void> updateTransactionNote(String id, String? newNote) async {
    final intId = int.tryParse(id);
    if (intId != null) {
      await _txRepo.updateTransactionNote(intId, newNote);
    }
    state = state.copyWith(
      recentTransactions: state.recentTransactions.map((t) {
        if (t.id == id) {
          return TransactionEntry(
            id: t.id,
            category: t.category,
            amount: t.amount,
            date: t.date,
            note: newNote,
          );
        }
        return t;
      }).toList(),
    );
  }

  /// Abonelik veya iptal edilen harcamayı iade etme
  Future<void> refundExpense({
    required double amount,
    String? noteSubstring,
  }) async {
    final matching = state.recentTransactions.cast<TransactionEntry?>().firstWhere(
          (t) =>
              t != null &&
              t.amount == amount &&
              (noteSubstring == null ||
                  (t.note?.contains(noteSubstring) ?? false)),
          orElse: () => null,
        );

    if (matching != null) {
      await deleteTransaction(matching.id);
    } else {
      state = state.copyWith(
        todaySpent: (state.todaySpent - amount).clamp(0.0, double.infinity),
        totalSpentAllTime:
            (state.totalSpentAllTime - amount).clamp(0.0, double.infinity),
      );
    }
  }
}

// ─────────────────────────────────────────────────────────
//  PROVIDER
// ─────────────────────────────────────────────────────────
final capitalProvider =
    StateNotifierProvider<CapitalNotifier, CapitalState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return CapitalNotifier(
    CapitalRepository(db),
    TransactionRepository(db),
  );
});
