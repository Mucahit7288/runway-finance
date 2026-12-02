import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/app_strings.dart';
import '../utils/calculation_utils.dart';

class AppSettingsState {
  final ThemeMode themeMode;
  final String language; // 'tr' or 'en'
  final String currencyCode;
  final String currencySymbol;

  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.language = 'tr',
    this.currencyCode = 'TRY',
    this.currencySymbol = '₺',
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? language,
    String? currencyCode,
    String? currencySymbol,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  static const _kThemeKey = 'app_theme_mode';
  static const _kLangKey = 'app_language';
  static const _kCurrencyCodeKey = 'app_currency_code';
  static const _kCurrencySymbolKey = 'app_currency_symbol';

  AppSettingsNotifier() : super(const AppSettingsState()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    ThemeMode theme = ThemeMode.light;
    final themeStr = prefs.getString(_kThemeKey);
    if (themeStr != null) {
      if (themeStr == 'dark') {
        theme = ThemeMode.dark;
      } else if (themeStr == 'system') {
        theme = ThemeMode.system;
      } else {
        theme = ThemeMode.light;
      }
    } else {
      final isDark = prefs.getBool(_kThemeKey) ?? false;
      theme = isDark ? ThemeMode.dark : ThemeMode.light;
    }
    final lang = prefs.getString(_kLangKey) ?? 'tr';
    final currencyCode = prefs.getString(_kCurrencyCodeKey) ?? 'TRY';
    final currencySymbol = prefs.getString(_kCurrencySymbolKey) ?? '₺';
    CalculationUtils.setCurrencySymbol(currencySymbol);
    if (!mounted) return;
    state = AppSettingsState(
      themeMode: theme,
      language: lang,
      currencyCode: currencyCode,
      currencySymbol: currencySymbol,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeKey, mode.name);
    if (!mounted) return;
    state = state.copyWith(themeMode: mode);
  }

  Future<void> toggleTheme(bool isDark) async {
    await setThemeMode(isDark ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> setLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang);
    if (!mounted) return;
    state = state.copyWith(language: lang);
  }

  Future<void> setCurrency(String code, String symbol) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCurrencyCodeKey, code);
    await prefs.setString(_kCurrencySymbolKey, symbol);
    CalculationUtils.setCurrencySymbol(symbol);
    if (!mounted) return;
    state = state.copyWith(currencyCode: code, currencySymbol: symbol);
  }
}

final settingsProvider =
    StateNotifierProvider<AppSettingsNotifier, AppSettingsState>((ref) {
  return AppSettingsNotifier();
});

final stringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(settingsProvider).language;
  return AppStrings(lang);
});
