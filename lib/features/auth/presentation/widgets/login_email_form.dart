import 'package:flutter/material.dart';

import '../../../../core/theme/theme_colors.dart';

// ── PIN / E-Posta Geçiş Butonları ────────────────────────────────────────────

class LoginMethodChips extends StatelessWidget {
  final bool usePin;
  final ValueChanged<bool> onChanged;

  const LoginMethodChips({
    super.key,
    required this.usePin,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: ChoiceChip(
            label: const Text(
              '6 Haneli PIN',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            selected: usePin,
            selectedColor: context.primaryButtonBg,
            backgroundColor: context.surfaceLowColor,
            labelStyle: TextStyle(
              color: usePin ? context.primaryButtonFg : context.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            onSelected: (sel) {
              if (sel) onChanged(true);
            },
          ),
        ),
        const SizedBox(width: 10),
        Flexible(
          child: ChoiceChip(
            label: const Text(
              'E-posta & Şifre',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            selected: !usePin,
            selectedColor: context.primaryButtonBg,
            backgroundColor: context.surfaceLowColor,
            labelStyle: TextStyle(
              color: !usePin ? context.primaryButtonFg : context.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
            onSelected: (sel) {
              if (sel) onChanged(false);
            },
          ),
        ),
      ],
    );
  }
}

// ── E-posta & Şifre Giriş Formu ──────────────────────────────────────────────

class LoginEmailForm extends StatelessWidget {
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final bool obscurePassword;
  final bool rememberMe;
  final bool isLoading;
  final VoidCallback onToggleObscure;
  final ValueChanged<bool> onRememberChanged;
  final VoidCallback onForgotPassword;
  final VoidCallback onSubmit;

  const LoginEmailForm({
    super.key,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.obscurePassword,
    required this.rememberMe,
    required this.isLoading,
    required this.onToggleObscure,
    required this.onRememberChanged,
    required this.onForgotPassword,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final inputBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: context.cardBorder),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: context.accentGreen, width: 1.5),
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: context.cardBorder),
        boxShadow: [
          BoxShadow(
            color:
                Colors.black.withValues(alpha: context.isDark ? 0.16 : 0.03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'E-POSTA ADRESİ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: TextStyle(fontSize: 14, color: context.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: context.surfaceLowColor,
              prefixIcon:
                  Icon(Icons.mail_outline, size: 20, color: context.textMuted),
              hintText: 'ornek@eposta.com',
              hintStyle: TextStyle(color: context.textMuted),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: focusedBorder,
            ),
          ),
          const SizedBox(height: 14),

          Text(
            'GİRİŞ ŞİFRESİ',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
              color: context.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: passwordCtrl,
            obscureText: obscurePassword,
            style: TextStyle(fontSize: 14, color: context.textPrimary),
            decoration: InputDecoration(
              filled: true,
              fillColor: context.surfaceLowColor,
              prefixIcon:
                  Icon(Icons.lock_outline, size: 20, color: context.textMuted),
              hintText: '••••••••',
              hintStyle: TextStyle(color: context.textMuted),
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: context.textMuted,
                ),
                onPressed: onToggleObscure,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              border: inputBorder,
              enabledBorder: inputBorder,
              focusedBorder: focusedBorder,
            ),
          ),
          const SizedBox(height: 10),

          // Beni Hatırla & Şifremi Unuttum
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    SizedBox(
                      width: 24,
                      height: 24,
                      child: Checkbox(
                        value: rememberMe,
                        activeColor: context.primaryButtonBg,
                        checkColor: context.primaryButtonFg,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(5)),
                        onChanged: (v) => onRememberChanged(v ?? true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Beni Hatırla',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: context.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onForgotPassword,
                child: Text(
                  'Şifremi Unuttum',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: context.accentGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Giriş Yap Butonu (v3.0 Stadium Pill)
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.primaryButtonBg,
                foregroundColor: context.primaryButtonFg,
                shape: const StadiumBorder(),
                elevation: 0,
              ),
              onPressed: isLoading ? null : onSubmit,
              child: isLoading
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: context.primaryButtonFg,
                      ),
                    )
                  : const Text(
                      'Giriş Yap',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
