import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:leita_wallet/services/biometric_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('setPin stores salted SHA-256 hash and never stores plaintext PIN', () async {
    final svc = BiometricService.instance;
    await svc.setPin('2580');

    final prefs = await SharedPreferences.getInstance();
    final salt = prefs.getString('security_pin_salt');
    final hash = prefs.getString('security_pin_hash');

    expect(salt, isNotNull);
    expect(salt!.length, 32); // 16 byte hex
    expect(hash, isNotNull);
    expect(hash!.length, 64); // SHA-256 hex
    expect(hash, isNot('2580'));
    expect(hash.contains('2580'), isFalse);
  });

  test('verifyPin returns true for correct PIN and false for wrong PIN', () async {
    final svc = BiometricService.instance;
    await svc.setPin('1903');

    expect(await svc.verifyPin('1903'), isTrue);
    expect(await svc.verifyPin('1904'), isFalse);
    expect(await svc.verifyPin(''), isFalse);
  });

  test('setPin validates 4 digits', () async {
    final svc = BiometricService.instance;
    expect(() => svc.setPin('123'), throwsArgumentError);
    expect(() => svc.setPin('abcd'), throwsArgumentError);
  });

  test('clearPin removes hash/salt and disables lock when biometric is off', () async {
    final svc = BiometricService.instance;
    await svc.setPin('4321');
    expect(await svc.hasPin(), isTrue);
    expect(await svc.isAnyLockEnabled(), isTrue);

    await svc.clearPin();
    expect(await svc.hasPin(), isFalse);
    expect(await svc.isPinEnabled(), isFalse);
    expect(await svc.isAnyLockEnabled(), isFalse);
    expect(await svc.verifyPin('4321'), isFalse);
  });

  test('same PIN generates different hashes with different random salts', () {
    final s1 = BiometricService.generateSalt();
    final s2 = BiometricService.generateSalt();
    expect(s1, isNot(s2));
    expect(
      BiometricService.hashPin('0000', s1),
      isNot(BiometricService.hashPin('0000', s2)),
    );
  });
}
