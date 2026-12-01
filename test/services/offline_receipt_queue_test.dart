import 'dart:io';
import 'dart:typed_data';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:leita_wallet/services/ai_vision_service.dart';
import 'package:leita_wallet/services/offline_receipt_queue_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AiVisionService.preprocessReceiptBytes', () {
    test('resizes oversized images and enhances contrast into valid JPEG bytes',
        () {
      final sample = img.Image(width: 2400, height: 1200);
      img.fill(sample, color: img.ColorRgb8(90, 90, 90));
      final pngBytes = Uint8List.fromList(img.encodePng(sample));

      final processedBytes =
          AiVisionService.instance.preprocessReceiptBytes(pngBytes);
      final decoded = img.decodeImage(processedBytes);

      expect(decoded, isNotNull);
      expect(decoded!.width, lessThanOrEqualTo(1800));
      expect(decoded.height, lessThanOrEqualTo(1800));
    });
  });

  group('OfflineReceiptQueueNotifier', () {
    test('queues files offline and processes them cleanly once online',
        () async {
      final tempFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'leita_test_receipt_${DateTime.now().microsecondsSinceEpoch}.jpg',
      )..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xD9]);
      addTearDown(() {
        if (tempFile.existsSync()) tempFile.deleteSync();
      });

      final notifier = OfflineReceiptQueueNotifier(
        listenConnectivity: false,
        analyzer: (file, key) async => {
          'title': 'Migros',
          'amount': 245.50,
          'category': 'Market & Gıda',
          'bankOrAccountName': 'Akbank',
          'date': '2026-12-01',
          'note': 'Kuyruktan işlendi',
        },
      );

      notifier.setOnlineForTest(false);
      await notifier.enqueueFile(tempFile);
      expect(notifier.state.pendingCount, 1);

      // Çevrimdışıyken processQueue çalışmaz
      final skipped = await notifier.processQueue(apiKey: 'demo-key');
      expect(skipped, 0);
      expect(notifier.state.pendingCount, 1);

      // İnternet geldiğinde tüm kuyruk işlenir
      notifier.setOnlineForTest(true);
      final processed = await notifier.processQueue(apiKey: 'demo-key');
      expect(processed, 1);
      expect(notifier.state.pendingCount, 0);
      expect(notifier.state.completedCount, 1);
      expect(notifier.state.completedResults.first.parsedResult?['title'],
          'Migros');
    });

    test('keeps failed items in queue for retry and evaluates ConnectivityResult',
        () async {
      final tempFile = File(
        '${Directory.systemTemp.path}${Platform.pathSeparator}'
        'leita_test_fail_${DateTime.now().microsecondsSinceEpoch}.jpg',
      )..writeAsBytesSync([0xFF, 0xD8, 0xFF, 0xD9]);
      addTearDown(() {
        if (tempFile.existsSync()) tempFile.deleteSync();
      });

      var shouldFail = true;
      final notifier = OfflineReceiptQueueNotifier(
        listenConnectivity: false,
        analyzer: (file, key) async {
          if (shouldFail) throw Exception('Geçici ağ hatası');
          return {'title': 'Shell', 'amount': 500.0, 'category': 'Ulaşım & Yakıt'};
        },
      );

      await notifier.enqueueFile(tempFile);
      await notifier.processQueue(apiKey: 'demo-key');
      expect(notifier.state.pendingCount, 1);
      expect(notifier.state.pendingItems.first.status,
          QueuedReceiptStatus.failed);

      shouldFail = false;
      final retryCount = await notifier.processQueue(apiKey: 'demo-key');
      expect(retryCount, 1);
      expect(notifier.state.pendingCount, 0);
      expect(notifier.state.completedCount, 1);

      expect(
        OfflineReceiptQueueNotifier.hasActiveConnectivity(
            [ConnectivityResult.wifi]),
        isTrue,
      );
      expect(
        OfflineReceiptQueueNotifier.hasActiveConnectivity(
            [ConnectivityResult.none]),
        isFalse,
      );
    });
  });
}
