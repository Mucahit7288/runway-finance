import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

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

  /// E-posta & Şifre ile Kayıt Ol
  /// Başarılı: UserCredential döner | Hata: null döner
  Future<UserCredential?> registerWithEmail({
    required String email,
    required String password,
    String? displayName,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      if (displayName != null && displayName.isNotEmpty) {
        await credential.user?.updateDisplayName(displayName);
        await credential.user?.reload();
      }
      return credential;
    } on FirebaseAuthException catch (_) {
      return null;
    } catch (_) {
      return null;
    }
  }

  /// E-posta & Şifre ile Giriş Yap
  Future<UserCredential?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      return await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (_) {
      return null;
    } catch (_) {
      return null;
    }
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
