import 'package:flutter/material.dart';

/// Uygulama renk paleti — Finance Hub (Light Theme)
class AppColors {
  AppColors._();

  // ── Primary ──────────────────────────────────────────
  static const Color primary = Color(0xFF000000); // text-primary
  static const Color primaryDark = Color(0xFF5A52D5); // legacy
  static const Color primaryLight = Color(0xFF8B83FF); // legacy

  // ── Background / Surface (v3.0 sıcak kırık beyaz) ────
  static const Color background = Color(0xFFF4F6F3); // bg-background
  static const Color surface = Color(0xFFF4F6F3); // bg-surface
  static const Color surfaceContainerLowest = Color(0xFFFFFFFF); // kart bg
  static const Color surfaceContainer = Color(0xFFE4EAE4); // iç widget bg
  static const Color surfaceContainerLow = Color(0xFFEAEFEA); // badge bg
  static const Color surfaceContainerHigh = Color(0xFFDDE5DD); // profil bg
  static const Color surfaceVariant = Color(0xFFE2E7E1); // border

  // ── On-Surface ───────────────────────────────────────
  static const Color onBackground = Color(0xFF101814);
  static const Color onSurface = Color(0xFF101814);
  static const Color onSurfaceVariant = Color(0xFF5D6A62); // alt metin

  // ── Secondary (Yeşil — Gelir) ────────────────────────
  static const Color secondary = Color(0xFF059669);
  static const Color secondaryContainer = Color(0xFFDCFCE7);
  static const Color onSecondaryContainer = Color(0xFF065F46);
  static const Color secondaryFixed = Color(0xFFD1FAE5);

  // ── v3.0 Hero Kart Tokenları (VELTO / Wise) ──────────
  static const Color heroForestDark = Color(0xFF0F231B);
  static const Color heroForestMid = Color(0xFF163327);
  static const Color heroObsidianDark = Color(0xFF10261D);
  static const Color heroObsidianMid = Color(0xFF0C1D16);
  static const Color heroAcidLime = Color(0xFFD4F658);
  static const Color heroMutedText = Color(0xFFA8BEB2);

  // ── Error (Kırmızı — Gider) ──────────────────────────
  static const Color error = Color(0xFFBA1A1A);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onError = Color(0xFFFFFFFF);

  // ── Outline ──────────────────────────────────────────
  static const Color outline = Color(0xFF76777D);
  static const Color outlineVariant = Color(0xFFC6C6CD);

  // ── Surface Container Highest ────────────────────────
  static const Color surfaceContainerHighest = Color(0xFFDDE5DD);

  // ── Legacy (dark mode widgets — eski ekranlar için korundu) ──
  static const Color backgroundDark = Color(0xFF0C100E);
  static const Color surfaceDark = Color(0xFF151B18);
  static const Color cardDark = Color(0xFF1D2521);
  static const Color backgroundLight = Color(0xFFF4F6F3);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFFFFFFF);

  // ── Durum renkleri ───────────────────────────────────
  static const Color success = Color(0xFF059669); // secondary ile aynı
  static const Color warning = Color(0xFFFFAB00);
  static const Color onWarningContainer = Color(0xFFB45309); // WCAG AA >= 5.0:1 on white
  static const Color danger = Color(0xFFBA1A1A); // error ile aynı
  static const Color info = Color(0xFF2979FF);

  // ── Gelir / Gider ────────────────────────────────────
  static const Color income = Color(0xFF059669);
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
