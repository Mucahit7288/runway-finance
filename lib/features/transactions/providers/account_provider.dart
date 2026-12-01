import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_provider.dart';
import '../../../data/repositories/account_repository.dart';
import '../../../services/cloud_sync_service.dart';

export '../../../data/repositories/account_repository.dart'
    show AccountItem, AccountType;

class AccountsNotifier extends StateNotifier<List<AccountItem>> {
  final AccountRepository _repo;
  late final Future<void> _initialLoadFuture;
  Future<void>? _inFlightLoadFuture;
  Future<void> _mutationTail = Future.value();
  int _mutationVersion = 0;
  int _activeMutations = 0;

  AccountsNotifier(this._repo) : super(const []) {
    final initialFuture = _performLoadAccounts();
    _initialLoadFuture = initialFuture;
    _inFlightLoadFuture = initialFuture;
  }

  Future<void> _performLoadAccounts() async {
    final startVersion = _mutationVersion;
    try {
      final accounts = await _repo.getAllAccounts();
      if (mounted &&
          _activeMutations == 0 &&
          _mutationVersion == startVersion) {
        state = accounts;
      }
    } catch (_) {
      if (mounted &&
          _activeMutations == 0 &&
          _mutationVersion == startVersion) {
        state = const [];
      }
    } finally {
      _inFlightLoadFuture = null;
    }
  }

  Future<void> _awaitReadyForMutation() async {
    await _initialLoadFuture;
    final inFlight = _inFlightLoadFuture;
    if (inFlight != null) {
      await inFlight;
    }
  }

  Future<T> _runSerialized<T>(Future<T> Function() action) {
    final next = _mutationTail.then((_) async {
      await _awaitReadyForMutation();
      _activeMutations++;
      _mutationVersion++;
      try {
        return await action();
      } finally {
        _activeMutations--;
        _mutationVersion++;
      }
    });
    _mutationTail = next.then((_) {}, onError: (_) {});
    return next;
  }

  Future<void> loadAccounts() {
    final inFlight = _inFlightLoadFuture;
    if (inFlight != null) {
      return inFlight;
    }
    final future = _performLoadAccounts();
    _inFlightLoadFuture = future;
    return future;
  }

  Future<AccountItem> addAccount({
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) {
    return _runSerialized(() async {
      final created = await _repo.insertAccount(
        name: name,
        type: type,
        balance: balance,
        iban: iban,
      );
      if (mounted) {
        state = [...state, created];
      }
      return created;
    });
  }

  Future<void> updateAccount({
    required int id,
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) {
    return _runSerialized(() async {
      if (!mounted) return;
      await _repo.updateAccount(
        id: id,
        name: name,
        type: type,
        balance: balance,
        iban: iban,
      );

      if (mounted) {
        state = state.map((a) {
          if (a.id == id) {
            return a.copyWith(
              name: name,
              type: type,
              balance: balance,
              iban: iban,
            );
          }
          return a;
        }).toList();
      }
    });
  }

  Future<void> deleteAccount(int id) {
    return _runSerialized(() async {
      if (!mounted) return;
      await _repo.deleteAccount(id);
      await CloudSyncService.markDeleted('accounts', id);
      if (mounted) {
        state = state.where((a) => a.id != id).toList();
      }
    });
  }

  /// Hesaptan para düşme (örn: abonelik ödendiğinde)
  Future<void> deductFromAccount(int accountId, double amount) {
    return _runSerialized(() async {
      if (!mounted) return;
      final account = state.cast<AccountItem?>().firstWhere(
            (a) => a?.id == accountId,
            orElse: () => null,
          );
      if (account == null) return;

      final newBalance = account.balance - amount;
      await _repo.updateBalance(accountId, newBalance);

      if (mounted) {
        state = state.map((a) {
          if (a.id == accountId) {
            return a.copyWith(balance: newBalance);
          }
          return a;
        }).toList();
      }
    });
  }

  /// Hesaba para iade etme (örn: abonelik ödenmediye alındığında)
  Future<void> refundToAccount(int accountId, double amount) {
    return _runSerialized(() async {
      if (!mounted) return;
      final account = state.cast<AccountItem?>().firstWhere(
            (a) => a?.id == accountId,
            orElse: () => null,
          );
      if (account == null) return;

      final newBalance = account.balance + amount;
      await _repo.updateBalance(accountId, newBalance);

      if (mounted) {
        state = state.map((a) {
          if (a.id == accountId) {
            return a.copyWith(balance: newBalance);
          }
          return a;
        }).toList();
      }
    });
  }
}

final accountRepositoryProvider = Provider<AccountRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  return AccountRepository(db);
});

final accountsProvider =
    StateNotifierProvider<AccountsNotifier, List<AccountItem>>((ref) {
  final repo = ref.watch(accountRepositoryProvider);
  return AccountsNotifier(repo);
});

/// Toplam hesap varlığı (tüm hesapların bakiyelerinin toplamı)
final totalAccountsBalanceProvider = Provider<double>((ref) {
  final accounts = ref.watch(accountsProvider);
  return accounts.fold<double>(0.0, (sum, a) => sum + a.balance);
});
