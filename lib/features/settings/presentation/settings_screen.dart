import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../core/utils/crash_log_service.dart';
import '../../../main.dart';
import '../../../services/biometric_service.dart';
import '../../../services/cloud_sync_service.dart';
import '../../../widgets/report_export_sheet.dart';
import '../../../widgets/sms_expense_prompt_dialog.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/security_lock_provider.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../debts/providers/debts_provider.dart';
import '../../subscriptions/providers/subscriptions_provider.dart';
import '../../transactions/providers/account_provider.dart';
import 'two_factor_setup_screen.dart';
import 'widgets/settings_dialogs.dart';
import 'widgets/settings_encrypted_backup_modal.dart';
import 'widgets/settings_profile_banner.dart';
import 'widgets/settings_tiles.dart';

// ═══════════════════════════════════════════════════════════
//  AYARLAR EKRANI — Dengeli Minimalist Neobank Tasarımı
// ═══════════════════════════════════════════════════════════
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  static const _nativeChannel = MethodChannel('com.leitawallet/native_bridge');
  static const _twoFactorPrefsKey = 'security_two_factor_enabled';
  bool _notificationsEnabled = true;
  bool _isNotificationListenerEnabled = false;
  bool _flagSecureEnabled = false;
  bool _twoFactorEnabled = false;
  bool _showDevTools = false;
  bool _isSigningOut = false;
  String _selectedCurrency = 'TRY (₺)';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshNotificationListenerStatus();
    _loadFlagSecurePreference();
    _loadTwoFactorPreference();
  }

  Future<void> _loadFlagSecurePreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('security_flag_secure') ?? false;
      if (mounted) {
        setState(() => _flagSecureEnabled = enabled);
      }
    } catch (_) {}
  }

  Future<void> _loadTwoFactorPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_twoFactorPrefsKey) ?? false;
      if (mounted) {
        setState(() => _twoFactorEnabled = enabled);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshNotificationListenerStatus();
    }
  }

  Future<void> _refreshNotificationListenerStatus() async {
    try {
      final enabled = await _nativeChannel.invokeMethod<bool>(
        'isNotificationListenerEnabled',
      );
      if (mounted && enabled != null) {
        setState(() => _isNotificationListenerEnabled = enabled);
      }
    } catch (_) {}
  }

  Future<void> _openNotificationListenerSettings() async {
    HapticFeedback.selectionClick();
    try {
      await _nativeChannel.invokeMethod('openNotificationListenerSettings');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Bildirim erişim ayarları yalnızca Android cihazda açılabilir.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(capitalProvider);
    final settings = ref.watch(settingsProvider);
    final authState = ref.watch(authProvider);
    final lockState = ref.watch(securityLockProvider);

    final currentThemeLabel = settings.themeMode == ThemeMode.dark
        ? 'Koyu'
        : (settings.themeMode == ThemeMode.system
            ? 'Sistem'
            : 'Açık / Minimalist');
    final currentLangLabel = settings.language == 'en' ? 'English' : 'Türkçe';

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Profil Kartı
              const SettingsProfileCard(),
              const SizedBox(height: 12),

              // 2. Dinamik Güvenlik Durum Banner'ı
              SettingsSecurityBanner(
                onTap: () => SettingsDialogs.showPinChangeSheet(context),
              ),
              const SizedBox(height: 20),

              // 3. Güvenlik ve Giriş Bölümü
              const SettingsSectionHeader(label: 'Güvenlik ve Giriş'),
              const SizedBox(height: 8),
              SettingsGroup(
                children: [
                  SettingsToggleRow(
                    icon: Icons.fingerprint,
                    title: 'Biyometrik Kilit',
                    subtitle: 'Parmak İzi / Yüz Tanıma ile kilit',
                    value: lockState.biometricEnabled,
                    onChanged: (v) async {
                      HapticFeedback.lightImpact();
                      final messenger = ScaffoldMessenger.maybeOf(context);
                      if (v) {
                        final canBio = await BiometricService.instance
                            .canCheckBiometrics();
                        if (!canBio) {
                          messenger?.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Bu cihazda kayıtlı parmak izi veya yüz tanıma bulunamadı.',
                              ),
                              backgroundColor: AppColors.warning,
                            ),
                          );
                          return;
                        }
                      }
                      await ref
                          .read(securityLockProvider.notifier)
                          .toggleBiometric(v);
                    },
                  ),
                  const SettingsDivider(),
                  SettingsToggleRow(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Ekran Önizleme Koruması',
                    subtitle:
                        'Son uygulamalar ekranında içeriği gizle (FLAG_SECURE)',
                    value: _flagSecureEnabled,
                    onChanged: (v) async {
                      HapticFeedback.lightImpact();
                      setState(() => _flagSecureEnabled = v);
                      try {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool('security_flag_secure', v);
                        await _nativeChannel.invokeMethod(
                          'setScreenSecurity',
                          {'enabled': v},
                        );
                      } catch (_) {}
                    },
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.pin_outlined,
                    title: lockState.hasPin
                        ? 'PIN Kodu Değiştir'
                        : '4 Haneli PIN Belirle',
                    subtitleWidget: Text(
                      lockState.hasPin
                          ? 'Aktif (Tuzlanmış SHA-256 koruma)'
                          : 'Ayarlanmadı (Opsiyonel yedek kilit)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: lockState.hasPin
                            ? context.accentGreen
                            : context.textMuted,
                      ),
                    ),
                    trailing: lockState.hasPin ? 'Düzenle' : 'Ayarla',
                    onTap: () => SettingsDialogs.showPinChangeSheet(context),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.phonelink_lock_outlined,
                    title: 'İki Adımlı Doğrulama',
                    subtitleWidget: Text(
                      _twoFactorEnabled
                          ? 'Aktif (Authenticator Uygulaması)'
                          : 'Kapalı — Kurulum için dokunun',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _twoFactorEnabled
                            ? context.accentGreen
                            : context.textMuted,
                      ),
                    ),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => TwoFactorSetupScreen(
                            isCurrentlyEnabled: _twoFactorEnabled,
                          ),
                        ),
                      );
                      await _loadTwoFactorPreference();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 4. Bütçe & Harcama Limitleri Bölümü
              const SettingsSectionHeader(label: 'Bütçe & Harcama Limitleri'),
              const SizedBox(height: 8),
              SettingsGroup(
                children: [
                  SettingsNavRow(
                    icon: Icons.tune_outlined,
                    title: 'Harcama Limitleri (Günlük / Aylık)',
                    subtitleWidget: Text(
                      'Günlük: ${CalculationUtils.formatCurrency(state.dailySpendingLimit)} • Aylık: ${CalculationUtils.formatCurrency(state.monthlySpendingLimit)}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: context.textMuted,
                      ),
                    ),
                    trailing: 'Düzenle',
                    onTap: () =>
                        SettingsDialogs.showSpendingLimitsSheet(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 5. Tercihler Bölümü
              const SettingsSectionHeader(label: 'Tercihler'),
              const SizedBox(height: 8),
              SettingsGroup(
                children: [
                  SettingsNavRow(
                    icon: Icons.payments_outlined,
                    title: 'Para Birimi',
                    trailing: _selectedCurrency,
                    onTap: () => SettingsDialogs.showCurrencySheet(
                      context,
                      currentCode: _selectedCurrency.split(' ').first,
                      onSelected: (code, sym) =>
                          setState(() => _selectedCurrency = '$code ($sym)'),
                    ),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.translate_outlined,
                    title: 'Dil',
                    trailing: currentLangLabel,
                    onTap: () => SettingsDialogs.showLanguageSheet(context, ref),
                  ),
                  const SettingsDivider(),
                  SettingsToggleRow(
                    icon: Icons.notifications_outlined,
                    title: 'Bildirimler',
                    subtitle: 'Limitler ve ödeme uyarıları',
                    value: _notificationsEnabled,
                    onChanged: (v) {
                      HapticFeedback.lightImpact();
                      setState(() => _notificationsEnabled = v);
                    },
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.contrast_outlined,
                    title: 'Tema',
                    trailing: currentThemeLabel,
                    onTap: () => SettingsDialogs.showThemeSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 6. Yapay Zeka (Gemini API) Bölümü
              const SettingsSectionHeader(
                label: 'Yapay Zeka (Gemini API) Ayarları',
              ),
              const SizedBox(height: 8),
              SettingsGroup(
                children: [
                  SettingsNavRow(
                    icon: Icons.auto_awesome,
                    title: 'Gemini API Anahtarı',
                    subtitleWidget: Text(
                      authState.geminiApiKey.isEmpty
                          ? 'Girilmedi (Varsayılan mod)'
                          : '••••••••${authState.geminiApiKey.length > 8 ? authState.geminiApiKey.substring(authState.geminiApiKey.length - 4) : ""}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: authState.geminiApiKey.isEmpty
                            ? context.textMuted
                            : context.accentPrimary,
                      ),
                    ),
                    trailing:
                        authState.geminiApiKey.isEmpty ? 'Ekle' : 'Düzenle',
                    onTap: () =>
                        SettingsDialogs.showGeminiApiKeyDialog(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 7. Akıllı Özellikler & Otomasyon
              const SettingsSectionHeader(
                label: 'Akıllı Özellikler & Otomasyon',
              ),
              const SizedBox(height: 8),
              SettingsGroup(
                children: [
                  SettingsNavRow(
                    icon: Icons.notifications_on_outlined,
                    title: 'Banka Bildirim Dinleyici',
                    subtitleWidget: Text(
                      _isNotificationListenerEnabled
                          ? 'Aktif (Banka bildirimleri otomatik yakalanır)'
                          : 'İzin Gerekli (Akbank vb. bildirimleri için açın)',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _isNotificationListenerEnabled
                            ? context.accentGreen
                            : (context.isDark
                                ? AppColors.warning
                                : AppColors.onWarningContainer),
                      ),
                    ),
                    trailing:
                        _isNotificationListenerEnabled ? 'Aktif' : 'İzin Ver',
                    onTap: _openNotificationListenerSettings,
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 8. Veri ve Bulut Senkronizasyonu Bölümü
              const SettingsSectionHeader(label: 'Bulut & Veri Senkronizasyonu'),
              const SizedBox(height: 8),
              SettingsGroup(
                children: [
                  ListenableBuilder(
                    listenable: CloudSyncService.instance,
                    builder: (ctx, _) {
                      final syncService = CloudSyncService.instance;
                      final isSyncing = syncService.isSyncing;
                      final user = ref.watch(authProvider);

                      return SettingsNavRow(
                        icon: Icons.cloud_sync_outlined,
                        title: 'Bulut Senkronizasyonu',
                        subtitleWidget: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSyncing
                                  ? 'Bulut ile eşitleniyor...'
                                  : 'Son: ${syncService.formattedLastSyncTime}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: context.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: user.isFirebaseLinked
                                        ? context.accentGreen
                                        : context.borderSubtle,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    user.isFirebaseLinked
                                        ? 'Cloud Firestore Aktif'
                                        : 'Yerel Mod (Offline-First)',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: user.isFirebaseLinked
                                          ? context.accentGreen
                                          : context.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailingWidget: isSyncing
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    context.accentPrimary,
                                  ),
                                ),
                              )
                            : ExcludeSemantics(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: context.borderSubtle,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.sync,
                                        size: 14,
                                        color: context.textPrimary,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Eşitle',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: context.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        onTap: () => _handleManualCloudSync(context),
                      );
                    },
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.picture_as_pdf_outlined,
                    title: 'PDF / Excel Finansal Rapor',
                    subtitle: 'Aylık özet ve işlem tablosunu dışa aktar & paylaş',
                    trailing: 'Rapor Al',
                    onTap: () => ReportExportSheet.show(context, ref),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.file_download_outlined,
                    title: 'Çevrimdışı Verileri Dışa Aktar',
                    subtitle: 'CSV ve JSON formatında ham defter',
                    onTap: () =>
                        SettingsDialogs.exportTransactionsCsv(context, state),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.enhanced_encryption_outlined,
                    title: 'Şifreli Yerel Yedekleme',
                    subtitle: 'AES-256 cihaz içi arşiv anahtarı',
                    onTap: () => SettingsDialogs.showBackupSheet(context, state),
                  ),
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.lock_outline,
                    title: 'Şifreli Yerel Yedek (.leitabackup)',
                    subtitle: 'AES-256 parola korumalı dışa/içe aktarım',
                    onTap: () => SettingsEncryptedBackupModal.show(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 9. Geliştirici & Tanılama Araçları (Varsayılan kapalı)
              SettingsGroup(
                children: [
                  Semantics(
                    button: true,
                    expanded: _showDevTools,
                    excludeSemantics: true,
                    label: 'Geliştirici ve tanılama araçlarını aç/kapat',
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(() => _showDevTools = !_showDevTools);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: context.surfaceLowColor,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              child: Icon(
                                Icons.developer_mode_outlined,
                                size: 18,
                                color: context.textMuted,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Geliştirici & Tanılama Araçları',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: context.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              _showDevTools
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              size: 20,
                              color: context.textMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (_showDevTools) ...[
                    const SettingsDivider(),
                    SettingsNavRow(
                      icon: Icons.sms_outlined,
                      title: 'Banka SMS Simülatörü',
                      subtitle: 'Gelen banka SMS bildirimini test et',
                      trailing: 'Test Et',
                      onTap: () => SmsExpensePromptDialog.showSimulationDialog(
                        context,
                        ref,
                      ),
                    ),
                    const SettingsDivider(),
                    SettingsNavRow(
                      icon: Icons.notifications_active_outlined,
                      title: 'Akıllı Bildirim Testi',
                      subtitle: 'Gün sonu & limit özet bildirimini tetikle',
                      trailing: 'Gönder',
                      onTap: () => SettingsDialogs.handleSmartNotificationTest(
                        context,
                        state,
                      ),
                    ),
                    const SettingsDivider(),
                    SettingsNavRow(
                      icon: Icons.bug_report_outlined,
                      title: 'Hata Günlüğü (Crash-Guard)',
                      subtitle: 'Son yerel hataları tek dokunuşla kopyala',
                      trailing: 'Kopyala',
                      onTap: () => _copyCrashLogs(context),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 24),

              // 10. Çıkış Butonu
              SettingsSignOutButton(
                isLoading: _isSigningOut,
                onTap: _handleSignOut,
              ),
              const SizedBox(height: 20),

              // 11. Versiyon Bilgisi
              const SettingsVersionInfo(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: Text(
        'Ayarlar',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
    );
  }

  // ── Aksiyonlar ─────────────────────────────────────────────

  Future<void> _copyCrashLogs(BuildContext context) async {
    HapticFeedback.selectionClick();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final text = await CrashLogService.instance.exportAsText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    messenger?.showSnackBar(
      const SnackBar(
        content: Text('Hata günlüğü panoya kopyalandı'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  Future<void> _handleManualCloudSync(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final messenger = ScaffoldMessenger.of(context);
    final user = ref.read(authProvider);

    if (!user.isLoggedIn) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Senkronizasyon için önce giriş yapmalısınız.'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    final db = ref.read(appDatabaseProvider);
    final success = await CloudSyncService.instance.syncAll(db: db);

    if (mounted) {
      await ref.read(accountsProvider.notifier).loadAccounts();
      await ref.read(capitalProvider.notifier).reload();
      await ref.read(subscriptionsProvider.notifier).reload();
      await ref.read(debtsProvider.notifier).reload();

      final statusMsg = CloudSyncService.instance.statusMessage;
      messenger.showSnackBar(
        SnackBar(
          content: Text(statusMsg),
          backgroundColor: success ? AppColors.secondary : AppColors.error,
        ),
      );
    }
  }

  Future<void> _handleSignOut() async {
    final confirmed = await SettingsDialogs.showSignOutConfirmDialog(context);
    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isSigningOut = true);
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    setState(() => _isSigningOut = false);
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Oturum başarıyla kapatıldı.'),
        backgroundColor: AppColors.secondary,
      ),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
