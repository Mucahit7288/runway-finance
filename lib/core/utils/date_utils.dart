import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

/// Tarih formatlama ve hesaplama yardımcıları
class AppDateUtils {
  AppDateUtils._();

  static final DateFormat _dayMonthYear = DateFormat('dd MMM yyyy', 'tr_TR');
  static final DateFormat _dayMonth = DateFormat('dd MMM', 'tr_TR');
  static final DateFormat _hourMinute = DateFormat('HH:mm');
  static final DateFormat _fullDate = DateFormat('dd MMMM yyyy, HH:mm', 'tr_TR');

  /// "03 Ağu 2026" formatında tarih
  static String formatDayMonthYear(DateTime date) => _dayMonthYear.format(date);

  /// "03 Ağu" formatında tarih
  static String formatDayMonth(DateTime date) => _dayMonth.format(date);

  /// "14:30" formatında saat
  static String formatTime(DateTime date) => _hourMinute.format(date);

  /// "03 Ağustos 2026, 14:30" formatında tam tarih
  static String formatFull(DateTime date) => _fullDate.format(date);

  /// İki tarih arası gün farkı
  static int daysBetween(DateTime from, DateTime to) {
    final fromDate = DateTime(from.year, from.month, from.day);
    final toDate = DateTime(to.year, to.month, to.day);
    return toDate.difference(fromDate).inDays;
  }

  /// Bugünden hedef tarihe kalan gün sayısı
  static int daysRemaining(DateTime targetDate) {
    return daysBetween(DateTime.now(), targetDate);
  }

  /// Harcamanın dürtüsel saatte (gece 23:00–04:00) yapılıp yapılmadığını kontrol eder.
  static bool isImpulseHour(DateTime date) {
    const start = AppConstants.impulseStartHour;
    const end = AppConstants.impulseEndHour;
    if (start > end) {
      return date.hour >= start || date.hour < end;
    }
    return date.hour >= start && date.hour < end;
  }
}
