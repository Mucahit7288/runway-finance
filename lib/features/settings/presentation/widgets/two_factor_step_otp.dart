import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

// ── ADIM 3: 6 Haneli OTP Doğrulama ───────────────────────────────────────────

class TwoFactorStepOtp extends StatelessWidget {
  final List<TextEditingController> otpCtrls;
  final List<FocusNode> otpFoci;
  final int countdown;
  final bool hasError;
  final void Function(int index, String value) onOtpChanged;

  const TwoFactorStepOtp({
    super.key,
    required this.otpCtrls,
    required this.otpFoci,
    required this.countdown,
    required this.hasError,
    required this.onOtpChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.03),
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
                  Expanded(
                    child: Text(
                      '6 Haneli Doğrulama Kodu',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 14,
                        color: countdown <= 8
                            ? context.accentRed
                            : context.accentGreen,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${countdown}s',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: countdown <= 8
                              ? context.accentRed
                              : context.accentGreen,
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
                children: List.generate(
                  6,
                  (i) => Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: _OtpCell(
                        controller: otpCtrls[i],
                        focusNode: otpFoci[i],
                        hasError: hasError,
                        onChanged: (v) => onOtpChanged(i, v),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.autorenew, size: 14, color: context.textMuted),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Kod 30 saniyede bir otomatik yenilenir.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: context.textMuted),
                    ),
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
      constraints: const BoxConstraints(maxWidth: 46),
      height: 56,
      decoration: BoxDecoration(
        color: hasError
            ? (context.isDark
                ? context.accentRed.withValues(alpha: 0.18)
                : AppColors.errorContainer)
            : context.surfaceLowColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: focusNode.hasFocus
              ? context.primaryButtonBg
              : hasError
                  ? context.accentRed
                  : context.borderSubtle,
          width: focusNode.hasFocus ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        maxLength: 1,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: context.textPrimary,
        ),
        decoration: const InputDecoration(
          counterText: '',
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: onChanged,
      ),
    );
  }
}

// ── Alt Aksiyonlar (Adım 2 & 3) ──────────────────────────────────────────────

class TwoFactorBottomActions extends StatelessWidget {
  final int step;
  final bool isVerifying;
  final VoidCallback onPrimaryTap;
  final VoidCallback onRecoveryCodesTap;

  const TwoFactorBottomActions({
    super.key,
    required this.step,
    required this.isVerifying,
    required this.onPrimaryTap,
    required this.onRecoveryCodesTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: context.bgColor,
        border: Border(
          top: BorderSide(color: context.borderSubtle.withValues(alpha: 0.4)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            // Primary button
            Material(
              color: context.primaryButtonBg,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  onPrimaryTap();
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
                  alignment: Alignment.center,
                  child: isVerifying
                      ? SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: context.primaryButtonFg,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              step == 2
                                  ? Icons.qr_code_scanner
                                  : Icons.verified_user,
                              size: 20,
                              color: context.primaryButtonFg,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                step == 2
                                    ? 'QR Kodunu Taradım, Devam Et'
                                    : "Doğrula ve 2FA'yı Etkinleştir",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: context.primaryButtonFg,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            // Secondary — Recovery codes
            TextButton.icon(
              onPressed: onRecoveryCodesTap,
              icon: Icon(Icons.key, size: 18, color: context.textMuted),
              label: Text(
                'Yedek Kurtarma Kodlarını Görüntüle',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: context.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
