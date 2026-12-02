import 'package:flutter/material.dart';

/// Uygulama renk paleti — Finance Hub (Light Theme)
class AppColors {
  AppColors._();

  // ── Primary ──────────────────────────────────────────
  static const Color primary = Color(0xFF000000); // text-primary
  static const Color primaryDark = Color(0xFF5A52D5); // legacy
  static const Color primaryLight = Color(0xFF8B83FF); // legacy

  // ── Background / Surface ─────────────────────────────
  static const Color background = Color(0xFFF7F9FB); // bg-background
  static const Color surface = Color(0xFFF7F9FB); // bg-surface
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF); // kart bg
  static const Color surfaceContainer = Color(0xFFECEEF0); // iç widget bg
  static const Color surfaceContainerLow = Color(0xFFF2F4F6); // badge bg
  static const Color surfaceContainerHigh = Color(0xFFE6E8EA); // profil bg
  static const Color surfaceVariant = Color(0xFFE0E3E5); // border

  // ── On-Surface ───────────────────────────────────────
  static const Color onBackground = Color(0xFF191C1E);
  static const Color onSurface = Color(0xFF191C1E);
  static const Color onSurfaceVariant = Color(0xFF45464D); // alt metin

  // ── Secondary (Yeşil — Gelir) ────────────────────────
  static const Color secondary = Color(0xFF006C49);
  static const Color secondaryContainer = Color(0xFF6CF8BB);
  static const Color onSecondaryContainer = Color(0xFF00714D);
  static const Color secondaryFixed = Color(0xFF6FFBBE);

  // ── Error (Kırmızı — Gider) ──────────────────────────
  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onError = Color(0xFFFFFFFF);

  // ── Outline ──────────────────────────────────────────
  static const Color outline = Color(0xFF76777D);
  static const Color outlineVariant = Color(0xFFC6C6CD);

  // ── Surface Container Highest ────────────────────────
  static const Color surfaceContainerHighest = Color(0xFFE0E3E5);

  // ── Legacy (dark mode widgets — eski ekranlar için korundu) ──
  static const Color backgroundDark = Color(0xFF0D0D0D);
  static const Color surfaceDark = Color(0xFF1A1A2E);
  static const Color cardDark = Color(0xFF16213E);
  static const Color backgroundLight = Color(0xFFF7F9FB);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);

  // ── Durum renkleri ───────────────────────────────────
  static const Color success = Color(0xFF006C49); // secondary ile aynı
  static const Color warning = Color(0xFFFFAB00);
  static const Color onWarningContainer = Color(0xFFB45309); // WCAG AA >= 5.0:1 on white
  static const Color danger = Color(0xFFBA1A1A); // error ile aynı
  static const Color info = Color(0xFF2979FF);

  // ── Gelir / Gider ────────────────────────────────────
  static const Color income = Color(0xFF006C49);
  static const Color expense = Color(0xFFBA1A1A);

  // ── Kategori renkleri ────────────────────────────────
  static const Color categoryYemek = Color(0xFFFF5722);
  static const Color categoryUlasim = Color(0xFF2196F3);
  static const Color categorySigara = Color(0xFF795548);
  static const Color categoryAlisveris = Color(0xFFE91E63);
  static const Color categoryEglence = Color(0xFF9C27B0);
  static const Color categorySaglik = Color(0xFF4CAF50);
  static const Color categoryFatura = Color(0xFFFF9800);
  static const Color categoryDiger = Color(0xFF607D8B);
}
