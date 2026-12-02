import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'calculation_utils.dart';

class SubscriptionReminderPayload {
  final int id;
  final String name;
  final double amount;
  final int paymentDay;
  final bool isActive;
  final bool reminderEnabled;
  final bool isPaidThisMonth;

  const SubscriptionReminderPayload({
    required this.id,
    required this.name,
    required this.amount,
    required this.paymentDay,
    required this.isActive,
    required this.reminderEnabled,
    required this.isPaidThisMonth,
  });
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const int _subscriptionIdOffset = 10000;
  static bool _isInitialized = false;
  static bool _tzInitialized = false;

  static void _ensureTimeZonesInitialized() {
    if (_tzInitialized) return;
    tz.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _tzInitialized = true;
  }

  /// Bildirim servisini başlatır
  static Future<void> initialize() async {
    _ensureTimeZonesInitialized();
    if (_isInitialized) return;

    try {
      const androidSettings =
          AndroidInitializationSettings('@drawable/ic_stat_leita');
      const initSettings = InitializationSettings(android: androidSettings);

      await _notificationsPlugin.initialize(initSettings);

      // Android 13+ için bildirim izni iste
      final androidImplementation =
          _notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidImplementation?.requestNotificationsPermission();

      _isInitialized = true;
    } catch (_) {
      // Widget/unit test ortamında platform channel mevcut olmayabilir
    }
  }

  static const AndroidNotificationDetails _subscriptionAndroidDetails =
      AndroidNotificationDetails(
    'leita_subscriptions',
    'Abonelik ve Fatura Hatırlatıcıları',
    channelDescription: 'Sabit gider ödeme günü yaklaşan bildirimler',
    importance: Importance.high,
    priority: Priority.high,
    icon: '@drawable/ic_stat_leita',
  );

  /// Kullanıcının bildirim tercihini okur (varsayılan: true).
  static Future<bool> areNotificationsEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('notifications_enabled') ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Planlanmış tüm bildirimleri iptal eder.
  static Future<void> cancelAll() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (_) {}
  }

  /// Anlık test veya hatırlatıcı bildirimi gönderir
  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!await areNotificationsEnabled()) return;
    await initialize();

    const details = NotificationDetails(android: _subscriptionAndroidDetails);
    try {
      await _notificationsPlugin.show(id, title, body, details);
    } catch (_) {
      // Platform channel yoksa sessizce geç
    }
  }

  static DateTime _reminderForMonth(int year, int month, int paymentDay) {
    final normalizedMonthStart = DateTime(year, month, 1);
    final daysInMonth = DateTime(
      normalizedMonthStart.year,
      normalizedMonthStart.month + 1,
      0,
    ).day;
    final clampedDay = paymentDay.clamp(1, daysInMonth);
    return DateTime(
      normalizedMonthStart.year,
      normalizedMonthStart.month,
      clampedDay - 1,
      10,
      0,
    );
  }

  /// Bir sonraki hatırlatıcı tarihini hesaplar (ödeme gününden 1 gün önce saat 10:00).
  static DateTime computeNextReminderDate({
    required int paymentDay,
    required bool isPaidThisMonth,
    DateTime? now,
  }) {
    final refNow = now ?? DateTime.now();
    var targetMonthOffset = isPaidThisMonth ? 1 : 0;
    var candidate = _reminderForMonth(
      refNow.year,
      refNow.month + targetMonthOffset,
      paymentDay,
    );

    while (!candidate.isAfter(refNow)) {
      targetMonthOffset += 1;
      candidate = _reminderForMonth(
        refNow.year,
        refNow.month + targetMonthOffset,
        paymentDay,
      );
    }

    return candidate;
  }

  /// Abonelik ödeme gününden 1 gün önce saat 10:00 için bildirim planlar.
  static Future<void> scheduleSubscriptionReminder({
    required int id,
    required String subscriptionName,
    required double amount,
    required int paymentDay,
    bool isPaidThisMonth = false,
  }) async {
    if (!await areNotificationsEnabled()) {
      await cancelSubscriptionReminder(id);
      return;
    }
    await initialize();

    final scheduledDate = computeNextReminderDate(
      paymentDay: paymentDay,
      isPaidThisMonth: isPaidThisMonth,
    );
    final tzScheduledDate = tz.TZDateTime(
      tz.local,
      scheduledDate.year,
      scheduledDate.month,
      scheduledDate.day,
      scheduledDate.hour,
      scheduledDate.minute,
    );

    const title = '🔔 Yaklaşan Abonelik Ödemesi';
    final formattedAmount = CalculationUtils.formatCurrency(amount);
    final body =
        'Yarın $subscriptionName aboneliğiniz ($formattedAmount) yenilenecek.';

    const details = NotificationDetails(android: _subscriptionAndroidDetails);
    try {
      await _notificationsPlugin.zonedSchedule(
        _subscriptionIdOffset + id,
        title,
        body,
        tzScheduledDate,
        details,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (_) {
      // Test ortamı veya izin kısıtı durumunda uygulamayı çökertme
    }
  }

  /// Planlanmış abonelik bildirimini iptal eder.
  static Future<void> cancelSubscriptionReminder(int id) async {
    await initialize();
    try {
      await _notificationsPlugin.cancel(_subscriptionIdOffset + id);
    } catch (_) {
      // Platform channel yoksa sessizce geç
    }
  }

  /// Tüm aboneliklerin bildirimlerini güncel duruma göre senkronize eder.
  static Future<void> syncSubscriptionReminders(
    List<SubscriptionReminderPayload> subscriptions,
  ) async {
    if (!await areNotificationsEnabled()) {
      await cancelAll();
      return;
    }
    for (final sub in subscriptions) {
      if (sub.isActive && sub.reminderEnabled) {
        await scheduleSubscriptionReminder(
          id: sub.id,
          subscriptionName: sub.name,
          amount: sub.amount,
          paymentDay: sub.paymentDay,
          isPaidThisMonth: sub.isPaidThisMonth,
        );
      } else {
        await cancelSubscriptionReminder(sub.id);
      }
    }
  }
}
