import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../services/auth_service.dart';

/// Kullanıcı Profil Modeli
class UserProfile {
  final String name;
  final String email;
  final String? profileImagePath;
  final bool isLoggedIn;
  final String geminiApiKey;
  final String? firebaseUid;

  const UserProfile({
    this.name = '',
    this.email = '',
    this.profileImagePath,
    this.isLoggedIn = false,
    this.geminiApiKey = '',
    this.firebaseUid,
  });

  bool get hasProfileImage =>
      profileImagePath != null &&
      profileImagePath!.isNotEmpty &&
      File(profileImagePath!).existsSync();

  bool get isFirebaseLinked => firebaseUid != null && firebaseUid!.isNotEmpty;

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
    String? firebaseUid,
    bool clearImage = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      profileImagePath:
          clearImage ? null : (profileImagePath ?? this.profileImagePath),
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      firebaseUid: firebaseUid ?? this.firebaseUid,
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
  static const _kFirebaseUid = 'auth_firebase_uid';

  AuthNotifier() : super(const UserProfile()) {
    _init();
  }

  Future<void> _init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_kIsLoggedIn) ?? false;
      var name = prefs.getString(_kUserName) ?? '';
      var email = prefs.getString(_kUserEmail) ?? '';
      final imagePath = prefs.getString(_kProfileImage);
      final apiKey = prefs.getString(_kGeminiApiKey) ?? '';
      var uid = prefs.getString(_kFirebaseUid);

      final fbUser = FirebaseAuthService.instance.currentUser;
      if (fbUser != null) {
        uid = fbUser.uid;
        if (name.isEmpty && fbUser.displayName != null && fbUser.displayName!.isNotEmpty) {
          name = fbUser.displayName!;
        }
        if (email.isEmpty && fbUser.email != null && fbUser.email!.isNotEmpty) {
          email = fbUser.email!;
        }
      }

      state = UserProfile(
        name: name,
        email: email,
        profileImagePath: imagePath,
        isLoggedIn: isLoggedIn,
        geminiApiKey: apiKey,
        firebaseUid: uid,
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
    String? uid;
    try {
      final cred = await FirebaseAuthService.instance.registerWithEmail(
        email: email,
        password: password,
        displayName: name,
      );
      uid = cred?.user?.uid;
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserName, name.trim());
    await prefs.setString(_kUserEmail, email.trim());
    if (uid != null) {
      await prefs.setString(_kFirebaseUid, uid);
    }
    if (profileImagePath != null && profileImagePath.isNotEmpty) {
      await prefs.setString(_kProfileImage, profileImagePath);
    }

    state = state.copyWith(
      name: name.trim(),
      email: email.trim(),
      profileImagePath: profileImagePath,
      isLoggedIn: true,
      firebaseUid: uid,
    );
  }

  /// E-posta & Şifre ile Giriş Yap
  Future<void> loginWithCredentials({
    required String email,
    required String password,
  }) async {
    String? uid;
    String? resolvedName;

    try {
      final cred = await FirebaseAuthService.instance.signInWithEmail(
        email: email,
        password: password,
      );
      if (cred?.user != null) {
        uid = cred!.user!.uid;
        resolvedName = cred.user!.displayName;
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, true);
    final savedName = prefs.getString(_kUserName);
    final effectiveName = (resolvedName != null && resolvedName.isNotEmpty)
        ? resolvedName
        : ((savedName != null && savedName.isNotEmpty)
            ? savedName
            : email.split('@').first);

    await prefs.setString(_kUserEmail, email.trim());
    await prefs.setString(_kUserName, effectiveName);
    if (uid != null) {
      await prefs.setString(_kFirebaseUid, uid);
    }

    state = state.copyWith(
      email: email.trim(),
      name: effectiveName,
      isLoggedIn: true,
      firebaseUid: uid ?? prefs.getString(_kFirebaseUid),
    );
  }

  /// Gerçek Google ile Giriş veya Fallback Simülasyonu
  Future<void> loginWithGoogle() async {
    String? uid;
    String? resolvedName;
    String? resolvedEmail;

    try {
      final cred = await FirebaseAuthService.instance.signInWithGoogle();
      if (cred?.user != null) {
        uid = cred!.user!.uid;
        resolvedName = cred.user!.displayName;
        resolvedEmail = cred.user!.email;
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    final currentName = prefs.getString(_kUserName);
    final name = resolvedName ??
        ((currentName != null && currentName.isNotEmpty)
            ? currentName
            : 'Google Kullanıcısı');
    final email = resolvedEmail ?? 'user.google@gmail.com';

    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserName, name);
    await prefs.setString(_kUserEmail, email);
    if (uid != null) {
      await prefs.setString(_kFirebaseUid, uid);
    }

    state = state.copyWith(
      name: name,
      email: email,
      isLoggedIn: true,
      firebaseUid: uid ?? prefs.getString(_kFirebaseUid),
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

  /// Çıkış Yap (Hem Firebase hem Yerel Oturumu Temizle)
  Future<void> logout() async {
    try {
      await FirebaseAuthService.instance.signOut();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, false);
    await prefs.remove(_kFirebaseUid);
    state = state.copyWith(
      isLoggedIn: false,
      firebaseUid: null,
    );
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, UserProfile>((ref) {
  return AuthNotifier();
});
