import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/database/app_database.dart';
import '../../features/auth/providers/auth_provider.dart';

/// Kullanıcıya göre izole edilen Global AppDatabase Provider'ı
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final scopeKey = ref.watch(authProvider.select((u) => u.storageScopeKey));
  final dbFileName = scopeKey.isEmpty
      ? 'leita_wallet.sqlite'
      : 'leita_wallet_$scopeKey.sqlite';
  final db = AppDatabase(dbFileName: dbFileName);
  ref.onDispose(() => db.close());
  return db;
});
