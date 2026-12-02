import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/features/dashboard/presentation/widgets/budget_health_card.dart';
import 'package:leita_wallet/features/dashboard/providers/capital_provider.dart';

void main() {
  Widget buildSubject(CapitalState state) {
    return ProviderScope(
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: BudgetHealthCard(capitalState: state),
          ),
        ),
      ),
    );
  }

  group('BudgetHealthCard status accuracy', () {
    testWidgets(
      'shows Kontrol Altında when totalCapital is 0 and spending is under daily/monthly limits',
      (tester) async {
        final now = DateTime.now();
        final state = CapitalState(
          totalCapital: 0,
          fixedMonthlyExpenses: 0,
          targetDate: DateTime(now.year, now.month + 1, 1),
          totalSpentAllTime: 200,
          todaySpent: 200,
          carryOverBalance: 0,
          dailySpendingLimit: 1000,
          monthlySpendingLimit: 25000,
          quickOptions: const [],
          recentTransactions: [
            TransactionEntry(
              id: '1',
              category: 'Yemek',
              amount: 200,
              date: now,
            ),
          ],
        );

        expect(state.isOverBudgetToday, isFalse);

        await tester.pumpWidget(buildSubject(state));
        await tester.pumpAndSettle();

        expect(find.text('Kontrol Altında'), findsOneWidget);
        expect(find.text('Limit Aşıldı'), findsNothing);
      },
    );

    testWidgets(
      'shows Limit Aşıldı when todaySpent exceeds dailySpendingLimit',
      (tester) async {
        final now = DateTime.now();
        final state = CapitalState(
          totalCapital: 50000,
          fixedMonthlyExpenses: 0,
          targetDate: DateTime(now.year, now.month + 1, 1),
          totalSpentAllTime: 1250,
          todaySpent: 1250,
          carryOverBalance: 0,
          dailySpendingLimit: 1000,
          monthlySpendingLimit: 25000,
          quickOptions: const [],
          recentTransactions: [
            TransactionEntry(
              id: '1',
              category: 'Alışveriş',
              amount: 1250,
              date: now,
            ),
          ],
        );

        await tester.pumpWidget(buildSubject(state));
        await tester.pumpAndSettle();

        expect(find.text('Limit Aşıldı'), findsOneWidget);
        expect(find.text('Kontrol Altında'), findsNothing);
      },
    );
  });
}
