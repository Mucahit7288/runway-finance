import 'package:flutter/material.dart';

import '../../../../core/theme/theme_colors.dart';

// ── PIN Giriş Kartı ──────────────────────────────────────────────────────────

class LoginPinCard extends StatelessWidget {
  final int pinLength;

  const LoginPinCard({super.key, required this.pinLength});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Güvenlik PIN Kodunuzu Girin',
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: context.textPrimary,
            ),
          ),
          const SizedBox(height: 14),

          // PIN Noktaları
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(6, (index) {
              final isFilled = index < pinLength;
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 6),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isFilled
                      ? context.primaryButtonBg
                      : context.surfaceMidColor,
                  border: Border.all(
                    color: isFilled
                        ? context.primaryButtonBg
                        : context.borderSubtle,
                    width: 1.5,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}

// ── PIN Tuş Takımı ───────────────────────────────────────────────────────────

class LoginPinKeypad extends StatelessWidget {
  final ValueChanged<String> onKeyTap;
  final VoidCallback onBackspace;
  final VoidCallback onBiometricTap;

  const LoginPinKeypad({
    super.key,
    required this.onKeyTap,
    required this.onBackspace,
    required this.onBiometricTap,
  });

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['bio', '0', 'back'],
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: rows.map((row) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row.map((key) {
                if (key == 'bio') {
                  return Flexible(
                    child: _KeypadButton(
                      onTap: onBiometricTap,
                      child: Icon(
                        Icons.fingerprint,
                        size: 26,
                        color: context.accentGreen,
                      ),
                    ),
                  );
                }
                if (key == 'back') {
                  return Flexible(
                    child: _KeypadButton(
                      onTap: onBackspace,
                      child: Icon(
                        Icons.backspace_outlined,
                        size: 20,
                        color: context.textMuted,
                      ),
                    ),
                  );
                }
                return Flexible(
                  child: _KeypadButton(
                    onTap: () => onKeyTap(key),
                    child: Text(
                      key,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: context.textPrimary,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _KeypadButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;

  const _KeypadButton({required this.child, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: context.cardColor,
          boxShadow: [
            BoxShadow(
              color:
                  Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.03),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}
