/// Uygulama genelinde kullanılan sabit değerler
class AppConstants {
  AppConstants._();

  // Uygulama bilgileri
  static const String appName = 'Leita Wallet';
  static const String appVersion = '1.0.0';

  // Varsayılan harcama tutarları (TL)
  static const double defaultSigaraPrice = 110.0;
  static const double defaultKahvePrice = 60.0;
  static const double defaultOgleYemegiPrice = 150.0;
  static const double defaultOtobusPrice = 20.0;

  // Dürtüsel harcama saatleri (gece 23:00 - 04:00)
  static const int impulseStartHour = 23;
  static const int impulseEndHour = 4;

  // Veritabanı
  static const String databaseName = 'leita_wallet.sqlite';
}
