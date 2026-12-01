import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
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

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'LeitaWalleT end-to-end navigation across all 5 tabs renders cleanly without exceptions',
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

    // 5 sekmeyi sırayla gez: Cüzdan, Abonelik, Analiz, Ayarlar, Ana Sayfa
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
  });
}
