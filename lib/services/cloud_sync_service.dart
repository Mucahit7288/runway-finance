import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/repositories/account_repository.dart';
import '../data/repositories/debt_repository.dart';
import '../data/repositories/subscription_repository.dart';
import '../data/repositories/transaction_repository.dart';

/// Senkronizasyon Durumu
enum CloudSyncStatus {
  idle,
  syncing,
  success,
  offline,
  notLoggedIn,
  error,
}

/// Cloud Firestore Hibrit Senkronizasyon Servisi
/// Offline-First: Yerel SQLite ve SharedPreferences verileri anında çalışır,
/// internet ve kullanıcı oturumu olduğunda Firestore ile iki yönlü sessizce eşitlenir.
class CloudSyncService extends ChangeNotifier {
  static final CloudSyncService instance = CloudSyncService._();
  CloudSyncService._();

  static const String _kLastSyncKey = 'cloud_last_sync_iso';
  static const String _tombstonePrefix = 'cloud_deleted_ids_';

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Yerelde silinen kaydın ID'sini tombstone listesine ekler.
  static Future<void> markDeleted(String collection, int id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_tombstonePrefix$collection';
      final list = prefs.getStringList(key) ?? <String>[];
      final idStr = id.toString();
      if (!list.contains(idStr)) {
        list.add(idStr);
        await prefs.setStringList(key, list);
      }
    } catch (_) {}
  }

  /// Belirli koleksiyon için yerelde silinmiş kayıt ID'lerini döner.
  static Future<Set<int>> getDeletedIds(String collection) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_tombstonePrefix$collection';
      final list = prefs.getStringList(key) ?? const <String>[];
      return list.map(int.tryParse).whereType<int>().toSet();
    } catch (_) {
      return <int>{};
    }
  }

  /// Belirli tombstone ID'lerini temizler.
  static Future<void> clearDeletedIds(
    String collection,
    Iterable<int> ids,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_tombstonePrefix$collection';
      final toRemove = ids.map((e) => e.toString()).toSet();
      final existing = prefs.getStringList(key) ?? <String>[];
      existing.removeWhere(toRemove.contains);
      await prefs.setStringList(key, existing);
    } catch (_) {}
  }

  /// Tüm koleksiyonlardaki tombstone kayıtlarını temizler (test/sıfırlama amaçlı).
  static Future<void> clearAllTombstones() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final col in const [
        'accounts',
        'transactions',
        'subscriptions',
        'debts',
      ]) {
        await prefs.remove('$_tombstonePrefix$col');
      }
    } catch (_) {}
  }

  /// Uzak Firestore belgesinin tombstone olarak silinip silinmediğini kontrol eder.
  static bool isRemoteDeleted(Map<String, dynamic> data) {
    return data['isDeleted'] == true;
  }

  CloudSyncStatus _status = CloudSyncStatus.idle;
  String _statusMessage = '';
  DateTime? _lastSyncTime;

  CloudSyncStatus get status => _status;
  String get statusMessage => _statusMessage;
  DateTime? get lastSyncTime => _lastSyncTime;
  bool get isSyncing => _status == CloudSyncStatus.syncing;

  /// Servisi başlat ve son senkronizasyon zamanını oku
  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIso = prefs.getString(_kLastSyncKey);
      if (savedIso != null && savedIso.isNotEmpty) {
        _lastSyncTime = DateTime.tryParse(savedIso);
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Kullanıcı dostu son senkronizasyon tarihi formatı
  String get formattedLastSyncTime {
    if (_lastSyncTime == null) {
      return 'Henüz senkronize edilmedi';
    }
    return DateFormat('dd.MM.yyyy HH:mm').format(_lastSyncTime!);
  }

  /// İki yönlü tam senkronizasyon:
  /// Yerel verileri (Hesaplar, İşlemler, Ayarlar) buluta yükler,
  /// Buluttaki güncel verileri yerel SQLite'a çeker.
  Future<bool> syncAll({
    required AppDatabase db,
  }) async {
    final user = _auth.currentUser;
    if (user == null) {
      _status = CloudSyncStatus.notLoggedIn;
      _statusMessage = 'Senkronizasyon için oturum açılmalıdır';
      notifyListeners();
      return false;
    }

    _status = CloudSyncStatus.syncing;
    _statusMessage = 'Bulut ile eşitleniyor...';
    notifyListeners();

    try {
      final uid = user.uid;
      final accountRepo = AccountRepository(db);
      final txRepo = TransactionRepository(db);
      final subRepo = SubscriptionRepository(db);
      final debtRepo = DebtRepository(db);
      final prefs = await SharedPreferences.getInstance();

      // 1. HESAPLARI YÜKLE & ÇEK (users/{uid}/accounts)
      await _syncAccounts(uid: uid, accountRepo: accountRepo);

      // 2. İŞLEMLERİ YÜKLE & ÇEK (users/{uid}/transactions)
      await _syncTransactions(uid: uid, txRepo: txRepo, db: db);

      // 3. ABONELİKLERİ EŞİTLE (users/{uid}/subscriptions)
      await _syncSubscriptions(uid: uid, subRepo: subRepo);

      // 4. BORÇ & ALACAKLARI EŞİTLE (users/{uid}/debts)
      await _syncDebts(uid: uid, debtRepo: debtRepo);

      // 5. AYARLARI EŞİTLE (users/{uid}/settings/data)
      await _syncSettings(uid: uid, prefs: prefs);

      // Senkronizasyon zamanını kaydet
      _lastSyncTime = DateTime.now();
      await prefs.setString(_kLastSyncKey, _lastSyncTime!.toIso8601String());

      _status = CloudSyncStatus.success;
      _statusMessage = 'Bulut senkronizasyonu tamamlandı';
      notifyListeners();
      return true;
    } on FirebaseException catch (e) {
      if (e.code == 'unavailable' || e.code == 'network-request-failed') {
        _status = CloudSyncStatus.offline;
        _statusMessage = 'İnternet bağlantısı yok (Çevrimdışı)';
      } else {
        _status = CloudSyncStatus.error;
        _statusMessage = 'Bulut hatası: ${e.message ?? e.code}';
      }
      notifyListeners();
      return false;
    } catch (e) {
      _status = CloudSyncStatus.error;
      _statusMessage = 'Senkronizasyon başarısız: $e';
      notifyListeners();
      return false;
    }
  }

  // ── 1. HESAPLARIN SENKRONİZASYONU ───────────────────────────
  Future<void> _syncAccounts({
    required String uid,
    required AccountRepository accountRepo,
  }) async {
    final accountsCollection =
        _firestore.collection('users').doc(uid).collection('accounts');
    final deletedIds = await getDeletedIds('accounts');

    // 0. Yerelde silinmiş hesap tombstone'larını buluta bildir
    for (final deletedId in deletedIds) {
      await accountsCollection.doc(deletedId.toString()).set({
        'id': deletedId,
        'isDeleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // A. Aktif yerel hesapları Firestore'a yükle
    final localAccounts = await accountRepo.getAllAccounts();
    for (final acc in localAccounts) {
      if (deletedIds.contains(acc.id)) continue;
      await accountsCollection.doc(acc.id.toString()).set({
        'id': acc.id,
        'name': acc.name,
        'type': acc.type,
        'balance': acc.balance,
        'iban': acc.iban ?? '',
        'isActive': acc.isActive,
        'createdAt': acc.createdAt.toIso8601String(),
        'isDeleted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // B. Firestore'daki uzak hesapları çek ve tombstone / ekleme uygula
    final remoteSnapshot = await accountsCollection.get();
    for (final doc in remoteSnapshot.docs) {
      final data = doc.data();
      final remoteId = data['id'] as int? ?? int.tryParse(doc.id) ?? 0;
      if (remoteId <= 0) continue;

      final exists = localAccounts.any((a) => a.id == remoteId);
      if (isRemoteDeleted(data)) {
        if (exists) {
          await accountRepo.deleteAccount(remoteId);
        }
        continue;
      }

      if (!exists && !deletedIds.contains(remoteId)) {
        final name = data['name'] as String? ?? 'Banka Hesabı';
        final type = data['type'] as String? ?? 'bankAccount';
        final balance = (data['balance'] as num?)?.toDouble() ?? 0.0;
        final iban = data['iban'] as String?;

        await accountRepo.insertAccount(
          name: name,
          type: type,
          balance: balance,
          iban: iban?.isEmpty == true ? null : iban,
        );
      }
    }
  }

  // ── 2. İŞLEMLERİN SENKRONİZASYONU ───────────────────────────
  Future<void> _syncTransactions({
    required String uid,
    required TransactionRepository txRepo,
    required AppDatabase db,
  }) async {
    final txCollection =
        _firestore.collection('users').doc(uid).collection('transactions');
    final deletedIds = await getDeletedIds('transactions');

    // 0. Yerelde silinmiş işlem tombstone'larını buluta bildir
    for (final deletedId in deletedIds) {
      await txCollection.doc(deletedId.toString()).set({
        'id': deletedId,
        'isDeleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // A. Yerel işlemleri Firestore'a yükle
    final localTxWithCat = await txRepo.getAllTransactions();
    for (final item in localTxWithCat) {
      final tx = item.transaction;
      if (deletedIds.contains(tx.id)) continue;
      final cat = item.category;
      await txCollection.doc(tx.id.toString()).set({
        'id': tx.id,
        'amount': tx.amount,
        'category': cat.name,
        'date': tx.date.toIso8601String(),
        'note': tx.note ?? '',
        'isIncome': tx.isIncome,
        'isImpulse': tx.isImpulse,
        'isDeleted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // B. Buluttan işlemleri al ve tombstone / eksik ekleme uygula
    final remoteSnapshot = await txCollection.limit(100).get();
    final localIds = localTxWithCat.map((e) => e.transaction.id).toSet();

    for (final doc in remoteSnapshot.docs) {
      final data = doc.data();
      final remoteId = data['id'] as int? ?? int.tryParse(doc.id) ?? 0;
      if (remoteId <= 0) continue;

      if (isRemoteDeleted(data)) {
        if (localIds.contains(remoteId)) {
          await txRepo.deleteTransaction(remoteId);
        }
        continue;
      }

      if (!localIds.contains(remoteId) && !deletedIds.contains(remoteId)) {
        final categoryName = data['category'] as String? ?? 'Genel';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final note = data['note'] as String?;

        await txRepo.addExpense(
          categoryName: categoryName,
          amount: amount,
          note: note?.isEmpty == true ? null : note,
        );
      }
    }
  }

  // ── 3. ABONELİKLERİN SENKRONİZASYONU ────────────────────────
  Future<void> _syncSubscriptions({
    required String uid,
    required SubscriptionRepository subRepo,
  }) async {
    final subsCollection =
        _firestore.collection('users').doc(uid).collection('subscriptions');
    final deletedIds = await getDeletedIds('subscriptions');

    // 0. Yerelde silinmiş abonelik tombstone'larını buluta bildir
    for (final deletedId in deletedIds) {
      await subsCollection.doc(deletedId.toString()).set({
        'id': deletedId,
        'isActive': false,
        'isDeleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // A. Aktif yerel abonelikleri Firestore'a yükle
    final localSubs = await subRepo.getAllSubscriptions();
    final metas = await subRepo.getAllSubscriptionMetas();
    for (final sub in localSubs) {
      if (deletedIds.contains(sub.id)) continue;
      final meta = metas[sub.id];
      await subsCollection.doc(sub.id.toString()).set({
        'id': sub.id,
        'name': sub.name,
        'amount': sub.amount,
        'paymentDay': sub.paymentDay,
        'isActive': sub.isActive,
        'emoji': meta?.emoji ?? '📄',
        'accountId': meta?.accountId,
        'accountName': meta?.accountName ?? '',
        'isDeleted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // B. Buluttaki abonelikleri çek ve tombstone / eksik ekleme uygula
    final remoteSnapshot = await subsCollection.get();
    final localIds = localSubs.map((s) => s.id).toSet();

    for (final doc in remoteSnapshot.docs) {
      final data = doc.data();
      final remoteId = data['id'] as int? ?? int.tryParse(doc.id) ?? 0;
      if (remoteId <= 0) continue;

      if (isRemoteDeleted(data) || data['isActive'] == false) {
        if (localIds.contains(remoteId)) {
          await subRepo.deleteSubscription(remoteId);
        }
        continue;
      }

      if (!localIds.contains(remoteId) && !deletedIds.contains(remoteId)) {
        final name = data['name'] as String? ?? 'Abonelik';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final paymentDay = (data['paymentDay'] as num?)?.toInt() ?? 1;
        final accountId = (data['accountId'] as num?)?.toInt();
        final accountName = data['accountName'] as String?;
        final emoji = data['emoji'] as String?;

        await subRepo.addSubscription(
          name: name,
          amount: amount,
          paymentDay: paymentDay.clamp(1, 31),
          categoryName: 'Fatura',
          accountId: accountId == 0 ? null : accountId,
          accountName: accountName?.isEmpty == true ? null : accountName,
          emoji: emoji?.isEmpty == true ? null : emoji,
        );
      }
    }
  }

  // ── 4. BORÇ VE ALACAKLARIN SENKRONİZASYONU ──────────────────
  Future<void> _syncDebts({
    required String uid,
    required DebtRepository debtRepo,
  }) async {
    final debtsCollection =
        _firestore.collection('users').doc(uid).collection('debts');
    final deletedIds = await getDeletedIds('debts');

    // 0. Yerelde silinmiş borç tombstone'larını buluta bildir
    for (final deletedId in deletedIds) {
      await debtsCollection.doc(deletedId.toString()).set({
        'id': deletedId,
        'isDeleted': true,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // A. Yerel borç/alacak kayıtlarını Firestore'a yükle
    final localDebts = await debtRepo.getAllDebts();
    for (final debt in localDebts) {
      if (deletedIds.contains(debt.id)) continue;
      await debtsCollection.doc(debt.id.toString()).set({
        'id': debt.id,
        'personName': debt.personName,
        'amount': debt.amount,
        'isDebt': debt.isDebt,
        'isOwedToMe': !debt.isDebt,
        'dueDate': debt.dueDate?.toIso8601String(),
        'isSettled': debt.isSettled,
        'isDeleted': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // B. Buluttaki borç/alacakları çek ve tombstone / eksik ekleme uygula
    final remoteSnapshot = await debtsCollection.get();
    final localIds = localDebts.map((d) => d.id).toSet();

    for (final doc in remoteSnapshot.docs) {
      final data = doc.data();
      final remoteId = data['id'] as int? ?? int.tryParse(doc.id) ?? 0;
      if (remoteId <= 0) continue;

      if (isRemoteDeleted(data)) {
        if (localIds.contains(remoteId)) {
          await debtRepo.deleteDebt(remoteId);
        }
        continue;
      }

      if (!localIds.contains(remoteId) && !deletedIds.contains(remoteId)) {
        final personName = data['personName'] as String? ?? 'Kişi';
        final amount = (data['amount'] as num?)?.toDouble() ?? 0.0;
        final isDebt = data['isDebt'] as bool? ??
            !(data['isOwedToMe'] as bool? ?? false);
        final dueDateStr = data['dueDate'] as String?;
        final dueDate = dueDateStr != null ? DateTime.tryParse(dueDateStr) : null;
        final isSettled = data['isSettled'] as bool? ?? false;

        final created = await debtRepo.addDebt(
          personName: personName,
          amount: amount,
          isDebt: isDebt,
          dueDate: dueDate,
        );
        if (isSettled) {
          await debtRepo.toggleSettled(created.id, false);
        }
      }
    }
  }

  // ── 3. AYARLARIN SENKRONİZASYONU ───────────────────────────
  Future<void> _syncSettings({
    required String uid,
    required SharedPreferences prefs,
  }) async {
    final settingsDoc = _firestore.collection('users').doc(uid).collection('settings').doc('data');

    // A. Yerel limit ve tercihleri oku
    final dailyLimit = prefs.getDouble('capital_daily_limit') ?? 1000.0;
    final monthlyLimit = prefs.getDouble('capital_monthly_limit') ?? 25000.0;
    final theme = prefs.getString('app_theme_mode') ?? 'system';
    final lang = prefs.getString('app_language') ?? 'tr';
    final apiKey = prefs.getString('gemini_api_key') ?? '';

    // B. Firestore'a gönder
    await settingsDoc.set({
      'dailySpendingLimit': dailyLimit,
      'monthlySpendingLimit': monthlyLimit,
      'themeMode': theme,
      'language': lang,
      'geminiApiKey': apiKey,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // C. Firestore'dan güncel ayarları kontrol et (eğer uzakta daha yeni varsa)
    final remoteDoc = await settingsDoc.get();
    if (remoteDoc.exists) {
      final data = remoteDoc.data();
      if (data != null) {
        if (data.containsKey('dailySpendingLimit')) {
          final rDaily = (data['dailySpendingLimit'] as num).toDouble();
          await prefs.setDouble('capital_daily_limit', rDaily);
        }
        if (data.containsKey('monthlySpendingLimit')) {
          final rMonthly = (data['monthlySpendingLimit'] as num).toDouble();
          await prefs.setDouble('capital_monthly_limit', rMonthly);
        }
      }
    }
  }
}
