import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/app_strings.dart';

class AppSettingsState {
  final ThemeMode themeMode;
  final String language; // 'tr' or 'en'

  const AppSettingsState({
    this.themeMode = ThemeMode.light,
    this.language = 'tr',
  });

  AppSettingsState copyWith({
    ThemeMode? themeMode,
    String? language,
  }) {
    return AppSettingsState(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
    );
  }
}

class AppSettingsNotifier extends StateNotifier<AppSettingsState> {
  static const _kThemeKey = 'app_theme_mode';
  static const _kLangKey = 'app_language';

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
    state = AppSettingsState(
      themeMode: theme,
      language: lang,
    );
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kThemeKey, mode.name);
    state = state.copyWith(themeMode: mode);
  }

  Future<void> toggleTheme(bool isDark) async {
    await setThemeMode(isDark ? ThemeMode.dark : ThemeMode.light);
  }

  Future<void> setLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLangKey, lang);
    state = state.copyWith(language: lang);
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
