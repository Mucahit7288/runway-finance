import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_colors.dart';
import '../../../core/utils/sound_service.dart';
import '../../../core/widgets/leita_design_system.dart';
import '../../../services/biometric_service.dart';
import '../providers/security_lock_provider.dart';

/// Uygulama açılışında veya arka plandan dönüşte gösterilen güvenli kilit ekranı.
class BiometricLockScreen extends ConsumerStatefulWidget {
  const BiometricLockScreen({super.key});

  @override
  ConsumerState<BiometricLockScreen> createState() =>
      _BiometricLockScreenState();
}

class _BiometricLockScreenState extends ConsumerState<BiometricLockScreen> {
  String _pin = '';
  String? _error;
  bool _isAuthenticating = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final lockState = ref.read(securityLockProvider);
      if (lockState.biometricEnabled) {
        _triggerBiometric();
      }
    });
  }

  Future<void> _triggerBiometric() async {
    if (_isAuthenticating) return;
    setState(() {
      _isAuthenticating = true;
      _error = null;
    });
    final ok = await BiometricService.instance.authenticate();
    if (!mounted) return;
    setState(() => _isAuthenticating = false);
    if (ok) {
      HapticFeedback.mediumImpact();
      ref.read(securityLockProvider.notifier).unlock();
    }
  }

  Future<void> _onDigit(String digit) async {
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    AppSoundService.instance.play(UiSound.tap);
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length == 4) {
      final ok = await BiometricService.instance.verifyPin(_pin);
      if (!mounted) return;
      if (ok) {
        HapticFeedback.mediumImpact();
        AppSoundService.instance.play(UiSound.unlock);
        ref.read(securityLockProvider.notifier).unlock();
      } else {
        HapticFeedback.heavyImpact();
        AppSoundService.instance.play(UiSound.warning);
        setState(() {
          _pin = '';
          _error = 'Hatalı PIN kodu, tekrar deneyin.';
        });
      }
    }
  }

  void _onDelete() {
    if (_pin.isEmpty) return;
    HapticFeedback.lightImpact();
    AppSoundService.instance.play(UiSound.tap);
    setState(() {
      _pin = _pin.substring(0, _pin.length - 1);
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lockState = ref.watch(securityLockProvider);
    final showPin = lockState.hasPin && lockState.pinEnabled;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: context.bgColor,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LeitaHeroCard(
                    darkHero: true,
                    padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: context.heroAccentBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Icon(
                            Icons.shield_rounded,
                            size: 32,
                            color: context.heroAccentFg,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'LeitaWalleT Kilitli',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            color: context.heroFg,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          showPin
                              ? 'Devam etmek için 4 haneli PIN veya biyometrik doğrulama kullanın.'
                              : 'Devam etmek için biyometrik doğrulamayı tamamlayın.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: context.heroMuted,
                          ),
                        ),
                        if (showPin) ...[
                          const SizedBox(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(4, (i) {
                              final filled = i < _pin.length;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 10),
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: filled
                                      ? context.heroAccentBg
                                      : Colors.white.withValues(alpha: 0.16),
                                  border: Border.all(
                                    color: filled
                                        ? context.heroAccentBg
                                        : Colors.white.withValues(alpha: 0.30),
                                  ),
                                ),
                              );
                            }),
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              _error!,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFFCA5A5),
                              ),
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (showPin) ...[
                    _LockKeypad(
                      onDigit: _onDigit,
                      onDelete: _onDelete,
                      onBiometric: lockState.biometricEnabled
                          ? _triggerBiometric
                          : null,
                    ),
                  ] else ...[
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: context.primaryButtonBg,
                          foregroundColor: context.primaryButtonFg,
                          shape: const StadiumBorder(),
                          elevation: 0,
                        ),
                        onPressed: _isAuthenticating ? null : _triggerBiometric,
                        icon: const Icon(Icons.fingerprint),
                        label: Text(
                          _isAuthenticating
                              ? 'Doğrulanıyor...'
                              : 'Parmak İzi / Yüz ile Aç',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LockKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onBiometric;

  const _LockKeypad({
    required this.onDigit,
    required this.onDelete,
    this.onBiometric,
  });

  @override
  Widget build(BuildContext context) {
    final keys = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['bio', '0', 'del'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: keys.map((row) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: row.map((key) {
              if (key == 'bio') {
                return SizedBox(
                  width: 72,
                  height: 56,
                  child: onBiometric != null
                      ? IconButton(
                          icon: Icon(
                            Icons.fingerprint,
                            size: 28,
                            color: context.accentGreen,
                          ),
                          onPressed: onBiometric,
                          tooltip: 'Biyometrik Doğrulama',
                        )
                      : const SizedBox.shrink(),
                );
              }
              if (key == 'del') {
                return SizedBox(
                  width: 72,
                  height: 56,
                  child: IconButton(
                    icon: Icon(
                      Icons.backspace_outlined,
                      color: context.textPrimary,
                    ),
                    onPressed: onDelete,
                    tooltip: 'Sil',
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Material(
                  color: context.cardColor,
                  shape: CircleBorder(
                    side: BorderSide(color: context.cardBorder),
                  ),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => onDigit(key),
                    child: SizedBox(
                      width: 64,
                      height: 56,
                      child: Center(
                        child: Text(
                          key,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: context.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      }).toList(),
    );
  }
}
