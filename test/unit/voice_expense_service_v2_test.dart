import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/services/voice_expense_service.dart';

void main() {
  final service = VoiceExpenseService.instance;

  group('VoiceExpenseService v2 Turkish NLP', () {
    test('treats deposit to Akbank account as income with Akbank matched', () {
      final cmd = service.parseTranscriptLocally(
        'akbank hesabıma 500 tl yükle',
        knownAccountNames: const ['Akbank', 'Kuveyt Türk'],
      );
      expect(cmd.intent, VoiceIntent.income);
      expect(cmd.amount, 500.0);
      expect(cmd.bankOrAccountName, 'Akbank');
    });

    test('treats withdrawal from Kuveyt account as expense with Kuveyt matched', () {
      final cmd = service.parseTranscriptLocally(
        'kuveyt hesabımdan 250 tl azalt',
        knownAccountNames: const ['Akbank', 'Kuveyt Türk'],
      );
      expect(cmd.intent, VoiceIntent.expense);
      expect(cmd.amount, 250.0);
      expect(cmd.bankOrAccountName, 'Kuveyt Türk');
    });

    test('matches user custom account names over default first account', () {
      final cmd = service.parseTranscriptLocally(
        'kuveyt hesabımdan markete 350 tl ödedim',
        knownAccountNames: const ['Akbank', 'Kuveyt Hesabım'],
      );
      expect(cmd.intent, VoiceIntent.expense);
      expect(cmd.amount, 350.0);
      expect(cmd.bankOrAccountName, 'Kuveyt Hesabım');
      expect(cmd.category, 'Market & Gıda');
    });

    test('parses voice account creation with bank name, type and balance', () {
      final cmd = service.parseTranscriptLocally(
        'kuveyt türk hesabı ekle bakiye 12000',
      );
      expect(cmd.intent, VoiceIntent.account);
      expect(cmd.amount, 12000.0);
      expect(cmd.bankOrAccountName, 'Kuveyt Türk');
      expect(cmd.accountType, 'Banka Hesabı');
    });

    test('forceAccountMode extracts custom account name and type cleanly', () {
      final cmd = service.parseTranscriptLocally(
        'Acil Nakit cüzdanım bakiye 3500 tl',
        forceAccountMode: true,
      );
      expect(cmd.intent, VoiceIntent.account);
      expect(cmd.amount, 3500.0);
      expect(cmd.accountType, 'Nakit Cüzdan');
      expect(cmd.bankOrAccountName, isNotNull);
    });

    test('parses account-to-account transfer with ablative and dative suffixes', () {
      final cmd = service.parseTranscriptLocally(
        "Akbank'tan Kuveyt'e 1000 TL transfer",
        knownAccountNames: const ['Akbank', 'Kuveyt Türk'],
      );
      expect(cmd.intent, VoiceIntent.transfer);
      expect(cmd.amount, 1000.0);
      expect(cmd.bankOrAccountName, 'Akbank');
      expect(cmd.targetBankOrAccountName, 'Kuveyt Türk');
      expect(cmd.isIntentAmbiguous, isFalse);
    });

    test('parses reversed order transfer accurately using suffixes', () {
      final cmd = service.parseTranscriptLocally(
        "Kuveyt'e Akbank'tan 750 TL aktar",
        knownAccountNames: const ['Akbank', 'Kuveyt Türk'],
      );
      expect(cmd.intent, VoiceIntent.transfer);
      expect(cmd.amount, 750.0);
      expect(cmd.bankOrAccountName, 'Akbank');
      expect(cmd.targetBankOrAccountName, 'Kuveyt Türk');
    });

    test('flags ambiguous command without arttir/azalt/transfer/category', () {
      final bankOnly = service.parseTranscriptLocally(
        'Akbank 500 TL',
        knownAccountNames: const ['Akbank', 'Kuveyt Türk'],
      );
      expect(bankOnly.intent, VoiceIntent.expense);
      expect(bankOnly.amount, 500.0);
      expect(bankOnly.isIntentAmbiguous, isTrue);

      final paraOnly = service.parseTranscriptLocally('Para 500 TL');
      expect(paraOnly.intent, VoiceIntent.expense);
      expect(paraOnly.isIntentAmbiguous, isTrue);
    });

    test('explicit arttir and azalt are never flagged as ambiguous', () {
      final inc = service.parseTranscriptLocally(
        'Akbank 500 TL arttır',
        knownAccountNames: const ['Akbank'],
      );
      expect(inc.intent, VoiceIntent.income);
      expect(inc.isIntentAmbiguous, isFalse);

      final exp = service.parseTranscriptLocally(
        'Kuveyt 200 TL azalt',
        knownAccountNames: const ['Kuveyt Türk'],
      );
      expect(exp.intent, VoiceIntent.expense);
      expect(exp.isIntentAmbiguous, isFalse);
    });
  });
}
