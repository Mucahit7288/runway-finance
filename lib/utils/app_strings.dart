/// Uygulama Çeviri ve Lokalizasyon Yardımcı Sınıfı (TR / EN)
class AppStrings {
  final String language;
  const AppStrings(this.language);

  bool get isTurkish => language == 'tr';

  // Navigation
  String get wallet => isTurkish ? 'Cüzdan' : 'Wallet';
  String get subscriptions => isTurkish ? 'Abonelik' : 'Subscriptions';
  String get home => isTurkish ? 'Ana Sayfa' : 'Home';
  String get analytics => isTurkish ? 'Analiz' : 'Analytics';
  String get settings => isTurkish ? 'Ayarlar' : 'Settings';

  // Dashboard
  String greeting(String name) {
    final now = DateTime.now();
    final hour = now.hour;
    final timeGreeting = isTurkish
        ? (hour < 12 ? 'Günaydın' : (hour < 18 ? 'İyi Günler' : 'İyi Akşamlar'))
        : (hour < 12 ? 'Good Morning' : (hour < 18 ? 'Good Afternoon' : 'Good Evening'));
    return name.isNotEmpty ? '$timeGreeting, $name 👋' : '$timeGreeting 👋';
  }

  String get totalBalance => isTurkish ? 'Toplam Varlık' : 'Total Balance';
  String get income => isTurkish ? 'Gelir' : 'Income';
  String get expense => isTurkish ? 'Gider' : 'Expense';
  String get recentTransactions => isTurkish ? 'Son İşlemler' : 'Recent Transactions';
  String get seeAll => isTurkish ? 'Tümünü Gör' : 'See All';
  String get noTransactions => isTurkish ? 'Henüz işlem bulunmuyor' : 'No transactions yet';
  String get budgetAndLimits => isTurkish ? 'Bütçe & Limit Durumu' : 'Budget & Limits';
  String get dailyLimit => isTurkish ? 'Günlük Limit' : 'Daily Limit';
  String get monthlyLimit => isTurkish ? 'Aylık Limit' : 'Monthly Limit';
  String get aiAdvisorTitle => isTurkish ? '🤖 AI Finansal Analiz & Tavsiyeler' : '🤖 AI Financial Insights & Advice';

  // Settings
  String get preferences => isTurkish ? 'Tercihler' : 'Preferences';
  String get theme => isTurkish ? 'Tema' : 'Theme';
  String get darkMode => isTurkish ? 'Koyu Tema' : 'Dark Mode';
  String get languageTitle => isTurkish ? 'Dil' : 'Language';
  String get spendingLimits => isTurkish ? 'Harcama Limitleri' : 'Spending Limits';
  String get editSpendingLimits => isTurkish ? 'Günlük & Aylık Limit Düzenle' : 'Edit Daily & Monthly Limits';
  String get logout => isTurkish ? 'Çıkış Yap' : 'Log Out';
}
