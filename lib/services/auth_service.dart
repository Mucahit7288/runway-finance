import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Detaylı E-posta/Şifre Kimlik Doğrulama Sonucu
class EmailAuthResult {
  final UserCredential? credential;
  final String? errorMessage;

  const EmailAuthResult._({this.credential, this.errorMessage});

  const EmailAuthResult.success(UserCredential cred)
      : this._(credential: cred);

  const EmailAuthResult.failure(String message)
      : this._(errorMessage: message);

  bool get isSuccess => credential != null;
}

/// Detaylı Google Giriş Sonucu
class GoogleSignInResult {
  final UserCredential? credential;
  final bool cancelled;
  final String? errorMessage;

  const GoogleSignInResult._({
    this.credential,
    this.cancelled = false,
    this.errorMessage,
  });

  const GoogleSignInResult.success(UserCredential cred)
      : this._(credential: cred);

  const GoogleSignInResult.cancelled() : this._(cancelled: true);

  const GoogleSignInResult.failure(String message)
      : this._(errorMessage: message);

  bool get isSuccess => credential != null;
}

/// Firebase Kimlik Doğrulama Servisi
/// Gerçek Google Sign-In ve E-posta/Şifre authentication sağlar.
/// Crash-proof: Firebase bağlantı hatalarında çökmez, net hata durumu döner.
class FirebaseAuthService {
  static final FirebaseAuthService instance = FirebaseAuthService._();
  FirebaseAuthService._();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// Mevcut Firebase kullanıcısı
  User? get currentUser => _auth.currentUser;

  /// Oturum durumu stream
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  static String _mapEmailAuthError(FirebaseAuthException e) {
    return switch (e.code) {
      'wrong-password' ||
      'invalid-credential' ||
      'user-not-found' =>
        'E-posta veya şifre hatalı.',
      'invalid-email' => 'Geçerli bir e-posta adresi girin.',
      'email-already-in-use' => 'Bu e-posta adresi zaten kayıtlı.',
      'weak-password' => 'Şifre en az 6 karakter olmalıdır.',
      'user-disabled' => 'Bu hesap devre dışı bırakılmış.',
      'network-request-failed' => 'İnternet bağlantınızı kontrol edin.',
      'too-many-requests' =>
        'Çok fazla başarısız deneme. Lütfen biraz bekleyin.',
      _ => e.message ?? 'Kimlik doğrulama başarısız (${e.code}).',
    };
  }

  /// E-posta & Şifre ile Detaylı Kayıt Ol
  Future<EmailAuthResult> registerWithEmailDetailed({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      if (displayName != null && displayName.trim().isNotEmpty) {
        await credential.user?.updateDisplayName(displayName.trim());
        await credential.user?.reload();
      }
      return EmailAuthResult.success(credential);
    } on FirebaseAuthException catch (e) {
      return EmailAuthResult.failure(_mapEmailAuthError(e));
    } catch (_) {
      return const EmailAuthResult.failure(
        'Kayıt işlemi sırasında bir hata oluştu. Lütfen tekrar deneyin.',
      );
    }
  }

  /// E-posta & Şifre ile Kayıt Ol
  /// Başarılı: UserCredential döner | Hata: null döner
  Future<UserCredential?> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    final res = await registerWithEmailDetailed(
      email: email,
      password: password,
      displayName: displayName,
    );
    return res.credential;
  }

  /// E-posta & Şifre ile Detaylı Giriş Yap
  Future<EmailAuthResult> signInWithEmailDetailed({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return EmailAuthResult.success(credential);
    } on FirebaseAuthException catch (e) {
      return EmailAuthResult.failure(_mapEmailAuthError(e));
    } catch (_) {
      return const EmailAuthResult.failure(
        'Giriş işlemi sırasında bir hata oluştu. Lütfen tekrar deneyin.',
      );
    }
  }

  /// E-posta & Şifre ile Giriş Yap
  Future<UserCredential?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final res = await signInWithEmailDetailed(
      email: email,
      password: password,
    );
    return res.credential;
  }

  /// Google ile Giriş Yap (Gerçek Google Sign-In)
  /// Hata veya iptal durumunda sessizce sahte kullanıcı oluşturmaz, detaylı sonuç döner.
  Future<GoogleSignInResult> signInWithGoogleDetailed() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return const GoogleSignInResult.cancelled();
      }

      final googleAuth = await googleUser.authentication;
      if (googleAuth.idToken == null && googleAuth.accessToken == null) {
        return const GoogleSignInResult.failure(
          'Google kimlik doğrulama anahtarı alınamadı.',
        );
      }
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCred = await _auth.signInWithCredential(credential);
      return GoogleSignInResult.success(userCred);
    } on FirebaseAuthException catch (e) {
      return GoogleSignInResult.failure(
        e.message ?? 'Firebase Google girişi başarısız (${e.code}).',
      );
    } catch (e) {
      return GoogleSignInResult.failure(
        'Google ile giriş başlatılamadı. Lütfen internet bağlantınızı ve cihaz ayarlarını kontrol edin.',
      );
    }
  }

  /// Google ile Giriş Yap (Gerçek Google Sign-In)
  /// Firebase bağlantısı yoksa veya iptal edilirse null döner
  Future<UserCredential?> signInWithGoogle() async {
    final res = await signInWithGoogleDetailed();
    return res.credential;
  }

  /// Çıkış Yap (Hem Firebase hem Google oturumu)
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    try {
      await _auth.signOut();
    } catch (_) {}
  }

  /// Şifre Sıfırlama E-postası Gönder
  Future<bool> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Firebase kullanıcı bilgilerini Map olarak döndür
  Map<String, String> getUserInfo() {
    final user = currentUser;
    if (user == null) return {};
    return {
      'uid': user.uid,
      'displayName': user.displayName ?? '',
      'email': user.email ?? '',
      'photoURL': user.photoURL ?? '',
    };
  }
}
