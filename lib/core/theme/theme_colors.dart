import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

/// Açık ve Koyu tema uyumlu v3.0 renk kısayolları.
extension AppThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  Color get bgColor => Theme.of(this).scaffoldBackgroundColor;
  Color get cardColor => Theme.of(this).colorScheme.surfaceContainerLowest;
  Color get surfaceLowColor => Theme.of(this).colorScheme.surfaceContainerLow;
  Color get surfaceMidColor => Theme.of(this).colorScheme.surfaceContainer;
  Color get textPrimary => Theme.of(this).colorScheme.onSurface;
  Color get textMuted =>
      isDark ? const Color(0xFF94A69B) : AppColors.onSurfaceVariant;
  Color get borderSubtle => Theme.of(this).colorScheme.outlineVariant;
  Color get cardBorder => isDark ? borderSubtle : AppColors.surfaceVariant;
  Color get accentPrimary => Theme.of(this).colorScheme.primary;
  Color get accentGreen => Theme.of(this).colorScheme.secondary;
  Color get accentRed => Theme.of(this).colorScheme.error;
  Color get primaryButtonBg =>
      isDark ? const Color(0xFF34D399) : AppColors.heroForestDark;
  Color get primaryButtonFg =>
      isDark ? const Color(0xFF081711) : Colors.white;

  // v3.0 Koyu orman yeşili Hero Kart tokenları
  Color get heroBg =>
      isDark ? AppColors.heroObsidianDark : AppColors.heroForestDark;
  Color get heroBgEnd =>
      isDark ? AppColors.heroObsidianMid : AppColors.heroForestMid;
  Color get heroFg => Colors.white;
  Color get heroMuted => AppColors.heroMutedText;
  Color get heroAccentBg =>
      isDark ? const Color(0xFF34D399) : AppColors.heroAcidLime;
  Color get heroAccentFg =>
      isDark ? const Color(0xFF081711) : AppColors.heroForestDark;
  Color get heroPillBg =>
      Colors.white.withValues(alpha: isDark ? 0.10 : 0.13);
}
