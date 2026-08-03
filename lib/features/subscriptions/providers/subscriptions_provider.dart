import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/database_provider.dart';
import '../../../data/repositories/subscription_repository.dart';

// ─────────────────────────────────────────────────────────
//  Model
// ─────────────────────────────────────────────────────────
class SubscriptionItem {
  final String id;
  final String name;
  final String emoji;
  final String category;
  final double amount;
  final int paymentDay; // 1-31
  final bool isActive;
  final bool reminderEnabled;
  final bool isPaidThisMonth;

  const SubscriptionItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.category,
    required this.amount,
    required this.paymentDay,
    this.isActive = true,
    this.reminderEnabled = true,
    this.isPaidThisMonth = false,
  });

  int get daysUntilPayment {
    final now = DateTime.now();
    final today = now.day;
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final effectiveDay = paymentDay > daysInMonth ? daysInMonth : paymentDay;

    if (effectiveDay > today) return effectiveDay - today;
    if (effectiveDay == today) return 0;

    final daysInNext = DateTime(now.year, now.month + 2, 0).day;
    final nextEffective = paymentDay > daysInNext ? daysInNext : paymentDay;
    return (daysInMonth - today) + nextEffective;
  }

  SubscriptionItem copyWith({
    String? id,
    String? name,
    String? emoji,
    String? category,
    double? amount,
    int? paymentDay,
    bool? isActive,
    bool? reminderEnabled,
    bool? isPaidThisMonth,
  }) {
    return SubscriptionItem(
      id: id ?? this.id,
      name: name ?? this.name,
      emoji: emoji ?? this.emoji,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      paymentDay: paymentDay ?? this.paymentDay,
      isActive: isActive ?? this.isActive,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      isPaidThisMonth: isPaidThisMonth ?? this.isPaidThisMonth,
    );
  }
}

class SubscriptionsState {
  final List<SubscriptionItem> items;
  final bool isLoading;

  const SubscriptionsState({
    required this.items,
    this.isLoading = false,
  });

  double get totalMonthly =>
      items.where((s) => s.isActive).fold(0.0, (sum, s) => sum + s.amount);

  double get paidThisMonth => items
      .where((s) => s.isActive && s.isPaidThisMonth)
      .fold(0.0, (sum, s) => sum + s.amount);

  double get remainingThisMonth => totalMonthly - paidThisMonth;

  int get activeCount => items.where((s) => s.isActive).length;

  factory SubscriptionsState.initial() {
    return const SubscriptionsState(items: [], isLoading: true);
  }
}

// ─────────────────────────────────────────────────────────
//  NOTIFIER (Drift SQLite persistence)
// ─────────────────────────────────────────────────────────
class SubscriptionsNotifier extends StateNotifier<SubscriptionsState> {
  final SubscriptionRepository _subRepo;

  SubscriptionsNotifier(this._subRepo) : super(SubscriptionsState.initial()) {
    _loadFromDatabase();
  }

  Future<void> _loadFromDatabase() async {
    try {
      final dbSubs = await _subRepo.getAllSubscriptions();
      final items = dbSubs.map((s) {
        String emoji = '📄';
        if (s.name.toLowerCase().contains('kira') ||
            s.name.toLowerCase().contains('yurt')) {
          emoji = '🏠';
        } else if (s.name.toLowerCase().contains('spotify')) {
          emoji = '🎵';
        } else if (s.name.toLowerCase().contains('netflix')) {
          emoji = '🎬';
        } else if (s.name.toLowerCase().contains('internet') ||
            s.name.toLowerCase().contains('telefon')) {
          emoji = '📱';
        }

        return SubscriptionItem(
          id: s.id.toString(),
          name: s.name,
          emoji: emoji,
          category: 'Fatura',
          amount: s.amount,
          paymentDay: s.paymentDay,
          isActive: s.isActive,
        );
      }).toList();

      state = SubscriptionsState(items: items, isLoading: false);
    } catch (_) {
      state = const SubscriptionsState(items: [], isLoading: false);
    }
  }

  Future<void> addSubscription(SubscriptionItem item) async {
    final created = await _subRepo.addSubscription(
      name: item.name,
      amount: item.amount,
      paymentDay: item.paymentDay,
      categoryName: item.category,
    );

    final newItem = item.copyWith(id: created.id.toString());
    state = SubscriptionsState(
      items: [...state.items, newItem],
      isLoading: false,
    );
  }

  void togglePaid(String id) {
    state = SubscriptionsState(
      items: state.items.map((s) {
        if (s.id == id) {
          return s.copyWith(isPaidThisMonth: !s.isPaidThisMonth);
        }
        return s;
      }).toList(),
      isLoading: false,
    );
  }

  Future<void> updateSubscription(SubscriptionItem item) async {
    final intId = int.tryParse(item.id);
    if (intId != null) {
      await _subRepo.updateSubscription(
        id: intId,
        name: item.name,
        amount: item.amount,
        paymentDay: item.paymentDay,
        categoryName: item.category,
      );
    }

    state = SubscriptionsState(
      items: state.items.map((s) => s.id == item.id ? item : s).toList(),
      isLoading: false,
    );
  }

  void toggleReminder(String id) {
    state = SubscriptionsState(
      items: state.items.map((s) {
        if (s.id == id) {
          return s.copyWith(reminderEnabled: !s.reminderEnabled);
        }
        return s;
      }).toList(),
      isLoading: false,
    );
  }

  Future<void> removeSubscription(String id) async {
    final intId = int.tryParse(id);
    if (intId != null) {
      await _subRepo.deleteSubscription(intId);
    }
    state = SubscriptionsState(
      items: state.items.where((s) => s.id != id).toList(),
      isLoading: false,
    );
  }
}

// ─────────────────────────────────────────────────────────
//  PROVIDER
// ─────────────────────────────────────────────────────────
final subscriptionsProvider =
    StateNotifierProvider<SubscriptionsNotifier, SubscriptionsState>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return SubscriptionsNotifier(SubscriptionRepository(db));
});
