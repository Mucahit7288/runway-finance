import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/services/cloud_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('CloudSyncService tombstone tracking', () {
    test('markDeleted persists unique IDs per collection across reloads',
        () async {
      await CloudSyncService.markDeleted('accounts', 10);
      await CloudSyncService.markDeleted('accounts', 10);
      await CloudSyncService.markDeleted('accounts', 25);
      await CloudSyncService.markDeleted('transactions', 99);
      await CloudSyncService.markDeleted('subscriptions', 4);
      await CloudSyncService.markDeleted('debts', 7);

      expect(await CloudSyncService.getDeletedIds('accounts'), {10, 25});
      expect(await CloudSyncService.getDeletedIds('transactions'), {99});
      expect(await CloudSyncService.getDeletedIds('subscriptions'), {4});
      expect(await CloudSyncService.getDeletedIds('debts'), {7});

      await CloudSyncService.clearDeletedIds('accounts', [10]);
      expect(await CloudSyncService.getDeletedIds('accounts'), {25});

      await CloudSyncService.clearAllTombstones();
      expect(await CloudSyncService.getDeletedIds('accounts'), isEmpty);
      expect(await CloudSyncService.getDeletedIds('transactions'), isEmpty);
      expect(await CloudSyncService.getDeletedIds('subscriptions'), isEmpty);
      expect(await CloudSyncService.getDeletedIds('debts'), isEmpty);
    });

    test('isRemoteDeleted evaluates isDeleted boolean strictly', () {
      expect(CloudSyncService.isRemoteDeleted({'isDeleted': true}), isTrue);
      expect(CloudSyncService.isRemoteDeleted({'isDeleted': false}), isFalse);
      expect(CloudSyncService.isRemoteDeleted({'name': 'Test'}), isFalse);
      expect(CloudSyncService.isRemoteDeleted({'isDeleted': 'true'}), isFalse);
    });
  });

  group('firestore.rules contract check', () {
    test('firestore.rules enforces owner isolation and default deny', () {
      final file = File('firestore.rules');
      expect(file.existsSync(), isTrue);
      final content = file.readAsStringSync();
      expect(content, contains("rules_version = '2';"));
      expect(content, contains('request.auth.uid == uid'));
      expect(content, contains('allow read, write: if false;'));
      expect(content, contains('subscriptions'));
      expect(content, contains('debts'));
    });
  });
}
