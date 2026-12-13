import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/features/transactions/presentation/widgets/add_tx_amount_card.dart';
import 'package:leita_wallet/services/smart_notification_service.dart';

void main() {
  group('AddTxAmountCard natural integer-first formatting', () {
    test('formats empty, single integer digit, thousands and comma fractions', () {
      expect(AddTxAmountCard.formatInput(''), '0');
      expect(AddTxAmountCard.formatInput('5'), '5');
      expect(AddTxAmountCard.formatInput('150'), '150');
      expect(AddTxAmountCard.formatInput('1250'), '1.250');
      expect(AddTxAmountCard.formatInput('0,'), '0,');
      expect(AddTxAmountCard.formatInput('500,5'), '500,5');
      expect(AddTxAmountCard.formatInput('1250,75'), '1.250,75');
    });

    test('parses formatted or raw Turkish decimal input accurately', () {
      expect(AddTxAmountCard.parseInput(''), 0.0);
      expect(AddTxAmountCard.parseInput('5'), 5.0);
      expect(AddTxAmountCard.parseInput('500,5'), 500.5);
      expect(AddTxAmountCard.parseInput('1250,75'), 1250.75);
    });
  });

  group('SmartNotificationService widget account segment colors', () {
    test('maps Akbank, Kuveyt Türk and Yatırım to distinct colors', () {
      expect(
        SmartNotificationService.resolveAccountColorHex('Akbank', 'Banka Hesabı', 0),
        '#EF4444',
      );
      expect(
        SmartNotificationService.resolveAccountColorHex('Kuveyt Türk', 'Banka Hesabı', 1),
        '#10B981',
      );
      expect(
        SmartNotificationService.resolveAccountColorHex('Borsa Portföyü', 'Yatırım Hesabı', 2),
        '#F59E0B',
      );
    });
  });
}
