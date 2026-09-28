import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_colors.dart';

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
    for (final c in _otpCtrls) c.dispose();
    for (final f in _otpFoci) f.dispose();
    _toastEntry?.remove();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _countdown = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) { t.cancel(); return; }
      setState(() {
        if (_countdown > 0) {
          _countdown--;
        } else {
          _countdown = 30;
          for (final c in _otpCtrls) c.clear();
          setState(() => _hasError = false);
        }
      });
    });
  }

  void _showToast(String msg, {bool success = true}) {
    _toastEntry?.remove();
    _toastEntry = OverlayEntry(
      builder: (_) => Positioned(
        top: 72,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: success ? AppColors.onSurface : AppColors.error,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 12, offset: const Offset(0, 4)),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(success ? Icons.check_circle : Icons.error_outline, size: 18,
                      color: success ? const Color(0xFF6FFBBE) : Colors.white),
                  const SizedBox(width: 8),
                  Text(msg, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w500, color: Colors.white)),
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
    setState(() { _isVerifying = true; _hasError = false; });
    await Future.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    if (_otpCode == '000000') {
      setState(() { _isVerifying = false; _hasError = true; });
      _showToast('Hatalı kod. Lütfen tekrar deneyin.', success: false);
      return;
    }
    setState(() => _isVerifying = false);
    _timer?.cancel();
    widget.onStatusChanged?.call(true);
    _showToast('2FA başarıyla etkinleştirildi!');
    await Future.delayed(const Duration(milliseconds: 1600));
    if (mounted) Navigator.of(context).pop(true);
  }

  void _showRecoveryCodes() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceContainerLowest,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(color: AppColors.outlineVariant, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Yedek Kurtarma Kodları',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: _recoveryCodes.join('\n')));
                    _showToast('Tüm kodlar kopyalandı!');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(8)),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy, size: 14, color: AppColors.onSurfaceVariant),
                        SizedBox(width: 5),
                        Text('Kopyala', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Bu kodlar Authenticator uygulamanıza erişemediğinizde hesabınıza girmenizi sağlar. Güvenli bir yere saklayın.',
              style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant, height: 1.4),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2, shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8, crossAxisSpacing: 8,
              childAspectRatio: 4.0,
              children: _recoveryCodes.map((code) => Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(8)),
                child: Text(code, style: const TextStyle(fontFamily: 'monospace', fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 1.0, color: AppColors.onSurface)),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }

  // ──────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    _buildStepIndicator(),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, anim) => FadeTransition(opacity: anim, child: child),
                      child: KeyedSubtree(key: ValueKey(_step), child: _buildStepContent()),
                    ),
                  ],
                ),
              ),
            ),
            // Bottom actions (step 2 & 3)
            if (_step >= 2) _buildBottomActions(),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: AppColors.surfaceContainerLowest.withValues(alpha: 0.9),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text(
        'İki Adımlı Doğrulama Kurulumu',
        style: TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.onSurface),
      ),
      titleSpacing: 0,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            width: 32, height: 32,
            decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.onSurface),
            child: const Icon(Icons.person, size: 18, color: Colors.white),
          ),
        ),
      ],
    );
  }

  // ── Adım Göstergesi ────────────────────────────────────────
  Widget _buildStepIndicator() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Progress line
          Positioned(
            left: 44, right: 44, top: 16,
            child: Container(height: 2, color: AppColors.surfaceContainer,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: _step == 1 ? 0.0 : _step == 2 ? 0.5 : 1.0,
                child: Container(color: AppColors.secondary),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _StepDot(index: 1, currentStep: _step, label: 'İndirildi'),
              const Spacer(),
              _StepDot(index: 2, currentStep: _step, label: 'QR Tara'),
              const Spacer(),
              _StepDot(index: 3, currentStep: _step, label: 'Doğrula'),
            ],
          ),
        ],
      ),
    );
  }

  // ── Adım İçerikleri ────────────────────────────────────────
  Widget _buildStepContent() {
    switch (_step) {
      case 1: return _buildStep1();
      case 2: return _buildStep2();
      case 3: return _buildStep3();
      default: return const SizedBox.shrink();
    }
  }

  // ── ADIM 1 ─────────────────────────────────────────────────
  Widget _buildStep1() {
    final apps = [
      ('Google Authenticator', 'iOS & Android', Icons.security, const Color(0xFF4285F4)),
      ('1Password', 'iOS, Android & Masaüstü', Icons.password, const Color(0xFF0D4FA5)),
      ('Authy', 'iOS, Android & Masaüstü', Icons.phone_android, const Color(0xFFEC1C24)),
    ];
    return Column(
      children: [
        // Güvenlik banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Shield icon + title
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 56, height: 56,
                      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
                      child: const Icon(Icons.shield_outlined, size: 32, color: AppColors.onSurface),
                    ),
                    const SizedBox(height: 12),
                    const Text('Authenticator ile 2FA',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
                    const SizedBox(height: 6),
                    const Text(
                      'Hesabınızı iki adımlı doğrulama ile koruyun. Kurulum sadece birkaç dakika sürer.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // App seçim kartları
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Bir Uygulama İndirin', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
              const SizedBox(height: 4),
              const Text('Aşağıdaki uygulamalardan birini indirin, ardından devam edin.', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
              const SizedBox(height: 12),
              ...apps.map((a) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(color: a.$4.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                        child: Icon(a.$3, size: 20, color: a.$4),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.$1, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                          Text(a.$2, style: const TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                        ],
                      )),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(color: AppColors.surfaceContainer, borderRadius: BorderRadius.circular(8)),
                        child: const Text('İndir', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.onSurface)),
                      ),
                    ],
                  ),
                ),
              )),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _PrimaryBtn(
          label: 'Uygulamayı İndirdim, Devam Et',
          icon: Icons.arrow_forward,
          onTap: () => setState(() => _step = 2),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  // ── ADIM 2 : QR ────────────────────────────────────────────
  Widget _buildStep2() {
    return Column(
      children: [
        // Header kart
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            children: [
              Container(
                width: 56, height: 56,
                decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.shield, size: 32, color: AppColors.onSurface),
              ),
              const SizedBox(height: 10),
              const Text('Authenticator ile 2FA',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.onSurface)),
              const SizedBox(height: 6),
              const Text(
                'Google Authenticator, 1Password veya Authy uygulamanızla aşağıdaki QR kodu tarayın.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // QR + Anahtar kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            children: [
              // QR
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 3))],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 192, height: 192,
                      child: CustomPaint(painter: _QrPainter()),
                    ),
                    Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8),
                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 4)]),
                      alignment: Alignment.center,
                      child: const Icon(Icons.lock, size: 18, color: AppColors.onSurface),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // MANUEL KURULUM ANAHTARI label
              const Text(
                'MANUEL KURULUM ANAHTARI',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.8, color: AppColors.onSurfaceVariant),
              ),
              const SizedBox(height: 8),

              // Anahtar + kopyala
              _CopyKeyRow(secretKey: _secretKey, onCopied: () => _showToast('Kopyalandı!')),
              const SizedBox(height: 10),

              // Güvenlik notu
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.surfaceContainerLow.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 18, color: AppColors.onSurfaceVariant),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Bu anahtarı güvenli yerde saklayın. Cihazınızı kaybederseniz hesabınıza erişmek için zorunludur.',
                        style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ── ADIM 3 : OTP ───────────────────────────────────────────
  Widget _buildStep3() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '6 Haneli Doğrulama Kodu',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.5, color: AppColors.onSurface),
                  ),
                  Row(
                    children: [
                      Icon(Icons.timer_outlined, size: 14, color: _countdown <= 8 ? AppColors.error : AppColors.secondary),
                      const SizedBox(width: 4),
                      Text(
                        '${_countdown}s',
                        style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700,
                          color: _countdown <= 8 ? AppColors.error : AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // OTP boxes
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(6, (i) => _OtpCell(
                  controller: _otpCtrls[i],
                  focusNode: _otpFoci[i],
                  hasError: _hasError,
                  onChanged: (v) {
                    setState(() => _hasError = false);
                    if (v.isNotEmpty && i < 5) {
                      _otpFoci[i + 1].requestFocus();
                    } else if (v.isEmpty && i > 0) {
                      _otpFoci[i - 1].requestFocus();
                    }
                    setState(() {});
                  },
                )),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.autorenew, size: 14, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 5),
                  const Text(
                    'Kod 30 saniyede bir otomatik yenilenir.',
                    style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  // ── Alt Aksiyonlar ─────────────────────────────────────────
  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.4))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Primary button
            Material(
              color: AppColors.onSurface,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  if (_step == 2) {
                    setState(() => _step = 3);
                    _startTimer();
                  } else {
                    _verify();
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  alignment: Alignment.center,
                  child: _isVerifying
                      ? const SizedBox(width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _step == 2 ? Icons.qr_code_scanner : Icons.verified_user,
                              size: 20, color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _step == 2 ? 'QR Kodunu Taradım, Devam Et' : "Doğrula ve 2FA'yı Etkinleştir",
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            // Secondary — Recovery codes
            TextButton.icon(
              onPressed: _showRecoveryCodes,
              icon: const Icon(Icons.key, size: 18, color: AppColors.onSurfaceVariant),
              label: const Text(
                'Yedek Kurtarma Kodlarını Görüntüle',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  YARDIMCI WİDGETLER
// ═══════════════════════════════════════════════════════════

class _StepDot extends StatelessWidget {
  final int index;
  final int currentStep;
  final String label;

  const _StepDot({required this.index, required this.currentStep, required this.label});

  @override
  Widget build(BuildContext context) {
    final isDone = currentStep > index;
    final isCurrent = currentStep == index;

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 32, height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone
                ? AppColors.secondaryContainer
                : isCurrent
                    ? AppColors.onSurface
                    : AppColors.surfaceContainer,
            boxShadow: isCurrent ? [
              BoxShadow(color: AppColors.outlineVariant.withValues(alpha: 0.5), blurRadius: 0, spreadRadius: 4),
            ] : null,
          ),
          alignment: Alignment.center,
          child: isDone
              ? const Icon(Icons.check, size: 18, color: AppColors.secondary)
              : Text(
                  '$index',
                  style: TextStyle(
                    fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600,
                    color: isCurrent ? Colors.white : AppColors.onSurfaceVariant,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter', fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.5,
            color: isDone
                ? AppColors.secondary
                : isCurrent
                    ? AppColors.onSurface
                    : AppColors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

// QR CustomPainter — HTML SVG'yi birebir yansıtır
class _QrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100.0;
    final p = Paint()..style = PaintingStyle.fill;

    void rect(double x, double y, double w, double h, Color color, {double r = 2}) {
      p.color = color;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x * scale, y * scale, w * scale, h * scale), Radius.circular(r * scale)),
        p,
      );
    }

    // Background
    rect(0, 0, 100, 100, const Color(0xFFF8FAFC), r: 12);

    // Top-left corner
    rect(10, 10, 26, 26, const Color(0xFF000000), r: 4);
    rect(14, 14, 18, 18, const Color(0xFFFFFFFF), r: 2);
    rect(18, 18, 10, 10, const Color(0xFF000000), r: 1);

    // Top-right corner
    rect(64, 10, 26, 26, const Color(0xFF000000), r: 4);
    rect(68, 14, 18, 18, const Color(0xFFFFFFFF), r: 2);
    rect(72, 18, 10, 10, const Color(0xFF000000), r: 1);

    // Bottom-left corner
    rect(10, 64, 26, 26, const Color(0xFF000000), r: 4);
    rect(14, 68, 18, 18, const Color(0xFFFFFFFF), r: 2);
    rect(18, 72, 10, 10, const Color(0xFF000000), r: 1);

    // Data modules (from HTML SVG)
    rect(42, 12, 6, 6, const Color(0xFF000000), r: 1);
    rect(52, 12, 6, 12, const Color(0xFF000000), r: 1);
    rect(42, 24, 8, 6, const Color(0xFF000000), r: 1);
    rect(12, 44, 8, 6, const Color(0xFF000000), r: 1);
    rect(26, 42, 12, 6, const Color(0xFF000000), r: 1);
    rect(16, 52, 6, 8, const Color(0xFF000000), r: 1);
    rect(28, 52, 8, 6, const Color(0xFF000000), r: 1);

    // Center position marker
    rect(42, 38, 16, 16, const Color(0xFF000000), r: 3);
    rect(46, 42, 8, 8, const Color(0xFFFFFFFF), r: 2);
    rect(48, 44, 4, 4, const Color(0xFF000000), r: 0);

    // More data modules
    rect(64, 42, 10, 6, const Color(0xFF000000), r: 1);
    rect(78, 42, 10, 8, const Color(0xFF000000), r: 1);
    rect(64, 52, 8, 6, const Color(0xFF000000), r: 1);
    rect(76, 54, 14, 6, const Color(0xFF000000), r: 1);
    rect(44, 62, 6, 10, const Color(0xFF000000), r: 1);
    rect(54, 60, 8, 6, const Color(0xFF000000), r: 1);
    rect(44, 78, 12, 8, const Color(0xFF000000), r: 1);
    rect(64, 68, 10, 6, const Color(0xFF000000), r: 1);
    rect(78, 68, 12, 10, const Color(0xFF000000), r: 1);
    rect(64, 80, 8, 10, const Color(0xFF000000), r: 1);
    rect(76, 82, 14, 8, const Color(0xFF000000), r: 1);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Kopyalanabilir anahtar satırı
class _CopyKeyRow extends StatefulWidget {
  final String secretKey;
  final VoidCallback onCopied;

  const _CopyKeyRow({required this.secretKey, required this.onCopied});

  @override
  State<_CopyKeyRow> createState() => _CopyKeyRowState();
}

class _CopyKeyRowState extends State<_CopyKeyRow> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            widget.secretKey,
            style: const TextStyle(
              fontFamily: 'monospace', fontSize: 16, fontWeight: FontWeight.w700,
              letterSpacing: 2.0, color: AppColors.onSurface,
            ),
          ),
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              Clipboard.setData(ClipboardData(text: widget.secretKey.replaceAll(' - ', '')));
              setState(() => _copied = true);
              widget.onCopied();
              Future.delayed(const Duration(milliseconds: 2000), () {
                if (mounted) setState(() => _copied = false);
              });
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: _copied ? AppColors.secondaryContainer : AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(8),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 4)],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _copied ? Icons.check : Icons.content_copy,
                    size: 16,
                    color: _copied ? AppColors.secondary : AppColors.onSurface,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _copied ? 'Kopyalandı!' : 'Kopyala',
                    style: TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: _copied ? AppColors.secondary : AppColors.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// OTP kutucuğu
class _OtpCell extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onChanged;

  const _OtpCell({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 46, height: 56,
      decoration: BoxDecoration(
        color: hasError ? AppColors.errorContainer : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focusNode.hasFocus
              ? AppColors.onSurface
              : hasError
                  ? AppColors.error
                  : AppColors.outlineVariant,
          width: focusNode.hasFocus ? 2 : 1,
        ),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 4, offset: const Offset(0, 1))],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        style: const TextStyle(fontFamily: 'Inter', fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.onSurface),
        decoration: const InputDecoration(counterText: '', border: InputBorder.none, contentPadding: EdgeInsets.zero),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
      ),
    );
  }
}

// Primary button
class _PrimaryBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool isLoading;

  const _PrimaryBtn({required this.label, required this.onTap, this.icon, this.isLoading = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.onSurface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () { HapticFeedback.mediumImpact(); onTap(); },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          alignment: Alignment.center,
          child: isLoading
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[Icon(icon, size: 20, color: Colors.white), const SizedBox(width: 8)],
                    Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                  ],
                ),
        ),
      ),
    );
  }
}
