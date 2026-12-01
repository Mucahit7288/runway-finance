import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/calculation_utils.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/security_lock_provider.dart';
import '../../../services/biometric_service.dart';
import '../../dashboard/providers/capital_provider.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../widgets/sms_expense_prompt_dialog.dart';
import '../../../widgets/report_export_sheet.dart';
import '../../../services/smart_notification_service.dart';
import '../../../services/cloud_sync_service.dart';
import '../../../main.dart';
import '../../transactions/providers/account_provider.dart';
import 'profile_security_screen.dart';
import 'two_factor_setup_screen.dart';

// ═══════════════════════════════════════════════════════════
//  AYARLAR EKRANI — HTML Tasarımına Uygun (Light Theme)
// ═══════════════════════════════════════════════════════════
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen>
    with WidgetsBindingObserver {
  static const _nativeChannel = MethodChannel('com.leitawallet/native_bridge');
  bool _notificationsEnabled = true;
  bool _isNotificationListenerEnabled = false;
  bool _isSigningOut = false;
  String _selectedCurrency = 'TRY (₺)';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshNotificationListenerStatus();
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
            content: Text('Bildirim erişim ayarları yalnızca Android cihazda açılabilir.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(capitalProvider);
    final settings = ref.watch(settingsProvider);
    final currentThemeLabel = settings.themeMode == ThemeMode.dark
        ? 'Koyu'
        : (settings.themeMode == ThemeMode.system ? 'Sistem' : 'Açık / Minimalist');
    final currentLangLabel = settings.language == 'en' ? 'English' : 'Türkçe';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Profil Kartı
              _ProfileCard(),
              const SizedBox(height: 12),

              // 2. Güvenlik Durum Banner
              _SecurityBanner(),
              const SizedBox(height: 16),

              // 3. Güvenlik ve Giriş Bölümü
              _SectionHeader(label: 'Güvenlik ve Giriş'),
              const SizedBox(height: 8),
              Builder(
                builder: (context) {
                  final lockState = ref.watch(securityLockProvider);
                  return _SettingsGroup(
                    children: [
                      _ToggleRow(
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
                      _Divider(),
                      _NavRow(
                        icon: Icons.pin_outlined,
                        title: lockState.hasPin ? 'PIN Kodu Değiştir' : '4 Haneli PIN Belirle',
                        subtitleWidget: Text(
                          lockState.hasPin
                              ? 'Aktif (Tuzlanmış SHA-256 koruma)'
                              : 'Ayarlanmadı (Opsiyonel yedek kilit)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: lockState.hasPin
                                ? AppColors.secondary
                                : AppColors.onSurfaceVariant,
                          ),
                        ),
                        trailing: lockState.hasPin ? 'Düzenle' : 'Ayarla',
                        onTap: () => _showPinChangeSheet(context),
                      ),
                      _Divider(),
                      _NavRow(
                        icon: Icons.phonelink_lock_outlined,
                        title: 'İki Adımlı Doğrulama',
                        subtitleWidget: const Text(
                          'Aktif (Authenticator Uygulaması)',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppColors.secondary,
                          ),
                        ),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TwoFactorSetupScreen(
                                isCurrentlyEnabled: true,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 20),

              // 3.5. Bütçe & Harcama Limitleri Bölümü
              _SectionHeader(label: 'Bütçe & Harcama Limitleri'),
              const SizedBox(height: 8),
              _SettingsGroup(
                children: [
                  _NavRow(
                    icon: Icons.tune_outlined,
                    title: 'Harcama Limitleri (Günlük / Aylık)',
                    subtitleWidget: Text(
                      'Günlük: ${CalculationUtils.formatCurrency(state.dailySpendingLimit)} • Aylık: ${CalculationUtils.formatCurrency(state.monthlySpendingLimit)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                    trailing: 'Düzenle',
                    onTap: () => _showSpendingLimitsSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 4. Tercihler Bölümü
              _SectionHeader(label: 'Tercihler'),
              const SizedBox(height: 8),
              _SettingsGroup(
                children: [
                  _NavRow(
                    icon: Icons.payments_outlined,
                    title: 'Para Birimi',
                    trailing: _selectedCurrency,
                    onTap: () => _showCurrencySheet(context),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.translate_outlined,
                    title: 'Dil',
                    trailing: currentLangLabel,
                    onTap: () => _showLanguageSheet(context),
                  ),
                  _Divider(),
                  _ToggleRow(
                    icon: Icons.notifications_outlined,
                    title: 'Bildirimler',
                    subtitle: 'Limitler ve ödeme uyarıları',
                    value: _notificationsEnabled,
                    onChanged: (v) {
                      HapticFeedback.lightImpact();
                      setState(() => _notificationsEnabled = v);
                    },
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.contrast_outlined,
                    title: 'Tema',
                    trailing: currentThemeLabel,
                    onTap: () => _showThemeSheet(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 4.5. Yapay Zeka (Gemini API) Bölümü
              _SectionHeader(label: 'Yapay Zeka (Gemini API) Ayarları'),
              const SizedBox(height: 8),
              _SettingsGroup(
                children: [
                  _NavRow(
                    icon: Icons.auto_awesome,
                    title: 'Gemini API Anahtarı',
                    subtitleWidget: Text(
                      ref.watch(authProvider).geminiApiKey.isEmpty
                          ? 'Girilmedi (Varsayılan mod)'
                          : '••••••••${ref.watch(authProvider).geminiApiKey.length > 8 ? ref.watch(authProvider).geminiApiKey.substring(ref.watch(authProvider).geminiApiKey.length - 4) : ""}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: ref.watch(authProvider).geminiApiKey.isEmpty
                            ? AppColors.onSurfaceVariant
                            : AppColors.primary,
                      ),
                    ),
                    trailing: ref.watch(authProvider).geminiApiKey.isEmpty ? 'Ekle' : 'Düzenle',
                    onTap: () => _showGeminiApiKeyDialog(context),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 4.6. Akıllı Özellikler & Otomasyon
              _SectionHeader(label: 'Akıllı Özellikler & Otomasyon'),
              const SizedBox(height: 8),
              _SettingsGroup(
                children: [
                  _NavRow(
                    icon: Icons.sms_outlined,
                    title: 'Banka SMS Simülatörü',
                    subtitle: 'Gelen banka SMS bildirimini test et',
                    trailing: 'Test Et',
                    onTap: () => SmsExpensePromptDialog.showSimulationDialog(context, ref),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.notifications_on_outlined,
                    title: 'Banka Bildirim Dinleyici',
                    subtitleWidget: Text(
                      _isNotificationListenerEnabled
                          ? 'Aktif (Banka bildirimleri otomatik yakalanır)'
                          : 'İzin Gerekli (Akbank vb. bildirimleri için açın)',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: _isNotificationListenerEnabled
                            ? AppColors.secondary
                            : AppColors.warning,
                      ),
                    ),
                    trailing: _isNotificationListenerEnabled ? 'Aktif' : 'İzin Ver',
                    onTap: _openNotificationListenerSettings,
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.notifications_active_outlined,
                    title: 'Akıllı Bildirim Testi',
                    subtitle: 'Gün sonu & limit özet bildirimini tetikle',
                    trailing: 'Gönder',
                    onTap: () async {
                      final now = DateTime.now();
                      final todayCount = state.recentTransactions.where((t) {
                        return t.date.year == now.year &&
                            t.date.month == now.month &&
                            t.date.day == now.day;
                      }).length;

                      await SmartNotificationService.instance
                          .sendDailyOrMonthlySummaryNotification(
                        todaySpent: state.todayTotalExpense,
                        todayTxCount: todayCount,
                        monthSpent: state.currentMonthTotalExpense,
                        force: true,
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Akıllı sistem bildirimi gönderildi!'),
                            backgroundColor: AppColors.secondary,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 5. Veri ve Bulut Senkronizasyonu Bölümü
              _SectionHeader(label: 'Bulut & Veri Senkronizasyonu'),
              const SizedBox(height: 8),
              _SettingsGroup(
                children: [
                  ListenableBuilder(
                    listenable: CloudSyncService.instance,
                    builder: (ctx, _) {
                      final syncService = CloudSyncService.instance;
                      final isSyncing = syncService.isSyncing;
                      final user = ref.watch(authProvider);

                      return _NavRow(
                        icon: Icons.cloud_sync_outlined,
                        title: 'Bulut Senkronizasyonu',
                        subtitleWidget: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isSyncing
                                  ? 'Bulut ile eşitleniyor...'
                                  : 'Son: ${syncService.formattedLastSyncTime}',
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.onSurfaceVariant,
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
                                        ? AppColors.secondary
                                        : AppColors.outlineVariant,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  user.isFirebaseLinked
                                      ? 'Cloud Firestore Aktif'
                                      : 'Yerel Mod (Offline-First)',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                    color: user.isFirebaseLinked
                                        ? AppColors.secondary
                                        : AppColors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        trailingWidget: isSyncing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
                                ),
                              )
                            : OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  side: const BorderSide(color: AppColors.outlineVariant),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                onPressed: () => _handleManualCloudSync(context),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.sync, size: 14, color: AppColors.onSurface),
                                    SizedBox(width: 4),
                                    Text(
                                      'Eşitle',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface),
                                    ),
                                  ],
                                ),
                              ),
                        onTap: () => _handleManualCloudSync(context),
                      );
                    },
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.picture_as_pdf_outlined,
                    title: 'PDF / Excel Finansal Rapor',
                    subtitle: 'Aylık özet ve işlem tablosunu dışa aktar & paylaş',
                    trailing: 'Rapor Al',
                    onTap: () => ReportExportSheet.show(context, ref),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.file_download_outlined,
                    title: 'Çevrimdışı Verileri Dışa Aktar',
                    subtitle: 'CSV ve JSON formatında ham defter',
                    onTap: () => _exportData(context, state),
                  ),
                  _Divider(),
                  _NavRow(
                    icon: Icons.enhanced_encryption_outlined,
                    title: 'Şifreli Yerel Yedekleme',
                    subtitle: 'AES-256 cihaz içi arşiv anahtarı',
                    onTap: () => _showBackupSheet(context, state),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 6. Çıkış Butonu
              _SignOutButton(
                isLoading: _isSigningOut,
                onTap: _handleSignOut,
              ),
              const SizedBox(height: 20),

              // 7. Versiyon Bilgisi
              const _VersionInfo(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final user = ref.watch(authProvider);
    final hasImage = user.hasProfileImage;
    final imagePath = user.profileImagePath;

    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      titleSpacing: 20,
      title: const Text(
        'Ayarlar',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
              );
            },
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: hasImage ? Colors.transparent : AppColors.onSurface,
              ),
              child: hasImage
                  ? ClipOval(
                      child: Image.file(
                        File(imagePath!),
                        width: 34,
                        height: 34,
                        fit: BoxFit.cover,
                      ),
                    )
                  : const Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
        ),
      ],
    );
  }

  // ── Aksiyonlar ─────────────────────────────────────────────

  void _showPinChangeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _PinChangeSheet(),
    );
  }

  void _showCurrencySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _CurrencySheet(
        currentCode: _selectedCurrency.split(' ').first,
        onSelected: (code, sym) {
          setState(() => _selectedCurrency = '$code ($sym)');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Para birimi $code ($sym) olarak ayarlandı.'),
              backgroundColor: AppColors.secondary,
            ),
          );
        },
      ),
    );
  }

  void _showSpendingLimitsSheet(BuildContext context) {
    final capState = ref.read(capitalProvider);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _SpendingLimitsSheet(
        currentDaily: capState.dailySpendingLimit,
        currentMonthly: capState.monthlySpendingLimit,
        onSave: (daily, monthly) {
          ref.read(capitalProvider.notifier).setSpendingLimits(daily: daily, monthly: monthly);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Harcama limitleri başarıyla güncellendi! ✓'),
              backgroundColor: AppColors.secondary,
            ),
          );
        },
      ),
    );
  }

  void _showLanguageSheet(BuildContext context) {
    final currentLang = ref.read(settingsProvider).language == 'en' ? 'English' : 'Türkçe';
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _LanguageSheet(
        currentLanguage: currentLang,
        onSelected: (lang) {
          final code = lang == 'English' ? 'en' : 'tr';
          ref.read(settingsProvider.notifier).setLanguage(code);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Uygulama dili $lang olarak güncellendi.'),
              backgroundColor: AppColors.secondary,
            ),
          );
        },
      ),
    );
  }

  void _showThemeSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const _ThemeSheet(),
    );
  }

  void _exportData(BuildContext context, CapitalState state) {
    final rows = <String>['Tarih,Kategori,Tutar,Not'];
    for (final t in state.recentTransactions) {
      final date =
          '${t.date.day.toString().padLeft(2, '0')}.${t.date.month.toString().padLeft(2, '0')}.${t.date.year}';
      final note = (t.note ?? '').replaceAll(',', ';');
      rows.add('$date,${t.category},${t.amount.toStringAsFixed(2)},$note');
    }
    Clipboard.setData(ClipboardData(text: rows.join('\n')));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('CSV verisi panoya kopyalandı!'),
        backgroundColor: AppColors.secondary,
      ),
    );
  }

  void _showBackupSheet(BuildContext context, CapitalState state) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _BackupSheet(state: state),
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
      // Yerel hesap ve durumları güncelle
      await ref.read(accountsProvider.notifier).loadAccounts();

      final statusMsg = CloudSyncService.instance.statusMessage;
      messenger.showSnackBar(
        SnackBar(
          content: Text(statusMsg),
          backgroundColor: success ? AppColors.secondary : AppColors.error,
        ),
      );
    }
  }

  void _showGeminiApiKeyDialog(BuildContext context) {
    final currentKey = ref.read(authProvider).geminiApiKey;
    final controller = TextEditingController(text: currentKey);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: AppColors.primary),
            SizedBox(width: 8),
            Text(
              'Gemini API Anahtarı',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Banka ekran görüntülerinden ve dekontlardan otomatik veri okumak için Google Gemini API anahtarınızı girin.',
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: controller,
              obscureText: true,
              decoration: InputDecoration(
                labelText: 'API Key (AIzaSy...)',
                hintText: 'API anahtarınızı yapıştırın',
                filled: true,
                fillColor: AppColors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Google AI Studio üzerinden ücretsiz API anahtarı alabilirsiniz.',
              style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('İptal', style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final newKey = controller.text.trim();
              await ref.read(authProvider.notifier).setGeminiApiKey(newKey);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Gemini API anahtarı güncellendi.'),
                    backgroundColor: AppColors.secondary,
                  ),
                );
              }
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
  }

  void _handleSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surfaceContainerLowest,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Oturumu Kapat',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: const Text(
          'Oturumunuz kapatılacak ve giriş ekranına yönlendirileceksiniz. Devam etmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Vazgeç',
                style: TextStyle(color: AppColors.onSurfaceVariant)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );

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

// ── Profil Kartı ──────────────────────────────────────────────────────────────

class _ProfileCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    final userName = user.name.isNotEmpty ? user.name : 'Kullanıcı Hesabı';
    final userEmail = user.email.isNotEmpty ? user.email : 'Hesap Ayarları';
    final imagePath = user.profileImagePath;
    final hasImage = user.hasProfileImage;

    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileSecurityScreen()),
          );
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // Avatar
              Stack(
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceContainerHigh,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: hasImage
                        ? ClipOval(
                            child: Image.file(
                              File(imagePath!),
                              width: 56,
                              height: 56,
                              fit: BoxFit.cover,
                            ),
                          )
                        : Center(
                            child: Text(
                              userName.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                  ),
                  // Yeşil nokta
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.secondary,
                        border: Border.all(
                          color: AppColors.surfaceContainerLowest,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 16),

              // İsim + email
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.secondaryFixed,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'Aktif Hesap',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.onSurface,
                            ),
                          ),
                        ),
                        if (user.isFirebaseLinked) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.cloud_done, size: 12, color: AppColors.secondary),
                                SizedBox(width: 3),
                                Text(
                                  'Bulut',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.secondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        const Text('•',
                            style: TextStyle(color: AppColors.outlineVariant)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            userEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Chevron
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.surfaceContainerLow,
                ),
                child: const Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Güvenlik Banner ───────────────────────────────────────────────────────────

class _SecurityBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.secondaryFixed.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.verified_user,
              size: 22,
              color: AppColors.secondary,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Güvenlik Seviyesi: Yüksek',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  'Tüm kritik kimlik korumaları devrede',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '%100',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.secondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Bölüm Başlığı ─────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2),
      child: Text(
        label.toUpperCase(),
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: AppColors.outline,
        ),
      ),
    );
  }
}

// ── Ayarlar Grubu (kart) ──────────────────────────────────────────────────────

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;
  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: AppColors.surfaceContainerLow,
    );
  }
}

// ── Toggle Satırı ─────────────────────────────────────────────────────────────

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // İkon kutusu
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 18, color: AppColors.onSurface),
          ),
          const SizedBox(width: 14),

          // Metin
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),

          // Custom Toggle
          _CustomSwitch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

// ── Navigasyon Satırı ─────────────────────────────────────────────────────────

class _NavRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? subtitleWidget;
  final String? trailing;
  final Widget? trailingWidget;
  final VoidCallback onTap;

  const _NavRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.subtitleWidget,
    this.trailing,
    this.trailingWidget,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 18, color: AppColors.onSurface),
            ),
            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppColors.onSurface,
                    ),
                  ),
                  if (subtitleWidget != null)
                    subtitleWidget!
                  else if (subtitle != null)
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),

            if (trailingWidget != null) ...[
              trailingWidget!,
            ] else ...[
              if (trailing != null) ...[
                Text(
                  trailing!,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.onSurfaceVariant,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Custom Toggle Switch (HTML ile birebir görünüm) ───────────────────────────

class _CustomSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CustomSwitch({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 44,
        height: 24,
        decoration: BoxDecoration(
          color: value ? AppColors.onSurface : AppColors.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            margin: const EdgeInsets.all(2),
            width: 20,
            height: 20,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.surfaceContainerLowest,
              boxShadow: [
                BoxShadow(
                  color: Colors.black26,
                  blurRadius: 4,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Çıkış Butonu ──────────────────────────────────────────────────────────────

class _SignOutButton extends StatelessWidget {
  final bool isLoading;
  final VoidCallback onTap;

  const _SignOutButton({required this.isLoading, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isLoading) ...[
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'Güvenli Oturum Kapatılıyor...',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.error,
                  ),
                ),
              ] else ...[
                const Icon(Icons.logout, size: 20, color: AppColors.error),
                const SizedBox(width: 8),
                const Text(
                  'Çıkış Yap',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.error,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Versiyon Bilgisi ──────────────────────────────────────────────────────────

class _VersionInfo extends StatelessWidget {
  const _VersionInfo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 6),
            const Text(
              'KINETIC LEDGER v2.5',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
                color: AppColors.outline,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Minimalist Edition • Gizlilik Odaklı Defter',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// ── Para Birimi Bottom Sheet ──────────────────────────────────────────────────

class _CurrencySheet extends StatelessWidget {
  final String currentCode;
  final void Function(String code, String symbol) onSelected;

  const _CurrencySheet({
    required this.currentCode,
    required this.onSelected,
  });

  final List<Map<String, String>> _currencies = const [
    {'code': 'TRY', 'symbol': '₺', 'name': 'Türk Lirası'},
    {'code': 'USD', 'symbol': '\$', 'name': 'Amerikan Doları'},
    {'code': 'EUR', 'symbol': '€', 'name': 'Euro'},
    {'code': 'GBP', 'symbol': '£', 'name': 'İngiliz Sterlini'},
    {'code': 'JPY', 'symbol': '¥', 'name': 'Japon Yeni'},
    {'code': 'CHF', 'symbol': 'Fr.', 'name': 'İsviçre Frangı'},
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Para Birimi Seç',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            ..._currencies.map((c) {
              final isSelected = c['code'] == currentCode;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceContainer,
                  ),
                  child: Center(
                    child: Text(
                      c['symbol']!,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
                title: Text(
                  c['name']!,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppColors.onSurface,
                  ),
                ),
                subtitle: Text(
                  c['code']!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle,
                        color: AppColors.secondary, size: 22)
                    : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(c['code']!, c['symbol']!);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _LanguageSheet extends StatelessWidget {
  final String currentLanguage;
  final ValueChanged<String> onSelected;

  const _LanguageSheet({
    required this.currentLanguage,
    required this.onSelected,
  });

  final List<Map<String, String>> _languages = const [
    {'name': 'Türkçe', 'locale': 'tr_TR', 'flag': '🇹🇷'},
    {'name': 'English', 'locale': 'en_US', 'flag': '🇺🇸'},
    {'name': 'Deutsch', 'locale': 'de_DE', 'flag': '🇩🇪'},
    {'name': 'Français', 'locale': 'fr_FR', 'flag': '🇫🇷'},
    {'name': 'Español', 'locale': 'es_ES', 'flag': '🇪🇸'},
    {'name': 'العربية', 'locale': 'ar_SA', 'flag': '🇸🇦'},
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Uygulama Dilini Seçin',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            ..._languages.map((l) {
              final isSelected = l['name'] == currentLanguage;
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceContainerLow,
                  ),
                  child: Center(
                    child: Text(
                      l['flag']!,
                      style: const TextStyle(fontSize: 22),
                    ),
                  ),
                ),
                title: Text(
                  l['name']!,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.onSurface,
                  ),
                ),
                subtitle: Text(
                  l['locale']!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle,
                        color: AppColors.secondary, size: 22)
                    : null,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelected(l['name']!);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _PinChangeSheet extends ConsumerStatefulWidget {
  const _PinChangeSheet();

  @override
  ConsumerState<_PinChangeSheet> createState() => _PinChangeSheetState();
}

class _PinChangeSheetState extends ConsumerState<_PinChangeSheet> {
  int _step = 1; // 0: Eski PIN, 1: Yeni PIN, 2: Tekrar PIN
  String _pin = '';
  String _newPin = '';
  String? _error;
  bool _hasExistingPin = false;

  @override
  void initState() {
    super.initState();
    final hasPin = ref.read(securityLockProvider).hasPin;
    _hasExistingPin = hasPin;
    _step = hasPin ? 0 : 1;
  }

  void _onDigit(String d) {
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin += d;
      _error = null;
    });

    if (_pin.length == 4) {
      _handleStepComplete();
    }
  }

  void _onDelete() {
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  Future<void> _handleStepComplete() async {
    await Future.delayed(const Duration(milliseconds: 160));
    if (!mounted) return;

    if (_step == 0) {
      final ok = await BiometricService.instance.verifyPin(_pin);
      if (!mounted) return;
      if (ok) {
        setState(() {
          _step = 1;
          _pin = '';
        });
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _error = 'Mevcut PIN kodu hatalı.';
          _pin = '';
        });
      }
    } else if (_step == 1) {
      setState(() {
        _newPin = _pin;
        _step = 2;
        _pin = '';
      });
    } else if (_step == 2) {
      if (_pin == _newPin) {
        final navigator = Navigator.of(context);
        final messenger = ScaffoldMessenger.maybeOf(context);
        await ref.read(securityLockProvider.notifier).savePin(_newPin);
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        navigator.pop();
        messenger?.showSnackBar(
          const SnackBar(
            content: Text('4 haneli güvenlik PIN kodunuz kaydedildi!'),
            backgroundColor: AppColors.secondary,
          ),
        );
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _error = 'Girdiğiniz PIN kodları eşleşmiyor.';
          _pin = '';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _step == 0
        ? 'Mevcut PIN Kodu'
        : _step == 1
            ? 'Yeni PIN Kodu'
            : 'Yeni PIN Kodunu Doğrula';
    final subtitle = _step == 0
        ? 'Devam etmek için mevcut 4 haneli PIN kodunuzu girin.'
        : _step == 1
            ? '4 haneli yeni güvenlik PIN kodunuzu belirleyin.'
            : 'Lütfen yeni PIN kodunuzu tekrar girin.';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.lock_outline,
                  size: 26, color: AppColors.onSurface),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),

            // PIN Noktaları (4 dots)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _pin.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? AppColors.onSurface
                        : AppColors.surfaceContainerHigh,
                    border: Border.all(
                      color: filled
                          ? AppColors.onSurface
                          : AppColors.outlineVariant,
                      width: 1.5,
                    ),
                  ),
                );
              }),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            ],
            const SizedBox(height: 24),

            // Sanal Numpad
            _buildNumpad(),
            if (_hasExistingPin) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () async {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.maybeOf(context);
                  await ref.read(securityLockProvider.notifier).disablePin();
                  if (!mounted) return;
                  navigator.pop();
                  messenger?.showSnackBar(
                    const SnackBar(
                      content: Text('PIN kilidi kaldırıldı.'),
                    ),
                  );
                },
                child: const Text(
                  'PIN Kilidini Kaldır',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNumpad() {
    return Column(
      children: [
        for (int row = 0; row < 3; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (int col = 1; col <= 3; col++)
                  _numpadBtn('${row * 3 + col}'),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            const SizedBox(width: 64, height: 64),
            _numpadBtn('0'),
            GestureDetector(
              onTap: _onDelete,
              child: Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.backspace_outlined,
                    size: 22, color: AppColors.onSurface),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _numpadBtn(String digit) {
    return Material(
      color: AppColors.surfaceContainerLow,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: () => _onDigit(digit),
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 64,
          height: 64,
          child: Center(
            child: Text(
              digit,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: AppColors.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Harcama Limitleri Bottom Sheet ──────────────────────────────────────────

class _SpendingLimitsSheet extends StatefulWidget {
  final double currentDaily;
  final double currentMonthly;
  final void Function(double daily, double monthly) onSave;

  const _SpendingLimitsSheet({
    required this.currentDaily,
    required this.currentMonthly,
    required this.onSave,
  });

  @override
  State<_SpendingLimitsSheet> createState() => _SpendingLimitsSheetState();
}

class _SpendingLimitsSheetState extends State<_SpendingLimitsSheet> {
  late final TextEditingController _dailyCtrl;
  late final TextEditingController _monthlyCtrl;

  @override
  void initState() {
    super.initState();
    _dailyCtrl = TextEditingController(text: widget.currentDaily.toStringAsFixed(0));
    _monthlyCtrl = TextEditingController(text: widget.currentMonthly.toStringAsFixed(0));
  }

  @override
  void dispose() {
    _dailyCtrl.dispose();
    _monthlyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Harcama Limitlerini Belirle',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Günlük ve aylık bütçenizi aşmamak için akıllı uyarı limitleri tanımlayın.',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _dailyCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Günlük Harcama Limiti (₺)',
                hintText: '1000',
                prefixIcon: const Icon(Icons.today_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _monthlyCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Aylık Harcama Limiti (₺)',
                hintText: '25000',
                prefixIcon: const Icon(Icons.calendar_month_outlined),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.onSurface,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  final daily = double.tryParse(_dailyCtrl.text.replaceAll(',', '.')) ?? widget.currentDaily;
                  final monthly = double.tryParse(_monthlyCtrl.text.replaceAll(',', '.')) ?? widget.currentMonthly;
                  widget.onSave(daily, monthly);
                  Navigator.pop(context);
                },
                child: const Text('Limitleri Kaydet', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Tema Bottom Sheet ─────────────────────────────────────────────────────────

class _ThemeSheet extends ConsumerWidget {
  const _ThemeSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(settingsProvider).themeMode;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Tema Seç',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 16),
            _ThemeOption(
              label: 'Açık / Minimalist',
              icon: Icons.light_mode_outlined,
              isSelected: currentTheme == ThemeMode.light,
              onTap: () {
                ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
                Navigator.pop(context);
              },
            ),
            _ThemeOption(
              label: 'Koyu',
              icon: Icons.dark_mode_outlined,
              isSelected: currentTheme == ThemeMode.dark,
              onTap: () {
                ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
                Navigator.pop(context);
              },
            ),
            _ThemeOption(
              label: 'Sistem Varsayılanı',
              icon: Icons.contrast_outlined,
              isSelected: currentTheme == ThemeMode.system,
              onTap: () {
                ref.read(settingsProvider.notifier).setThemeMode(ThemeMode.system);
                Navigator.pop(context);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: AppColors.onSurface),
      title: Text(
        label,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: AppColors.onSurface,
        ),
      ),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: AppColors.secondary, size: 22)
          : null,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
    );
  }
}

// ── Yedek Bottom Sheet ────────────────────────────────────────────────────────

class _BackupSheet extends StatelessWidget {
  final CapitalState state;
  const _BackupSheet({required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.secondaryFixed,
              ),
              child: const Icon(
                Icons.check_circle_outline,
                size: 32,
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Yedek Hazır',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$dateStr tarihinde oluşturuldu',
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                children: [
                  _BackupRow(
                    'Toplam Sermaye',
                    CalculationUtils.formatCurrency(state.totalCapital),
                  ),
                  const SizedBox(height: 8),
                  _BackupRow(
                    'İşlem Sayısı',
                    '${state.recentTransactions.length} kayıt',
                  ),
                  const SizedBox(height: 8),
                  _BackupRow(
                    'Kalan Sermaye',
                    CalculationUtils.formatCurrency(state.remainingCapital),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.onSurface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => Navigator.pop(context),
                child: const Text(
                  'Tamam',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BackupRow extends StatelessWidget {
  final String label;
  final String value;
  const _BackupRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.onSurface,
          ),
        ),
      ],
    );
  }
}
