import 'package:flutter/material.dart';

/// Uygulama renk paleti
class AppColors {
  AppColors._();

  // Ana renkler
  static const Color primary = Color(0xFF6C63FF);
  static const Color primaryDark = Color(0xFF5A52D5);
  static const Color primaryLight = Color(0xFF8B83FF);

  // Arka plan renkleri (Dark Mode)
  static const Color backgroundDark = Color(0xFF0D0D0D);
  static const Color surfaceDark = Color(0xFF1A1A2E);
  static const Color cardDark = Color(0xFF16213E);

  // Arka plan renkleri (Light Mode)
  static const Color backgroundLight = Color(0xFFF5F5F5);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color cardLight = Color(0xFFF0F0F0);

  // Durum renkleri
  static const Color success = Color(0xFF00C853);
  static const Color warning = Color(0xFFFFAB00);
  static const Color danger = Color(0xFFFF1744);
  static const Color info = Color(0xFF2979FF);

  // Gelir / Gider renkleri
  static const Color income = Color(0xFF00E676);
  static const Color expense = Color(0xFFFF5252);

  // Kategori renkleri
  static const Color categoryYemek = Color(0xFFFF5722);
  static const Color categoryUlasim = Color(0xFF2196F3);
  static const Color categorySigara = Color(0xFF795548);
  static const Color categoryAlisveris = Color(0xFFE91E63);
  static const Color categoryEglence = Color(0xFF9C27B0);
  static const Color categorySaglik = Color(0xFF4CAF50);
  static const Color categoryFatura = Color(0xFFFF9800);
  static const Color categoryDiger = Color(0xFF607D8B);
}
