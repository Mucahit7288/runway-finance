import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/database_provider.dart';
import '../../../data/repositories/capital_repository.dart';
import '../../../data/repositories/transaction_repository.dart';
import '../../../services/cloud_sync_service.dart';
import '../../../services/smart_notification_service.dart';
import '../../auth/providers/auth_provider.dart';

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
  final double dailySpendingLimit;
  final double monthlySpendingLimit;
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
    this.dailySpendingLimit = 1000.0,
    this.monthlySpendingLimit = 25000.0,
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
      dailySpendingLimit: 1000.0,
      monthlySpendingLimit: 25000.0,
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

  bool get isOverBudgetToday => todaySafeLimit > 0 && todaySpent > todaySafeLimit;

  double get remainingToday => todaySafeLimit - todaySpent;

  double get burnRatePercent {
    if (todaySafeLimit <= 0) return todaySpent > 0 ? 1 : 0;
    return (todaySpent / todaySafeLimit).clamp(0, 1.5).toDouble();
  }

  double get todayTotalExpense => todaySpent;

  double get currentMonthTotalExpense {
    final now = DateTime.now();
    double sum = 0;
    for (final tx in recentTransactions) {
      if (tx.date.year == now.year && tx.date.month == now.month) {
        sum += tx.amount;
      }
    }
    return sum;
  }

  double get dailyLimitProgress {
    if (dailySpendingLimit <= 0) return 0.0;
    return (todaySpent / dailySpendingLimit).clamp(0.0, 1.0);
  }

  double get monthlyLimitProgress {
    final mSpent = currentMonthTotalExpense;
    if (monthlySpendingLimit <= 0) return 0.0;
    return (mSpent / monthlySpendingLimit).clamp(0.0, 1.0);
  }

  CapitalState copyWith({
    double? totalCapital,
    double? fixedMonthlyExpenses,
    DateTime? targetDate,
    double? totalSpentAllTime,
    double? todaySpent,
    double? carryOverBalance,
    double? dailySpendingLimit,
    double? monthlySpendingLimit,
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
      dailySpendingLimit: dailySpendingLimit ?? this.dailySpendingLimit,
      monthlySpendingLimit: monthlySpendingLimit ?? this.monthlySpendingLimit,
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
  final String scopeKey;

  static const _kDailyLimitKey = 'budget_daily_spending_limit';
  static const _kMonthlyLimitKey = 'budget_monthly_spending_limit';
  late final Future<void> _initialLoadFuture;
  Future<void> _mutationTail = Future.value();

  CapitalNotifier(
    this._capitalRepo,
    this._txRepo, {
    this.scopeKey = '',
  }) : super(CapitalState.initial()) {
    _initialLoadFuture = _loadFromDatabase();
  }

  String get _dailyLimitPrefKey =>
      UserProfile.scopedPrefKey(_kDailyLimitKey, scopeKey);
  String get _monthlyLimitPrefKey =>
      UserProfile.scopedPrefKey(_kMonthlyLimitKey, scopeKey);

  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final next = _mutationTail.then((_) async {
      await _initialLoadFuture;
      return await action();
    });
    _mutationTail = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<void> reload() => _loadFromDatabase();

  Future<void> _loadFromDatabase() async {
    try {
      final activeInflow = await _capitalRepo.getActiveCapital();
      final txList = await _txRepo.getAllTransactions();
      final prefs = await SharedPreferences.getInstance();
      final dailyLimit = prefs.getDouble(_dailyLimitPrefKey) ?? 1000.0;
      final monthlyLimit = prefs.getDouble(_monthlyLimitPrefKey) ?? 25000.0;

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

      if (!mounted) return;
      state = state.copyWith(
        totalCapital: activeInflow?.totalAmount ?? 0,
        targetDate: activeInflow?.targetEndDate ?? state.targetDate,
        totalSpentAllTime: totalSpent,
        todaySpent: todaySpent,
        dailySpendingLimit: dailyLimit,
        monthlySpendingLimit: monthlyLimit,
        recentTransactions: entries,
        isLoading: false,
      );

      _syncWidgetAndNotifications();
    } catch (_) {
      if (!mounted) return;
      state = state.copyWith(isLoading: false);
    }
  }

  void _syncWidgetAndNotifications({bool checkAlerts = false}) {
    SmartNotificationService.instance.syncHomeWidget(
      totalBalance: state.remainingCapital,
      todaySpent: state.todayTotalExpense,
      dailyLimit: state.dailySpendingLimit,
      monthSpent: state.currentMonthTotalExpense,
      monthlyLimit: state.monthlySpendingLimit,
    );

    if (checkAlerts) {
      SmartNotificationService.instance.checkAndTriggerSpendingLimitNotification(
        todaySpent: state.todayTotalExpense,
        dailyLimit: state.dailySpendingLimit,
        monthSpent: state.currentMonthTotalExpense,
        monthlyLimit: state.monthlySpendingLimit,
      );
    }
  }

  Future<void> setSpendingLimits({double? daily, double? monthly}) {
    return _runSerialized(() async {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      final newDaily = daily ?? state.dailySpendingLimit;
      final newMonthly = monthly ?? state.monthlySpendingLimit;
      await prefs.setDouble(_dailyLimitPrefKey, newDaily);
      await prefs.setDouble(_monthlyLimitPrefKey, newMonthly);
      if (!mounted) return;
      state = state.copyWith(
        dailySpendingLimit: newDaily,
        monthlySpendingLimit: newMonthly,
      );
      _syncWidgetAndNotifications();
    });
  }

  Future<void> addQuickExpense(QuickExpenseOption option) async {
    await addManualExpense(category: option.label, amount: option.amount);
  }

  Future<void> addManualExpense({
    required String category,
    required double amount,
    String? note,
  }) {
    return _runSerialized(() async {
      final created = await _txRepo.addExpense(
        categoryName: category,
        amount: amount,
        note: note,
      );
      if (!mounted) return;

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

      _syncWidgetAndNotifications(checkAlerts: true);
    });
  }

  void rolloverToNextDay() {
    if (!mounted) return;
    final leftover = state.todaySafeLimit - state.todaySpent;
    state = state.copyWith(
      carryOverBalance: leftover > 0 ? leftover : 0,
      todaySpent: 0,
    );
  }

  Future<void> addCapitalInflow(double amount, {DateTime? newTargetDate}) {
    return _runSerialized(() async {
      await _capitalRepo.addCapitalInflow(amount, newTargetDate);
      if (!mounted) return;
      state = state.copyWith(
        totalCapital: state.totalCapital + amount,
        targetDate: newTargetDate ?? state.targetDate,
      );
      _syncWidgetAndNotifications();
    });
  }

  Future<void> deleteTransaction(String id) {
    return _runSerialized(() => _deleteTransactionInternal(id));
  }

  Future<void> _deleteTransactionInternal(String id) async {
    final intId = int.tryParse(id);
    if (intId != null) {
      await _txRepo.deleteTransaction(intId);
      await CloudSyncService.markDeleted('transactions', intId);
    }
    if (!mounted) return;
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
    _syncWidgetAndNotifications();
  }

  Future<void> updateTransactionNote(String id, String? newNote) {
    return _runSerialized(() async {
      final intId = int.tryParse(id);
      if (intId != null) {
        await _txRepo.updateTransactionNote(intId, newNote);
      }
      if (!mounted) return;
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
    });
  }

  /// Abonelik veya iptal edilen harcamayı iade etme
  Future<void> refundExpense({
    required double amount,
    String? noteSubstring,
  }) {
    return _runSerialized(() async {
      if (!mounted) return;
      final matching =
          state.recentTransactions.cast<TransactionEntry?>().firstWhere(
                (t) =>
                    t != null &&
                    t.amount == amount &&
                    (noteSubstring == null ||
                        (t.note?.contains(noteSubstring) ?? false)),
                orElse: () => null,
              );

      if (matching != null) {
        await _deleteTransactionInternal(matching.id);
      } else {
        state = state.copyWith(
          todaySpent: (state.todaySpent - amount).clamp(0.0, double.infinity),
          totalSpentAllTime:
              (state.totalSpentAllTime - amount).clamp(0.0, double.infinity),
        );
        _syncWidgetAndNotifications();
      }
    });
  }
}

// ─────────────────────────────────────────────────────────
//  PROVIDER
// ─────────────────────────────────────────────────────────
final capitalProvider =
    StateNotifierProvider<CapitalNotifier, CapitalState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final scopeKey = ref.watch(authProvider.select((u) => u.storageScopeKey));
  return CapitalNotifier(
    CapitalRepository(db),
    TransactionRepository(db),
    scopeKey: scopeKey,
  );
});
