import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Kullanıcı Profil Modeli
class UserProfile {
  final String name;
  final String email;
  final String? profileImagePath;
  final bool isLoggedIn;
  final String geminiApiKey;

  const UserProfile({
    this.name = '',
    this.email = '',
    this.profileImagePath,
    this.isLoggedIn = false,
    this.geminiApiKey = '',
  });

  bool get hasProfileImage =>
      profileImagePath != null &&
      profileImagePath!.isNotEmpty &&
      File(profileImagePath!).existsSync();

  String get initials {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'U';
    final parts = trimmed.split(' ');
    if (parts.length > 1 && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return trimmed.substring(0, trimmed.length >= 2 ? 2 : 1).toUpperCase();
  }

  UserProfile copyWith({
    String? name,
    String? email,
    String? profileImagePath,
    bool? isLoggedIn,
    String? geminiApiKey,
    bool clearImage = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      profileImagePath:
          clearImage ? null : (profileImagePath ?? this.profileImagePath),
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
    );
  }
}

/// Kimlik Doğrulama ve Profil Durum Yöneticisi
class AuthNotifier extends StateNotifier<UserProfile> {
  static const _kIsLoggedIn = 'auth_is_logged_in';
  static const _kUserName = 'auth_user_name';
  static const _kUserEmail = 'auth_user_email';
  static const _kProfileImage = 'auth_profile_image';
  static const _kGeminiApiKey = 'gemini_api_key';

  AuthNotifier() : super(const UserProfile()) {
    _init();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_kIsLoggedIn) ?? false;
      final name = prefs.getString(_kUserName) ?? '';
      final email = prefs.getString(_kUserEmail) ?? '';
      final imagePath = prefs.getString(_kProfileImage);
      final apiKey = prefs.getString(_kGeminiApiKey) ?? '';

      state = UserProfile(
        name: name,
        email: email,
        profileImagePath: imagePath,
        isLoggedIn: isLoggedIn,
        geminiApiKey: apiKey,
      );
    } catch (_) {
      // Varsayılan boş durum
    }
  }

  /// Kayıt ol (Ad, E-posta, Şifre, Profil Fotoğrafı)
  Future<void> register({
    required String name,
    required String email,
    required String password,
    String? profileImagePath,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserName, name.trim());
    await prefs.setString(_kUserEmail, email.trim());
    if (profileImagePath != null && profileImagePath.isNotEmpty) {
      await prefs.setString(_kProfileImage, profileImagePath);
    }

    state = state.copyWith(
      name: name.trim(),
      email: email.trim(),
      profileImagePath: profileImagePath,
      isLoggedIn: true,
    );
  }

  /// E-posta & Şifre ile Giriş Yap
  Future<void> loginWithCredentials({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, true);
    final savedName = prefs.getString(_kUserName);
    final effectiveName = (savedName != null && savedName.isNotEmpty)
        ? savedName
        : email.split('@').first;

    await prefs.setString(_kUserEmail, email.trim());
    await prefs.setString(_kUserName, effectiveName);

    state = state.copyWith(
      email: email.trim(),
      name: effectiveName,
      isLoggedIn: true,
    );
  }

  /// Google ile Giriş Fallback Simülasyonu (google-services.json olmasa da çalışır)
  Future<void> loginWithGoogle() async {
    final prefs = await SharedPreferences.getInstance();
    final currentName = prefs.getString(_kUserName);
    final name = (currentName != null && currentName.isNotEmpty)
        ? currentName
        : 'Google Kullanıcısı';
    const email = 'user.google@gmail.com';

    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserName, name);
    await prefs.setString(_kUserEmail, email);

    state = state.copyWith(
      name: name,
      email: email,
      isLoggedIn: true,
    );
  }

  /// Profil Bilgilerini Güncelle
  Future<void> updateProfile({
    String? name,
    String? email,
    String? profileImagePath,
    bool clearImage = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    if (name != null) await prefs.setString(_kUserName, name.trim());
    if (email != null) await prefs.setString(_kUserEmail, email.trim());

    if (clearImage) {
      await prefs.remove(_kProfileImage);
    } else if (profileImagePath != null) {
      await prefs.setString(_kProfileImage, profileImagePath);
    }

    state = state.copyWith(
      name: name?.trim(),
      email: email?.trim(),
      profileImagePath: profileImagePath,
      clearImage: clearImage,
    );
  }

  /// Gemini API Anahtarını Kaydet
  Future<void> setGeminiApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = apiKey.trim();
    await prefs.setString(_kGeminiApiKey, trimmed);
    state = state.copyWith(geminiApiKey: trimmed);
  }

  /// Çıkış Yap (Logout)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, false);
    state = state.copyWith(isLoggedIn: false);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, UserProfile>((ref) {
  return AuthNotifier();
});
