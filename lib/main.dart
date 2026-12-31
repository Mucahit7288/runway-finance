import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/providers/database_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/providers/settings_provider.dart';
import 'core/utils/app_toast.dart';
import 'core/utils/crash_log_service.dart';
import 'core/widgets/leita_design_system.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/dashboard/presentation/widgets/ai_quick_entry_sheet.dart';
import 'features/transactions/presentation/add_transaction_screen.dart';
import 'features/transactions/presentation/transactions_screen.dart';
import 'features/transactions/providers/account_provider.dart';
import 'features/analytics/presentation/analytics_screen.dart';
import 'features/settings/presentation/settings_screen.dart';
import 'features/subscriptions/presentation/subscriptions_screen.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/providers/security_lock_provider.dart';
import 'features/auth/presentation/biometric_lock_screen.dart';
import 'features/auth/presentation/login_screen.dart';
import 'services/ai_vision_service.dart';
import 'services/offline_receipt_queue_service.dart';
import 'services/sms_expense_detector.dart';
import 'services/smart_notification_service.dart';
import 'widgets/sms_expense_prompt_dialog.dart';
import 'features/dashboard/providers/capital_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'services/cloud_sync_service.dart';

export 'core/providers/database_provider.dart' show appDatabaseProvider;

/// Global sekme geçiş provider'ı — herhangi bir ekrandan tab değişimi
final currentTabProvider = StateProvider<int>((ref) => 2);

/// Cüzdan ekranı alt sekme provider'ı (0: Genel Bakış, 1: İşlem Geçmişi)
final walletInitialSubTabProvider = StateProvider<int>((ref) => 0);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CrashLogService.installGlobalHandlers();
  ErrorWidget.builder = (FlutterErrorDetails details) {
    CrashLogService.instance.recordError(
      details.exceptionAsString(),
      details.stack,
      source: 'ErrorWidget',
    );
    return Material(
      color: const Color(0xFFF7F9FB),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.shield_outlined, size: 40, color: Color(0xFFBA1A1A)),
              const SizedBox(height: 12),
              const Text(
                'Beklenmeyen bir görünüm hatası yakalandı',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              const Text(
                'Hata yerel günlüğe kaydedildi. Ayarlar > Hata Günlüğü bölümünden kopyalayabilirsiniz.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF45464D)),
              ),
            ],
          ),
        ),
      ),
    );
  };

  try {
    await Firebase.initializeApp();
  } catch (e, st) {
    await CrashLogService.instance.recordError(
      e,
      st,
      source: 'FirebaseInit',
    );
  }

  try {
    await CloudSyncService.instance.init();
  } catch (e, st) {
    await CrashLogService.instance.recordError(
      e,
      st,
      source: 'CloudSyncInit',
    );
  }

  runApp(const ProviderScope(child: LeitaWalletApp()));
}

class LeitaWalletApp extends ConsumerWidget {
  const LeitaWalletApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final lockState = ref.watch(securityLockProvider);
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'LeitaWalleT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: settings.themeMode,
      home: !auth.isLoggedIn
          ? const LoginScreen()
          : Stack(
              children: [
                const MainNavigationScreen(),
                if (lockState.isLocked) const BiometricLockScreen(),
              ],
            ),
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
    extends ConsumerState<MainNavigationScreen> with WidgetsBindingObserver {
  static const _nativeChannel = MethodChannel('com.leitawallet/native_bridge');
  String? _lastCheckedClipboard;
  int _lastCheckedClipboardTimestamp = 0;
  bool _isSmsPromptOpen = false;
  bool _isHandlingWidgetAction = false;
  DateTime? _pausedAt;

  final List<Widget> _screens = const [
    TransactionsScreen(),    // 0 — Cüzdan
    SubscriptionsScreen(),   // 1 — Abonelik
    DashboardScreen(),       // 2 — Ana Sayfa (Home)
    AnalyticsScreen(),       // 3 — Analiz
    SettingsScreen(),        // 4 — Ayarlar
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initNativeBridge();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkInitialWidgetAction();
      _checkInitialSharedContent();
      _checkClipboardForSms();
      _checkPendingBankNotification();
      _checkDailySummaryNotification();
      _triggerSilentCloudSync();
      _processOfflineReceiptQueue();
      _syncHomeWidgetNow();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_pausedAt != null &&
          DateTime.now().difference(_pausedAt!) >=
              const Duration(seconds: 10)) {
        ref.read(securityLockProvider.notifier).lockIfEnabled();
      }
      _pausedAt = null;
      _checkClipboardForSms();
      _checkPendingBankNotification();
      _triggerSilentCloudSync();
      _processOfflineReceiptQueue();
      _syncHomeWidgetNow();
    }
  }

  void _syncHomeWidgetNow() {
    if (!mounted) return;
    final cap = ref.read(capitalProvider);
    final accounts = ref.read(accountsProvider);
    final totalAccountsBalance = ref.read(totalAccountsBalanceProvider);
    final effectiveBalance =
        accounts.isNotEmpty ? totalAccountsBalance : cap.remainingCapital;

    final positiveAccounts = accounts
        .where((a) => a.isActive && a.balance > 0)
        .toList()
      ..sort((a, b) => b.balance.compareTo(a.balance));
    final segments = [
      for (var i = 0; i < positiveAccounts.length; i++)
        {
          'name': positiveAccounts[i].name,
          'balance': positiveAccounts[i].balance,
          'color': SmartNotificationService.resolveAccountColorHex(
            positiveAccounts[i].name,
            positiveAccounts[i].type,
            i,
          ),
        },
    ];

    SmartNotificationService.instance.syncHomeWidget(
      totalBalance: effectiveBalance,
      todaySpent: cap.todayTotalExpense,
      dailyLimit: cap.dailySpendingLimit,
      monthSpent: cap.currentMonthTotalExpense,
      monthlyLimit: cap.monthlySpendingLimit,
      accountSegments: segments,
    );
  }

  void _triggerSilentCloudSync() {
    final auth = ref.read(authProvider);
    if (auth.isLoggedIn && auth.isFirebaseLinked) {
      final db = ref.read(appDatabaseProvider);
      CloudSyncService.instance.syncAll(db: db);
    }
  }

  void _initNativeBridge() {
    _nativeChannel.setMethodCallHandler((call) async {
      if (call.method == 'onSmsReceived') {
        final smsText = call.arguments?.toString() ?? '';
        if (smsText.isNotEmpty) {
          final alreadyProcessed =
              await SmsExpenseDetector.instance.isProcessedToday(smsText);
          if (!alreadyProcessed) {
            await _processIncomingText(smsText);
          }
        }
      } else if (call.method == 'onWidgetAction') {
        await _handleWidgetAction(call.arguments?.toString());
      } else if (call.method == 'onSharedContent') {
        if (call.arguments is Map) {
          await _handleSharedContent(
            Map<String, dynamic>.from(call.arguments as Map),
          );
        }
      }
    });
  }

  Future<void> _checkInitialSharedContent() async {
    try {
      final raw = await _nativeChannel.invokeMethod<dynamic>(
        'getInitialSharedContent',
      );
      if (raw is Map) {
        await _handleSharedContent(Map<String, dynamic>.from(raw));
      }
    } catch (_) {
      // Non-Android / test ortamlarında kanal yoksayılır
    }
  }

  Future<void> _processOfflineReceiptQueue() async {
    try {
      final apiKey = ref.read(authProvider).geminiApiKey;
      final count = await ref
          .read(offlineReceiptQueueProvider.notifier)
          .processQueue(apiKey: apiKey);
      if (count > 0 && mounted) {
        await _presentNextCompletedQueueItem();
      }
    } catch (_) {}
  }

  Future<void> _presentNextCompletedQueueItem() async {
    if (!mounted || _isSmsPromptOpen) return;
    final completed = ref.read(offlineReceiptQueueProvider).completedResults;
    if (completed.isEmpty) return;
    final first = completed.first;
    final parsed = first.parsedResult;
    await ref
        .read(offlineReceiptQueueProvider.notifier)
        .dismissCompleted(first.id);
    if (parsed == null || !mounted) return;
    await _showParsedReceiptPrompt(parsed, sourceLabel: 'Bekleyen Fiş Kuyruğu');
  }

  Future<void> _handleSharedContent(Map<String, dynamic> data) async {
    if (!mounted) return;
    final type = data['type']?.toString() ?? '';
    if (type == 'text') {
      final text = data['text']?.toString().trim() ?? '';
      if (text.isNotEmpty) {
        await _processIncomingText(text);
      }
      return;
    }

    final filePath = data['path']?.toString().trim() ?? '';
    if (filePath.isEmpty) return;
    final file = File(filePath);
    if (!file.existsSync()) return;

    final queueState = ref.read(offlineReceiptQueueProvider);
    final apiKey = ref.read(authProvider).geminiApiKey;
    final isPdf = filePath.toLowerCase().endsWith('.pdf');

    if (!queueState.isOnline) {
      await ref.read(offlineReceiptQueueProvider.notifier).enqueueFile(file);
      if (mounted) {
        AppToast.showInfo(
          context,
          isPdf
              ? 'İnternet yok — PDF dekont "Bekleyen Fişler" kuyruğuna eklendi.'
              : 'İnternet yok — fiş görseli "Bekleyen Fişler" kuyruğuna eklendi.',
        );
      }
      return;
    }

    final parsed = await AiVisionService.instance.analyzeExpenseScreenshot(
      image: file,
      apiKey: apiKey,
    );
    if (!mounted) return;
    await _showParsedReceiptPrompt(parsed, sourceLabel: 'Paylaşılan Dekont');
  }

  Future<void> _showParsedReceiptPrompt(
    Map<String, dynamic> parsed, {
    required String sourceLabel,
  }) async {
    final amount = (parsed['amount'] is num)
        ? (parsed['amount'] as num).toDouble()
        : double.tryParse(parsed['amount']?.toString() ?? '') ?? 0.0;
    final merchant = parsed['title']?.toString().trim().isNotEmpty == true
        ? parsed['title'].toString().trim()
        : sourceLabel;
    final category = parsed['category']?.toString().trim().isNotEmpty == true
        ? parsed['category'].toString().trim()
        : 'Diğer';
    final bank = parsed['bankOrAccountName']?.toString().trim() ?? '';
    final date = DateTime.tryParse(parsed['date']?.toString() ?? '') ??
        DateTime.now();
    final note = parsed['note']?.toString().trim().isNotEmpty == true
        ? parsed['note'].toString().trim()
        : sourceLabel;

    if (amount <= 0) {
      if (mounted) {
        AppToast.showWarning(context, '$sourceLabel tutarı okunamadı: $note');
      }
      return;
    }

    final expense = ParsedSmsExpense(
      bankName: bank.isNotEmpty ? bank : 'Banka / Fiş',
      merchant: merchant,
      amount: amount,
      category: category,
      date: date,
      rawText: '$sourceLabel: $merchant ($amount TL)',
      note: note,
    );
    _isSmsPromptOpen = true;
    try {
      await SmsExpensePromptDialog.show(context, ref, expense);
    } finally {
      _isSmsPromptOpen = false;
    }
  }

  Future<void> _checkInitialWidgetAction() async {
    try {
      final action = await _nativeChannel.invokeMethod<String>(
        'getInitialWidgetAction',
      );
      if (action != null && action.isNotEmpty) {
        await _handleWidgetAction(action);
      }
    } catch (_) {
      // Non-Android / test ortamlarında kanal yoksayılır
    }
  }

  Future<void> _handleWidgetAction(String? action) async {
    if (!mounted ||
        action == null ||
        action.isEmpty ||
        _isHandlingWidgetAction) {
      return;
    }
    _isHandlingWidgetAction = true;
    try {
      switch (action) {
        case 'income':
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AddTransactionScreen(
                initialType: TxType.income,
              ),
              fullscreenDialog: true,
            ),
          );
          break;
        case 'expense':
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const AddTransactionScreen(
                initialType: TxType.expense,
              ),
              fullscreenDialog: true,
            ),
          );
          break;
        case 'voice_ai':
          ref.read(currentTabProvider.notifier).state = 2;
          await WidgetsBinding.instance.endOfFrame;
          if (mounted) {
            await AiQuickEntrySheet.show(context, ref);
          }
          break;
      }
    } finally {
      _isHandlingWidgetAction = false;
    }
  }

  Future<int> _getClipboardTimestamp() async {
    try {
      final ts = await _nativeChannel.invokeMethod<int>('getClipboardTimestamp');
      return ts ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> _checkClipboardForSms() async {
    if (_isSmsPromptOpen) return;
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text?.trim() ?? '';
      if (text.isEmpty || text.length <= 15) return;

      final clipTimestamp = await _getClipboardTimestamp();
      final isNewCopyEvent = clipTimestamp > 0
          ? (clipTimestamp != _lastCheckedClipboardTimestamp ||
              text != _lastCheckedClipboard)
          : (text != _lastCheckedClipboard);

      if (isNewCopyEvent) {
        _lastCheckedClipboard = text;
        if (clipTimestamp > 0) {
          _lastCheckedClipboardTimestamp = clipTimestamp;
        }
        // Kullanıcı panoya banka SMS'i kopyaladığında kalıcı engelleme yapmadan öneriyi göster
        final alreadyProcessedToday =
            await SmsExpenseDetector.instance.isProcessedToday(text);
        await _processIncomingText(
          text,
          alreadyProcessedToday: alreadyProcessedToday,
        );
      }
    } catch (_) {}
  }

  /// Banka bildirim dinleyicisinin uygulama kapalıyken sakladığı bildirimi işler.
  Future<void> _checkPendingBankNotification() async {
    if (_isSmsPromptOpen) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final text = prefs.getString('pending_bank_notification')?.trim() ?? '';
      if (text.isEmpty) return;
      await prefs.remove('pending_bank_notification');
      final alreadyProcessed =
          await SmsExpenseDetector.instance.isProcessedToday(text);
      await _processIncomingText(text, alreadyProcessedToday: alreadyProcessed);
    } catch (_) {}
  }

  Future<void> _checkDailySummaryNotification() async {
    try {
      final cap = ref.read(capitalProvider);
      final todayCount = cap.recentTransactions.where((t) {
        final now = DateTime.now();
        return t.date.year == now.year && t.date.month == now.month && t.date.day == now.day;
      }).length;

      if (todayCount > 0) {
        await SmartNotificationService.instance.sendDailyOrMonthlySummaryNotification(
          todaySpent: cap.todayTotalExpense,
          todayTxCount: todayCount,
          monthSpent: cap.currentMonthTotalExpense,
          force: false,
        );
      }
    } catch (_) {}
  }

  Future<void> _processIncomingText(
    String text, {
    bool alreadyProcessedToday = false,
  }) async {
    if (!mounted || _isSmsPromptOpen) return;
    _isSmsPromptOpen = true;
    try {
      final apiKey = ref.read(authProvider).geminiApiKey;
      final expense = await SmsExpenseDetector.instance.parseBankSms(
        text,
        geminiApiKey: apiKey.isNotEmpty ? apiKey : null,
      );

      if (expense != null && mounted) {
        if (!alreadyProcessedToday) {
          await SmartNotificationService.instance
              .notifySmsExpenseDetected(expense);
        }
        if (mounted) {
          await SmsExpensePromptDialog.show(
            context,
            ref,
            expense,
            alreadyProcessedToday: alreadyProcessedToday,
          );
        }
      }
    } finally {
      _isSmsPromptOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<List<AccountItem>>(accountsProvider, (_, _) {
      _syncHomeWidgetNow();
    });
    ref.listen<CapitalState>(capitalProvider, (_, _) {
      _syncHomeWidgetNow();
    });

    final currentIndex = ref.watch(currentTabProvider);
    final strings = ref.watch(stringsProvider);

    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.account_balance_wallet_outlined),
        selectedIcon: const Icon(Icons.account_balance_wallet),
        label: strings.wallet,
      ),
      NavigationDestination(
        icon: const Icon(Icons.autorenew_outlined),
        selectedIcon: const Icon(Icons.autorenew),
        label: strings.subscriptions,
      ),
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home),
        label: strings.home,
      ),
      NavigationDestination(
        icon: const Icon(Icons.bar_chart_outlined),
        selectedIcon: const Icon(Icons.bar_chart),
        label: strings.analytics,
      ),
      NavigationDestination(
        icon: const Icon(Icons.settings_outlined),
        selectedIcon: const Icon(Icons.settings),
        label: strings.settings,
      ),
    ];

    return Scaffold(
      extendBody: false,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.015),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: KeyedSubtree(
          key: ValueKey<int>(currentIndex),
          child: _screens[currentIndex],
        ),
      ),
      bottomNavigationBar: LeitaFloatingNavBar(
        selectedIndex: currentIndex,
        onDestinationSelected: (i) =>
            ref.read(currentTabProvider.notifier).state = i,
        destinations: destinations,
      ),
    );
  }
}
