import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/utils/notification_service.dart';

void main() {
  group('NotificationService.computeNextReminderDate', () {
    test('schedules 1 day before payment day at 10:00 in current month when upcoming', () {
      final result = NotificationService.computeNextReminderDate(
        paymentDay: 15,
        isPaidThisMonth: false,
        now: DateTime(2026, 3, 10, 9, 0),
      );

      expect(result, DateTime(2026, 3, 14, 10, 0));
    });

    test('advances to next month when current month reminder has already passed', () {
      final result = NotificationService.computeNextReminderDate(
        paymentDay: 15,
        isPaidThisMonth: false,
        now: DateTime(2026, 3, 14, 10, 0),
      );

      expect(result, DateTime(2026, 4, 14, 10, 0));
    });

    test('defers to next month when isPaidThisMonth is true', () {
      final result = NotificationService.computeNextReminderDate(
        paymentDay: 15,
        isPaidThisMonth: true,
        now: DateTime(2026, 3, 10, 9, 0),
      );

      expect(result, DateTime(2026, 4, 14, 10, 0));
    });

    test('handles paymentDay = 1 boundary across month-end', () {
      final nonLeap = NotificationService.computeNextReminderDate(
        paymentDay: 1,
        isPaidThisMonth: false,
        now: DateTime(2026, 2, 15, 12, 0),
      );
      expect(nonLeap, DateTime(2026, 2, 28, 10, 0));

      final leap = NotificationService.computeNextReminderDate(
        paymentDay: 1,
        isPaidThisMonth: false,
        now: DateTime(2024, 2, 15, 12, 0),
      );
      expect(leap, DateTime(2024, 2, 29, 10, 0));
    });

    test('clamps paymentDay = 31 in February for non-leap and leap years', () {
      final febNonLeap = NotificationService.computeNextReminderDate(
        paymentDay: 31,
        isPaidThisMonth: false,
        now: DateTime(2026, 2, 10, 8, 0),
      );
      expect(febNonLeap, DateTime(2026, 2, 27, 10, 0));

      final febLeap = NotificationService.computeNextReminderDate(
        paymentDay: 31,
        isPaidThisMonth: false,
        now: DateTime(2024, 2, 10, 8, 0),
      );
      expect(febLeap, DateTime(2024, 2, 28, 10, 0));
    });
  });

  group('NotificationService platform safety in tests', () {
    test('schedule, cancel and sync handle missing platform channel gracefully', () async {
      await NotificationService.scheduleSubscriptionReminder(
        id: 7,
        subscriptionName: 'Netflix',
        amount: 199.99,
        paymentDay: 20,
        isPaidThisMonth: false,
      );
      await NotificationService.cancelSubscriptionReminder(7);
      await NotificationService.syncSubscriptionReminders(const [
        SubscriptionReminderPayload(
          id: 7,
          name: 'Netflix',
          amount: 199.99,
          paymentDay: 20,
          isActive: true,
          reminderEnabled: true,
          isPaidThisMonth: false,
        ),
        SubscriptionReminderPayload(
          id: 8,
          name: 'Spotify',
          amount: 59.99,
          paymentDay: 25,
          isActive: true,
          reminderEnabled: false,
          isPaidThisMonth: false,
        ),
      ]);
    });
  });
}
