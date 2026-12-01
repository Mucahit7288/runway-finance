import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Biyometrik doğrulama (Parmak İzi / Yüz Tanıma) ve tuzlanmış SHA-256 PIN
/// yönetim servisi. Düz metin PIN kesinlikle saklanmaz.
class BiometricService {
  BiometricService._();
  static final BiometricService instance = BiometricService._();

  static const String _kBiometricEnabled = 'security_biometric_enabled';
  static const String _kPinEnabled = 'security_pin_enabled';
  static const String _kPinSalt = 'security_pin_salt';
  static const String _kPinHash = 'security_pin_hash';

  final LocalAuthentication _localAuth = LocalAuthentication();

  Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> canCheckBiometrics() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      if (!supported) return false;
      final canCheck = await _localAuth.canCheckBiometrics;
      final available = await _localAuth.getAvailableBiometrics();
      return canCheck || available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'LeitaWalleT kilidini açmak için doğrulayın',
  }) async {
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }

  /// 16 bayt kriptografik olarak güvenli rastgele tuz üretir (hex).
  static String generateSalt() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Salt + PIN kombinasyonunun SHA-256 hex özetini üretir.
  static String hashPin(String pin, String salt) {
    final payload = utf8.encode('$salt:$pin');
    return sha256.convert(payload).toString();
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  /// 4 haneli PIN kodunu tuzlanmış SHA-256 olarak kaydeder ve PIN kilidini açar.
  Future<void> setPin(String pin) async {
    final clean = pin.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(clean)) {
      throw ArgumentError('PIN tam olarak 4 rakamdan oluşmalıdır.');
    }
    final salt = generateSalt();
    final digest = hashPin(clean, salt);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kPinSalt, salt);
    await prefs.setString(_kPinHash, digest);
    await prefs.setBool(_kPinEnabled, true);
  }

  Future<bool> verifyPin(String pin) async {
    final clean = pin.trim();
    if (clean.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final salt = prefs.getString(_kPinSalt);
    final storedHash = prefs.getString(_kPinHash);
    if (salt == null || salt.isEmpty || storedHash == null || storedHash.isEmpty) {
      return false;
    }
    final candidateHash = hashPin(clean, salt);
    return _constantTimeEquals(candidateHash, storedHash);
  }

  Future<bool> hasPin() async {
    final prefs = await SharedPreferences.getInstance();
    final salt = prefs.getString(_kPinSalt);
    final hash = prefs.getString(_kPinHash);
    return salt != null && salt.isNotEmpty && hash != null && hash.isNotEmpty;
  }

  Future<void> clearPin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kPinSalt);
    await prefs.remove(_kPinHash);
    await prefs.setBool(_kPinEnabled, false);
  }

  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kBiometricEnabled) ?? false;
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kBiometricEnabled, enabled);
  }

  Future<bool> isPinEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getBool(_kPinEnabled) ?? false) && await hasPin();
  }

  Future<void> setPinEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kPinEnabled, enabled);
  }

  Future<bool> isAnyLockEnabled() async {
    return await isBiometricEnabled() || await isPinEnabled();
  }
}
