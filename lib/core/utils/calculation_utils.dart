/// Finansal hesaplama yardımcıları
class CalculationUtils {
  CalculationUtils._();

  static String currencySymbol = '₺';

  static void setCurrencySymbol(String sym) {
    if (sym.trim().isNotEmpty) currencySymbol = sym.trim();
  }

  /// Günlük güvenli harcama limitini hesaplar
  /// [remainingAmount]: Kalan sermaye
  /// [daysRemaining]: Hedef tarihe kalan gün
  static double dailySafeLimit(double remainingAmount, int daysRemaining) {
    if (daysRemaining <= 0) return 0;
    return remainingAmount / daysRemaining;
  }

  /// Bugün harcanan miktarı günlük limitten çıkararak kalan limiti döndürür
  static double remainingDailyLimit(
    double dailyLimit,
    double todaySpent,
  ) {
    final remaining = dailyLimit - todaySpent;
    return remaining < 0 ? 0 : remaining;
  }

  /// Yüzde hesaplaması
  static double percentage(double part, double total) {
    if (total == 0) return 0;
    return (part / total) * 100;
  }

  /// Para birimi formatı (Örn: 1.250,00 ₺)
  static String formatCurrency(double amount) {
    if (!amount.isFinite) return '0,00 $currencySymbol';
    final isNegative = amount < 0;
    final absAmount = amount.abs();
    final parts = absAmount.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    // Binlik ayırıcı ekle
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(intPart[i]);
    }

    final formatted = '${buffer.toString()},$decPart $currencySymbol';
    return isNegative ? '-$formatted' : formatted;
  }
}
