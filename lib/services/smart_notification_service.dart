import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/calculation_utils.dart';
import 'sms_expense_detector.dart';

/// Akıllı Sistem Bildirimleri ve Home Widget Senkronizasyon Servisi
class SmartNotificationService {
  SmartNotificationService._();
  static final SmartNotificationService instance = SmartNotificationService._();

  static const _channel = MethodChannel('com.leitawallet/native_bridge');
  static const _kLastDailySummaryDateKey = 'last_daily_summary_date';

  static String _fmt(double val) => CalculationUtils.formatCurrency(val);

  /// Gerçek Android Sistem Bildirimi Gönderir
  Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool('notifications_enabled') ?? true)) {
        return;
      }
      await _channel.invokeMethod('showSystemNotification', {
        'title': title,
        'body': body,
      });
    } catch (_) {
      // Platform kanal hatası durumunda sessizce yut
    }
  }

  /// Harcama Eklendiğinde Limit Kontrolü ve Bildirimi
  Future<void> checkAndTriggerSpendingLimitNotification({
    required double todaySpent,
    required double dailyLimit,
    required double monthSpent,
    required double monthlyLimit,
  }) async {
    if (dailyLimit > 0) {
      if (todaySpent >= dailyLimit) {
        await showSystemNotification(
          title: '🚨 Günlük Limit Aşıldı!',
          body: 'Bugün toplam ${_fmt(todaySpent)} harcadınız. (Günlük Limit: ${_fmt(dailyLimit)})',
        );
      } else if (todaySpent >= (dailyLimit * 0.8)) {
        await showSystemNotification(
          title: '⚠️ Günlük Limit Uyarısı',
          body: 'Günlük harcama limitinizin %80\'ine ulaştınız: ${_fmt(todaySpent)} / ${_fmt(dailyLimit)}',
        );
      }
    }

    if (monthlyLimit > 0 && monthSpent >= monthlyLimit) {
      await showSystemNotification(
        title: '🚨 Aylık Bütçe Aşıldı!',
        body: 'Bu ayki toplam gideriniz ${_fmt(monthSpent)} oldu. (Aylık Limit: ${_fmt(monthlyLimit)})',
      );
    }
  }

  /// SMS ile Harcama Algılandığında Bildirim
  Future<void> notifySmsExpenseDetected(ParsedSmsExpense expense) async {
    await showSystemNotification(
      title: '💳 SMS ile Gider Algılandı',
      body: '${expense.bankName} - ${expense.merchant} için ${_fmt(expense.amount)} harcama tespit edildi. İşlemek için dokunun.',
    );
  }

  /// Gün Sonu / Aylık Özet Bildirimi
  Future<void> sendDailyOrMonthlySummaryNotification({
    double todaySpent = 0.0,
    int todayTxCount = 0,
    double monthSpent = 0.0,
    bool force = false,
  }) async {
    final now = DateTime.now();
    final todayKey = '${now.year}-${now.month}-${now.day}';

    final prefs = await SharedPreferences.getInstance();
    final lastDate = prefs.getString(_kLastDailySummaryDateKey);

    if (!force && lastDate == todayKey) {
      // Bugün zaten otomatik bildirim gönderildi
      return;
    }

    await showSystemNotification(
      title: '📊 Gün Sonu Finansal Özeti',
      body: 'Bugün $todayTxCount işlemde toplam ${_fmt(todaySpent)} harcadınız. Bu ayki toplam gideriniz: ${_fmt(monthSpent)}.',
    );

    await prefs.setString(_kLastDailySummaryDateKey, todayKey);
  }

  static const List<String> _fallbackSegmentColors = [
    '#22C55E',
    '#38BDF8',
    '#F43F5E',
    '#F59E0B',
    '#A855F7',
    '#14B8A6',
  ];

  /// Hesap adı ve türüne göre widget dağılım çubuğu için ayırt edici marka rengi döndürür.
  static String resolveAccountColorHex(
    String name,
    String type,
    int fallbackIndex,
  ) {
    final norm = name
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c');
    final normType = type.toLowerCase();

    if (norm.contains('akbank')) return '#EF4444';
    if (norm.contains('kuveyt')) return '#10B981';
    if (norm.contains('garanti')) return '#059669';
    if (norm.contains('is bank') || norm.contains('isbank')) return '#3B82F6';
    if (norm.contains('yapi kredi') || norm.contains('yapikredi')) {
      return '#2563EB';
    }
    if (norm.contains('ziraat')) return '#DC2626';
    if (norm.contains('enpara') || norm.contains('qnb')) return '#A855F7';
    if (norm.contains('papara') ||
        norm.contains('tosla') ||
        norm.contains('nays')) {
      return '#EC4899';
    }
    if (norm.contains('vakif')) return '#EAB308';
    if (norm.contains('halk')) return '#0EA5E9';
    if (norm.contains('deniz')) return '#06B6D4';
    if (norm.contains('teb')) return '#14B8A6';
    if (norm.contains('ing')) return '#F97316';
    if (norm.contains('yatirim') ||
        normType.contains('investment') ||
        normType.contains('yatırım')) {
      return '#F59E0B';
    }
    if (norm.contains('nakit') ||
        norm.contains('cuzdan') ||
        normType.contains('cash') ||
        normType.contains('nakit')) {
      return '#8B5CF6';
    }
    if (normType.contains('credit') || normType.contains('kredi')) {
      return '#F97316';
    }
    return _fallbackSegmentColors[
        fallbackIndex % _fallbackSegmentColors.length];
  }

  /// Android Ana Ekran Widget'ını Günceller
  Future<void> syncHomeWidget({
    required double totalBalance,
    required double todaySpent,
    required double dailyLimit,
    required double monthSpent,
    required double monthlyLimit,
    List<Map<String, dynamic>>? accountSegments,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final totalBalanceText = _fmt(totalBalance);
      final dailySpentText = '${_fmt(todaySpent)} / ${_fmt(dailyLimit)}';
      final monthlySpentText = '${_fmt(monthSpent)} / ${_fmt(monthlyLimit)}';

      int dailyPercent = 0;
      if (dailyLimit > 0) {
        dailyPercent = ((todaySpent / dailyLimit) * 100).round().clamp(0, 100);
      }

      await prefs.setString('widget_total_balance', totalBalanceText);
      await prefs.setString('widget_daily_spent', dailySpentText);
      await prefs.setString('widget_monthly_spent', monthlySpentText);
      await prefs.setInt('widget_daily_percent', dailyPercent);
      if (accountSegments != null) {
        await prefs.setString(
          'widget_account_segments',
          jsonEncode(accountSegments),
        );
      }

      await _channel.invokeMethod('updateHomeWidget');
    } catch (_) {
      // Platform kanal hatası durumunda sessizce devam et
    }
  }
}
