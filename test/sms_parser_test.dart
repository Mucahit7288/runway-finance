import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/services/sms_expense_detector.dart';

void main() {
  final detector = SmsExpenseDetector.instance;

  group('ParsedSmsExpense model backward compatibility', () {
    test('01. default optional fields preserve backward compatibility', () {
      final now = DateTime(2026, 12, 1, 10, 30);
      final expense = ParsedSmsExpense(
        bankName: 'Akbank',
        merchant: 'Migros',
        amount: 250.0,
        category: 'Market',
        date: now,
        rawText: 'Akbank Migros 250 TL harcama',
        note: 'Akbank - Migros',
      );

      expect(expense.isIncome, isFalse);
      expect(expense.isRefund, isFalse);
      expect(expense.installmentInfo, isNull);
      expect(expense.transactionKind, 'expense');
    });

    test('02. toJson and fromJson round-trip new and legacy payloads', () {
      final now = DateTime(2026, 12, 1, 14, 0);
      final full = ParsedSmsExpense(
        bankName: 'Garanti BBVA',
        merchant: 'Elektronik Mağazası',
        amount: 3600.0,
        category: 'Alışveriş',
        date: now,
        rawText: 'Garanti BBVA Teknosa 3600 TL 6 taksit',
        note: 'Garanti BBVA - Teknosa',
        isIncome: false,
        isRefund: false,
        installmentInfo: '6 Taksit',
        transactionKind: 'installment',
      );

      final decoded = ParsedSmsExpense.fromJson(full.toJson());
      expect(decoded.bankName, 'Garanti BBVA');
      expect(decoded.installmentInfo, '6 Taksit');
      expect(decoded.transactionKind, 'installment');
      expect(decoded.isIncome, isFalse);
      expect(decoded.isRefund, isFalse);

      // Eski JSON formatı (yeni alanlar yok)
      final legacy = ParsedSmsExpense.fromJson({
        'bankName': 'Ziraat Bankası',
        'merchant': 'A101',
        'amount': 120.5,
        'category': 'Market',
        'date': now.toIso8601String(),
        'rawText': 'Ziraat A101 120,50 TL harcama',
        'note': 'Not',
      });
      expect(legacy.isIncome, isFalse);
      expect(legacy.isRefund, isFalse);
      expect(legacy.installmentInfo, isNull);
      expect(legacy.transactionKind, 'expense');
    });
  });

  group('Major Turkish banks & fintechs (tek çekim)', () {
    test('03. Ziraat Bankası tek çekim market harcaması', () async {
      final res = await detector.parseBankSms(
        'Ziraat Bankası: *4321 nolu Bankkartınız ile MİGROS işyerinden 485,90 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Ziraat Bankası');
      expect(res.merchant, 'Migros');
      expect(res.category, 'Market');
      expect(res.amount, 485.90);
      expect(res.transactionKind, 'expense');
      expect(res.isIncome, isFalse);
    });

    test('04. Garanti BBVA tek çekim akaryakıt harcaması', () async {
      final res = await detector.parseBankSms(
        'Garanti BBVA: 5400****1122 kartınız ile SHELL istasyonundan 1.450,00 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Garanti BBVA');
      expect(res.merchant, 'Shell Akaryakıt');
      expect(res.category, 'Ulaşım');
      expect(res.amount, 1450.0);
      expect(res.transactionKind, 'expense');
    });

    test('05. İş Bankası tek çekim e-ticaret harcaması', () async {
      final res = await detector.parseBankSms(
        'Türkiye İş Bankası: *8899 no.lu kartınızla TRENDYOL üzerinden 799,99 TL tutarında harcama gerçekleşmiştir.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'İş Bankası');
      expect(res.merchant, 'Trendyol');
      expect(res.category, 'Alışveriş');
      expect(res.amount, 799.99);
    });

    test('06. Yapı Kredi tek çekim yemek harcaması', () async {
      final res = await detector.parseBankSms(
        'Yapı Kredi: Worldcard ile YEMEKSEPETİ işyerinden 315,50 TL harcama onaylandı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Yapı Kredi');
      expect(res.merchant, 'Yemeksepeti');
      expect(res.category, 'Yemek');
      expect(res.amount, 315.50);
    });

    test('07. Akbank tek çekim kafe harcaması', () async {
      final res = await detector.parseBankSms(
        'Akbank kartınız ile STARBUCKS mağazasından 185,00 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Akbank');
      expect(res.merchant, 'Starbucks');
      expect(res.category, 'Yemek');
      expect(res.amount, 185.0);
    });

    test('08. Enpara tek çekim abonelik ödemesi', () async {
      final res = await detector.parseBankSms(
        'Enpara.com: Kartınız ile NETFLIX işyerinden 229,99 TL ödeme gerçekleşti.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Enpara');
      expect(res.merchant, 'Dijital Abonelik');
      expect(res.category, 'Abonelik');
      expect(res.amount, 229.99);
    });

    test('09. Papara tek çekim hızlı market harcaması', () async {
      final res = await detector.parseBankSms(
        'Papara Card ile GETİR üzerinden 342,25 TL harcama yaptın.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Papara');
      expect(res.merchant, 'Getir');
      expect(res.category, 'Yemek');
      expect(res.amount, 342.25);
    });

    test('10. QNB Finansbank tek çekim fatura ödemesi', () async {
      final res = await detector.parseBankSms(
        'QNB Finansbank: TURKCELL faturanız için 490,00 TL otomatik ödeme gerçekleşmiştir.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'QNB Finansbank');
      expect(res.merchant, 'GSM / İletişim');
      expect(res.category, 'Fatura');
      expect(res.amount, 490.0);
    });

    test('11. VakıfBank tek çekim market harcaması', () async {
      final res = await detector.parseBankSms(
        'VakıfBank: *1020 kartınız ile CARREFOURSA işyerinden 912,40 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'VakıfBank');
      expect(res.merchant, 'CarrefourSA');
      expect(res.category, 'Market');
      expect(res.amount, 912.40);
    });

    test('12. Halkbank tek çekim akaryakıt harcaması', () async {
      final res = await detector.parseBankSms(
        'Halkbank Paraf kartınız ile OPET işyerinden 1.100,00 TL satış işlemi onaylandı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Halkbank');
      expect(res.merchant, 'Opet Akaryakıt');
      expect(res.category, 'Ulaşım');
      expect(res.amount, 1100.0);
    });

    test('13. DenizBank tek çekim giyim harcaması', () async {
      final res = await detector.parseBankSms(
        'DenizBank: *3344 nolu kartınızla BOYNER mağazasından 2.499,00 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'DenizBank');
      expect(res.merchant, 'Giyim Mağazası');
      expect(res.category, 'Alışveriş');
      expect(res.amount, 2499.0);
    });

    test('14. TEB (CEPTETEB) tek çekim ulaşım harcaması', () async {
      final res = await detector.parseBankSms(
        'TEB: CEPTETEB kartınız ile PEGASUS işyerinden 3.120,50 TL bilet ödemesi yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'TEB');
      expect(res.merchant, 'Bilet / Ulaşım');
      expect(res.category, 'Ulaşım');
      expect(res.amount, 3120.50);
    });

    test('15. Kuveyt Türk tek çekim market harcaması', () async {
      final res = await detector.parseBankSms(
        'Kuveyt Türk: Sağlam Kartınız ile A101 işyerinden 275,00 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Kuveyt Türk');
      expect(res.merchant, 'A101');
      expect(res.category, 'Market');
      expect(res.amount, 275.0);
    });

    test('16. Tosla tek çekim dijital harcama', () async {
      final res = await detector.parseBankSms(
        'Tosla kartınla SPOTIFY üzerinden 59,99 ₺ ödeme yaptın.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Tosla');
      expect(res.merchant, 'Dijital Abonelik');
      expect(res.category, 'Abonelik');
      expect(res.amount, 59.99);
    });

    test('17. Fast food harcaması FAST transferi olarak algılanmaz', () async {
      final res = await detector.parseBankSms(
        'Garanti BBVA kartınız ile Burger King fast food işyerinden 320,00 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Garanti BBVA');
      expect(res.merchant, 'Fast Food');
      expect(res.category, 'Yemek');
      expect(res.transactionKind, 'expense');
      expect(res.isIncome, isFalse);
    });

    test('18. Özel işyeri adı cümleden çıkarılır', () async {
      final res = await detector.parseBankSms(
        'Akbank kartınız ile Kahve Diyarı Kadıköy işyerinden 240,00 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Akbank');
      expect(res.merchant, 'Kahve Diyarı Kadıköy');
      expect(res.amount, 240.0);
    });
  });

  group('Taksitli alışveriş senaryoları', () {
    test('19. 3 taksit alışveriş', () async {
      final res = await detector.parseBankSms(
        'Akbank: *1234 kartınız ile HEPSİBURADA işyerinden 1.500,00 TL 3 taksit harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Akbank');
      expect(res.merchant, 'Hepsiburada');
      expect(res.amount, 1500.0);
      expect(res.transactionKind, 'installment');
      expect(res.installmentInfo, '3 Taksit');
      expect(res.isIncome, isFalse);
      expect(res.isRefund, isFalse);
    });

    test('20. 6 taksitli elektronik alışverişi', () async {
      final res = await detector.parseBankSms(
        'Yapı Kredi: Worldcard ile TEKNOSA mağazasından 18.000,00 TL 6 taksitli satış gerçekleşmiştir.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Yapı Kredi');
      expect(res.merchant, 'Elektronik Mağazası');
      expect(res.amount, 18000.0);
      expect(res.transactionKind, 'installment');
      expect(res.installmentInfo, '6 Taksit');
    });

    test('21. 2/6 taksit formatı', () async {
      final res = await detector.parseBankSms(
        'Garanti BBVA: MEDİAMARKT işyerinden 2.400,00 TL tutarında 2/6 taksit işlemi onaylandı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Garanti BBVA');
      expect(res.amount, 2400.0);
      expect(res.transactionKind, 'installment');
      expect(res.installmentInfo, '2/6 Taksit');
    });

    test('22. 12 ay taksit formatı', () async {
      final res = await detector.parseBankSms(
        'İş Bankası: Maximum kartınızla VATAN BİLGİSAYAR işyerinden 24.000 TL 12 ay taksit harcama.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'İş Bankası');
      expect(res.merchant, 'Elektronik Mağazası');
      expect(res.amount, 24000.0);
      expect(res.transactionKind, 'installment');
      expect(res.installmentInfo, '12 Taksit');
    });

    test('23. Taksit tutarı ifadesi (adet belirtilmeden)', () async {
      final res = await detector.parseBankSms(
        'QNB Finansbank: 1.800,00 TL taksitli alışveriş yapılmıştır. Taksit tutarı 300,00 TL.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'QNB Finansbank');
      expect(res.amount, 1800.0);
      expect(res.transactionKind, 'installment');
      expect(res.installmentInfo, 'Taksitli');
    });

    test('24. Taksit sayısı etiketli format (Taksit: 9)', () async {
      final res = await detector.parseBankSms(
        'Ziraat Bankası: AMAZON işyerinden 4.500,00 TL işlem (Taksit: 9).',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Ziraat Bankası');
      expect(res.merchant, 'Amazon');
      expect(res.amount, 4500.0);
      expect(res.transactionKind, 'installment');
      expect(res.installmentInfo, '9 Taksit');
    });

    test('25. Sıra sayılı taksit formatı (3. taksit)', () async {
      final res = await detector.parseBankSms(
        'VakıfBank: Kartınızdan 850,00 TL 3. taksit tahsilatı gerçekleşmiştir.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'VakıfBank');
      expect(res.amount, 850.0);
      expect(res.transactionKind, 'installment');
      expect(res.installmentInfo, '3. Taksit');
    });
  });

  group('İade ve iptal bildirimleri', () {
    test('26. Kartınıza iade bildirimi', () async {
      final res = await detector.parseBankSms(
        'Akbank: TRENDYOL işyerinden yapılan 450,00 TL tutarındaki işlem kartınıza iade edilmiştir.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Akbank');
      expect(res.merchant, 'Trendyol');
      expect(res.amount, 450.0);
      expect(res.isRefund, isTrue);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'refund');
    });

    test('27. Sipariş iptal ve geri ödeme bildirimi', () async {
      final res = await detector.parseBankSms(
        'Garanti BBVA: HEPSİBURADA siparişiniz iptal edilmiştir. 1.290,50 TL geri ödeme hesabınıza aktarıldı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Garanti BBVA');
      expect(res.merchant, 'Hepsiburada');
      expect(res.amount, 1290.50);
      expect(res.isRefund, isTrue);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'refund');
    });

    test('28. İadesi kelimesi ile iade', () async {
      final res = await detector.parseBankSms(
        'Papara: AMAZON ödemesinin 649,90 TL iadesi hesabınıza yatırıldı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Papara');
      expect(res.merchant, 'Amazon');
      expect(res.amount, 649.90);
      expect(res.isRefund, isTrue);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'refund');
    });

    test('29. Hesabınıza iade (mağaza belirtilmeden)', () async {
      final res = await detector.parseBankSms(
        'Enpara.com: 320,00 TL tutarındaki işlem hesabınıza iade edildi.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Enpara');
      expect(res.merchant, 'İade / İptal');
      expect(res.amount, 320.0);
      expect(res.isRefund, isTrue);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'refund');
    });

    test('30. Taksitli işlemin iadesi refund önceliği alır', () async {
      final res = await detector.parseBankSms(
        'Yapı Kredi: TEKNOSA 6 taksitli işlemin 3.200,00 TL tutarındaki iadesi kartınıza yansıtıldı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Yapı Kredi');
      expect(res.amount, 3200.0);
      expect(res.isRefund, isTrue);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'refund');
      expect(res.installmentInfo, isNull);
    });

    test('31. İşlem iptal edildi bildirimi', () async {
      final res = await detector.parseBankSms(
        'Ziraat Bankası: 550,00 TL tutarındaki işleminiz iptal edilmiştir.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Ziraat Bankası');
      expect(res.amount, 550.0);
      expect(res.isRefund, isTrue);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'refund');
    });
  });

  group('FAST / EFT / Havale transferleri (gelen & giden)', () {
    test('32. Gelen FAST bildirimi (Gönderen çıkarımı ile)', () async {
      final res = await detector.parseBankSms(
        'Enpara.com: Hesabınıza gelen FAST işlemi. Gönderen: AHMET YILMAZ Tutar: 4.500,00 TL',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Enpara');
      expect(res.merchant, 'AHMET YILMAZ');
      expect(res.category, 'Transfer');
      expect(res.amount, 4500.0);
      expect(res.isIncome, isTrue);
      expect(res.isRefund, isFalse);
      expect(res.transactionKind, 'transfer_in');
    });

    test('33. Giden FAST bildirimi (FAST ile gönderildi)', () async {
      final res = await detector.parseBankSms(
        'Garanti BBVA: Hesabınızdan FAST ile Alıcı: MEHMET DEMİR adına 1.750,00 TL gönderildi.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Garanti BBVA');
      expect(res.merchant, 'MEHMET DEMİR');
      expect(res.category, 'Transfer');
      expect(res.amount, 1750.0);
      expect(res.isIncome, isFalse);
      expect(res.transactionKind, 'transfer_out');
    });

    test('34. Gelen EFT (hesabınıza aktarıldı)', () async {
      final res = await detector.parseBankSms(
        'Ziraat Bankası: 1234 nolu hesabınıza 15.250,00 TL EFT ile aktarıldı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Ziraat Bankası');
      expect(res.amount, 15250.0);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'transfer_in');
    });

    test('35. Giden EFT çıkışı', () async {
      final res = await detector.parseBankSms(
        'VakıfBank: Hesabınızdan 6.800,00 TL EFT çıkışı gerçekleşmiştir.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'VakıfBank');
      expect(res.amount, 6800.0);
      expect(res.isIncome, isFalse);
      expect(res.transactionKind, 'transfer_out');
    });

    test('36. Gelen Havale (hesabınıza yattı)', () async {
      final res = await detector.parseBankSms(
        'Halkbank: Hesabınıza 2.350,00 TL Havale yattı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Halkbank');
      expect(res.amount, 2350.0);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'transfer_in');
    });

    test('37. Giden Havale transferi', () async {
      final res = await detector.parseBankSms(
        'DenizBank: Hesabınızdan 980,00 TL Havale transferi yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'DenizBank');
      expect(res.amount, 980.0);
      expect(res.isIncome, isFalse);
      expect(res.transactionKind, 'transfer_out');
    });

    test('38. Karşı banka adı geçen gelen FAST SMSinde gönderen banka seçilir', () async {
      final res = await detector.parseBankSms(
        'Akbank: Ziraat Bankası hesabından hesabınıza 3.200,00 TL FAST geldi.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Akbank');
      expect(res.amount, 3200.0);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'transfer_in');
    });

    test('39. Papara kullanıcıya giden para transferi', () async {
      final res = await detector.parseBankSms(
        'Papara: Ayşe Kaya adlı kullanıcıya 650,00 TL gönderildi.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Papara');
      expect(res.amount, 650.0);
      expect(res.isIncome, isFalse);
      expect(res.transactionKind, 'transfer_out');
    });

    test('40. Tosla cüzdanınıza para yatırıldı (gelen transfer)', () async {
      final res = await detector.parseBankSms(
        'Tosla: Cüzdanınıza FAST ile 500,00 TL yatırıldı.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Tosla');
      expect(res.amount, 500.0);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'transfer_in');
    });

    test('41. IBAN içeren EFT transferinde IBAN rakamları tutar sanılmaz', () async {
      final res = await detector.parseBankSms(
        'İş Bankası: TR12 0006 4000 0011 2233 4455 66 IBAN numarasına 2.100,00 TL giden EFT yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'İş Bankası');
      expect(res.amount, 2100.0);
      expect(res.transactionKind, 'transfer_out');
      expect(res.isIncome, isFalse);
    });
  });

  group('Tutar formatları & Türkçe karakter normalizasyonu', () {
    test('42. 1.250,75 TL binlik noktalı ve kuruşlu format', () async {
      final res = await detector.parseBankSms(
        'Akbank kartınız ile 1.250,75 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.amount, 1250.75);
    });

    test('43. 450,50 ₺ sembollü format', () async {
      final res = await detector.parseBankSms(
        'Papara ile Migros işyerinden 450,50 ₺ harcama.',
      );
      expect(res, isNotNull);
      expect(res!.amount, 450.50);
    });

    test('44. 25000 TL ayraçsız beş haneli format', () async {
      final res = await detector.parseBankSms(
        'Kuveyt Türk: Sağlam Kart ile 25000 TL harcama yapılmıştır.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Kuveyt Türk');
      expect(res.amount, 25000.0);
    });

    test('45. TRY para birimi formatları (1.250,75 TRY ve 320.50 TRY)', () async {
      final res1 = await detector.parseBankSms(
        'TEB kartınız ile 1.250,75 TRY harcama gerçekleşmiştir.',
      );
      expect(res1, isNotNull);
      expect(res1!.bankName, 'TEB');
      expect(res1.amount, 1250.75);

      final res2 = await detector.parseBankSms(
        'TEB kartınız ile 320.50 TRY harcama gerçekleşmiştir.',
      );
      expect(res2, isNotNull);
      expect(res2!.amount, 320.50);
    });

    test('46. Önek sembol formatı (₺ 1.890,25)', () async {
      final res = await detector.parseBankSms(
        'QNB Finansbank kartınız ile ₺ 1.890,25 tutarında harcama.',
      );
      expect(res, isNotNull);
      expect(res!.amount, 1890.25);
    });

    test('47. Tarih, saat ve maskeli kart rakamları tutarı bozmaz', () async {
      final res = await detector.parseBankSms(
        '01.12.2026 21:45 tarihinde 4543****9876 kartınız ile 780,25 TL harcama.',
      );
      expect(res, isNotNull);
      expect(res!.amount, 780.25);
    });

    test('48. Büyük harf Türkçe İ ve Ş karakter normalizasyonu (İŞ BANKASI / MİGROS / İADE)', () async {
      final res = await detector.parseBankSms(
        'TÜRKİYE İŞ BANKASI: MİGROS İŞYERİNDEN 340,00 TL İADE EDİLMİŞTİR.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'İş Bankası');
      expect(res.merchant, 'Migros');
      expect(res.amount, 340.0);
      expect(res.isRefund, isTrue);
      expect(res.isIncome, isTrue);
      expect(res.transactionKind, 'refund');
    });

    test('49. Türkçe aksansız büyük harf SMS normalizasyonu (YAPI KREDI / SOK MARKET)', () async {
      final res = await detector.parseBankSms(
        'YAPI KREDI KARTINIZ ILE SOK MARKET ISYERINDEN 215,50 TL HARCAMA YAPILMISTIR.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Yapı Kredi');
      expect(res.merchant, 'Şok Market');
      expect(res.category, 'Market');
      expect(res.amount, 215.50);
    });

    test('50. Tamamı küçük harf Türkçe ı/i SMS normalizasyonu (ziraat bankası / iade)', () async {
      final res = await detector.parseBankSms(
        'ziraat bankası: şok market 199,90 tl işlem iptal edilip iade edildi.',
      );
      expect(res, isNotNull);
      expect(res!.bankName, 'Ziraat Bankası');
      expect(res.merchant, 'Şok Market');
      expect(res.amount, 199.90);
      expect(res.isRefund, isTrue);
      expect(res.transactionKind, 'refund');
    });
  });

  group('OTP, doğrulama kodu, promosyon ve işlem dışı mesaj reddi', () {
    test('51. Doğrulama kodu SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        'Akbank: 458912 doğrulama kodu ile 1.250,00 TL işleminizi onaylayabilirsiniz. Kimseyle paylaşmayınız.',
      );
      expect(res, isNull);
    });

    test('52. Tek kullanımlık şifre SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        'Garanti BBVA: 654321 tek kullanımlık şifreniz ile TRENDYOL 890,00 TL harcama işlemini tamamlayın.',
      );
      expect(res, isNull);
    });

    test('53. Güvenlik kodu SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        'Ziraat Bankası: 2.500 TL EFT işleminiz için güvenlik kodu: 741852.',
      );
      expect(res, isNull);
    });

    test('54. Onay kodu / 3D Secure şifresi SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        'İş Bankası: 3D Secure işleminiz için onay kodu 998877. Tutar: 1.450,00 TL.',
      );
      expect(res, isNull);
    });

    test('55. Büyük harf DOĞRULAMA KODU (İ/Ğ/Ş) reddedilir', () async {
      final res = await detector.parseBankSms(
        'YAPI KREDİ: 123456 DOĞRULAMA KODU İLE 3.000 TL İŞLEMİNİZİ ONAYLAYIN.',
      );
      expect(res, isNull);
    });

    test('56. Kampanya / promosyon SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        'Akbank Kampanya! 1.000 TL harcamanıza 150 TL chip-para kazanın!',
      );
      expect(res, isNull);
    });

    test('57. Faizsiz kredi fırsatı spam SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        "Garanti BBVA'dan müjde! 50.000 TL'ye varan faizsiz kredi fırsatından yararlanmak için hemen başvurun!",
      );
      expect(res, isNull);
    });

    test('58. Yetersiz bakiye / reddedilen işlem SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        'Papara: Kartınız ile 450,00 TL tutarındaki işleminiz yetersiz bakiye nedeniyle gerçekleştirilemedi.',
      );
      expect(res, isNull);
    });

    test('59. Kredi kartı ekstre hatırlatma SMSi reddedilir', () async {
      final res = await detector.parseBankSms(
        'QNB Finansbank: Kredi kartı ekstreniz kesilmiştir. Son ödeme tarihi 15.12.2026, asgari ödeme tutarı 1.800,00 TL.',
      );
      expect(res, isNull);
    });

    test('60. Boş veya finansal olmayan metin reddedilir (Tebrikler TEB çakışmaz)', () async {
      expect(await detector.parseBankSms(''), isNull);
      expect(
        await detector.parseBankSms('Tebrikler! Doğum günün kutlu olsun 2026.'),
        isNull,
      );
    });
  });
}
