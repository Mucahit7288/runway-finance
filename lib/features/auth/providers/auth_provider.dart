import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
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

  /// Kullanıcıya özel izole SQLite ve tercih anahtarı üretir.
  String get storageScopeKey => computeScopeKey(
        isLoggedIn: isLoggedIn,
        firebaseUid: firebaseUid,
        email: email,
      );

  static String computeScopeKey({
    required bool isLoggedIn,
    String? firebaseUid,
    required String email,
  }) {
    if (!isLoggedIn) return '';
    final uid = firebaseUid?.trim() ?? '';
    final normalizedEmail = email.trim().toLowerCase();
    final seed = uid.isNotEmpty ? 'uid:$uid' : 'email:$normalizedEmail';
    if (uid.isEmpty && normalizedEmail.isEmpty) return '';
    final hash = sha256.convert(utf8.encode(seed)).toString();
    return 'u_${hash.substring(0, 16)}';
  }

  static String scopedPrefKey(String baseKey, String scopeKey) {
    return scopeKey.isEmpty ? baseKey : '${baseKey}_$scopeKey';
  }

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
    bool clearFirebaseUid = false,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      profileImagePath:
          clearImage ? null : (profileImagePath ?? this.profileImagePath),
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      firebaseUid:
          clearFirebaseUid ? null : (firebaseUid ?? this.firebaseUid),
    );
  }
}

/// Google Giriş sonucu (UI'a net başarı/iptal/hata geri bildirimi için).
class GoogleAuthActionResult {
  final bool success;
  final bool cancelled;
  final String? error;

  const GoogleAuthActionResult({
    required this.success,
    this.cancelled = false,
    this.error,
  });
}

/// Kimlik Doğrulama ve Profil Durum Yöneticisi
class AuthNotifier extends StateNotifier<UserProfile> {
  static const _kIsLoggedIn = 'auth_is_logged_in';
  static const _kUserName = 'auth_user_name';
  static const _kUserEmail = 'auth_user_email';
  static const _kProfileImage = 'auth_profile_image';
  static const _kGeminiApiKey = 'gemini_api_key';
  static const _kFirebaseUid = 'auth_firebase_uid';
  static const _kSavedProfilesMap = 'auth_saved_profiles_v1';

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
        if (name.isEmpty &&
            fbUser.displayName != null &&
            fbUser.displayName!.isNotEmpty) {
          name = fbUser.displayName!;
        }
        if (email.isEmpty && fbUser.email != null && fbUser.email!.isNotEmpty) {
          email = fbUser.email!;
        }
      }

      if (!mounted) return;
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

  Map<String, dynamic> _readSavedProfiles(SharedPreferences prefs) {
    final raw = prefs.getString(_kSavedProfilesMap);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  Future<void> _saveProfileSnapshot(
    SharedPreferences prefs, {
    required String email,
    required String name,
    String? profileImagePath,
    String? firebaseUid,
  }) async {
    final key = email.trim().toLowerCase();
    if (key.isEmpty) return;
    final all = _readSavedProfiles(prefs);
    all[key] = <String, dynamic>{
      'name': name.trim(),
      'profileImagePath': profileImagePath ?? '',
      if (firebaseUid != null && firebaseUid.isNotEmpty)
        'firebaseUid': firebaseUid,
    };
    await prefs.setString(_kSavedProfilesMap, jsonEncode(all));
  }

  Map<String, dynamic>? _findSavedProfile(
    SharedPreferences prefs,
    String email,
  ) {
    final key = email.trim().toLowerCase();
    if (key.isEmpty) return null;
    final all = _readSavedProfiles(prefs);
    final entry = all[key];
    if (entry is Map) {
      return Map<String, dynamic>.from(entry);
    }
    return null;
  }

  /// Gerçek Firebase E-posta & Şifre ile Kayıt Ol
  Future<GoogleAuthActionResult> registerWithEmailPassword({
    required String name,
    required String email,
    required String password,
    String? profileImagePath,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();
    final result = await FirebaseAuthService.instance.registerWithEmailDetailed(
      email: trimmedEmail,
      password: password,
      displayName: trimmedName,
    );
    final user = result.credential?.user;
    if (!result.isSuccess || user == null) {
      return GoogleAuthActionResult(
        success: false,
        error: result.errorMessage ?? 'Kayıt oluşturulamadı. Lütfen tekrar deneyin.',
      );
    }

    final resolvedEmail = (user.email ?? trimmedEmail).trim();
    final effectiveName = trimmedName.isNotEmpty
        ? trimmedName
        : ((user.displayName ?? '').trim().isNotEmpty
            ? user.displayName!.trim()
            : resolvedEmail.split('@').first);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserName, effectiveName);
    await prefs.setString(_kUserEmail, resolvedEmail);
    await prefs.setString(_kFirebaseUid, user.uid);
    if (profileImagePath != null && profileImagePath.isNotEmpty) {
      await prefs.setString(_kProfileImage, profileImagePath);
    } else {
      await prefs.remove(_kProfileImage);
    }

    await _saveProfileSnapshot(
      prefs,
      email: resolvedEmail,
      name: effectiveName,
      profileImagePath: profileImagePath,
      firebaseUid: user.uid,
    );

    if (!mounted) {
      return const GoogleAuthActionResult(success: true);
    }
    state = state.copyWith(
      name: effectiveName,
      email: resolvedEmail,
      profileImagePath: profileImagePath,
      clearImage: profileImagePath == null || profileImagePath.isEmpty,
      isLoggedIn: true,
      firebaseUid: user.uid,
    );
    return const GoogleAuthActionResult(success: true);
  }

  /// Gerçek Firebase E-posta & Şifre ile Giriş Yap (hatalı şifrede oturum açmaz)
  Future<GoogleAuthActionResult> loginWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim();
    final result = await FirebaseAuthService.instance.signInWithEmailDetailed(
      email: normalizedEmail,
      password: password,
    );
    final user = result.credential?.user;
    if (!result.isSuccess || user == null) {
      return GoogleAuthActionResult(
        success: false,
        error: result.errorMessage ?? 'E-posta veya şifre hatalı.',
      );
    }

    final resolvedEmail = (user.email ?? normalizedEmail).trim();
    final prefs = await SharedPreferences.getInstance();
    final savedSnapshot = _findSavedProfile(prefs, resolvedEmail);
    final snapshotName = savedSnapshot?['name']?.toString().trim() ?? '';
    final snapshotImage =
        savedSnapshot?['profileImagePath']?.toString().trim() ?? '';

    final effectiveName = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : (snapshotName.isNotEmpty
            ? snapshotName
            : resolvedEmail.split('@').first);
    final effectiveImage =
        snapshotImage.isNotEmpty ? snapshotImage : null;

    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserEmail, resolvedEmail);
    await prefs.setString(_kUserName, effectiveName);
    await prefs.setString(_kFirebaseUid, user.uid);
    if (effectiveImage != null) {
      await prefs.setString(_kProfileImage, effectiveImage);
    } else {
      await prefs.remove(_kProfileImage);
    }

    await _saveProfileSnapshot(
      prefs,
      email: resolvedEmail,
      name: effectiveName,
      profileImagePath: effectiveImage,
      firebaseUid: user.uid,
    );

    if (!mounted) {
      return const GoogleAuthActionResult(success: true);
    }
    state = state.copyWith(
      email: resolvedEmail,
      name: effectiveName,
      profileImagePath: effectiveImage,
      clearImage: effectiveImage == null,
      isLoggedIn: true,
      firebaseUid: user.uid,
    );
    return const GoogleAuthActionResult(success: true);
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

    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserName, trimmedName);
    await prefs.setString(_kUserEmail, trimmedEmail);
    if (uid != null && uid.isNotEmpty) {
      await prefs.setString(_kFirebaseUid, uid);
    } else {
      await prefs.remove(_kFirebaseUid);
    }
    if (profileImagePath != null && profileImagePath.isNotEmpty) {
      await prefs.setString(_kProfileImage, profileImagePath);
    } else {
      await prefs.remove(_kProfileImage);
    }

    await _saveProfileSnapshot(
      prefs,
      email: trimmedEmail,
      name: trimmedName,
      profileImagePath: profileImagePath,
      firebaseUid: uid,
    );

    if (!mounted) return;
    state = state.copyWith(
      name: trimmedName,
      email: trimmedEmail,
      profileImagePath: profileImagePath,
      clearImage: profileImagePath == null || profileImagePath.isEmpty,
      isLoggedIn: true,
      firebaseUid: uid,
      clearFirebaseUid: uid == null || uid.isEmpty,
    );
  }

  /// E-posta & Şifre ile Giriş Yap (hesap bazlı profil izolasyonu ile)
  Future<void> loginWithCredentials({
    required String email,
    required String password,
  }) async {
    String? uid;
    String? resolvedName;
    final normalizedEmail = email.trim();

    try {
      final cred = await FirebaseAuthService.instance.signInWithEmail(
        email: normalizedEmail,
        password: password,
      );
      if (cred?.user != null) {
        uid = cred!.user!.uid;
        resolvedName = cred.user!.displayName;
      }
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    final savedSnapshot = _findSavedProfile(prefs, normalizedEmail);
    final snapshotName = savedSnapshot?['name']?.toString().trim() ?? '';
    final snapshotImage =
        savedSnapshot?['profileImagePath']?.toString().trim() ?? '';

    final effectiveName = (resolvedName != null && resolvedName.isNotEmpty)
        ? resolvedName
        : (snapshotName.isNotEmpty
            ? snapshotName
            : normalizedEmail.split('@').first);

    final effectiveImage =
        snapshotImage.isNotEmpty ? snapshotImage : null;

    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserEmail, normalizedEmail);
    await prefs.setString(_kUserName, effectiveName);
    if (uid != null && uid.isNotEmpty) {
      await prefs.setString(_kFirebaseUid, uid);
    } else {
      await prefs.remove(_kFirebaseUid);
    }
    if (effectiveImage != null) {
      await prefs.setString(_kProfileImage, effectiveImage);
    } else {
      await prefs.remove(_kProfileImage);
    }

    await _saveProfileSnapshot(
      prefs,
      email: normalizedEmail,
      name: effectiveName,
      profileImagePath: effectiveImage,
      firebaseUid: uid,
    );

    if (!mounted) return;
    state = state.copyWith(
      email: normalizedEmail,
      name: effectiveName,
      profileImagePath: effectiveImage,
      clearImage: effectiveImage == null,
      isLoggedIn: true,
      firebaseUid: uid,
      clearFirebaseUid: uid == null,
    );
  }

  /// Gerçek Google ile Giriş — Hata veya iptal durumunda asla sahte hesaba düşmez.
  Future<GoogleAuthActionResult> loginWithGoogle() async {
    final result = await FirebaseAuthService.instance.signInWithGoogleDetailed();
    if (result.cancelled) {
      return const GoogleAuthActionResult(success: false, cancelled: true);
    }
    final user = result.credential?.user;
    if (user == null) {
      return GoogleAuthActionResult(
        success: false,
        error: result.errorMessage ??
            'Google ile giriş tamamlanamadı. Lütfen tekrar deneyin.',
      );
    }

    final resolvedEmail = (user.email ?? '').trim();
    if (resolvedEmail.isEmpty) {
      return const GoogleAuthActionResult(
        success: false,
        error: 'Google hesabından e-posta bilgisi alınamadı.',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final savedSnapshot = _findSavedProfile(prefs, resolvedEmail);
    final snapshotName = savedSnapshot?['name']?.toString().trim() ?? '';
    final snapshotImage =
        savedSnapshot?['profileImagePath']?.toString().trim() ?? '';

    final displayName = (user.displayName ?? '').trim().isNotEmpty
        ? user.displayName!.trim()
        : (snapshotName.isNotEmpty
            ? snapshotName
            : resolvedEmail.split('@').first);
    final effectiveImage =
        snapshotImage.isNotEmpty ? snapshotImage : null;

    await prefs.setBool(_kIsLoggedIn, true);
    await prefs.setString(_kUserName, displayName);
    await prefs.setString(_kUserEmail, resolvedEmail);
    await prefs.setString(_kFirebaseUid, user.uid);
    if (effectiveImage != null) {
      await prefs.setString(_kProfileImage, effectiveImage);
    } else {
      await prefs.remove(_kProfileImage);
    }

    await _saveProfileSnapshot(
      prefs,
      email: resolvedEmail,
      name: displayName,
      profileImagePath: effectiveImage,
      firebaseUid: user.uid,
    );

    if (!mounted) {
      return const GoogleAuthActionResult(success: true);
    }
    state = state.copyWith(
      name: displayName,
      email: resolvedEmail,
      profileImagePath: effectiveImage,
      clearImage: effectiveImage == null,
      isLoggedIn: true,
      firebaseUid: user.uid,
    );
    return const GoogleAuthActionResult(success: true);
  }

  /// Profil Bilgilerini Güncelle
  Future<void> updateProfile({
    String? name,
    String? email,
    String? profileImagePath,
    bool clearImage = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final nextName = name?.trim() ?? state.name;
    final nextEmail = email?.trim() ?? state.email;
    final nextImage =
        clearImage ? null : (profileImagePath ?? state.profileImagePath);

    await prefs.setString(_kUserName, nextName);
    await prefs.setString(_kUserEmail, nextEmail);

    if (clearImage) {
      await prefs.remove(_kProfileImage);
    } else if (profileImagePath != null) {
      await prefs.setString(_kProfileImage, profileImagePath);
    }

    await _saveProfileSnapshot(
      prefs,
      email: nextEmail,
      name: nextName,
      profileImagePath: nextImage,
      firebaseUid: state.firebaseUid,
    );

    if (!mounted) return;
    state = state.copyWith(
      name: nextName,
      email: nextEmail,
      profileImagePath: nextImage,
      clearImage: clearImage,
    );
  }

  /// Gemini API Anahtarını Kaydet
  Future<void> setGeminiApiKey(String apiKey) async {
    final prefs = await SharedPreferences.getInstance();
    final trimmed = apiKey.trim();
    await prefs.setString(_kGeminiApiKey, trimmed);
    if (!mounted) return;
    state = state.copyWith(geminiApiKey: trimmed);
  }

  /// Çıkış Yap (Hem Firebase hem Aktif Yerel Oturumu Temizle)
  Future<void> logout() async {
    try {
      await FirebaseAuthService.instance.signOut();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIsLoggedIn, false);
    await prefs.remove(_kFirebaseUid);
    await prefs.remove(_kUserName);
    await prefs.remove(_kUserEmail);
    await prefs.remove(_kProfileImage);
    if (!mounted) return;
    state = UserProfile(geminiApiKey: state.geminiApiKey);
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, UserProfile>((ref) {
  return AuthNotifier();
});
