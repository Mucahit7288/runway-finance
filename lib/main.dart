import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/transactions/presentation/transactions_screen.dart';
import 'features/analytics/presentation/analytics_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/subscriptions/presentation/subscriptions_screen.dart';
import 'data/database/app_database.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/presentation/login_screen.dart';

/// Global veritabanı provider'ı
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(() => db.close());
  return db;
});

/// Global sekme geçiş provider'ı — herhangi bir ekrandan tab değişimi
final currentTabProvider = StateProvider<int>((ref) => 2);

/// Cüzdan ekranı alt sekme provider'ı (0: Genel Bakış, 1: İşlem Geçmişi)
final walletInitialSubTabProvider = StateProvider<int>((ref) => 0);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: LeitaWalletApp()));
}

class LeitaWalletApp extends ConsumerWidget {
  const LeitaWalletApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return MaterialApp(
      title: 'LeitaWalleT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: auth.isLoggedIn
          ? const MainNavigationScreen()
          : const LoginScreen(),
    );
  }
}

/// Ana navigasyon ekranı — 5 tab (Cüzdan / Abonelik / Ana Sayfa / Analiz / Ayarlar)
class MainNavigationScreen extends ConsumerStatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  ConsumerState<MainNavigationScreen> createState() =>
      _MainNavigationScreenState();
}

class _MainNavigationScreenState
    extends ConsumerState<MainNavigationScreen> {
  final List<Widget> _screens = const [
    TransactionsScreen(),    // 0 — Cüzdan
    SubscriptionsScreen(),   // 1 — Abonelik
    DashboardScreen(),       // 2 — Ana Sayfa (Home)
    AnalyticsScreen(),       // 3 — Analiz
    SettingsScreen(),        // 4 — Ayarlar
  ];

  final List<NavigationDestination> _destinations = const [
    NavigationDestination(
      icon: Icon(Icons.account_balance_wallet_outlined),
      selectedIcon: Icon(Icons.account_balance_wallet),
      label: 'Cüzdan',
    ),
    NavigationDestination(
      icon: Icon(Icons.autorenew_outlined),
      selectedIcon: Icon(Icons.autorenew),
      label: 'Abonelik',
    ),
    NavigationDestination(
      icon: Icon(Icons.home_outlined),
      selectedIcon: Icon(Icons.home),
      label: 'Ana Sayfa',
    ),
    NavigationDestination(
      icon: Icon(Icons.bar_chart_outlined),
      selectedIcon: Icon(Icons.bar_chart),
      label: 'Analiz',
    ),
    NavigationDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: 'Ayarlar',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // currentTabProvider'ı dinle — herhangi bir ekrandan tab değiştirilebilir
    final currentIndex = ref.watch(currentTabProvider);

    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeIn,
        transitionBuilder: (child, animation) =>
            FadeTransition(opacity: animation, child: child),
        child: KeyedSubtree(
          key: ValueKey<int>(currentIndex),
          child: _screens[currentIndex],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) =>
            ref.read(currentTabProvider.notifier).state = i,
        destinations: _destinations,
      ),
    );
  }
}
