import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Firebase Kimlik Doğrulama Servisi
/// Gerçek Google Sign-In ve E-posta/Şifre authentication sağlar.
/// Crash-proof: Firebase bağlantı hatalarında null döndürür, çökmez.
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
  /// Firebase bağlantısı yoksa veya iptal edilirse null döner
  Future<UserCredential?> signInWithGoogle() async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // Kullanıcı iptal etti

      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      return await _auth.signInWithCredential(credential);
    } catch (_) {
      return null;
    }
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
