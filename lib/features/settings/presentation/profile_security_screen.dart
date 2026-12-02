import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../auth/presentation/login_screen.dart';
import '../../auth/providers/auth_provider.dart';
import 'two_factor_setup_screen.dart';
import 'widgets/profile_security_dialogs.dart';
import 'widgets/profile_security_sections.dart';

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
  int _selectedTab = 0;

  late final TextEditingController _nameController;
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _bioController;

  String _phoneNumber = 'Belirtilmedi';
  String _selectedCurrency = 'Türk Lirası (TRY)';
  String _currencySymbol = '₺';

  bool _biometricEnabled = true;
  bool _twoFactorEnabled = true;
  bool _loginAlertsEnabled = true;

  final List<ActiveDevice> _devices = const [
    ActiveDevice(
      name: 'iPhone 15 Pro',
      location: 'İstanbul, TR',
      statusText: 'Şu an aktif',
      isCurrentDevice: true,
      icon: Icons.smartphone,
    ),
    ActiveDevice(
      name: 'MacBook Pro 16"',
      location: 'İstanbul, TR',
      statusText: '2 gün önce',
      isCurrentDevice: false,
      icon: Icons.laptop_mac,
    ),
  ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider);
    final name = user.name;
    final email = user.email;
    final username = name.toLowerCase().replaceAll(' ', '_');

    _nameController = TextEditingController(text: name);
    _usernameController = TextEditingController(text: username);
    _emailController = TextEditingController(text: email);
    _phoneController = TextEditingController();
    _bioController = TextEditingController();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _bioController.dispose();
    super.dispose();
  }

  Future<void> _handleTwoFactorTap() async {
    HapticFeedback.lightImpact();
    if (_twoFactorEnabled) {
      final confirm =
          await ProfileSecurityDialogs.showDisableTwoFactorDialog(context);
      if (confirm == true && mounted) {
        setState(() => _twoFactorEnabled = false);
      }
      return;
    }

    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TwoFactorSetupScreen(
          isCurrentlyEnabled: _twoFactorEnabled,
          onStatusChanged: (enabled) {
            if (mounted) setState(() => _twoFactorEnabled = enabled);
          },
        ),
      ),
    );
    if (result == true && mounted) {
      setState(() => _twoFactorEnabled = true);
    }
  }

  Future<void> _saveChanges() async {
    HapticFeedback.lightImpact();
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    if (name.isNotEmpty) {
      await ref.read(authProvider.notifier).updateProfile(
            name: name,
            email: email.isNotEmpty ? email : null,
          );
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.secondary,
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            Icon(Icons.check_circle, color: Colors.white, size: 20),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Profil ve giriş ayarları başarıyla kaydedildi.',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) Navigator.pop(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final displayName = _nameController.text.isEmpty
        ? (user.name.isNotEmpty ? user.name : 'Kullanıcı')
        : _nameController.text;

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
                username: _usernameController.text,
                hasImage: user.hasProfileImage,
                imagePath: user.profileImagePath,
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
                  usernameController: _usernameController,
                  bioController: _bioController,
                  email: _emailController.text,
                  phoneNumber: _phoneNumber,
                  selectedCurrency: _selectedCurrency,
                  currencySymbol: _currencySymbol,
                  onFieldChanged: () => setState(() {}),
                  onEditEmail: () =>
                      ProfileSecurityDialogs.showUpdateEmailDialog(
                    context,
                    initialEmail: _emailController.text,
                    onUpdate: (newMail) =>
                        setState(() => _emailController.text = newMail),
                  ),
                  onEditPhone: () =>
                      ProfileSecurityDialogs.showUpdatePhoneDialog(
                    context,
                    initialPhone: _phoneController.text,
                    onUpdate: (val) {
                      setState(() {
                        _phoneController.text = val;
                        _phoneNumber = val.length > 7
                            ? '${val.substring(0, 4)} ••• •• ${val.substring(val.length - 2)}'
                            : val;
                      });
                    },
                  ),
                  onSelectCurrency: () =>
                      ProfileSecurityDialogs.showCurrencySelectorSheet(
                    context,
                    selectedCurrency: _selectedCurrency,
                    onSelected: (name, sym) {
                      setState(() {
                        _selectedCurrency = name;
                        _currencySymbol = sym;
                      });
                    },
                  ),
                )
              else ...[
                ProfileSecuritySection(
                  biometricEnabled: _biometricEnabled,
                  twoFactorEnabled: _twoFactorEnabled,
                  loginAlertsEnabled: _loginAlertsEnabled,
                  onChangePassword: () =>
                      ProfileSecurityDialogs.showPasswordChangeDialog(context),
                  onChangePin: () =>
                      ProfileSecurityDialogs.showPinUpdateDialog(context),
                  onBiometricChanged: (v) =>
                      setState(() => _biometricEnabled = v),
                  onTwoFactorTap: _handleTwoFactorTap,
                  onLoginAlertsChanged: (v) =>
                      setState(() => _loginAlertsEnabled = v),
                ),
                const SizedBox(height: 20),
                ProfileActiveSessionsSection(
                  devices: _devices,
                  onSignOutAllOtherDevices: () =>
                      ProfileSecurityDialogs.showSignOutAllDevicesSheet(
                    context,
                  ),
                ),
              ],
              const SizedBox(height: 24),
              ProfileBottomActions(
                onSave: _saveChanges,
                onLogout: () {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                    (route) => false,
                  );
                },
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
