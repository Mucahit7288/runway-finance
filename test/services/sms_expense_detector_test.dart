import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/services/sms_expense_detector.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final detector = SmsExpenseDetector.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SmsExpenseDetector amount & SMS parsing', () {
    test('extractAmountForTest parses Turkish comma, thousands-dot, and TRY formats', () {
      expect(detector.extractAmountForTest('645,50 TL harcama'), 645.50);
      expect(detector.extractAmountForTest('1.250 TL harcama'), 1250.0);
      expect(detector.extractAmountForTest('1.250,50 TL harcama'), 1250.50);
      expect(detector.extractAmountForTest('320.50 TRY işlem'), 320.50);
      expect(detector.extractAmountForTest('₺ 99,90 ödeme'), 99.90);
      expect(detector.extractAmountForTest('15.000 TL çekim'), 15000.0);
      expect(detector.extractAmountForTest('1\u00A0250,50 TL harcama'), 1250.50);
      expect(detector.extractAmountForTest('1\u202F250,50 TL harcama'), 1250.50);
      expect(detector.extractAmountForTest('₺ 1\u00A0250,50'), 1250.50);
    });

    test('ignores dates and masked/unmasked card digits when extracting amount', () {
      const sms =
          '14.10.2026 19:20 tarihinde **** 4321 nolu Akbank kartiniz ile 1.250 TL harcama yapilmistir.';
      expect(detector.extractAmountForTest(sms), 1250.0);

      const dotNoluSms =
          'Akbank 4321 no.lu kartınız ile 340,00 TL harcama yapılmıştır.';
      expect(detector.extractAmountForTest(dotNoluSms), 340.0);

      const dotApostropheNoluSms =
          "Akbank 4321 no.'lu kartınız ile 340,00 TL harcama yapılmıştır.";
      expect(detector.extractAmountForTest(dotApostropheNoluSms), 340.0);

      expect(
        detector.extractAmountForTest('Akbank KREDİ KARTI: *4321 harcama'),
        isNull,
      );
    });

    test('preserves trailing ₺ amounts on KART / KREDİ KARTI lines in full SMS', () async {
      final parsed1 = await detector.parseBankSms(
        'Akbank KREDİ KARTI: 1250 ₺ harcama yapılmıştır.',
      );
      expect(parsed1, isNotNull);
      expect(parsed1!.bankName, 'Akbank');
      expect(parsed1.amount, 1250.0);

      final parsed2 = await detector.parseBankSms(
        'Akbank KART: 1250₺ harcama yapılmıştır.',
      );
      expect(parsed2, isNotNull);
      expect(parsed2!.bankName, 'Akbank');
      expect(parsed2.amount, 1250.0);
    });

    test('parses 4+ digit prefix-currency integers (₺ / TL / TRY) without 3-digit truncation', () async {
      final parsedTlSymbol = await detector.parseBankSms(
        'Akbank kartınız ile ₺ 1250 harcama yapılmıştır.',
      );
      expect(parsedTlSymbol, isNotNull);
      expect(parsedTlSymbol!.amount, 1250.0);

      final parsedTlCode = await detector.parseBankSms(
        'Akbank kartınız ile TL 2500 harcama yapılmıştır.',
      );
      expect(parsedTlCode, isNotNull);
      expect(parsedTlCode!.amount, 2500.0);

      final parsedTryCode = await detector.parseBankSms(
        'Akbank kartınız ile TRY 12500 harcama yapılmıştır.',
      );
      expect(parsedTryCode, isNotNull);
      expect(parsedTryCode!.amount, 12500.0);

      expect(detector.extractAmountForTest('₺ 1250,50 harcama'), 1250.50);
      expect(detector.extractAmountForTest('₺ 1.250 harcama'), 1250.0);
    });

    test('parses NBSP thousands separator in full bank SMS', () async {
      const sms =
          'Akbank kartınız ile MİGROS işyerinden 1\u00A0250,50 TL harcama yapılmıştır.';
      final parsed = await detector.parseBankSms(sms);
      expect(parsed, isNotNull);
      expect(parsed!.bankName, 'Akbank');
      expect(parsed.merchant, 'Migros');
      expect(parsed.amount, 1250.50);
    });

    test('does not false-trigger on generic non-financial words like "ile" or "mutlu"', () async {
      final res = await detector.parseBankSms(
        'Mutlu aile ile hafta sonu kahvaltısı çok güzeldi 2026',
      );
      expect(res, isNull);
    });

    test('parses full Turkish bank SMS accurately', () async {
      const sms =
          'Akbank kartınız ile MİGROS TİCARET A.Ş. işyerinden 645,50 TL harcama yapılmıştır.';
      final parsed = await detector.parseBankSms(sms);
      expect(parsed, isNotNull);
      expect(parsed!.bankName, 'Akbank');
      expect(parsed.merchant, 'Migros');
      expect(parsed.amount, 645.50);
      expect(parsed.category, 'Market');
    });
  });

  group('SmsExpenseDetector daily deterministic deduplication', () {
    test('computeFingerprint is deterministic across whitespace and casing', () {
      final h1 = detector.computeFingerprint(
        'Akbank kartınız ile   MİGROS işyerinden 645,50 TL harcama.',
      );
      final h2 = detector.computeFingerprint(
        '  akbank kartınız ile migros işyerinden 645,50 tl harcama. ',
      );
      expect(h1, h2);
      expect(h1.length, 16);
    });

    test('markProcessedToday with isSimulation: true never blacklists', () async {
      const sms =
          'Akbank kartınız ile MİGROS TİCARET A.Ş. işyerinden 645,50 TL harcama yapılmıştır.';
      await detector.markProcessedToday(sms, isSimulation: true);
      expect(await detector.isProcessedToday(sms), isFalse);
    });

    test('marks real SMS for today only and prunes stale dates', () async {
      const sms =
          'Garanti kartınız ile SHELL işyerinden 1.250 TL harcama yapılmıştır.';
      final today = DateTime(2026, 11, 30);
      final tomorrow = DateTime(2026, 12, 1);

      SharedPreferences.setMockInitialValues({
        'processed_sms_daily_v1': ['2026-11-29|deadbeefcafebabe'],
      });

      expect(await detector.isProcessedToday(sms, now: today), isFalse);

      await detector.markProcessedToday(sms, now: today);
      expect(await detector.isProcessedToday(sms, now: today), isTrue);

      // Ertesi gün tekrar engellemez ve eski kayıtları temizler
      expect(await detector.isProcessedToday(sms, now: tomorrow), isFalse);

      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList('processed_sms_daily_v1') ?? [];
      expect(stored, isEmpty);
    });
  });
}
