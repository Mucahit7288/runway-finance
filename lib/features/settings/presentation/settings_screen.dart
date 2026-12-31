import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../../core/utils/crash_log_service.dart';
import '../../../core/utils/notification_service.dart';
import '../../../core/utils/sound_service.dart';
import '../../../core/widgets/leita_design_system.dart';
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
  static const _notificationsPrefsKey = 'notifications_enabled';

  bool _notificationsEnabled = true;
  bool _isNotificationListenerEnabled = false;
  bool _flagSecureEnabled = false;
  bool _showDevTools = false;
  bool _isSigningOut = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshNotificationListenerStatus();
    _loadFlagSecurePreference();
    _loadNotificationsPreference();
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

  Future<void> _loadNotificationsPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(_notificationsPrefsKey) ?? true;
      if (mounted) {
        setState(() => _notificationsEnabled = enabled);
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
        AppToast.showWarning(
          context,
          'Bildirim erişim ayarları yalnızca Android cihazda açılabilir.',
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
                      if (v) {
                        final canBio = await BiometricService.instance
                            .canCheckBiometrics();
                        if (!mounted) return;
                        if (!canBio) {
                          AppToast.showWarning(
                            this.context,
                            'Bu cihazda kayıtlı parmak izi veya yüz tanıma bulunamadı.',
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
                    trailing:
                        '${settings.currencyCode} (${settings.currencySymbol})',
                    onTap: () => SettingsDialogs.showCurrencySheet(
                      context,
                      currentCode: settings.currencyCode,
                      onSelected: (code, sym) {
                        ref
                            .read(settingsProvider.notifier)
                            .setCurrency(code, sym);
                      },
                    ),
                  ),
                  const SettingsDivider(),
                  SettingsToggleRow(
                    icon: Icons.notifications_outlined,
                    title: 'Bildirimler',
                    subtitle: 'Limitler ve ödeme uyarıları',
                    value: _notificationsEnabled,
                    onChanged: _handleNotificationsToggle,
                  ),
                  const SettingsDivider(),
                  SettingsToggleRow(
                    icon: Icons.volume_up_outlined,
                    title: 'Ses Efektleri',
                    subtitle: 'İşlem, transfer ve etkileşim sesleri',
                    value: settings.soundEffectsEnabled,
                    onChanged: (enabled) async {
                      await ref
                          .read(settingsProvider.notifier)
                          .setSoundEffectsEnabled(enabled);
                      if (enabled) {
                        await AppSoundService.instance.play(UiSound.success);
                      }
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

              // 6. Akıllı Özellikler & Otomasyon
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

              // 7. Veri ve Bulut Senkronizasyonu Bölümü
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
                      final isLinked = user.isFirebaseLinked;

                      return SettingsNavRow(
                        icon: Icons.cloud_sync_outlined,
                        title: 'Bulut Senkronizasyonu',
                        subtitleWidget: isLinked
                            ? Column(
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
                                          color: context.accentGreen,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          'Cloud Firestore Aktif',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w500,
                                            color: context.accentGreen,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              )
                            : Text(
                                'Verileriniz bu cihazda · Bulut yedekleme için bağlanın',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: context.textMuted,
                                ),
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
                                      color: isLinked
                                          ? context.borderSubtle
                                          : context.accentPrimary
                                              .withValues(alpha: 0.45),
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isLinked
                                            ? Icons.sync
                                            : Icons.cloud_upload_outlined,
                                        size: 14,
                                        color: isLinked
                                            ? context.textPrimary
                                            : context.accentPrimary,
                                      ),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          isLinked ? 'Eşitle' : 'Bağlan',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: isLinked
                                                ? context.textPrimary
                                                : context.accentPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        onTap: isLinked
                            ? () => _handleManualCloudSync(context)
                            : () => _showCloudConnectSheet(context),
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
                    icon: Icons.lock_outline,
                    title: 'Şifreli Yedekle & Geri Yükle (.leitabackup)',
                    subtitle: 'AES-256 parola korumalı dışa/içe aktarım',
                    onTap: () => SettingsEncryptedBackupModal.show(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 8. Geliştirici & Gelişmiş Araçlar (Varsayılan kapalı)
              SettingsGroup(
                children: [
                  Semantics(
                    button: true,
                    expanded: _showDevTools,
                    excludeSemantics: true,
                    label: 'Geliştirici ve gelişmiş araçları aç/kapat',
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
                                'Geliştirici & Gelişmiş Araçlar',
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
                      icon: Icons.auto_awesome,
                      title: 'Gemini API Anahtarı',
                      subtitle:
                          'Opsiyonel — Uygulama anahtarsız çevrimdışı çalışır',
                      trailing:
                          authState.geminiApiKey.isEmpty ? 'Ekle' : 'Düzenle',
                      onTap: () =>
                          SettingsDialogs.showGeminiApiKeyDialog(context, ref),
                    ),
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

              // 9. Çıkış Butonu
              SettingsSignOutButton(
                isLoading: _isSigningOut,
                onTap: _handleSignOut,
              ),
              const SizedBox(height: 20),

              // 10. Versiyon Bilgisi
              const SettingsVersionInfo(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return const LeitaPageAppBar(
      title: 'Ayarlar',
      showProfileAvatar: false,
    );
  }

  // ── Aksiyonlar ─────────────────────────────────────────────

  Future<void> _handleNotificationsToggle(bool value) async {
    HapticFeedback.lightImpact();
    setState(() => _notificationsEnabled = value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_notificationsPrefsKey, value);
    } catch (_) {}

    if (!value) {
      await NotificationService.cancelAll();
    } else {
      await ref.read(subscriptionsProvider.notifier).reload();
    }
  }

  Future<void> _copyCrashLogs(BuildContext context) async {
    HapticFeedback.selectionClick();
    final text = await CrashLogService.instance.exportAsText();
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    AppToast.showSuccess(context, 'Hata günlüğü panoya kopyalandı');
  }

  void _showCloudConnectSheet(BuildContext context) {
    HapticFeedback.selectionClick();
    bool isConnecting = false;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: modalCtx.borderSubtle,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: modalCtx.accentPrimary.withValues(alpha: 0.12),
                    ),
                    child: Icon(
                      Icons.cloud_sync_outlined,
                      size: 28,
                      color: modalCtx.accentPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Bulut Senkronizasyonu',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: modalCtx.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Şu anda tüm hesap, işlem ve abonelik verileriniz yalnızca bu cihazda saklanıyor. Google hesabınızı bağlayarak verilerinizi Cloud Firestore ile eşitleyebilir ve cihaz değiştirirken koruyabilirsiniz.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.45,
                      color: modalCtx.textMuted,
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: modalCtx.primaryButtonBg,
                        foregroundColor: modalCtx.primaryButtonFg,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isConnecting
                          ? null
                          : () async {
                              setModalState(() => isConnecting = true);
                              final result = await ref
                                  .read(authProvider.notifier)
                                  .loginWithGoogle();
                              if (!mounted) return;
                              if (result.cancelled) {
                                if (modalCtx.mounted) {
                                  setModalState(() => isConnecting = false);
                                }
                                return;
                              }
                              if (!result.success) {
                                if (modalCtx.mounted) {
                                  setModalState(() => isConnecting = false);
                                }
                                AppToast.showError(
                                  this.context,
                                  result.error ??
                                      'Google hesabı bağlanamadı.',
                                );
                                return;
                              }

                              if (sheetCtx.mounted) {
                                Navigator.pop(sheetCtx);
                              }
                              final db = ref.read(appDatabaseProvider);
                              final synced = await CloudSyncService.instance
                                  .syncAll(db: db);
                              if (!mounted) return;
                              await ref
                                  .read(accountsProvider.notifier)
                                  .loadAccounts();
                              await ref.read(capitalProvider.notifier).reload();
                              await ref
                                  .read(subscriptionsProvider.notifier)
                                  .reload();
                              await ref.read(debtsProvider.notifier).reload();
                              if (!mounted) return;

                              if (synced) {
                                AppToast.showSuccess(
                                  this.context,
                                  CloudSyncService.instance.statusMessage,
                                );
                              } else {
                                AppToast.showWarning(
                                  this.context,
                                  CloudSyncService.instance.statusMessage,
                                );
                              }
                            },
                      icon: isConnecting
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: modalCtx.primaryButtonFg,
                              ),
                            )
                          : const Icon(Icons.login, size: 18),
                      label: Text(
                        isConnecting
                            ? 'Bağlanıyor...'
                            : 'Google Hesabı ile Bağlan',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: modalCtx.textPrimary,
                        side: BorderSide(color: modalCtx.borderSubtle),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: isConnecting
                          ? null
                          : () async {
                              Navigator.pop(sheetCtx);
                              await ref.read(authProvider.notifier).logout();
                              if (!context.mounted) return;
                              Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const LoginScreen(),
                                ),
                                (route) => false,
                              );
                            },
                      child: const Text(
                        'Hesap Değiştir / Giriş Yap',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _handleManualCloudSync(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final user = ref.read(authProvider);

    if (!user.isFirebaseLinked) {
      _showCloudConnectSheet(context);
      return;
    }

    final db = ref.read(appDatabaseProvider);
    final success = await CloudSyncService.instance.syncAll(db: db);

    if (!mounted) return;
    await ref.read(accountsProvider.notifier).loadAccounts();
    await ref.read(capitalProvider.notifier).reload();
    await ref.read(subscriptionsProvider.notifier).reload();
    await ref.read(debtsProvider.notifier).reload();

    if (!context.mounted) return;
    final statusMsg = CloudSyncService.instance.statusMessage;
    if (success) {
      AppToast.showSuccess(context, statusMsg);
    } else {
      AppToast.showError(context, statusMsg);
    }
  }

  Future<void> _handleSignOut() async {
    final confirmed = await SettingsDialogs.showSignOutConfirmDialog(context);
    if (confirmed != true || !mounted) return;

    setState(() => _isSigningOut = true);
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    setState(() => _isSigningOut = false);
    AppToast.showSuccess(context, 'Oturum başarıyla kapatıldı.');
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }
}
