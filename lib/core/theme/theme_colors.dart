import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Açık ve Koyu tema uyumlu renk kısayolları.
extension AppThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bgColor => Theme.of(this).scaffoldBackgroundColor;
  Color get cardColor => Theme.of(this).colorScheme.surfaceContainerLowest;
  Color get surfaceLowColor => Theme.of(this).colorScheme.surfaceContainerLow;
  Color get surfaceMidColor => Theme.of(this).colorScheme.surfaceContainer;
  Color get textPrimary => Theme.of(this).colorScheme.onSurface;
  Color get textMuted =>
      isDark ? const Color(0xFF9CA3AF) : AppColors.onSurfaceVariant;
  Color get borderSubtle => Theme.of(this).colorScheme.outlineVariant;
  Color get accentPrimary => Theme.of(this).colorScheme.primary;
  Color get accentGreen => Theme.of(this).colorScheme.secondary;
  Color get accentRed => Theme.of(this).colorScheme.error;
  Color get primaryButtonBg =>
      isDark ? const Color(0xFFF0F3F6) : AppColors.onSurface;
  Color get primaryButtonFg =>
      isDark ? const Color(0xFF0E1117) : Colors.white;
}
