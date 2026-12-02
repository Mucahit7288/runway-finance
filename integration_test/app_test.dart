import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:leita_wallet/core/providers/settings_provider.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/transactions/presentation/add_transaction_screen.dart';
import 'package:leita_wallet/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _TestAuthNotifier()
      : super(const UserProfile(
          name: 'QA Emülatör Kullanıcısı',
          email: 'qa@leitawallet.app',
          isLoggedIn: true,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Future<void> _visitAllFiveTabs(WidgetTester tester) async {
  for (final tabLabel in const [
    'Cüzdan',
    'Abonelik',
    'Analiz',
    'Ayarlar',
    'Ana Sayfa',
  ]) {
    final finder = find.text(tabLabel);
    expect(finder, findsWidgets);
    await tester.tap(finder.last);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'LeitaWalleT end-to-end navigation across all 5 tabs in Light & Dark modes plus AddTransactionScreen at 360x640dp',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'is_logged_in': true,
      'user_name': 'QA Kullanıcı',
      'user_email': 'qa@leitawallet.app',
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith((_) => _TestAuthNotifier()),
        ],
        child: const LeitaWalletApp(),
      ),
    );
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
    expect(find.byType(NavigationBar), findsOneWidget);

    // Light Mode: 5 sekmeyi sırayla gez
    await _visitAllFiveTabs(tester);

    // Dark Mode: Tema değiştir ve 5 sekmeyi sırayla gez
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NavigationBar)),
    );
    await container.read(settingsProvider.notifier).setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);

    await _visitAllFiveTabs(tester);

    // Analiz sekmesinde Kategori Bütçeleri kartını doğrula
    await tester.tap(find.text('Analiz').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(find.text('Kategori Bütçeleri'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Ana Sayfa üzerinden Dark Mode'da Gider Ekle ekranını aç
    await tester.tap(find.text('Ana Sayfa').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    final addExpenseDarkBtn = find.text('Gider Ekle');
    await tester.ensureVisible(addExpenseDarkBtn);
    await tester.pumpAndSettle();
    await tester.tap(addExpenseDarkBtn);
    await tester.pumpAndSettle(const Duration(milliseconds: 600));
    expect(find.byType(AddTransactionScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    Navigator.of(tester.element(find.byType(AddTransactionScreen))).pop();
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);

    // Light Mode'a dön ve Gider Ekle (+100 ₺) akışını doğrula
    await container.read(settingsProvider.notifier).setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle(const Duration(milliseconds: 400));

    final addExpenseBtn = find.text('Gider Ekle');
    await tester.ensureVisible(addExpenseBtn);
    await tester.pumpAndSettle();
    await tester.tap(addExpenseBtn);
    await tester.pumpAndSettle(const Duration(milliseconds: 600));

    expect(find.byType(AddTransactionScreen), findsOneWidget);
    expect(tester.takeException(), isNull);

    final quickChip = find.text('+100 ₺');
    await tester.ensureVisible(quickChip);
    await tester.tap(quickChip);
    await tester.pumpAndSettle();
    expect(find.text('100,00'), findsOneWidget);
    expect(tester.takeException(), isNull);

    Navigator.of(tester.element(find.byType(AddTransactionScreen))).pop();
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
  });
}
