import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:leita_wallet/core/providers/settings_provider.dart';
import 'package:leita_wallet/features/ai_advisor/presentation/ai_advisor_screen.dart';
import 'package:leita_wallet/features/auth/providers/auth_provider.dart';
import 'package:leita_wallet/features/dashboard/presentation/notifications_screen.dart';
import 'package:leita_wallet/features/debts/presentation/debts_screen.dart';
import 'package:leita_wallet/features/settings/presentation/profile_security_screen.dart';
import 'package:leita_wallet/features/subscriptions/presentation/add_subscription_screen.dart';
import 'package:leita_wallet/features/transactions/presentation/add_transaction_screen.dart';
import 'package:leita_wallet/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _DeepQaAuthNotifier extends StateNotifier<UserProfile>
    implements AuthNotifier {
  _DeepQaAuthNotifier()
      : super(const UserProfile(
          name: 'QA Uzman',
          email: 'deepqa@leitawallet.app',
          isLoggedIn: true,
        ));

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

Finder _verticalScroller() => find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle(const Duration(milliseconds: 500));
  expect(tester.takeException(), isNull);
}

Future<void> _scrollDownAndTap(
  WidgetTester tester,
  Finder target, {
  Finder? scrollable,
}) async {
  final scroller = scrollable ?? _verticalScroller().last;
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: scroller,
    maxScrolls: 15,
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle(const Duration(milliseconds: 500));
  expect(tester.takeException(), isNull);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'v1.5 Deep Click-All End-to-End QA across all 5 tabs, modals, bulk SMS import, category budgets & Dark Mode at 360x640dp',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'is_logged_in': true,
        'user_name': 'QA Uzman',
        'user_email': 'deepqa@leitawallet.app',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authProvider.overrideWith((_) => _DeepQaAuthNotifier()),
          ],
          child: const LeitaWalletApp(),
        ),
      );
      await tester.pumpAndSettle(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
      expect(find.byType(NavigationBar), findsOneWidget);

      // ─────────────────────────────────────────────────────
      // 1. DASHBOARD FLOWS
      // ─────────────────────────────────────────────────────
      // Gizle / Göster toggle
      await _tapVisible(tester, find.text('Gizle'));
      expect(find.text('₺ ••••••••'), findsWidgets);
      await _tapVisible(tester, find.text('Göster'));

      // NotificationsScreen -> real state (do NOT call pumpAndSettle because pulsing dot animates)
      final notifBtn = find.byIcon(Icons.notifications_outlined);
      await tester.ensureVisible(notifBtn);
      await tester.pumpAndSettle();
      await tester.tap(notifBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(NotificationsScreen), findsOneWidget);
      expect(find.textContaining('33. taksit'), findsNothing);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(NotificationsScreen))).pop();
      await tester.pumpAndSettle();

      // Sesli / AI -> Toplu SMS / Ekstre Yapıştır flow
      await _tapVisible(tester, find.text('Sesli / AI'));
      await _tapVisible(tester, find.text('Toplu SMS / Ekstre Yapıştır'));
      final bulkField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            (w.decoration?.hintText?.contains('Birden fazla') ?? false),
      );
      expect(bulkField, findsOneWidget);
      await tester.enterText(
        bulkField,
        'Garanti BBVA: *1234 kartınızla MIGROS işyerinden 320,50 TL harcama.\n'
        'Ziraat Bankası: *4321 Bankkart ile SHELL 450,00 TL harcama.',
      );
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Analiz Et'));
      expect(find.textContaining('Seçilenleri İçe Aktar'), findsOneWidget);
      await _tapVisible(tester, find.textContaining('Seçilenleri İçe Aktar'));
      expect(tester.takeException(), isNull);

      // Gider Ekle -> +50 ₺ + +100 ₺ + note -> Save (right under Hero card, visible without scrolling down)
      await _tapVisible(tester, find.text('Gider Ekle'));
      expect(find.byType(AddTransactionScreen), findsOneWidget);
      await _tapVisible(tester, find.text('+50 ₺'));
      await _tapVisible(tester, find.text('+100 ₺'));
      expect(find.text('150,00'), findsOneWidget);
      final noteField = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText ==
                'Not veya market/marka (örn. Migros, Kahve)...',
      );
      await tester.enterText(noteField, 'Migros market');
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Harcamayı Kaydet'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Düzenle limits modal -> close
      await _scrollDownAndTap(tester, find.text('Düzenle'));
      expect(find.text('Günlük Harcama Limiti (₺)'), findsOneWidget);
      Navigator.of(tester.element(find.text('Günlük Harcama Limiti (₺)')))
          .pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Smart insight pill -> AiAdvisorScreen
      await _scrollDownAndTap(tester, find.text('AI'));
      expect(find.byType(AiAdvisorScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(AiAdvisorScreen))).pop();
      await tester.pumpAndSettle();

      // ─────────────────────────────────────────────────────
      // 2. WALLET (CÜZDAN) FLOWS
      // ─────────────────────────────────────────────────────
      await tester.tap(find.text('Cüzdan').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // No FAB overlapping Genel Bakış tab!
      expect(find.byTooltip('Yeni İşlem Ekle'), findsNothing);

      // Add first account via '+ İlk Hesabını Ekle'
      final firstAccBtn = find.text('İlk Hesabını Ekle');
      if (firstAccBtn.evaluate().isNotEmpty) {
        await _tapVisible(tester, firstAccBtn);
        final accNameField = find.byWidgetPredicate(
          (w) => w is TextField && w.decoration?.labelText == 'Hesap Adı',
        );
        final accBalField = find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.labelText == 'Güncel Bakiye (₺)',
        );
        await tester.enterText(accNameField, 'Garanti BBVA');
        await tester.enterText(accBalField, '15000');
        await tester.pumpAndSettle();
        await _tapVisible(tester, find.text('Hesabı Ekle'));
        expect(find.text('Garanti BBVA'), findsWidgets);
      }

      // Scroll to Borçlar ve Taksitler -> tap Yönet (unobstructed!)
      await _scrollDownAndTap(
        tester,
        find.text('Yönet'),
      );
      expect(find.byType(DebtsScreen), findsOneWidget);
      await _tapVisible(tester, find.text('Borçlar').last);
      await _tapVisible(tester, find.text('Alacaklar').last);
      await _tapVisible(tester, find.text('Tümü').last);
      Navigator.of(tester.element(find.byType(DebtsScreen))).pop();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Switch to İşlem Geçmişi -> test simplified filters & FAB
      await tester.tap(find.text('İşlem Geçmişi'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Yeni İşlem Ekle'), findsOneWidget);
      await _tapVisible(tester, find.text('500₺+'));
      await _tapVisible(tester, find.text('500₺+')); // toggle off
      await _tapVisible(tester, find.text('Dürtüsel').first);
      await _tapVisible(tester, find.text('Dürtüsel').first); // toggle off
      await _tapVisible(tester, find.text('Giderler'));
      await _tapVisible(tester, find.text('Tümü').first);
      await _tapVisible(tester, find.byTooltip('Kategori Filtreleri'));
      await _tapVisible(tester, find.byTooltip('Yeni İşlem Ekle'));
      expect(find.byType(AddTransactionScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(AddTransactionScreen))).pop();
      await tester.pumpAndSettle();

      // ─────────────────────────────────────────────────────
      // 3. SUBSCRIPTIONS (ABONELİK) FLOWS
      // ─────────────────────────────────────────────────────
      await tester.tap(find.text('Abonelik').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final firstSubBtn = find.text('İlk Aboneliğini Ekle');
      if (firstSubBtn.evaluate().isNotEmpty) {
        // Verify redundant second button isn't rendered in empty state
        expect(find.text('Yeni Abonelik Ekle'), findsNothing);
        await _tapVisible(tester, firstSubBtn);
        expect(find.byType(AddSubscriptionScreen), findsOneWidget);
        final saveSubBtn = find.text('Aboneliği Kaydet');
        await tester.scrollUntilVisible(
          saveSubBtn,
          240,
          scrollable: _verticalScroller().last,
          maxScrolls: 15,
        );
        await tester.pumpAndSettle();
        await tester.tap(saveSubBtn);
        await tester.pump(const Duration(milliseconds: 1600));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      // ─────────────────────────────────────────────────────
      // 4. ANALYTICS (ANALİZ) FLOWS
      // ─────────────────────────────────────────────────────
      await tester.tap(find.text('Analiz').last);
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Son 3 Ay'));
      await _tapVisible(tester, find.text('Yıllık'));
      await _tapVisible(tester, find.text('Bu Ay'));

      final addFirstBudget = find.text('İlk Limiti Belirle');
      if (addFirstBudget.evaluate().isNotEmpty) {
        await _scrollDownAndTap(
          tester,
          addFirstBudget,
        );
        await _tapVisible(tester, find.text('2.500 ₺'));
        await _tapVisible(tester, find.text('Kaydet'));
      }

      // Rapor Dışa Aktar sheet -> close
      await tester.tap(find.byTooltip('Rapor Dışa Aktar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Navigator.of(
        tester.element(find.byIcon(Icons.picture_as_pdf_outlined).last),
      ).pop();
      await tester.pumpAndSettle();

      // ─────────────────────────────────────────────────────
      // 5. SETTINGS (AYARLAR) & DARK MODE SWEEP
      // ─────────────────────────────────────────────────────
      await tester.tap(find.text('Ayarlar').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Theme sheet -> switch to Dark Mode
      await _scrollDownAndTap(
        tester,
        find.text('Tema'),
      );
      await _tapVisible(tester, find.text('Koyu').last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Traverse all 5 tabs in Dark Mode
      for (final tab in const [
        'Cüzdan',
        'Abonelik',
        'Ana Sayfa',
        'Analiz',
        'Ayarlar',
      ]) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      }

      // Expand Developer Tools -> open Banka SMS Simülatörü -> close
      await _scrollDownAndTap(
        tester,
        find.text('Geliştirici & Tanılama Araçları'),
      );
      await _scrollDownAndTap(
        tester,
        find.text('Banka SMS Simülatörü'),
      );
      expect(tester.takeException(), isNull);
      Navigator.of(tester.element(find.byType(Dialog))).pop();
      await tester.pumpAndSettle();

      // ProfileSecurityScreen -> verify realistic single Android session (no iPhone/MacBook)
      await tester.scrollUntilVisible(
        find.text('QA Uzman'),
        -250,
        scrollable: _verticalScroller().last,
        maxScrolls: 15,
      );
      await _tapVisible(tester, find.text('QA Uzman'));
      expect(find.byType(ProfileSecurityScreen), findsOneWidget);
      await _scrollDownAndTap(
        tester,
        find.text('Giriş & Güvenlik'),
        scrollable: _verticalScroller().first,
      );
      await _scrollDownAndTap(
        tester,
        find.text('Bu Cihaz (Android)'),
        scrollable: _verticalScroller().first,
      );
      expect(find.text('Bu Cihaz (Android)'), findsOneWidget);
      expect(find.text('iPhone 15 Pro'), findsNothing);
      Navigator.of(tester.element(find.byType(ProfileSecurityScreen))).pop();
      await tester.pumpAndSettle();

      // Restore Light Mode cleanly
      final container = ProviderScope.containerOf(
        tester.element(find.byType(NavigationBar)),
      );
      await container
          .read(settingsProvider.notifier)
          .setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
