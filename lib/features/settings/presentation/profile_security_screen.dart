import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/settings_provider.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../services/auth_service.dart';
import '../../../services/biometric_service.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/security_lock_provider.dart';
import 'widgets/profile_security_dialogs.dart';
import 'widgets/profile_security_sections.dart';
import 'widgets/settings_dialogs.dart';

// ═══════════════════════════════════════════════════════════
//  PROFİL VE GİRİŞ DÜZENLEME EKRANI
// ═══════════════════════════════════════════════════════════
class ProfileSecurityScreen extends ConsumerStatefulWidget {
  const ProfileSecurityScreen({super.key});

  @override
  ConsumerState<ProfileSecurityScreen> createState() =>
      _ProfileSecurityScreenState();
}

class _ProfileSecurityScreenState extends ConsumerState<ProfileSecurityScreen> {
  static const _bioPrefKey = 'profile_financial_note';

  int _selectedTab = 0;

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _bioController;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider);
    _nameController = TextEditingController(text: user.name);
    _emailController = TextEditingController(text: user.email);
    _bioController = TextEditingController();
    _loadFinancialNote();
  }

  Future<void> _loadFinancialNote() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final note = prefs.getString(_bioPrefKey) ?? '';
      if (mounted && note.isNotEmpty && _bioController.text.isEmpty) {
        _bioController.text = note;
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  String _currencyDisplayName(String code) {
    return switch (code) {
      'TRY' => 'Türk Lirası (TRY)',
      'USD' => 'Amerikan Doları (USD)',
      'EUR' => 'Euro (EUR)',
      'GBP' => 'İngiliz Sterlini (GBP)',
      'JPY' => 'Japon Yeni (JPY)',
      'CHF' => 'İsviçre Frangı (CHF)',
      _ => code,
    };
  }

  Future<void> _saveChanges() async {
    HapticFeedback.lightImpact();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final note = _bioController.text.trim();

    if (name.isNotEmpty) {
      await ref.read(authProvider.notifier).updateProfile(
            name: name,
            email: email.isNotEmpty ? email : null,
          );
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_bioPrefKey, note);
    } catch (_) {}

    if (!mounted) return;
    AppToast.showSuccess(
      context,
      'Profil ve giriş ayarları başarıyla kaydedildi.',
    );
    Future.delayed(const Duration(milliseconds: 550), () {
      if (mounted) Navigator.pop(context);
    });
  }

  Future<void> _handleSendPasswordReset(String email) async {
    HapticFeedback.selectionClick();
    final ok = await FirebaseAuthService.instance.sendPasswordResetEmail(email);
    if (!mounted) return;
    if (ok) {
      AppToast.showSuccess(
        context,
        'Şifre sıfırlama bağlantısı $email adresine gönderildi.',
      );
    } else {
      AppToast.showError(
        context,
        'Şifre sıfırlama e-postası gönderilemedi. Bağlantınızı kontrol edin.',
      );
    }
  }

  Future<void> _handleLogout() async {
    HapticFeedback.mediumImpact();
    await ref.read(authProvider.notifier).logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final settings = ref.watch(settingsProvider);
    final lockState = ref.watch(securityLockProvider);

    final displayName = _nameController.text.isEmpty
        ? (user.name.isNotEmpty ? user.name : 'Kullanıcı')
        : _nameController.text;
    final username = displayName.trim().toLowerCase().replaceAll(' ', '_');

    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          child: Column(
            children: [
              ProfileIdentityBanner(
                displayName: displayName,
                username: username,
                hasImage: user.hasProfileImage,
                imagePath: user.profileImagePath,
                isFirebaseLinked: user.isFirebaseLinked,
                onChangePhoto: () => ProfileSecurityDialogs.showChangePhotoSheet(
                  context,
                  ref,
                  isMounted: () => mounted,
                  onUpdated: () => setState(() {}),
                ),
              ),
              const SizedBox(height: 16),
              ProfileSegmentedTabSelector(
                selectedTab: _selectedTab,
                onTabChanged: (tab) => setState(() => _selectedTab = tab),
              ),
              const SizedBox(height: 20),
              if (_selectedTab == 0)
                ProfilePersonalInfoSection(
                  nameController: _nameController,
                  bioController: _bioController,
                  email: _emailController.text,
                  selectedCurrency:
                      _currencyDisplayName(settings.currencyCode),
                  currencySymbol: settings.currencySymbol,
                  onFieldChanged: () => setState(() {}),
                  onEditEmail: () =>
                      ProfileSecurityDialogs.showUpdateEmailDialog(
                    context,
                    initialEmail: _emailController.text,
                    onUpdate: (newMail) =>
                        setState(() => _emailController.text = newMail),
                  ),
                  onSelectCurrency: () => SettingsDialogs.showCurrencySheet(
                    context,
                    currentCode: settings.currencyCode,
                    onSelected: (code, sym) {
                      ref
                          .read(settingsProvider.notifier)
                          .setCurrency(code, sym);
                    },
                  ),
                )
              else
                ProfileSecuritySection(
                  hasPin: lockState.hasPin,
                  biometricEnabled: lockState.biometricEnabled,
                  isFirebaseLinked: user.isFirebaseLinked,
                  userEmail: user.email,
                  onChangePin: () =>
                      SettingsDialogs.showPinChangeSheet(context),
                  onBiometricChanged: (v) async {
                    if (v) {
                      final canBio = await BiometricService.instance
                          .canCheckBiometrics();
                      if (!context.mounted) return;
                      if (!canBio) {
                        AppToast.showWarning(
                          context,
                          'Bu cihazda kayıtlı parmak izi veya yüz tanıma bulunamadı.',
                        );
                        return;
                      }
                    }
                    await ref
                        .read(securityLockProvider.notifier)
                        .toggleBiometric(v);
                  },
                  onSendPasswordReset: user.isFirebaseLinked &&
                          user.email.trim().isNotEmpty
                      ? () => _handleSendPasswordReset(user.email)
                      : null,
                ),
              const SizedBox(height: 24),
              ProfileBottomActions(
                onSave: _saveChanges,
                onLogout: _handleLogout,
              ),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.92),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      leading: IconButton(
        icon: Icon(
          Icons.arrow_back,
          size: 24,
          color: context.textPrimary,
        ),
        onPressed: () => Navigator.of(context).pop(),
        tooltip: 'Geri',
      ),
      title: Text(
        'Profil ve Giriş Düzenleme',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      centerTitle: true,
      actions: [
        TextButton(
          onPressed: _saveChanges,
          child: Text(
            'Kaydet',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: context.accentGreen,
            ),
          ),
        ),
      ],
    );
  }
}
