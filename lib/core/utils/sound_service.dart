import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fintech Audio-Tactile ses efektleri (C-Majör armonik aile).
enum UiSound {
  tap('tap', 0.42),
  tab('tab', 0.45),
  income('income', 0.78),
  expense('expense', 0.70),
  transfer('transfer', 0.74),
  success('success', 0.70),
  unlock('unlock', 0.72),
  voiceStart('voice_start', 0.62),
  warning('warning', 0.56),
  delete('delete', 0.58);

  final String key;
  final double defaultVolume;

  const UiSound(this.key, this.defaultVolume);
}

/// Yerel Android SoundPool motoru üzerinden düşük gecikmeli UI sesleri çalar.
/// Telefon sessiz/titreşimdeyse veya kullanıcı kapattıysa hiçbir ses oynatmaz.
class AppSoundService {
  AppSoundService._();
  static final AppSoundService instance = AppSoundService._();

  static const String prefsKey = 'ui_sounds_enabled';
  static const MethodChannel _channel =
      MethodChannel('com.leitawallet/native_bridge');

  bool _enabled = true;
  bool get isEnabled => _enabled;

  void setCachedEnabled(bool enabled) {
    _enabled = enabled;
  }

  Future<bool> loadEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(prefsKey) ?? true;
    } catch (_) {
      _enabled = true;
    }
    return _enabled;
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefsKey, enabled);
    } catch (_) {}
  }

  Future<void> play(UiSound sound, {double? volume}) async {
    if (!_enabled) return;
    final resolvedVolume = (volume ?? sound.defaultVolume).clamp(0.0, 1.0);
    try {
      await _channel.invokeMethod('playUiSound', {
        'effect': sound.key,
        'volume': resolvedVolume,
      });
    } catch (_) {
      // Widget/unit testlerinde veya platform desteği olmadığında sessiz geç.
    }
  }
}
