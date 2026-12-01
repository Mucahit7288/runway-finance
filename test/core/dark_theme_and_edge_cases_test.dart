import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/theme/app_theme.dart';
import 'package:leita_wallet/core/utils/calculation_utils.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/capital_repository.dart';
import 'package:leita_wallet/data/repositories/transaction_repository.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/auth/providers/security_lock_provider.dart';
import 'package:leita_wallet/features/dashboard/presentation/dashboard_screen.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';
import 'package:leita_wallet/features/settings/presentation/settings_screen.dart';
import 'package:leita_wallet/features/transactions/providers/account_provider.dart';
import 'package:leita_wallet/services/encrypted_backup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _StubAuthNotifier()
      : super(const UserProfile(
          name: 'Aşırı Uzun Kullanıcı İsim Testi Çok Uzun Ad Soyad Denemesi',
          email: 'cokuzun.eposta.adresi@leitawallet.app',
          isLoggedIn: true,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubSecurityNotifier extends StateNotifier<SecurityLockState>
    implements SecurityLockNotifier {
  _StubSecurityNotifier()
      : super(const SecurityLockState(
          isInitialized: true,
          biometricEnabled: true,
          pinEnabled: true,
          hasPin: true,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _StubCapitalRepo implements CapitalRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<CapitalInflow?> getActiveCapital() async => null;

  @override
  Future<void> addCapitalInflow(double amount, DateTime? targetDate) async {}
}

class _StubTxRepo implements TransactionRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<TransactionWithCategory>> getAllTransactions() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _StubAccountRepo implements AccountRepository {
  @override
  AppDatabase get db => throw UnimplementedError();

  @override
  Future<List<AccountItem>> getAllAccounts() async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Edge-case resilience (NaN, Infinity, zero, corrupt JSON)', () {
    test('CalculationUtils.formatCurrency handles NaN, Infinity and large sums',
        () {
      expect(CalculationUtils.formatCurrency(double.nan), '0,00 ₺');
      expect(CalculationUtils.formatCurrency(double.infinity), '0,00 ₺');
      expect(
          CalculationUtils.formatCurrency(double.negativeInfinity), '0,00 ₺');
      expect(CalculationUtils.formatCurrency(0), '0,00 ₺');
      expect(CalculationUtils.formatCurrency(1234567.89), '1.234.567,89 ₺');
    });

    test('EncryptedBackupService cleanly rejects corrupt non-JSON content', () {
      expect(
        () => EncryptedBackupService.instance.decryptPayload(
          'CORRUPT{{{NOT_JSON',
          '123456',
        ),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('Dark Mode & Small Screen (360x640) UI checks', () {
    testWidgets(
        'DashboardScreen & SettingsScreen render cleanly in Dark Theme at 360x640',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final dashCap = CapitalNotifier(_StubCapitalRepo(), _StubTxRepo());
      final dashAcc = AccountsNotifier(_StubAccountRepo());

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('dark_dash'),
          overrides: [
            authProvider.overrideWith((_) => _StubAuthNotifier()),
            capitalProvider.overrideWith((_) => dashCap),
            accountsProvider.overrideWith((_) => dashAcc),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const DashboardScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('TOPLAM VARLIK'), findsOneWidget);

      final setCap = CapitalNotifier(_StubCapitalRepo(), _StubTxRepo());
      final setAcc = AccountsNotifier(_StubAccountRepo());
      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('dark_settings'),
          overrides: [
            authProvider.overrideWith((_) => _StubAuthNotifier()),
            capitalProvider.overrideWith((_) => setCap),
            accountsProvider.overrideWith((_) => setAcc),
            securityLockProvider.overrideWith((_) => _StubSecurityNotifier()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.dark,
            home: const SettingsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Biyometrik / PIN Kilidi Aktif'), findsOneWidget);
    });
  });
}
