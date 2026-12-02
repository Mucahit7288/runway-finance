import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/database_provider.dart';
import '../../../core/utils/notification_service.dart';
import '../../../data/repositories/subscription_repository.dart';
import '../../../services/cloud_sync_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../transactions/providers/account_provider.dart';
import '../data/subscription_brand_catalog.dart';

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
  final String? iconKey;
  final String? colorHex;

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
    this.iconKey,
    this.colorHex,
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
    String? iconKey,
    String? colorHex,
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
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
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
  static const String _disabledRemindersPrefsKey = 'sub_reminder_disabled_ids';
  final SubscriptionRepository _subRepo;
  final String scopeKey;
  Set<String> _disabledReminderIds = {};

  SubscriptionsNotifier(this._subRepo, {this.scopeKey = ''})
      : super(SubscriptionsState.initial()) {
    _loadFromDatabase();
  }

  String get _scopedDisabledRemindersKey =>
      UserProfile.scopedPrefKey(_disabledRemindersPrefsKey, scopeKey);

  Future<Set<String>> _loadDisabledReminderIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getStringList(_scopedDisabledRemindersKey)?.toSet() ??
          <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> _saveDisabledReminderIds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        _scopedDisabledRemindersKey,
        _disabledReminderIds.toList(),
      );
    } catch (_) {
      // Test ortamında SharedPreferences hazır değilse sessizce geç
    }
  }

  Future<void> _syncNotificationForItem(SubscriptionItem item) async {
    final intId = int.tryParse(item.id);
    if (intId == null) return;
    if (item.isActive && item.reminderEnabled) {
      await NotificationService.scheduleSubscriptionReminder(
        id: intId,
        subscriptionName: item.name,
        amount: item.amount,
        paymentDay: item.paymentDay,
        isPaidThisMonth: item.isPaidThisMonth,
      );
    } else {
      await NotificationService.cancelSubscriptionReminder(intId);
    }
  }

  Future<void> _syncAllNotifications(List<SubscriptionItem> items) async {
    final payloads = <SubscriptionReminderPayload>[];
    for (final s in items) {
      final intId = int.tryParse(s.id);
      if (intId == null) continue;
      payloads.add(
        SubscriptionReminderPayload(
          id: intId,
          name: s.name,
          amount: s.amount,
          paymentDay: s.paymentDay,
          isActive: s.isActive,
          reminderEnabled: s.reminderEnabled,
          isPaidThisMonth: s.isPaidThisMonth,
        ),
      );
    }
    await NotificationService.syncSubscriptionReminders(payloads);
  }

  Future<void> _loadFromDatabase() async {
    try {
      final dbSubs = await _subRepo.getAllSubscriptions();
      final metas = await _subRepo.getAllSubscriptionMetas();
      final now = DateTime.now();
      final paidIds =
          await _subRepo.getPaidSubscriptionIdsForMonth(now.year, now.month);
      _disabledReminderIds = await _loadDisabledReminderIds();

      Map<int, String> categoryNames = const {};
      try {
        categoryNames = await _subRepo.getCategoryNamesById();
      } catch (_) {
        categoryNames = const {};
      }

      final items = dbSubs.map((s) {
        final meta = metas[s.id];
        final resolvedStyle = resolveSubscriptionStyle(
          name: s.name,
          iconKey: meta?.iconKey,
          colorHex: meta?.colorHex,
        );
        final matchedBrand = matchSubscriptionBrand(s.name);
        final category =
            matchedBrand?.category ?? categoryNames[s.categoryId] ?? 'Fatura';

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

        final idStr = s.id.toString();
        return SubscriptionItem(
          id: idStr,
          name: s.name,
          emoji: emoji,
          category: category,
          amount: s.amount,
          paymentDay: s.paymentDay,
          isActive: s.isActive,
          reminderEnabled: !_disabledReminderIds.contains(idStr),
          isPaidThisMonth: paidIds.contains(s.id),
          accountId: meta?.accountId,
          accountName: meta?.accountName,
          iconKey: resolvedStyle.iconKey,
          colorHex: resolvedStyle.colorHex,
        );
      }).toList();

      state = SubscriptionsState(items: items, isLoading: false);
      await _syncAllNotifications(items);
    } catch (_) {
      state = const SubscriptionsState(items: [], isLoading: false);
    }
  }

  Future<void> addSubscription(SubscriptionItem item) async {
    final resolvedStyle = resolveSubscriptionStyle(
      name: item.name,
      iconKey: item.iconKey,
      colorHex: item.colorHex,
    );
    final created = await _subRepo.addSubscription(
      name: item.name,
      amount: item.amount,
      paymentDay: item.paymentDay,
      categoryName: item.category,
      accountId: item.accountId,
      accountName: item.accountName,
      emoji: item.emoji,
      iconKey: resolvedStyle.iconKey,
      colorHex: resolvedStyle.colorHex,
    );

    final newItem = item.copyWith(
      id: created.id.toString(),
      iconKey: resolvedStyle.iconKey,
      colorHex: resolvedStyle.colorHex,
    );
    if (!newItem.reminderEnabled) {
      _disabledReminderIds.add(newItem.id);
      await _saveDisabledReminderIds();
    }
    state = SubscriptionsState(
      items: [...state.items, newItem],
      isLoading: false,
    );
    await _syncNotificationForItem(newItem);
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

      // 3. State'i güncelle ve gelecek aya ertele
      SubscriptionItem? updatedItem;
      state = SubscriptionsState(
        items: state.items.map((s) {
          if (s.id == id) {
            updatedItem = s.copyWith(isPaidThisMonth: true);
            return updatedItem!;
          }
          return s;
        }).toList(),
        isLoading: false,
      );
      if (updatedItem != null) {
        await _syncNotificationForItem(updatedItem!);
      }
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

      // 3. State'i güncelle ve hatırlatıcıyı yeniden planla
      SubscriptionItem? updatedItem;
      state = SubscriptionsState(
        items: state.items.map((s) {
          if (s.id == id) {
            updatedItem = s.copyWith(isPaidThisMonth: false);
            return updatedItem!;
          }
          return s;
        }).toList(),
        isLoading: false,
      );
      if (updatedItem != null) {
        await _syncNotificationForItem(updatedItem!);
      }
      return false;
    }
  }

  Future<void> updateSubscription(SubscriptionItem item) async {
    final resolvedStyle = resolveSubscriptionStyle(
      name: item.name,
      iconKey: item.iconKey,
      colorHex: item.colorHex,
    );
    final updated = item.copyWith(
      iconKey: resolvedStyle.iconKey,
      colorHex: resolvedStyle.colorHex,
    );
    final intId = int.tryParse(updated.id);
    if (intId != null) {
      await _subRepo.updateSubscription(
        id: intId,
        name: updated.name,
        amount: updated.amount,
        paymentDay: updated.paymentDay,
        categoryName: updated.category,
        accountId: updated.accountId,
        accountName: updated.accountName,
        emoji: updated.emoji,
        iconKey: updated.iconKey,
        colorHex: updated.colorHex,
      );
    }

    if (updated.reminderEnabled) {
      _disabledReminderIds.remove(updated.id);
    } else {
      _disabledReminderIds.add(updated.id);
    }
    await _saveDisabledReminderIds();

    state = SubscriptionsState(
      items: state.items.map((s) => s.id == updated.id ? updated : s).toList(),
      isLoading: false,
    );
    await _syncNotificationForItem(updated);
  }

  Future<void> toggleReminder(String id) async {
    SubscriptionItem? updatedItem;
    state = SubscriptionsState(
      items: state.items.map((s) {
        if (s.id == id) {
          updatedItem = s.copyWith(reminderEnabled: !s.reminderEnabled);
          return updatedItem!;
        }
        return s;
      }).toList(),
      isLoading: false,
    );

    if (updatedItem != null) {
      if (updatedItem!.reminderEnabled) {
        _disabledReminderIds.remove(id);
      } else {
        _disabledReminderIds.add(id);
      }
      await _saveDisabledReminderIds();
      await _syncNotificationForItem(updatedItem!);
    }
  }

  Future<void> reload() => _loadFromDatabase();

  Future<void> removeSubscription(String id) async {
    final intId = int.tryParse(id);
    if (intId != null) {
      await _subRepo.deleteSubscription(intId);
      await CloudSyncService.markDeleted('subscriptions', intId);
      await NotificationService.cancelSubscriptionReminder(intId);
    }
    if (_disabledReminderIds.remove(id)) {
      await _saveDisabledReminderIds();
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
  final scopeKey = ref.watch(authProvider.select((u) => u.storageScopeKey));
  return SubscriptionsNotifier(SubscriptionRepository(db), scopeKey: scopeKey);
});
