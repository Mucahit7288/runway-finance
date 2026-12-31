import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/app_toast.dart';
import '../../../core/utils/sound_service.dart';
import '../../../main.dart';
import '../../../services/auth_service.dart';
import '../providers/auth_provider.dart';
import 'widgets/login_email_form.dart';
import 'widgets/login_mode_switcher.dart';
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
        AppToast.showError(context, 'Fotoğraf seçilemedi: $e');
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

  // ── E-posta / Şifre ile Giriş Yap ──────────────────────────
  Future<void> _loginWithPassword() async {
    final email = _emailCtrl.text.trim();
    final pass = _passwordCtrl.text;

    if (email.isEmpty || pass.isEmpty) {
      AppToast.showWarning(context, 'Lütfen e-posta ve şifrenizi girin.');
      return;
    }

    setState(() => _isLoading = true);
    final res = await ref.read(authProvider.notifier).loginWithEmailPassword(
          email: email,
          password: pass,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!res.success) {
      AppToast.showError(
        context,
        res.error ?? 'E-posta veya şifre hatalı.',
      );
      return;
    }

    HapticFeedback.mediumImpact();
    AppSoundService.instance.play(UiSound.unlock);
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
      AppToast.showWarning(
        context,
        'Lütfen ad, e-posta ve şifre alanlarını doldurun.',
      );
      return;
    }
    if (pass.length < 6) {
      AppToast.showWarning(
        context,
        'Şifre en az 6 karakter olmalıdır.',
      );
      return;
    }

    setState(() => _isLoading = true);
    final res = await ref.read(authProvider.notifier).registerWithEmailPassword(
          name: name,
          email: email,
          password: pass,
          profileImagePath: _selectedProfileImage?.path,
        );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (!res.success) {
      AppToast.showError(
        context,
        res.error ?? 'Kayıt oluşturulamadı. Lütfen tekrar deneyin.',
      );
      return;
    }

    HapticFeedback.mediumImpact();
    AppSoundService.instance.play(UiSound.unlock);
    AppToast.showSuccess(
      context,
      'Hoş geldiniz, $name! Hesabınız oluşturuldu.',
    );

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen()),
    );
  }

  // ── Google ile Giriş Yap (Gerçek Google Sign-In) ───────────
  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    HapticFeedback.lightImpact();

    final res = await ref.read(authProvider.notifier).loginWithGoogle();

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res.cancelled) {
      return;
    }
    if (!res.success) {
      AppToast.showError(
        context,
        res.error ?? 'Google ile giriş başarısız oldu.',
      );
      return;
    }

    HapticFeedback.mediumImpact();
    AppSoundService.instance.play(UiSound.unlock);
    AppToast.showSuccess(context, 'Google ile giriş başarılı.');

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
          AppToast.showSuccess(
            context,
            'Sıfırlama bağlantısı e-postanıza gönderildi.',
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
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. v3.0 Koyu Orman Hero Marka Başlığı + Giriş/Kayıt Sekmesi
              LoginBrandHeader(
                authMode: _authMode,
                onModeChanged: (mode) => setState(() => _authMode = mode),
              ),

              const SizedBox(height: 16),

              // 2. İçerik (Giriş Yap veya Kayıt Ol)
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.03),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: _authMode == 0
                    ? KeyedSubtree(
                        key: const ValueKey<int>(0),
                        child: _buildLoginSection(),
                      )
                    : KeyedSubtree(
                        key: const ValueKey<int>(1),
                        child: LoginRegisterForm(
                          nameCtrl: _nameCtrl,
                          emailCtrl: _emailCtrl,
                          passwordCtrl: _passwordCtrl,
                          selectedProfileImage: _selectedProfileImage,
                          obscurePassword: _obscurePassword,
                          isLoading: _isLoading,
                          onPickImage: _showImagePickerSheet,
                          onToggleObscure: () => setState(
                            () => _obscurePassword = !_obscurePassword,
                          ),
                          onSubmit: _register,
                        ),
                      ),
              ),

              const SizedBox(height: 16),

              // 3. İnce Ayırıcı
              Row(
                children: [
                  Expanded(
                    child: Container(height: 1, color: context.cardBorder),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'veya',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textMuted,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(height: 1, color: context.cardBorder),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // 4. "Google ile Devam Et" Butonu
              LoginGoogleButton(
                authMode: _authMode,
                isLoading: _isLoading,
                onTap: _loginWithGoogle,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  GİRİŞ YAP BÖLÜMÜ (E-POSTA VE ŞİFRE)
  // ═══════════════════════════════════════════════════════════
  Widget _buildLoginSection() {
    return LoginEmailForm(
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
    );
  }
}
