import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/data/database/app_database.dart';
import 'package:leita_wallet/data/repositories/account_repository.dart';
import 'package:leita_wallet/data/repositories/subscription_repository.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Multi-Account Isolation (Auth + DB)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('computeScopeKey produces distinct deterministic keys per account', () {
      const loggedOut = UserProfile(isLoggedIn: false, email: 'a@test.com');
      expect(loggedOut.storageScopeKey, isEmpty);

      const accA1 = UserProfile(isLoggedIn: true, email: 'Ali@Example.com');
      const accA2 = UserProfile(isLoggedIn: true, email: ' ali@example.com ');
      const accB = UserProfile(isLoggedIn: true, email: 'ayse@example.com');
      const accUid = UserProfile(
        isLoggedIn: true,
        email: 'ali@example.com',
        firebaseUid: 'fb_uid_123',
      );

      expect(accA1.storageScopeKey, startsWith('u_'));
      expect(accA1.storageScopeKey, equals(accA2.storageScopeKey));
      expect(accA1.storageScopeKey, isNot(equals(accB.storageScopeKey)));
      expect(accUid.storageScopeKey, isNot(equals(accA1.storageScopeKey)));

      expect(
        UserProfile.scopedPrefKey('budget_daily_spending_limit', ''),
        'budget_daily_spending_limit',
      );
      expect(
        UserProfile.scopedPrefKey(
          'budget_daily_spending_limit',
          accA1.storageScopeKey,
        ),
        'budget_daily_spending_limit_${accA1.storageScopeKey}',
      );
    });

    test('switching accounts in AuthNotifier does not leak name or profile', () async {
      final notifier = AuthNotifier();
      await notifier.register(
        name: 'Ali Yılmaz',
        email: 'ali@test.com',
        password: 'password123',
      );
      expect(notifier.state.isLoggedIn, isTrue);
      expect(notifier.state.name, 'Ali Yılmaz');
      final aliScope = notifier.state.storageScopeKey;

      await notifier.logout();
      expect(notifier.state.isLoggedIn, isFalse);
      expect(notifier.state.storageScopeKey, isEmpty);

      await notifier.register(
        name: 'Ayşe Demir',
        email: 'ayse@test.com',
        password: 'password456',
      );
      expect(notifier.state.name, 'Ayşe Demir');
      expect(notifier.state.email, 'ayse@test.com');
      expect(notifier.state.storageScopeKey, isNot(equals(aliScope)));

      // Tekrar Ali ile giriş yapınca Ali'nin profili geri gelir
      await notifier.logout();
      await notifier.loginWithCredentials(
        email: 'ali@test.com',
        password: 'password123',
      );
      expect(notifier.state.name, 'Ali Yılmaz');
      expect(notifier.state.storageScopeKey, equals(aliScope));
    });

    test('separate AppDatabase instances isolate subscriptions and accounts', () async {
      final dbA = AppDatabase.forTesting(NativeDatabase.memory());
      final dbB = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(() async {
        await dbA.close();
        await dbB.close();
      });

      final subRepoA = SubscriptionRepository(dbA);
      final subRepoB = SubscriptionRepository(dbB);
      final accRepoA = AccountRepository(dbA);
      final accRepoB = AccountRepository(dbB);

      await subRepoA.addSubscription(
        name: 'Netflix',
        amount: 149.99,
        paymentDay: 15,
        categoryName: 'Eğlence',
      );
      await accRepoA.insertAccount(
        name: 'Akbank',
        type: 'Banka Hesabı',
        balance: 5000,
      );

      final subsA = await subRepoA.getAllSubscriptions();
      final subsB = await subRepoB.getAllSubscriptions();
      final accsA = await accRepoA.getAllAccounts();
      final accsB = await accRepoB.getAllAccounts();

      expect(subsA.length, 1);
      expect(subsB, isEmpty);
      expect(accsA.length, 1);
      expect(accsB, isEmpty);
    });
  });
}
