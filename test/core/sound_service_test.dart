import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/core/utils/sound_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AppSoundService', () {
    test('defines all 10 unique C-Major fintech UI sounds with safe volumes', () {
      expect(UiSound.values.length, 10);
      final keys = UiSound.values.map((s) => s.key).toSet();
      expect(keys.length, 10);
      for (final s in UiSound.values) {
        expect(s.defaultVolume, inInclusiveRange(0.1, 1.0));
      }
    });

    test('persists sound effects preference in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      final service = AppSoundService.instance;

      expect(await service.loadEnabled(), isTrue);
      await service.setEnabled(false);
      expect(service.isEnabled, isFalse);
      expect(await service.loadEnabled(), isFalse);

      await service.setEnabled(true);
      expect(service.isEnabled, isTrue);
      expect(await service.loadEnabled(), isTrue);
    });

    test('play completes safely without platform channel exceptions', () async {
      SharedPreferences.setMockInitialValues({AppSoundService.prefsKey: true});
      await AppSoundService.instance.loadEnabled();
      await expectLater(AppSoundService.instance.play(UiSound.income), completes);
      await expectLater(AppSoundService.instance.play(UiSound.transfer), completes);
    });
  });
}
