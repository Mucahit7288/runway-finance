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

class _TwoFactorSetupScreenState extends State<TwoFactorSetupScreen>
    with SingleTickerProviderStateMixin {
  int _step = 1; // 1: İndir, 2: QR Tara, 3: Doğrula

  // OTP giriş
  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _otpFocusNodes =
      List.generate(6, (_) => FocusNode());

  // Geri sayım
  Timer? _timer;
  int _countdown = 30;
  bool _isVerified = false;
  bool _isVerifying = false;
  bool _hasError = false;

  // Gizli anahtar (gerçek uygulamada sunucudan alınır)
  static const String _secretKey = 'KL7X-W94P-2MNR-9QTF';

  // QR için simüle edilmiş link
  static const String _qrLabel = 'LeitaWalleT:alex.mercer@kinetic.io';

  // Recovery codes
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
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _toastEntry?.remove();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _countdown = 30;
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
          // OTP sıfırla (gerçek uygulamada yeni token üretilir)
          for (final c in _otpControllers) {
            c.clear();
          }
        }
      });
    });
  }

  void _showToast(String msg, {bool success = true}) {
    _toastEntry?.remove();
    _toastEntry = OverlayEntry(
      builder: (_) => Positioned(
        top: 80,
        left: 0,
        right: 0,
        child: SafeArea(
          child: Center(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: success ? AppColors.onSurface : AppColors.error,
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
                    color: success
                        ? AppColors.secondaryFixed
                        : Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    msg,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.white,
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
    Future.delayed(const Duration(milliseconds: 2600), () {
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  String get _otpCode =>
      _otpControllers.map((c) => c.text).join();

  bool get _isOtpComplete => _otpCode.length == 6;

  void _verify() async {
    HapticFeedback.mediumImpact();
    if (!_isOtpComplete) return;

    setState(() {
      _isVerifying = true;
      _hasError = false;
    });

    // Simüle edilmiş doğrulama — gerçek uygulamada TOTP kontrolü
    await Future.delayed(const Duration(milliseconds: 1200));

    if (!mounted) return;

    // Gerçek uygulamada kodu sunucuyla kontrol et.
    // Demo: 123456 hatalı, her diğer 6 hane kabul et.
    if (_otpCode == '000000') {
      setState(() {
        _isVerifying = false;
        _hasError = true;
      });
      _showToast('Hatalı kod. Lütfen tekrar deneyin.', success: false);
      return;
    }

    setState(() {
      _isVerifying = false;
      _isVerified = true;
    });
    _timer?.cancel();
    widget.onStatusChanged?.call(true);
    _showToast('2FA başarıyla etkinleştirildi!');
    await Future.delayed(const Duration(milliseconds: 1800));
    if (mounted) Navigator.of(context).pop(true);
  }

  // ─────────────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _buildAppBar(),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          child: Column(
            children: [
              // Adım göstergesi
              _buildStepIndicator(),
              const SizedBox(height: 24),

              // Adım içeriği
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, anim) =>
                    FadeTransition(opacity: anim, child: child),
                child: KeyedSubtree(
                  key: ValueKey<int>(_step),
                  child: _buildStepContent(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor:
          AppColors.surfaceContainerLowest.withValues(alpha: 0.88),
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: AppColors.outlineVariant.withValues(alpha: 0.3),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back, size: 24, color: AppColors.onSurface),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text(
        'İki Adımlı Doğrulama (2FA)',
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.onSurface,
        ),
      ),
      centerTitle: false,
      titleSpacing: 0,
    );
  }

  // ── Adım Göstergesi ───────────────────────────────────────
  Widget _buildStepIndicator() {
    final steps = [
      (1, 'İndirildi', Icons.download_done_outlined),
      (2, 'QR Tara', Icons.qr_code_scanner),
      (3, 'Doğrula', Icons.verified_outlined),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: steps.expand<Widget>((entry) {
          final idx = entry.$1;
          final label = entry.$2;
          final icon = entry.$3;
          final isCurrent = _step == idx;
          final isDone = _step > idx;

          final stepWidget = Expanded(
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDone
                        ? AppColors.secondary
                        : isCurrent
                            ? AppColors.onSurface
                            : AppColors.surfaceContainerLow,
                  ),
                  child: Icon(
                    isDone ? Icons.check : icon,
                    size: 18,
                    color: (isDone || isCurrent)
                        ? Colors.white
                        : AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight:
                        isCurrent ? FontWeight.w700 : FontWeight.w500,
                    color: isCurrent
                        ? AppColors.onSurface
                        : isDone
                            ? AppColors.secondary
                            : AppColors.onSurfaceVariant,
                  ),
                ),
                if (isCurrent)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    width: 16,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.onSurface,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
              ],
            ),
          );

          // Bağlantı çizgisi
          if (idx < 3) {
            return [
              stepWidget,
              Container(
                width: 24,
                height: 2,
                color: _step > idx
                    ? AppColors.secondary
                    : AppColors.outlineVariant,
              ),
            ];
          }
          return [stepWidget];
        }).toList(),
      ),
    );
  }

  // ── Adım İçerikleri ───────────────────────────────────────
  Widget _buildStepContent() {
    switch (_step) {
      case 1:
        return _buildStep1();
      case 2:
        return _buildStep2();
      case 3:
        return _buildStep3();
      default:
        return const SizedBox.shrink();
    }
  }

  // ── ADIM 1: Authenticator İndirme ─────────────────────────
  Widget _buildStep1() {
    final apps = [
      _AuthApp(
        name: 'Google Authenticator',
        subtitle: 'iOS & Android',
        icon: Icons.security,
        color: const Color(0xFF4285F4),
      ),
      _AuthApp(
        name: 'Microsoft Authenticator',
        subtitle: 'iOS & Android',
        icon: Icons.shield_outlined,
        color: const Color(0xFF0078D4),
      ),
      _AuthApp(
        name: 'Authy',
        subtitle: 'iOS, Android & Masaüstü',
        icon: Icons.phone_android,
        color: const Color(0xFFEC1C24),
      ),
    ];

    return Column(
      children: [
        // Güvenlik banner
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.secondaryContainer.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.secondary.withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: AppColors.secondary,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.lock_outline, size: 22, color: Colors.white),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hesabınızı Koruyun',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.onSurface,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '2FA ile hesabınıza yetkisiz erişim ihtimalini %99.9 oranında azaltırsınız. Kurulum sadece 2 dakika sürer.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Uygulama kartları
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Bir Authenticator Uygulaması Seçin',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Aşağıdaki uygulamalardan birini indirin.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              ...apps.map(
                (app) => _AppOptionTile(app: app),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Devam butonu
        _PrimaryButton(
          label: 'Uygulamayı İndirdim, Devam Et',
          icon: Icons.arrow_forward,
          onTap: () => setState(() => _step = 2),
        ),
      ],
    );
  }

  // ── ADIM 2: QR Kodu & Gizli Anahtar ─────────────────────
  Widget _buildStep2() {
    return Column(
      children: [
        // QR kart
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              // QR alanı (simüle edilmiş)
              Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.outlineVariant,
                    width: 1.5,
                  ),
                ),
                child: Stack(
                  children: [
                    // QR deseni (simüle) — gerçek uygulamada QR widget kullan
                    _SimulatedQr(),
                    Center(
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.onSurface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'QR kodu Authenticator uygulamanızla tarayın.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _qrLabel,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Gizli anahtar kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.key_outlined, size: 18, color: AppColors.onSurface),
                  SizedBox(width: 8),
                  Text(
                    'Manuel Kurulum Anahtarı',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'QR taranamıyorsa bu anahtarı uygulamanıza girin.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _secretKey,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.5,
                        color: AppColors.onSurface,
                      ),
                    ),
                    Material(
                      color: AppColors.surfaceContainer,
                      borderRadius: BorderRadius.circular(99),
                      child: InkWell(
                        onTap: () {
                          Clipboard.setData(
                              ClipboardData(text: _secretKey.replaceAll('-', '')));
                          _showToast('Anahtar kopyalandı!');
                        },
                        borderRadius: BorderRadius.circular(99),
                        child: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          child: const Icon(Icons.copy, size: 16,
                              color: AppColors.onSurfaceVariant),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // Güvenlik uyarısı
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.errorContainer.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.warning_amber_outlined,
                        size: 16, color: AppColors.error),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Bu anahtarı kimseyle paylaşmayın. Anahtara sahip olan kişi hesabınıza erişebilir.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.error,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        _PrimaryButton(
          label: 'QR Kodunu Taradım, Devam Et',
          icon: Icons.arrow_forward,
          onTap: () => setState(() {
            _step = 3;
            _startTimer();
          }),
        ),
      ],
    );
  }

  // ── ADIM 3: OTP Doğrulama ─────────────────────────────────
  Widget _buildStep3() {
    return Column(
      children: [
        // OTP kart
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _isVerified
                      ? AppColors.secondary
                      : _hasError
                          ? AppColors.errorContainer
                          : AppColors.surfaceContainerLow,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _isVerified
                      ? Icons.verified
                      : _hasError
                          ? Icons.error_outline
                          : Icons.phonelink_lock,
                  size: 28,
                  color: _isVerified
                      ? Colors.white
                      : _hasError
                          ? AppColors.error
                          : AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '6 Haneli Kodu Girin',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Authenticator uygulamasında görünen kodu girin.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),

              // OTP kutucukları
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(6, (i) => _OtpBox(
                  controller: _otpControllers[i],
                  focusNode: _otpFocusNodes[i],
                  hasError: _hasError,
                  onChanged: (val) {
                    if (val.isNotEmpty && i < 5) {
                      _otpFocusNodes[i + 1].requestFocus();
                    } else if (val.isEmpty && i > 0) {
                      _otpFocusNodes[i - 1].requestFocus();
                    }
                    setState(() => _hasError = false);
                  },
                )),
              ),
              const SizedBox(height: 16),

              // Geri sayım
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Çember progress
                  SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      value: _countdown / 30,
                      strokeWidth: 2.5,
                      backgroundColor: AppColors.surfaceContainerHigh,
                      color: _countdown <= 5
                          ? AppColors.error
                          : AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Kod $_countdown saniye içinde yenilenir',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: _countdown <= 5
                          ? AppColors.error
                          : AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Yedek kodlar kartı
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Yedek Kurtarma Kodları',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Material(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      onTap: () {
                        Clipboard.setData(
                            ClipboardData(text: _recoveryCodes.join('\n')));
                        _showToast('Kurtarma kodları kopyalandı!');
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.copy, size: 14,
                                color: AppColors.onSurfaceVariant),
                            SizedBox(width: 5),
                            Text(
                              'Kopyala',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                'Authenticator uygulamanıza erişemezseniz bu kodları kullanabilirsiniz. Güvenli bir yere kaydedin.',
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 6,
                crossAxisSpacing: 8,
                childAspectRatio: 4.0,
                children: _recoveryCodes.map(
                  (code) => Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      code,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.0,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // Doğrula butonu
        _PrimaryButton(
          label: _isVerifying
              ? 'Doğrulanıyor...'
              : "Doğrula ve 2FA'yı Etkinleştir",
          icon: _isVerifying ? null : Icons.verified_outlined,
          isLoading: _isVerifying,
          isDisabled: !_isOtpComplete || _isVerifying,
          onTap: _verify,
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  YARDIMCI WİDGETLER
// ═══════════════════════════════════════════════════════════

// OTP Kutucuğu
class _OtpBox extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool hasError;
  final ValueChanged<String> onChanged;

  const _OtpBox({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: 46,
      height: 54,
      decoration: BoxDecoration(
        color: hasError
            ? AppColors.errorContainer
            : AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focusNode.hasFocus
              ? AppColors.onSurface
              : hasError
                  ? AppColors.error
                  : AppColors.outlineVariant,
          width: focusNode.hasFocus ? 2 : 1,
        ),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.onSurface,
        ),
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
        ],
        onChanged: onChanged,
      ),
    );
  }
}

// Authenticator Uygulama Modeli
class _AuthApp {
  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _AuthApp({
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.color,
  });
}

// Authenticator Uygulama Tile
class _AppOptionTile extends StatelessWidget {
  final _AuthApp app;

  const _AppOptionTile({required this.app});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: app.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(app.icon, size: 20, color: app.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    app.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onSurface,
                    ),
                  ),
                  Text(
                    app.subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainer,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'İndir',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Simüle Edilmiş QR Deseni
class _SimulatedQr extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(200, 200),
      painter: _QrPainter(),
    );
  }
}

class _QrPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.onSurface.withValues(alpha: 0.85)
      ..style = PaintingStyle.fill;

    const cellSize = 6.0;
    const offset = 10.0;
    final cols = ((size.width - offset * 2) / cellSize).floor();
    final rows = ((size.height - offset * 2) / cellSize).floor();

    // Sabit seed ile pseudo-random QR deseni
    final cells = List.generate(
        rows * cols, (i) => (i * 7 + i ~/ cols * 13) % 3 == 0);

    // Köşe pozitif blokları çiz
    _drawCorner(canvas, paint, Offset(offset, offset), cellSize);
    _drawCorner(
        canvas, paint, Offset(size.width - offset - cellSize * 7, offset),
        cellSize);
    _drawCorner(
        canvas, paint, Offset(offset, size.height - offset - cellSize * 7),
        cellSize);

    // Rastgele iç desen
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (!cells[r * cols + c]) continue;
        // köşe bloklarından uzak tut
        if (r < 8 && c < 8) continue;
        if (r < 8 && c > cols - 9) continue;
        if (r > rows - 9 && c < 8) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              offset + c * cellSize,
              offset + r * cellSize,
              cellSize - 1,
              cellSize - 1,
            ),
            const Radius.circular(1.5),
          ),
          paint,
        );
      }
    }
  }

  void _drawCorner(
      Canvas canvas, Paint paint, Offset topLeft, double cell) {
    // Dış çerçeve
    for (int i = 0; i < 7; i++) {
      for (int j = 0; j < 7; j++) {
        if ((i == 0 || i == 6 || j == 0 || j == 6) ||
            (i >= 2 && i <= 4 && j >= 2 && j <= 4)) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                topLeft.dx + j * cell,
                topLeft.dy + i * cell,
                cell - 1,
                cell - 1,
              ),
              const Radius.circular(2),
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// Birincil Aksiyon Butonu
class _PrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  final bool isLoading;
  final bool isDisabled;

  const _PrimaryButton({
    required this.label,
    required this.onTap,
    this.icon,
    this.isLoading = false,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isDisabled ? 0.5 : 1.0,
      child: Material(
        color: AppColors.onSurface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: isDisabled ? null : () {
            HapticFeedback.mediumImpact();
            onTap();
          },
          borderRadius: BorderRadius.circular(14),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            alignment: Alignment.center,
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: Colors.white,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 20, color: Colors.white),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
