import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Yerel Crash-Guard ve Hata Günlüğü Servisi.
/// Yakalanmayan Flutter/Platform hatalarını cihazda güvenli biçimde saklar.
class CrashLogService {
  CrashLogService._();
  static final CrashLogService instance = CrashLogService._();

  static const String _prefsKey = 'leita_crash_logs_v1';
  static const int _maxEntries = 25;

  final List<String> _memoryLogs = [];

  /// Küresel hata yakalayıcıları kurar (birden çok çağrıda güvenlidir).
  static void installGlobalHandlers() {
    FlutterError.onError = (FlutterErrorDetails details) {
      FlutterError.presentError(details);
      instance.recordError(
        details.exceptionAsString(),
        details.stack,
        source: 'FlutterError',
      );
    };

    PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
      instance.recordError(error, stack, source: 'PlatformDispatcher');
      return true;
    };
  }

  /// Hata kaydını belleğe ve yerel depolamaya yazar.
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String source = 'App',
  }) async {
    final now = DateTime.now().toIso8601String();
    final stackPreview = stack == null
        ? ''
        : stack.toString().split('\n').take(6).join('\n');
    final entry = '[$now][$source] $error'
        '${stackPreview.isNotEmpty ? '\n$stackPreview' : ''}';

    _memoryLogs.add(entry);
    if (_memoryLogs.length > _maxEntries) {
      _memoryLogs.removeRange(0, _memoryLogs.length - _maxEntries);
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final existing = prefs.getStringList(_prefsKey) ?? <String>[];
      existing.add(entry);
      if (existing.length > _maxEntries) {
        existing.removeRange(0, existing.length - _maxEntries);
      }
      await prefs.setStringList(_prefsKey, existing);
    } catch (_) {}
  }

  /// Kayıtlı hata günlüklerini okur.
  Future<List<String>> getLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_prefsKey);
      if (stored != null && stored.isNotEmpty) {
        return List<String>.from(stored);
      }
    } catch (_) {}
    return List<String>.from(_memoryLogs);
  }

  /// Panoya kopyalanmaya hazır tek metin çıktısı üretir.
  Future<String> exportAsText() async {
    final logs = await getLogs();
    if (logs.isEmpty) {
      return 'Kayıtlı hata günlüğü bulunamadı (0 hata).';
    }
    return logs.reversed.join('\n\n────────────────────────\n\n');
  }

  /// Hata günlüklerini temizler.
  Future<void> clearLogs() async {
    _memoryLogs.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_prefsKey);
    } catch (_) {}
  }
}
