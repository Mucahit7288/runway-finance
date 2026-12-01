import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/services/voice_expense_service.dart';

void main() {
  final svc = VoiceExpenseService.instance;

  test('Akbank hesabımdan markete 350 TL harcadım -> gider, Market, Akbank', () {
    final r = svc.parseTranscriptLocally(
        'Akbank hesabımdan markete 350 TL harcadım');
    expect(r.intent, VoiceIntent.expense);
    expect(r.amount, 350.0);
    expect(r.category, 'Market & Gıda');
    expect(r.bankOrAccountName, 'Akbank');
  });

  test('Nakit 120 lira kahve -> gider, Nakit', () {
    final r = svc.parseTranscriptLocally('Nakit 120 lira kahve');
    expect(r.intent, VoiceIntent.expense);
    expect(r.amount, 120.0);
    expect(r.category, 'Market & Gıda');
    expect(r.bankOrAccountName, 'Nakit');
  });

  test('binlik ayraç ve virgüllü tutar: 1.250,50 lira', () {
    final r = svc.parseTranscriptLocally('Elektrik faturası 1.250,50 lira ödedim');
    expect(r.amount, 1250.50);
    expect(r.category, 'Fatura & Hizmet');
  });

  test('ondalık tutar: 450,50 tl', () {
    final r = svc.parseTranscriptLocally('benzin 450,50 tl');
    expect(r.amount, 450.50);
    expect(r.category, 'Ulaşım & Yakıt');
  });

  test('gelir niyeti: maaşım 25000 TL yattı', () {
    final r = svc.parseTranscriptLocally('Maaşım 25000 TL yattı');
    expect(r.intent, VoiceIntent.income);
    expect(r.amount, 25000.0);
    expect(r.category, 'Maaş');
  });

  test('hesap ekleme: Ziraat Bankası hesabı ekle bakiye 15000', () {
    final r =
        svc.parseTranscriptLocally('Ziraat Bankası hesabı ekle bakiye 15000');
    expect(r.intent, VoiceIntent.account);
    expect(r.amount, 15000.0);
    expect(r.bankOrAccountName, 'Ziraat Bankası');
    expect(r.accountType, 'Banka Hesabı');
  });

  test('kredi kartı hesabı tipi', () {
    final r = svc.parseTranscriptLocally('Yapı Kredi kredi kartı ekle bakiye 0');
    expect(r.intent, VoiceIntent.account);
    expect(r.accountType, 'Kredi Kartı');
  });

  test('boş girdi sahte tutar üretmez', () {
    final r = svc.parseTranscriptLocally('');
    expect(r.amount, isNull);
    expect(r.hasAmount, isFalse);
  });

  test('tutar yoksa null döner', () {
    final r = svc.parseTranscriptLocally('markete gittim');
    expect(r.amount, isNull);
  });

  test('İ/ı normalizasyonu: İş Bankası', () {
    final r = svc.parseTranscriptLocally('İş Bankası kartımdan 90 TL sinema');
    expect(r.bankOrAccountName, 'İş Bankası');
    expect(r.category, 'Eğlence & Sosyal');
  });

  test('parseTranscript anahtarsız yerel ayrıştırıcıya düşer', () async {
    final r = await svc.parseTranscript('market 75 TL');
    expect(r.amount, 75.0);
  });
}
