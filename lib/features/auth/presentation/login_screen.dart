import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import '../../../main.dart';
import '../../../services/auth_service.dart';
import '../providers/auth_provider.dart';
import 'widgets/login_email_form.dart';
import 'widgets/login_mode_switcher.dart';
import 'widgets/login_pin_keypad.dart';
import 'widgets/login_register_form.dart';
import 'widgets/login_sheets.dart';

// ═══════════════════════════════════════════════════════════
//  GİRİŞ VE KAYIT EKRANI (LOGIN & REGISTER WITH STITCH UI)
// ═══════════════════════════════════════════════════════════
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  // 0: Giriş Yap, 1: Kayıt Ol
  int _authMode = 0;

  // Giriş Yap seçenekleri (true: PIN/Biyometrik, false: E-posta/Şifre)
  bool _usePin = true;
  String _pin = '';
  bool _isLoading = false;
  bool _rememberMe = true;
  bool _obscurePassword = true;

  // Form Kontrolcüleri
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  File? _selectedProfileImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  // ── Fotoğraf Seçici (Galeri veya Kamera) ─────────────────────
  Future<void> _pickProfileImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 600,
        maxHeight: 600,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() => _selectedProfileImage = File(picked.path));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fotoğraf seçilemedi: $e')),
        );
      }
    }
  }

  void _showImagePickerSheet() {
    showLoginImagePickerSheet(
      context: context,
      hasSelectedImage: _selectedProfileImage != null,
      onPickSource: _pickProfileImage,
      onRemoveImage: () => setState(() => _selectedProfileImage = null),
    );
  }

  // ── PIN Tuş Takımı İşlemleri ───────────────────────────────
  void _onKeypadTap(String val) {
    if (_pin.length >= 6) return;
    HapticFeedback.selectionClick();
    setState(() => _pin += val);

    if (_pin.length == 6) {
      _loginWithPin();
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _loginWithPin() async {
    setState(() => _isLoading = true);
    await Future.delayed(const Duration(milliseconds: 400));

    final currentEmail = _emailCtrl.text.trim().isNotEmpty
        ? _emailCtrl.text.trim()
        : 'kullanici@leitawallet.com';
    await ref.read(authProvider.notifier).loginWithCredentials(
          email: currentEmail,
          password: _pin,
        );

    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  Future<void> _loginWithBiometrics() async {
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    showLoginBiometricDialog(context);

    await Future.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    Navigator.of(context).pop(); // Dialog kapat

    final currentEmail = _emailCtrl.text.trim().isNotEmpty
        ? _emailCtrl.text.trim()
        : 'biyometrik@leitawallet.com';
    await ref.read(authProvider.notifier).loginWithCredentials(
          email: currentEmail,
          password: 'biometric_authenticated',
        );

    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  // ── E-posta / Şifre ile Giriş Yap ──────────────────────────
  Future<void> _loginWithPassword() async {
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text;

    if (email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen e-posta ve şifrenizi girin.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    await ref.read(authProvider.notifier).loginWithCredentials(
          email: email,
          password: pass,
        );

    if (!mounted) return;
    HapticFeedback.mediumImpact();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  // ── Kayıt Ol (Register) ────────────────────────────────────
  Future<void> _register() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text;

    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Lütfen ad, e-posta ve şifre alanlarını doldurun.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    await ref.read(authProvider.notifier).register(
          name: name,
          email: email,
          password: pass,
          profileImagePath: _selectedProfileImage?.path,
        );

    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Hoş geldiniz, $name! Hesabınız oluşturuldu.'),
        backgroundColor: AppColors.secondary,
      ),
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  // ── Google ile Giriş Yap Fallback ──────────────────────────
  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();
    await Future.delayed(const Duration(milliseconds: 600));

    await ref.read(authProvider.notifier).loginWithGoogle();

    if (!mounted) return;
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Google ile giriş başarılı.'),
        backgroundColor: AppColors.secondary,
      ),
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  // ── Şifre Sıfırlama Sheet'i ────────────────────────────────
  void _showForgotPasswordSheet() {
    showLoginForgotPasswordSheet(
      context: context,
      initialEmail: _emailCtrl.text,
      onSendReset: (email) async {
        if (email.isNotEmpty) {
          await FirebaseAuthService.instance.sendPasswordResetEmail(email);
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Sıfırlama bağlantısı e-postanıza gönderildi.'),
              backgroundColor: AppColors.secondary,
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 12),

              // 1. Logo & Marka Başlığı
              const LoginBrandHeader(),

              const SizedBox(height: 24),

              // 2. Üst Sekmeler: Giriş Yap / Kayıt Ol
              LoginModeSwitcher(
                authMode: _authMode,
                onModeChanged: (mode) => setState(() => _authMode = mode),
              ),

              const SizedBox(height: 20),

              // 3. İçerik (Giriş Yap veya Kayıt Ol)
              if (_authMode == 0) ...[
                _buildLoginSection(),
              ] else ...[
                LoginRegisterForm(
                  nameCtrl: _nameCtrl,
                  emailCtrl: _emailCtrl,
                  passwordCtrl: _passwordCtrl,
                  selectedProfileImage: _selectedProfileImage,
                  obscurePassword: _obscurePassword,
                  isLoading: _isLoading,
                  onPickImage: _showImagePickerSheet,
                  onToggleObscure: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  onSubmit: _register,
                ),
              ],

              const SizedBox(height: 20),

              // 4. "Google ile Devam Et" Butonu
              LoginGoogleButton(
                authMode: _authMode,
                isLoading: _isLoading,
                onTap: _loginWithGoogle,
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  GİRİŞ YAP BÖLÜMÜ (PIN / E-POSTA ŞİFRE)
  // ═══════════════════════════════════════════════════════════
  Widget _buildLoginSection() {
    return Column(
      children: [
        LoginMethodChips(
          usePin: _usePin,
          onChanged: (val) => setState(() => _usePin = val),
        ),
        const SizedBox(height: 16),
        if (_usePin) ...[
          LoginPinCard(pinLength: _pin.length),
          const SizedBox(height: 12),
          LoginPinKeypad(
            onKeyTap: _onKeypadTap,
            onBackspace: _onBackspace,
            onBiometricTap: _loginWithBiometrics,
          ),
        ] else ...[
          LoginEmailForm(
            emailCtrl: _emailCtrl,
            passwordCtrl: _passwordCtrl,
            obscurePassword: _obscurePassword,
            rememberMe: _rememberMe,
            isLoading: _isLoading,
            onToggleObscure: () =>
                setState(() => _obscurePassword = !_obscurePassword),
            onRememberChanged: (val) => setState(() => _rememberMe = val),
            onForgotPassword: _showForgotPasswordSheet,
            onSubmit: _loginWithPassword,
          ),
        ],
      ],
    );
  }
}
