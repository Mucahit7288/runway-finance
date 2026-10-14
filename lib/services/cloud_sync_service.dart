import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/database/app_database.dart';
import '../data/repositories/account_repository.dart';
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

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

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
      final prefs = await SharedPreferences.getInstance();

      // 1. HESAPLARI YÜKLE & ÇEK (users/{uid}/accounts)
      await _syncAccounts(uid: uid, accountRepo: accountRepo);

      // 2. İŞLEMLERİ YÜKLE & ÇEK (users/{uid}/transactions)
      await _syncTransactions(uid: uid, txRepo: txRepo, db: db);

      // 3. AYARLARI EŞİTLE (users/{uid}/settings/data)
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
    final accountsCollection = _firestore.collection('users').doc(uid).collection('accounts');

    // A. Yerel hesapları Firestore'a yükle
    final localAccounts = await accountRepo.getAllAccounts();
    for (final acc in localAccounts) {
      await accountsCollection.doc(acc.id.toString()).set({
        'id': acc.id,
        'name': acc.name,
        'type': acc.type,
        'balance': acc.balance,
        'iban': acc.iban ?? '',
        'isActive': acc.isActive,
        'createdAt': acc.createdAt.toIso8601String(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // B. Firestore'daki uzak hesapları al ve yerelde eksikse ekle
    final remoteSnapshot = await accountsCollection.get();
    for (final doc in remoteSnapshot.docs) {
      final data = doc.data();
      final remoteId = data['id'] as int? ?? int.tryParse(doc.id) ?? 0;
      final exists = localAccounts.any((a) => a.id == remoteId);

      if (!exists && remoteId > 0) {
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
    final txCollection = _firestore.collection('users').doc(uid).collection('transactions');

    // A. Yerel işlemleri Firestore'a yükle
    final localTxWithCat = await txRepo.getAllTransactions();
    for (final item in localTxWithCat) {
      final tx = item.transaction;
      final cat = item.category;
      await txCollection.doc(tx.id.toString()).set({
        'id': tx.id,
        'amount': tx.amount,
        'category': cat.name,
        'date': tx.date.toIso8601String(),
        'note': tx.note ?? '',
        'isIncome': tx.isIncome,
        'isImpulse': tx.isImpulse,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    // B. Buluttan eksik işlemleri al
    final remoteSnapshot = await txCollection.limit(50).get();
    final localIds = localTxWithCat.map((e) => e.transaction.id).toSet();

    for (final doc in remoteSnapshot.docs) {
      final data = doc.data();
      final remoteId = data['id'] as int? ?? int.tryParse(doc.id) ?? 0;

      if (!localIds.contains(remoteId) && remoteId > 0) {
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
