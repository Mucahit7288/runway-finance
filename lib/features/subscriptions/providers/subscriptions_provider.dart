import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/database_provider.dart';
import '../../../data/repositories/subscription_repository.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../transactions/providers/account_provider.dart';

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
  final int? accountId;
  final String? accountName;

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
    this.accountId,
    this.accountName,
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
    int? accountId,
    String? accountName,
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
      accountId: accountId ?? this.accountId,
      accountName: accountName ?? this.accountName,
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
//  NOTIFIER (Drift SQLite persistence + Mükerrer Ödeme Engeli)
// ─────────────────────────────────────────────────────────
class SubscriptionsNotifier extends StateNotifier<SubscriptionsState> {
  final SubscriptionRepository _subRepo;

  SubscriptionsNotifier(this._subRepo) : super(SubscriptionsState.initial()) {
    _loadFromDatabase();
  }

  Future<void> _loadFromDatabase() async {
    try {
      final dbSubs = await _subRepo.getAllSubscriptions();
      final metas = await _subRepo.getAllSubscriptionMetas();
      final now = DateTime.now();
      final paidIds = await _subRepo.getPaidSubscriptionIdsForMonth(now.year, now.month);

      final items = dbSubs.map((s) {
        final meta = metas[s.id];
        String emoji = meta?.emoji ?? '📄';
        if (emoji == '📄') {
          final n = s.name.toLowerCase();
          if (n.contains('kira') || n.contains('yurt')) {
            emoji = '🏠';
          } else if (n.contains('spotify')) {
            emoji = '🎵';
          } else if (n.contains('netflix')) {
            emoji = '🎬';
          } else if (n.contains('internet') || n.contains('telefon')) {
            emoji = '📱';
          }
        }

        return SubscriptionItem(
          id: s.id.toString(),
          name: s.name,
          emoji: emoji,
          category: 'Fatura',
          amount: s.amount,
          paymentDay: s.paymentDay,
          isActive: s.isActive,
          isPaidThisMonth: paidIds.contains(s.id),
          accountId: meta?.accountId,
          accountName: meta?.accountName,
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
      accountId: item.accountId,
      accountName: item.accountName,
      emoji: item.emoji,
    );

    final newItem = item.copyWith(id: created.id.toString());
    state = SubscriptionsState(
      items: [...state.items, newItem],
      isLoading: false,
    );
  }

  /// Ödendi / Ödenmedi durumunu güvenle değiştirir (Mükerrer çekimi engeller, iadeyi sağlar)
  Future<bool> togglePaid(
    String id, {
    AccountsNotifier? accountsNotifier,
    CapitalNotifier? capitalNotifier,
  }) async {
    final item = state.items.cast<SubscriptionItem?>().firstWhere(
          (s) => s?.id == id,
          orElse: () => null,
        );
    if (item == null) return false;

    final intId = int.tryParse(id) ?? 0;
    final now = DateTime.now();

    if (!item.isPaidThisMonth) {
      // ÖDENMEDİ -> ÖDENDİ (Sadece 1 kez çekilir)
      final recorded = await _subRepo.recordPayment(
        subscriptionId: intId,
        year: now.year,
        month: now.month,
        amount: item.amount,
        accountId: item.accountId,
      );

      if (!recorded) {
        // Zaten bu ay ödenmiş, mükerrer düşüş engellendi!
        return false;
      }

      // 1. Seçili hesap varsa bakiyesinden düş
      if (item.accountId != null && accountsNotifier != null) {
        await accountsNotifier.deductFromAccount(item.accountId!, item.amount);
      }

      // 2. Sermaye harcaması olarak düş
      if (capitalNotifier != null) {
        await capitalNotifier.addManualExpense(
          category: item.category,
          amount: item.amount,
          note: '${item.emoji} ${item.name} – Aylık abonelik',
        );
      }

      // 3. State'i güncelle
      state = SubscriptionsState(
        items: state.items.map((s) {
          if (s.id == id) {
            return s.copyWith(isPaidThisMonth: true);
          }
          return s;
        }).toList(),
        isLoading: false,
      );
      return true;
    } else {
      // ÖDENDİ -> ÖDENMEDİ (İade et)
      final record = await _subRepo.revertPayment(
        subscriptionId: intId,
        year: now.year,
        month: now.month,
      );

      if (record != null) {
        // 1. Seçili hesaba parayı iade et
        final targetAccountId = record.accountId ?? item.accountId;
        if (targetAccountId != null && accountsNotifier != null) {
          await accountsNotifier.refundToAccount(targetAccountId, record.amount);
        }

        // 2. Sermaye harcamasını iade et
        if (capitalNotifier != null) {
          await capitalNotifier.refundExpense(
            amount: record.amount,
            noteSubstring: item.name,
          );
        }
      }

      // 3. State'i güncelle
      state = SubscriptionsState(
        items: state.items.map((s) {
          if (s.id == id) {
            return s.copyWith(isPaidThisMonth: false);
          }
          return s;
        }).toList(),
        isLoading: false,
      );
      return false;
    }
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
        accountId: item.accountId,
        accountName: item.accountName,
        emoji: item.emoji,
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
