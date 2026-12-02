import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/utils/date_utils.dart';

void main() {
  group('AppDateUtils.isImpulseHour (23:00-04:00 wrap-around)', () {
    test('returns false just before 23:00 and at/after 04:00', () {
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 2, 22, 59)), isFalse);
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 2, 4, 0)), isFalse);
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 2, 12, 0)), isFalse);
    });

    test('returns true between 23:00 inclusive and 04:00 exclusive', () {
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 2, 23, 0)), isTrue);
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 2, 23, 45)), isTrue);
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 3, 0, 0)), isTrue);
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 3, 2, 15)), isTrue);
      expect(AppDateUtils.isImpulseHour(DateTime(2026, 12, 3, 3, 59)), isTrue);
    });
  });
}
