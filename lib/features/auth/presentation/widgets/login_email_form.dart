import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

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
            selectedColor: AppColors.onSurface,
            backgroundColor: AppColors.surfaceContainerLow,
            labelStyle: TextStyle(
              color: usePin ? Colors.white : AppColors.onSurface,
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
            selectedColor: AppColors.onSurface,
            backgroundColor: AppColors.surfaceContainerLow,
            labelStyle: TextStyle(
              color: !usePin ? Colors.white : AppColors.onSurface,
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
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'E-POSTA ADRESİ',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              prefixIcon: const Icon(Icons.mail_outline, size: 20),
              hintText: 'ornek@eposta.com',
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),

          const Text(
            'GİRİŞ ŞİFRESİ',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
              color: AppColors.outline,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: passwordCtrl,
            obscureText: obscurePassword,
            style: const TextStyle(fontSize: 14, color: AppColors.onSurface),
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              prefixIcon: const Icon(Icons.lock_outline, size: 20),
              hintText: '••••••••',
              suffixIcon: IconButton(
                icon: Icon(
                  obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: AppColors.outline,
                ),
                onPressed: onToggleObscure,
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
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
                        activeColor: AppColors.onSurface,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4)),
                        onChanged: (v) => onRememberChanged(v ?? true),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Beni Hatırla',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onForgotPassword,
                child: const Text(
                  'Şifremi Unuttum',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.secondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Giriş Yap Butonu
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.onSurface,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              onPressed: isLoading ? null : onSubmit,
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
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
