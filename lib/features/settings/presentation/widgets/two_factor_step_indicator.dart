import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/theme_colors.dart';

// ── Adım Göstergesi ──────────────────────────────────────────────────────────

class TwoFactorStepIndicator extends StatelessWidget {
  final int currentStep;

  const TwoFactorStepIndicator({super.key, required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: context.cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Progress line
          Positioned(
            left: 44,
            right: 44,
            top: 16,
            child: Container(
              height: 2,
              color: context.surfaceMidColor,
              child: FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: currentStep == 1
                    ? 0.0
                    : currentStep == 2
                        ? 0.5
                        : 1.0,
                child: Container(color: context.accentGreen),
              ),
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: _StepDot(
                    index: 1, currentStep: currentStep, label: 'İndirildi'),
              ),
              const Spacer(),
              Flexible(
                child: _StepDot(
                    index: 2, currentStep: currentStep, label: 'QR Tara'),
              ),
              const Spacer(),
              Flexible(
                child: _StepDot(
                    index: 3, currentStep: currentStep, label: 'Doğrula'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  final int index;
  final int currentStep;
  final String label;

  const _StepDot({
    required this.index,
    required this.currentStep,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDone = currentStep > index;
    final isCurrent = currentStep == index;

    return Column(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDone
                ? (context.isDark
                    ? context.accentGreen.withValues(alpha: 0.2)
                    : AppColors.secondaryContainer)
                : isCurrent
                    ? context.primaryButtonBg
                    : context.surfaceMidColor,
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: context.borderSubtle.withValues(alpha: 0.5),
                      blurRadius: 0,
                      spreadRadius: 4,
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: isDone
              ? Icon(Icons.check, size: 18, color: context.accentGreen)
              : Text(
                  '$index',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: isCurrent
                        ? context.primaryButtonFg
                        : context.textMuted,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: isDone
                ? context.accentGreen
                : isCurrent
                    ? context.textPrimary
                    : context.textMuted,
          ),
        ),
      ],
    );
  }
}
