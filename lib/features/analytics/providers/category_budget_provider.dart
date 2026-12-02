import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../services/encrypted_backup_service.dart';
import '../../auth/providers/auth_provider.dart';
import '../../dashboard/providers/capital_provider.dart';

/// Aylık kategori bütçesi kullanım seviyesi.
enum CategoryBudgetLevel { ok, warning, exceeded }

/// Tek bir kategori için aylık bütçe limit/harcama özeti.
@immutable
class CategoryBudgetStatus {
  final String category;
  final double limit;
  final double spent;

  const CategoryBudgetStatus({
    required this.category,
    required this.limit,
    required this.spent,
  });

  double get remaining => limit - spent;

  double get ratio => limit > 0 ? spent / limit : 0;

  CategoryBudgetLevel get level {
    final currentRatio = ratio;
    if (currentRatio >= 1.0) return CategoryBudgetLevel.exceeded;
    if (currentRatio >= 0.75) return CategoryBudgetLevel.warning;
    return CategoryBudgetLevel.ok;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CategoryBudgetStatus &&
          runtimeType == other.runtimeType &&
          category == other.category &&
          limit == other.limit &&
          spent == other.spent;

  @override
  int get hashCode => Object.hash(category, limit, spent);
}

/// Türkçe karakter duyarlı kategori adı normalizasyonu.
String _normalizeCategory(String input) {
  return input
      .replaceAll('İ', 'i')
      .replaceAll('I', 'ı')
      .toLowerCase()
      .replaceAll('\u0307', '')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');
}

String _firstWord(String normalized) {
  if (normalized.isEmpty) return '';
  final parts = normalized.split(RegExp(r'[\s&/\-]+'));
  for (final part in parts) {
    if (part.isNotEmpty) return part;
  }
  return '';
}

bool _isIncomeCategory(String normalized) {
  if (normalized.isEmpty) return false;
  if (normalized == 'maaş' ||
      normalized == 'gelir' ||
      _firstWord(normalized) == 'maaş' ||
      normalized.contains('gelir')) {
    return true;
  }
  return false;
}

/// Verilen bütçe haritası ve işlemlerden bu ayki kategori durumlarını hesaplar.
@visibleForTesting
List<CategoryBudgetStatus> computeCategoryBudgetStatuses(
  Map<String, double> budgets,
  List<TransactionEntry> transactions, {
  DateTime? now,
}) {
  if (budgets.isEmpty) return const [];

  final referenceNow = now ?? DateTime.now();
  final validBudgets = <String, double>{};
  final normalizedToKey = <String, String>{};
  final firstWordToKey = <String, String>{};

  for (final entry in budgets.entries) {
    final key = entry.key.trim();
    final limit = entry.value;
    if (key.isEmpty || !limit.isFinite || limit <= 0) continue;
    validBudgets[key] = limit;
    final norm = _normalizeCategory(key);
    normalizedToKey.putIfAbsent(norm, () => key);
    final fw = _firstWord(norm);
    if (fw.isNotEmpty) {
      firstWordToKey.putIfAbsent(fw, () => key);
    }
  }

  if (validBudgets.isEmpty) return const [];

  final spentByBudgetKey = <String, double>{
    for (final key in validBudgets.keys) key: 0.0,
  };

  for (final tx in transactions) {
    if (tx.date.year != referenceNow.year ||
        tx.date.month != referenceNow.month) {
      continue;
    }
    if (!tx.amount.isFinite || tx.amount <= 0) continue;

    final txNorm = _normalizeCategory(tx.category);
    if (_isIncomeCategory(txNorm)) continue;

    String? matchedKey = normalizedToKey[txNorm];
    matchedKey ??= firstWordToKey[_firstWord(txNorm)];

    if (matchedKey != null) {
      spentByBudgetKey[matchedKey] =
          (spentByBudgetKey[matchedKey] ?? 0.0) + tx.amount;
    }
  }

  final statuses = validBudgets.entries
      .map(
        (entry) => CategoryBudgetStatus(
          category: entry.key,
          limit: entry.value,
          spent: spentByBudgetKey[entry.key] ?? 0.0,
        ),
      )
      .toList()
    ..sort((a, b) {
      final ratioCmp = b.ratio.compareTo(a.ratio);
      if (ratioCmp != 0) return ratioCmp;
      final spentCmp = b.spent.compareTo(a.spent);
      if (spentCmp != 0) return spentCmp;
      return a.category.compareTo(b.category);
    });

  return statuses;
}

/// Kategori bazlı aylık bütçe limitlerini `SharedPreferences` üzerinde yönetir.
class CategoryBudgetNotifier extends StateNotifier<Map<String, double>> {
  static const String _prefKey = EncryptedBackupService.prefCategoryBudgets;
  final String scopeKey;

  late final Future<void> _initialLoadFuture;
  Future<void> _mutationTail = Future<void>.value();

  CategoryBudgetNotifier({this.scopeKey = ''}) : super(const {}) {
    _initialLoadFuture = _load();
  }

  String get _scopedPrefKey => UserProfile.scopedPrefKey(_prefKey, scopeKey);

  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final next = _mutationTail.then((_) async {
      await _initialLoadFuture;
      return await action();
    });
    _mutationTail = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_scopedPrefKey);
      final parsed = _parseStoredMap(raw);
      if (!mounted) return;
      state = Map<String, double>.unmodifiable(parsed);
    } catch (_) {
      if (!mounted) return;
      state = const {};
    }
  }

  Map<String, double> _parseStoredMap(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      final result = <String, double>{};
      for (final entry in decoded.entries) {
        final key = entry.key.toString().trim();
        final value = entry.value;
        if (key.isEmpty || value is! num) continue;
        final limit = value.toDouble();
        if (!limit.isFinite || limit <= 0) continue;
        result[key] = limit;
      }
      return result;
    } catch (_) {
      return const {};
    }
  }

  /// Dışarıdan (örn. yedek geri yükleme sonrası) limitleri yeniden yükler.
  Future<void> reload() => _runSerialized(_load);

  /// Bir kategori için aylık harcama üst sınırı belirler veya günceller.
  Future<void> setLimit(String category, double limit) {
    return _runSerialized(() async {
      final trimmed = category.trim();
      if (trimmed.isEmpty || !limit.isFinite || limit <= 0) return;

      final next = Map<String, double>.from(state);
      next[trimmed] = limit;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_scopedPrefKey, jsonEncode(next));

      if (!mounted) return;
      state = Map<String, double>.unmodifiable(next);
    });
  }

  /// Belirtilen kategorinin aylık bütçe limitini kaldırır.
  Future<void> removeLimit(String category) {
    return _runSerialized(() async {
      final trimmed = category.trim();
      if (trimmed.isEmpty) return;

      final next = Map<String, double>.from(state);
      var removed = next.remove(trimmed) != null;
      if (!removed) {
        final targetNorm = _normalizeCategory(trimmed);
        final matchKey = next.keys.cast<String?>().firstWhere(
              (k) => k != null && _normalizeCategory(k) == targetNorm,
              orElse: () => null,
            );
        if (matchKey != null) {
          next.remove(matchKey);
          removed = true;
        }
      }

      if (!removed) return;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_scopedPrefKey, jsonEncode(next));

      if (!mounted) return;
      state = Map<String, double>.unmodifiable(next);
    });
  }
}

final categoryBudgetsProvider =
    StateNotifierProvider<CategoryBudgetNotifier, Map<String, double>>((ref) {
  final scopeKey = ref.watch(authProvider.select((u) => u.storageScopeKey));
  return CategoryBudgetNotifier(scopeKey: scopeKey);
});

final categoryBudgetStatusesProvider =
    Provider<List<CategoryBudgetStatus>>((ref) {
  final budgets = ref.watch(categoryBudgetsProvider);
  final transactions = ref.watch(
    capitalProvider.select((state) => state.recentTransactions),
  );
  return computeCategoryBudgetStatuses(budgets, transactions);
});
