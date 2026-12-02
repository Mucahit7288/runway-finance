import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/theme_colors.dart';
import 'widgets/two_factor_recovery_sheet.dart';
import 'widgets/two_factor_step_download.dart';
import 'widgets/two_factor_step_indicator.dart';
import 'widgets/two_factor_step_otp.dart';
import 'widgets/two_factor_step_qr.dart';

// ═══════════════════════════════════════════════════════════
//  İKİ ADIMLI DOĞRULAMA (2FA) KURULUM SİHİRBAZI
// ═══════════════════════════════════════════════════════════
class TwoFactorSetupScreen extends StatefulWidget {
  final bool isCurrentlyEnabled;
  final ValueChanged<bool>? onStatusChanged;

  const TwoFactorSetupScreen({
    super.key,
    this.isCurrentlyEnabled = false,
    this.onStatusChanged,
  });

  @override
  State<TwoFactorSetupScreen> createState() => _TwoFactorSetupScreenState();
}

class _TwoFactorSetupScreenState extends State<TwoFactorSetupScreen> {
  int _step = 1; // 1: İndir, 2: QR Tara, 3: Doğrula

  // OTP
  final List<TextEditingController> _otpCtrls =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFoci = List.generate(6, (_) => FocusNode());

  // Geri sayım
  Timer? _timer;
  int _countdown = 30;
  bool _isVerifying = false;
  bool _hasError = false;

  static const String _secretKey = 'KL7X - W94P - 2MK8 - VQ5L';
  static const List<String> _recoveryCodes = [
    'LWT-8F3K-2P9X',
    'LWT-KM4N-7R2Q',
    'LWT-3XBQ-9KF7',
    'LWT-PL5T-4NMR',
    'LWT-9QFX-K3W8',
    'LWT-2RNB-M7PL',
  ];

  OverlayEntry? _toastEntry;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _otpCtrls) {
      c.dispose();
    }
    for (final f in _otpFoci) {
      f.dispose();
    }
    _toastEntry?.remove();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _countdown = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          _countdown = 30;
          for (final c in _otpCtrls) {
            c.clear();
          }
          _hasError = false;
        }
      });
    });
  }

  void _showToast(String msg, {bool success = true}) {
    _toastEntry?.remove();
    _toastEntry = OverlayEntry(
      builder: (overlayCtx) => Positioned(
        top: 72,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: success ? overlayCtx.primaryButtonBg : AppColors.error,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    success ? Icons.check_circle : Icons.error_outline,
                    size: 18,
                    color: success ? overlayCtx.accentGreen : Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      msg,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color:
                            success ? overlayCtx.primaryButtonFg : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_toastEntry!);
    Future.delayed(const Duration(milliseconds: 2400), () {
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  String get _otpCode => _otpCtrls.map((c) => c.text).join();
  bool get _isOtpComplete => _otpCode.length == 6;

  Future<void> _verify() async {
    HapticFeedback.mediumImpact();
    if (!_isOtpComplete) return;
    setState(() {
      _isVerifying = true;
      _hasError = false;
    });
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    if (_otpCode == '000000') {
      setState(() {
        _isVerifying = false;
        _hasError = true;
      });
      _showToast('Hatalı kod. Lütfen tekrar deneyin.', success: false);
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('security_two_factor_enabled', true);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _isVerifying = false);
    _timer?.cancel();
    widget.onStatusChanged?.call(true);
    _showToast('2FA başarıyla etkinleştirildi!');
    await Future.delayed(const Duration(milliseconds: 1600));
    if (mounted) Navigator.of(context).pop(true);
  }

  void _showRecoveryCodes() {
    showTwoFactorRecoveryCodesSheet(
      context: context,
      recoveryCodes: _recoveryCodes,
      onCopiedAll: () => _showToast('Tüm kodlar kopyalandı!'),
    );
  }

  // ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: _buildAppBar(context),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    TwoFactorStepIndicator(currentStep: _step),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: _buildStepContent(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Bottom actions (step 2 & 3)
            if (_step >= 2)
              TwoFactorBottomActions(
                step: _step,
                isVerifying: _isVerifying,
                onPrimaryTap: () {
                  if (_step == 2) {
                    setState(() => _step = 3);
                    _startTimer();
                  } else {
                    _verify();
                  }
                },
                onRecoveryCodesTap: _showRecoveryCodes,
              ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: context.cardColor.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: context.borderSubtle.withValues(alpha: 0.3),
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: context.textPrimary),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        'İki Adımlı Doğrulama Kurulumu',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: context.textPrimary,
        ),
      ),
      titleSpacing: 0,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: context.primaryButtonBg,
            ),
            child: Icon(Icons.person, size: 18, color: context.primaryButtonFg),
          ),
        ),
      ],
    );
  }

  // ── Adım İçerikleri ────────────────────────────────────────
  Widget _buildStepContent() {
    switch (_step) {
      case 1:
        return TwoFactorStepDownload(
          onContinue: () => setState(() => _step = 2),
        );
      case 2:
        return TwoFactorStepQr(
          secretKey: _secretKey,
          onCopied: () => _showToast('Kopyalandı!'),
        );
      case 3:
        return TwoFactorStepOtp(
          otpCtrls: _otpCtrls,
          otpFoci: _otpFoci,
          countdown: _countdown,
          hasError: _hasError,
          onOtpChanged: (i, v) {
            setState(() => _hasError = false);
            if (v.isNotEmpty && i < 5) {
              _otpFoci[i + 1].requestFocus();
            } else if (v.isEmpty && i > 0) {
              _otpFoci[i - 1].requestFocus();
            }
            setState(() {});
          },
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
