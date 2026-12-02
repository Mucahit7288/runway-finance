import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/theme_colors.dart';

// ── ADIM 1: Authenticator Uygulaması İndir ───────────────────────────────────

class TwoFactorStepDownload extends StatelessWidget {
  final VoidCallback onContinue;

  const TwoFactorStepDownload({super.key, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    final apps = [
      (
        'Google Authenticator',
        'iOS & Android',
        Icons.security,
        const Color(0xFF4285F4)
      ),
      (
        '1Password',
        'iOS, Android & Masaüstü',
        Icons.password,
        const Color(0xFF0D4FA5)
      ),
      (
        'Authy',
        'iOS, Android & Masaüstü',
        Icons.phone_android,
        const Color(0xFFEC1C24)
      ),
    ];

    return Column(
      children: [
        // Güvenlik banner
        Container(
          padding: const EdgeInsets.all(16),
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
          child: Center(
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: context.surfaceLowColor,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.shield_outlined,
                      size: 32, color: context.textPrimary),
                ),
                const SizedBox(height: 12),
                Text(
                  'Authenticator ile 2FA',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: context.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Hesabınızı iki adımlı doğrulama ile koruyun. Kurulum sadece birkaç dakika sürer.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: context.textMuted,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // App seçim kartları
        Container(
          padding: const EdgeInsets.all(16),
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
              Text(
                'Bir Uygulama İndirin',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Aşağıdaki uygulamalardan birini indirin, ardından devam edin.',
                style: TextStyle(fontSize: 13, color: context.textMuted),
              ),
              const SizedBox(height: 12),
              ...apps.map(
                (a) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: context.surfaceLowColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: a.$4.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(a.$3, size: 20, color: a.$4),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.$1,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: context.textPrimary,
                                ),
                              ),
                              Text(
                                a.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: context.surfaceMidColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'İndir',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TwoFactorPrimaryBtn(
          label: 'Uygulamayı İndirdim, Devam Et',
          icon: Icons.arrow_forward,
          onTap: onContinue,
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

// Primary button
class TwoFactorPrimaryBtn extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  const TwoFactorPrimaryBtn({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.primaryButtonBg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          HapticFeedback.mediumImpact();
          onTap();
        },
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: context.primaryButtonFg),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  label,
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
    );
  }
}
