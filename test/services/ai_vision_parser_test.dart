import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/services/ai_vision_service.dart';

void main() {
  final service = AiVisionService.instance;

  group('AiVisionService.parseAmountValue', () {
    test('parses dot-decimal strings accurately without stripping decimal point', () {
      expect(service.parseAmountValue('450.75'), 450.75);
      expect(service.parseAmountValue('320.50 TRY'), 320.50);
      expect(service.parseAmountValue('12.5'), 12.5);
    });

    test('parses Turkish thousands and comma-decimal formats accurately', () {
      expect(service.parseAmountValue('1.250,50'), 1250.50);
      expect(service.parseAmountValue('1.250'), 1250.0);
      expect(service.parseAmountValue('15.000 TL'), 15000.0);
      expect(service.parseAmountValue('450,75'), 450.75);
      expect(service.parseAmountValue('₺ 645,50'), 645.50);
    });

    test('parses US thousands-comma format, NBSP separators, and numbers', () {
      expect(service.parseAmountValue('1,250.50'), 1250.50);
      expect(service.parseAmountValue('1\u00A0250,50 TL'), 1250.50);
      expect(service.parseAmountValue('1\u202F250,50 TL'), 1250.50);
      expect(service.parseAmountValue(245.8), 245.8);
      expect(service.parseAmountValue(null), 0.0);
      expect(service.parseAmountValue('okunamayan metin'), 0.0);
    });
  });

  group('AiVisionService.parseExpenseText', () {
    test('extracts GENEL TOPLAM from Turkish thermal receipt and ignores KDV/VKN/dates', () {
      const receiptOcr = '''
MİGROS TİCARET A.Ş.
BÜYÜKDERE CAD. NO:12
TARİH: 14.10.2026   SAAT: 18:42
VKN: 6220002821   FİŞ NO: 0194
SÜT 1 LT              *34,50
EKMEK                 *15,00
ZEYTİNYAĞI 1 LT      *196,30
TOPKDV                *22,35
ARA TOPLAM           *223,45
GENEL TOPLAM         *245,80
KREDİ KARTI          *245,80
''';
      final result = service.parseExpenseText(receiptOcr);
      expect(result['amount'], 245.80);
      expect(result['amount'], isNot(450.75));
      expect(result['title'], 'Migros');
      expect(result['category'], 'Market & Gıda');
      expect(result['date'], '2026-10-14');
      expect(result['ocrUsed'], isTrue);
    });

    test('extracts TOPLAM when value wraps onto the next line', () {
      const wrappedReceipt = '''
STARBUCKS COFFEE
TARİH: 02.11.2026
LATTE GRANDE
TOPLAM
*185,00 TL
ONAY KODU: 994812
''';
      final result = service.parseExpenseText(wrappedReceipt);
      expect(result['amount'], 185.0);
      expect(result['title'], 'Starbucks');
      expect(result['date'], '2026-11-02');
    });

    test('extracts POS slip / bank notification amounts with Turkish thousands separator', () {
      const posOcr = '''
AKBANK POS SATIŞ
SHELL AKARYAKIT İST.
KART: **** 4321
İŞLEM TUTARI: 1.250,00 TL
ONAYLANDI
''';
      final result = service.parseExpenseText(posOcr);
      expect(result['amount'], 1250.0);
      expect(result['bankOrAccountName'], 'Akbank');
      expect(result['title'], 'Shell');
      expect(result['category'], 'Ulaşım & Yakıt');
    });

    test('returns 0.0 (never hardcoded 450.75) when OCR text has no readable amount', () {
      final emptyResult = service.parseExpenseText('');
      expect(emptyResult['amount'], 0.0);
      expect(emptyResult['note'].toString(), isNotEmpty);

      final noisyResult = service.parseExpenseText('Hoşgeldiniz Tarih 14.10.2026 VKN 1234567890');
      expect(noisyResult['amount'], 0.0);
      expect(noisyResult['amount'], isNot(450.75));
    });

    test('ignores POS ONAY / ONAY NO / PROVIZYON / REF NO auth codes in favor of real amount', () {
      const posOnayColon = '''
AKBANK POS
ONAY: 482910
TUTAR: 185,00 TL
''';
      expect(service.parseExpenseText(posOnayColon)['amount'], 185.0);

      const posOnayNo = '''
CAFE DENEME
İŞLEM: SATIŞ
ONAY NO: 994812
120,00 TL
''';
      expect(service.parseExpenseText(posOnayNo)['amount'], 120.0);

      const posProvizyonRef = '''
YAPI KREDİ POS
PROVİZYON: 654321
REF NO: 112233
SIRA NO: 4455
TUTAR: 275,50 TL
''';
      expect(service.parseExpenseText(posProvizyonRef)['amount'], 275.50);
    });

    test('ignores unmasked card last-4 digits and dotted K.D.V. lines', () {
      const cardNoLuOnly = '''
AKBANK BİLDİRİM
4321 no'lu kredi kartı harcama bildirimi
''';
      expect(service.parseExpenseText(cardNoLuOnly)['amount'], 0.0);

      const cardWithRealAmount = '''
AKBANK BİLDİRİM
sonu 4321 nolu kart ile 340,00 TL harcama
''';
      expect(service.parseExpenseText(cardWithRealAmount)['amount'], 340.0);

      const kartAmountPreserved = '''
KART: 1250,00 TL
''';
      expect(service.parseExpenseText(kartAmountPreserved)['amount'], 1250.0);

      const dottedKdvOnly = '''
BİLİNMEYEN MAĞAZA
TARİH: 30.11.2026
K.D.V. *241,82
''';
      expect(service.parseExpenseText(dottedKdvOnly)['amount'], 0.0);

      const nbspReceipt = '''
MİGROS
TOPLAM: 1\u00A0250,50 TL
''';
      expect(service.parseExpenseText(nbspReceipt)['amount'], 1250.50);
    });

    test('preserves real amount when POS ONAY / REF NO / SIRA NO shares the same line', () {
      expect(
        service.parseExpenseText('TUTAR: 185,00 TL (ONAY: 482910)')['amount'],
        185.0,
      );
      expect(
        service.parseExpenseText('MİGROS 245,80 TL REF NO: 112233')['amount'],
        245.8,
      );
      expect(
        service.parseExpenseText(
          'FİŞ NO: 0194  TOPLAM: 310,00 TL  SIRA NO: 4455',
        )['amount'],
        310.0,
      );
      expect(
        service.parseExpenseText('AKBANK POS\nONAY: 482910')['amount'],
        0.0,
      );
    });

    test('ignores KREDİ KARTI / KREDİ KARTI NO / no.lu card last-4 variants', () {
      expect(
        service.parseExpenseText('AKBANK BİLDİRİM\nKREDİ KARTI: 4321')['amount'],
        0.0,
      );
      expect(
        service.parseExpenseText(
          'AKBANK BİLDİRİM\nKREDİ KARTI NO: 4321\nHARCAMA BİLDİRİMİ',
        )['amount'],
        0.0,
      );
      expect(
        service.parseExpenseText(
          'AKBANK BİLDİRİM\n4321 no.lu kart harcama bildirimi',
        )['amount'],
        0.0,
      );
      expect(
        service.parseExpenseText('KREDİ KARTI: 1.250,00 TL')['amount'],
        1250.0,
      );
    });

    test('preserves trailing ₺ amounts on KART / KREDİ KARTI / ONAY lines', () {
      expect(service.parseExpenseText('KART: 1250 ₺')['amount'], 1250.0);
      expect(service.parseExpenseText('KREDİ KARTI: 1250 ₺')['amount'], 1250.0);
      expect(
        service.parseExpenseText('MİGROS\nKREDİ KARTI: 1250₺')['amount'],
        1250.0,
      );
      expect(service.parseExpenseText('ONAY: 1250 ₺')['amount'], 1250.0);
    });

    test('handles no.\'lu, *4321 card suffix, NBSP integer, İŞLEM NO, and word-boundary stan', () {
      expect(
        service.parseExpenseText(
          "AKBANK\n4321 no.'lu kart harcama bildirimi",
        )['amount'],
        0.0,
      );
      expect(
        service.parseExpenseText('AKBANK\nKREDİ KARTI: *4321\nHARCAMA')['amount'],
        0.0,
      );
      expect(
        service.parseExpenseText('MİGROS\nTUTAR: *185,00')['amount'],
        185.0,
      );
      expect(
        service.parseExpenseText('MİGROS\nTUTAR: 1\u00A0250')['amount'],
        1250.0,
      );
      expect(
        service.parseExpenseText('MİGROS\nTUTAR: 1\u202F250')['amount'],
        1250.0,
      );
      expect(
        service.parseExpenseText('HARCAMA\nİŞLEM NO: 482910')['amount'],
        0.0,
      );
      expect(
        service.parseExpenseText('TUTAR: 185,00 TL İŞLEM NO: 482910')['amount'],
        185.0,
      );
      expect(
        service.parseExpenseText('İSTANBUL BÜFE TOPLAM 150')['amount'],
        150.0,
      );
      expect(
        service.parseExpenseText('AKBANK POS\nSTAN: 482910')['amount'],
        0.0,
      );
    });

    test('parses dot-thousands integers without currency symbol and 4+ digit prefix-currency integers in full', () {
      expect(
        service.parseExpenseText('MİGROS\nTUTAR: 1.250')['amount'],
        1250.0,
      );
      expect(
        service.parseExpenseText('MİGROS\nTUTAR: 1.250,50')['amount'],
        1250.50,
      );
      expect(
        service.parseExpenseText('MİGROS\nTUTAR: 450.75')['amount'],
        450.75,
      );
      expect(
        service.parseExpenseText('MİGROS\nTUTAR: 12.5')['amount'],
        12.5,
      );
      expect(
        service.parseExpenseText('KART: ₺ 1250')['amount'],
        1250.0,
      );
      expect(
        service.parseExpenseText('MİGROS\nTL 2500')['amount'],
        2500.0,
      );
    });
  });

  group('AiVisionService.parseAccountText', () {
    test('extracts bank name, account type, and balance from bank screenshot OCR', () {
      const accountOcr = '''
Garanti BBVA Mobil
Vadesiz TL Hesabım
IBAN: TR12 0006 2000 0000 1234 5678 90
Kullanılabilir Bakiye
24.750,80 TL
''';
      final result = service.parseAccountText(accountOcr);
      expect(result['bankName'], 'Garanti BBVA');
      expect(result['accountType'], 'Banka Hesabı');
      expect(result['balance'], 24750.80);
      expect(result['balance'], isNot(14500.50));
    });

    test('extracts dot-thousands integer and 4+ digit prefix-currency account balances without truncation', () {
      expect(
        service.parseAccountText(
          'Garanti BBVA\nKullanılabilir Bakiye: 15.000',
        )['balance'],
        15000.0,
      );
      expect(
        service.parseAccountText(
          'Garanti BBVA\nKullanılabilir Bakiye\n₺ 12500',
        )['balance'],
        12500.0,
      );
    });

    test('returns 0.0 (never 14500.50) when balance is unreadable', () {
      final result = service.parseAccountText('Merhaba');
      expect(result['balance'], 0.0);
      expect(result['balance'], isNot(14500.50));
    });
  });
}
