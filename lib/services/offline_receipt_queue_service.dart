import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ai_vision_service.dart';

enum QueuedReceiptStatus { pending, processing, completed, failed }

class QueuedReceiptItem {
  final String id;
  final String? filePath;
  final String? rawText;
  final bool isPdf;
  final DateTime createdAt;
  final QueuedReceiptStatus status;
  final String? errorMessage;
  final Map<String, dynamic>? parsedResult;

  const QueuedReceiptItem({
    required this.id,
    this.filePath,
    this.rawText,
    this.isPdf = false,
    required this.createdAt,
    this.status = QueuedReceiptStatus.pending,
    this.errorMessage,
    this.parsedResult,
  });

  QueuedReceiptItem copyWith({
    String? id,
    String? filePath,
    String? rawText,
    bool? isPdf,
    DateTime? createdAt,
    QueuedReceiptStatus? status,
    String? errorMessage,
    Map<String, dynamic>? parsedResult,
  }) {
    return QueuedReceiptItem(
      id: id ?? this.id,
      filePath: filePath ?? this.filePath,
      rawText: rawText ?? this.rawText,
      isPdf: isPdf ?? this.isPdf,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      errorMessage: errorMessage ?? this.errorMessage,
      parsedResult: parsedResult ?? this.parsedResult,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'filePath': filePath,
        'rawText': rawText,
        'isPdf': isPdf,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        'errorMessage': errorMessage,
        'parsedResult': parsedResult,
      };

  factory QueuedReceiptItem.fromJson(Map<String, dynamic> json) {
    final statusName = json['status']?.toString() ?? 'pending';
    final status = QueuedReceiptStatus.values.firstWhere(
      (s) => s.name == statusName,
      orElse: () => QueuedReceiptStatus.pending,
    );
    return QueuedReceiptItem(
      id: json['id']?.toString() ?? '',
      filePath: json['filePath']?.toString(),
      rawText: json['rawText']?.toString(),
      isPdf: json['isPdf'] == true,
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      status: status,
      errorMessage: json['errorMessage']?.toString(),
      parsedResult: json['parsedResult'] is Map
          ? Map<String, dynamic>.from(json['parsedResult'] as Map)
          : null,
    );
  }
}

class OfflineReceiptQueueState {
  final bool isOnline;
  final bool isProcessing;
  final List<QueuedReceiptItem> pendingItems;
  final List<QueuedReceiptItem> completedResults;

  const OfflineReceiptQueueState({
    this.isOnline = true,
    this.isProcessing = false,
    this.pendingItems = const [],
    this.completedResults = const [],
  });

  int get pendingCount => pendingItems.length;
  int get completedCount => completedResults.length;

  OfflineReceiptQueueState copyWith({
    bool? isOnline,
    bool? isProcessing,
    List<QueuedReceiptItem>? pendingItems,
    List<QueuedReceiptItem>? completedResults,
  }) {
    return OfflineReceiptQueueState(
      isOnline: isOnline ?? this.isOnline,
      isProcessing: isProcessing ?? this.isProcessing,
      pendingItems: pendingItems ?? this.pendingItems,
      completedResults: completedResults ?? this.completedResults,
    );
  }
}

typedef ReceiptFileAnalyzer = Future<Map<String, dynamic>> Function(
  File file,
  String apiKey,
);

/// Çevrimdışı Fiş/Dekont Kuyruğu ve Bağlantı İzleyici.
class OfflineReceiptQueueNotifier
    extends StateNotifier<OfflineReceiptQueueState> {
  static const String _prefsKey = 'leita_offline_receipt_queue_v1';

  final ReceiptFileAnalyzer _analyzer;
  final bool _listenConnectivity;
  final Future<String> Function()? _apiKeyProvider;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  bool _initialized = false;

  OfflineReceiptQueueNotifier({
    ReceiptFileAnalyzer? analyzer,
    this._listenConnectivity = true,
    this._apiKeyProvider,
  })  : _analyzer = analyzer ??
            ((file, key) => AiVisionService.instance
                .analyzeExpenseScreenshot(image: file, apiKey: key)),
        super(const OfflineReceiptQueueState()) {
    _init();
  }

  static bool hasActiveConnectivity(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<void> _init() async {
    await _loadFromPrefs();
    if (_listenConnectivity) {
      await _initConnectivity();
    }
    _initialized = true;
  }

  Future<void> _initConnectivity() async {
    try {
      final connectivity = Connectivity();
      final initial = await connectivity.checkConnectivity();
      final online = hasActiveConnectivity(initial);
      if (!mounted) return;
      state = state.copyWith(isOnline: online);
      _connectivitySub = connectivity.onConnectivityChanged.listen((results) {
        final nowOnline = hasActiveConnectivity(results);
        final wasOffline = !state.isOnline;
        if (!mounted) return;
        state = state.copyWith(isOnline: nowOnline);
        if (nowOnline &&
            (wasOffline || state.pendingItems.isNotEmpty) &&
            !state.isProcessing) {
          _autoProcessWithProviderKey();
        }
      });
    } catch (_) {
      // Test veya masaüstü ortamlarında connectivity plugin yoksa online kabul et
    }
  }

  Future<void> _autoProcessWithProviderKey() async {
    final key = await (_apiKeyProvider?.call() ?? Future.value(''));
    await processQueue(apiKey: key);
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final pendingList = (decoded['pending'] as List<dynamic>? ?? [])
            .whereType<Map>()
            .map((m) => QueuedReceiptItem.fromJson(Map<String, dynamic>.from(m)))
            .toList();
        final completedList = (decoded['completed'] as List<dynamic>? ?? [])
            .whereType<Map>()
            .map((m) => QueuedReceiptItem.fromJson(Map<String, dynamic>.from(m)))
            .toList();
        if (!mounted) return;
        state = state.copyWith(
          pendingItems: pendingList,
          completedResults: completedList,
        );
      }
    } catch (_) {}
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode({
        'pending': state.pendingItems.map((e) => e.toJson()).toList(),
        'completed': state.completedResults.map((e) => e.toJson()).toList(),
      });
      await prefs.setString(_prefsKey, encoded);
    } catch (_) {}
  }

  @visibleForTesting
  void setOnlineForTest(bool isOnline) {
    final wasOffline = !state.isOnline;
    state = state.copyWith(isOnline: isOnline);
    if (isOnline && wasOffline && state.pendingItems.isNotEmpty && _initialized) {
      // Testte açıkça processQueue çağrılabilir veya key provider varsa otomatik akar
    }
  }

  Future<QueuedReceiptItem> enqueueFile(File file) async {
    final isPdf = file.path.toLowerCase().endsWith('.pdf');
    final item = QueuedReceiptItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      filePath: file.path,
      isPdf: isPdf,
      createdAt: DateTime.now(),
      status: QueuedReceiptStatus.pending,
    );
    state = state.copyWith(pendingItems: [...state.pendingItems, item]);
    await _saveToPrefs();
    return item;
  }

  Future<QueuedReceiptItem> enqueueText(String rawText) async {
    final item = QueuedReceiptItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      rawText: rawText,
      isPdf: false,
      createdAt: DateTime.now(),
      status: QueuedReceiptStatus.pending,
    );
    state = state.copyWith(pendingItems: [...state.pendingItems, item]);
    await _saveToPrefs();
    return item;
  }

  /// Bekleyen fişleri sırayla işler; internet yoksa bekletir.
  Future<int> processQueue({required String apiKey}) async {
    if (!state.isOnline || state.isProcessing || state.pendingItems.isEmpty) {
      return 0;
    }

    state = state.copyWith(isProcessing: true);
    int processedCount = 0;

    final remaining = <QueuedReceiptItem>[];
    final newlyCompleted = <QueuedReceiptItem>[];

    for (final item in state.pendingItems) {
      if (!mounted || !state.isOnline) {
        remaining.add(item);
        continue;
      }

      try {
        Map<String, dynamic> parsed;
        if (item.filePath != null && item.filePath!.isNotEmpty) {
          final file = File(item.filePath!);
          if (!file.existsSync()) {
            remaining.add(
              item.copyWith(
                status: QueuedReceiptStatus.failed,
                errorMessage: 'Dosya artık erişilebilir değil.',
              ),
            );
            continue;
          }
          parsed = await _analyzer(file, apiKey);
        } else if (item.rawText != null && item.rawText!.trim().isNotEmpty) {
          parsed = AiVisionService.instance.parseExpenseText(item.rawText!);
        } else {
          continue;
        }

        final amount = (parsed['amount'] is num)
            ? (parsed['amount'] as num).toDouble()
            : double.tryParse(parsed['amount']?.toString() ?? '') ?? 0.0;
        if (item.isPdf && amount <= 0 && apiKey.trim().isEmpty) {
          remaining.add(
            item.copyWith(
              status: QueuedReceiptStatus.failed,
              errorMessage: 'PDF dekont için Gemini API anahtarı gerekir.',
            ),
          );
          continue;
        }

        newlyCompleted.add(
          item.copyWith(
            status: QueuedReceiptStatus.completed,
            parsedResult: parsed,
          ),
        );
        processedCount++;
      } catch (e) {
        debugPrint('OfflineReceiptQueue hata: $e');
        remaining.add(
          item.copyWith(
            status: QueuedReceiptStatus.failed,
            errorMessage: e.toString(),
          ),
        );
      }
    }

    if (!mounted) return processedCount;
    state = state.copyWith(
      isProcessing: false,
      pendingItems: remaining,
      completedResults: [...newlyCompleted, ...state.completedResults],
    );
    await _saveToPrefs();
    return processedCount;
  }

  Future<void> dismissCompleted(String id) async {
    state = state.copyWith(
      completedResults:
          state.completedResults.where((item) => item.id != id).toList(),
    );
    await _saveToPrefs();
  }

  Future<void> removePending(String id) async {
    state = state.copyWith(
      pendingItems: state.pendingItems.where((item) => item.id != id).toList(),
    );
    await _saveToPrefs();
  }

  @override
  void dispose() {
    _connectivitySub?.cancel();
    super.dispose();
  }
}

final offlineReceiptQueueProvider = StateNotifierProvider<
    OfflineReceiptQueueNotifier, OfflineReceiptQueueState>((ref) {
  return OfflineReceiptQueueNotifier();
});
