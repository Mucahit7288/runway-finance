import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/database_provider.dart';
import '../../../data/repositories/account_repository.dart';

export '../../../data/repositories/account_repository.dart'
    show AccountItem, AccountType;

class AccountsNotifier extends StateNotifier<List<AccountItem>> {
  final AccountRepository _repo;

  AccountsNotifier(this._repo) : super(const []) {
    loadAccounts();
  }

  Future<void> loadAccounts() async {
    try {
      final accounts = await _repo.getAllAccounts();
      state = accounts;
    } catch (_) {
      state = const [];
    }
  }

  Future<AccountItem> addAccount({
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) async {
    final created = await _repo.insertAccount(
      name: name,
      type: type,
      balance: balance,
      iban: iban,
    );
    state = [...state, created];
    return created;
  }

  Future<void> updateAccount({
    required int id,
    required String name,
    required String type,
    required double balance,
    String? iban,
  }) async {
    await _repo.updateAccount(
      id: id,
      name: name,
      type: type,
      balance: balance,
      iban: iban,
    );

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

  Future<void> deleteAccount(int id) async {
    await _repo.deleteAccount(id);
    state = state.where((a) => a.id != id).toList();
  }

  /// Hesaptan para düşme (örn: abonelik ödendiğinde)
  Future<void> deductFromAccount(int accountId, double amount) async {
    final account = state.cast<AccountItem?>().firstWhere(
          (a) => a?.id == accountId,
          orElse: () => null,
        );
    if (account == null) return;

    final newBalance = account.balance - amount;
    await _repo.updateBalance(accountId, newBalance);

    state = state.map((a) {
      if (a.id == accountId) {
        return a.copyWith(balance: newBalance);
      }
      return a;
    }).toList();
  }

  /// Hesaba para iade etme (örn: abonelik ödenmediye alındığında)
  Future<void> refundToAccount(int accountId, double amount) async {
    final account = state.cast<AccountItem?>().firstWhere(
          (a) => a?.id == accountId,
          orElse: () => null,
        );
    if (account == null) return;

    final newBalance = account.balance + amount;
    await _repo.updateBalance(accountId, newBalance);

    state = state.map((a) {
      if (a.id == accountId) {
        return a.copyWith(balance: newBalance);
      }
      return a;
    }).toList();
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
