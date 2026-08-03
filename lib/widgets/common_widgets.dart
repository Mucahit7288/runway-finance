import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';

/// Uygulama genelinde kullanılan ortak widget'lar

/// Glassmorphism efektli kart widget'ı
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double? borderRadius;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardDark.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(borderRadius ?? 16),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: child,
    );
  }
}

/// Para miktarını gösteren animasyonlu widget
class AnimatedCurrencyText extends StatelessWidget {
  final double amount;
  final TextStyle? style;
  final bool showSign;

  const AnimatedCurrencyText({
    super.key,
    required this.amount,
    this.style,
    this.showSign = false,
  });

  @override
  Widget build(BuildContext context) {
    final sign = showSign ? (amount >= 0 ? '+' : '') : '';
    final color = amount >= 0 ? AppColors.income : AppColors.expense;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: amount),
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Text(
          '$sign${value.toStringAsFixed(2)} ₺',
          style: (style ?? const TextStyle(fontSize: 24)).copyWith(
            color: showSign ? color : null,
          ),
        );
      },
    );
  }
}
