import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool _isInitialized = false;

  /// Bildirim servisini başlatır
  static Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(initSettings);

    // Android 13+ için bildirim izni iste
    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImplementation?.requestNotificationsPermission();

    _isInitialized = true;
  }

  /// Anlık test veya hatırlatıcı bildirimi gönderir
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    await initialize();

    const androidDetails = AndroidNotificationDetails(
      'leita_subscriptions',
      'Abonelik ve Fatura Hatırlatıcıları',
      channelDescription: 'Sabit gider ödeme günü yaklaşan bildirimler',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    const details = NotificationDetails(android: androidDetails);

    await _notificationsPlugin.show(id, title, body, details);
  }

  /// Abonelik ödeme gününe 2 gün kala bildirim simüle/schedule eder
  static Future<void> scheduleSubscriptionReminder({
    required int id,
    required String subscriptionName,
    required double amount,
    required int paymentDay,
  }) async {
    await initialize();

    final title = '🔔 $subscriptionName Ödemesi Yaklaşıyor!';
    final body =
        'Her ayın $paymentDay\'i $subscriptionName ödeme günü. Tutarı (₺${amount.toStringAsFixed(2)}) rezerve tutmayı unutmayın!';

    // Anlık bildirim bildirimi göndererek hatırlatıcıyı doğrula
    await showNotification(id: id, title: title, body: body);
  }
}
