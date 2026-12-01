import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/utils/crash_log_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const prefsKey = 'leita_crash_logs_v1';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await CrashLogService.instance.clearLogs();
  });

  tearDown(() async {
    await CrashLogService.instance.clearLogs();
  });

  group('CrashLogService', () {
    test('getLogs returns empty list and exportAsText returns empty message initially',
        () async {
      final logs = await CrashLogService.instance.getLogs();
      final exported = await CrashLogService.instance.exportAsText();

      expect(logs, isEmpty);
      expect(exported, 'Kayıtlı hata günlüğü bulunamadı (0 hata).');
    });

    test('recordError stores formatted entry with source and max 6 stack lines',
        () async {
      final longStack = StackTrace.fromString(
        List.generate(10, (i) => '#$i line_$i (package:leita_wallet/a.dart:$i:1)')
            .join('\n'),
      );

      await CrashLogService.instance.recordError(
        StateError('Test crash'),
        longStack,
        source: 'FlutterError',
      );

      final logs = await CrashLogService.instance.getLogs();
      expect(logs, hasLength(1));
      final entry = logs.single;

      expect(entry, contains('[FlutterError] Bad state: Test crash'));
      expect(entry, contains('#0 line_0'));
      expect(entry, contains('#5 line_5'));
      expect(entry, isNot(contains('#6 line_6')));

      // Verify ISO-8601 timestamp prefix inside brackets
      final tsMatch = RegExp(r'^\[([^\]]+)\]\[FlutterError\]').firstMatch(entry);
      expect(tsMatch, isNotNull);
      expect(DateTime.tryParse(tsMatch!.group(1)!), isNotNull);

      // Verify SharedPreferences persistence
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(prefsKey);
      expect(stored, isNotNull);
      expect(stored, hasLength(1));
      expect(stored!.single, entry);
    });

    test('recordError handles null stack trace with default source', () async {
      await CrashLogService.instance.recordError('Simple error', null);

      final logs = await CrashLogService.instance.getLogs();
      expect(logs, hasLength(1));
      expect(logs.single, endsWith('[App] Simple error'));
    });

    test('caps stored logs at 25 entries as a circular FIFO buffer', () async {
      for (int i = 1; i <= 30; i++) {
        await CrashLogService.instance.recordError('error-$i', null);
      }

      final logs = await CrashLogService.instance.getLogs();
      expect(logs, hasLength(25));
      expect(logs.first, contains('error-6'));
      expect(logs.last, contains('error-30'));
      expect(logs.any((e) => e.contains('error-5\n') || e.endsWith('error-5')),
          isFalse);
      expect(logs.any((e) => e.endsWith('error-1')), isFalse);

      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(prefsKey);
      expect(stored, hasLength(25));
      expect(stored!.first, contains('error-6'));
      expect(stored.last, contains('error-30'));
    });

    test('getLogs returns a defensive copy that does not mutate internal state',
        () async {
      await CrashLogService.instance.recordError('only-entry', null);

      final logs = await CrashLogService.instance.getLogs();
      logs.add('tampered');

      final logsAfter = await CrashLogService.instance.getLogs();
      expect(logsAfter, hasLength(1));
      expect(logsAfter.single, contains('only-entry'));
    });

    test('exportAsText outputs populated logs in reverse chronological order with separator',
        () async {
      await CrashLogService.instance.recordError('first-error', null);
      await CrashLogService.instance.recordError('second-error', null);
      await CrashLogService.instance.recordError('third-error', null);

      final exported = await CrashLogService.instance.exportAsText();
      final parts = exported.split('\n\n────────────────────────\n\n');

      expect(parts, hasLength(3));
      expect(parts[0], contains('third-error'));
      expect(parts[1], contains('second-error'));
      expect(parts[2], contains('first-error'));
    });

    test('clearLogs removes entries from both memory and SharedPreferences',
        () async {
      await CrashLogService.instance.recordError('to-be-cleared', null);
      expect(await CrashLogService.instance.getLogs(), hasLength(1));

      await CrashLogService.instance.clearLogs();

      expect(await CrashLogService.instance.getLogs(), isEmpty);
      expect(
        await CrashLogService.instance.exportAsText(),
        'Kayıtlı hata günlüğü bulunamadı (0 hata).',
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList(prefsKey), isNull);
    });
  });
}
