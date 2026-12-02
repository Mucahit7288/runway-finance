import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:leita_wallet/features/subscriptions/data/subscription_brand_catalog.dart';

void main() {
  group('SubscriptionBrandCatalog', () {
    test('resolves vibrant brand colors and icons for popular services', () {
      final yt = resolveSubscriptionStyle(name: 'YouTube Premium');
      expect(yt.color, const Color(0xFFFF0000));
      expect(yt.icon, Icons.play_circle_filled);

      final sp = resolveSubscriptionStyle(name: 'Spotify Aile');
      expect(sp.color, const Color(0xFF1DB954));
      expect(sp.icon, Icons.graphic_eq);

      final claude = resolveSubscriptionStyle(name: 'Claude Pro');
      expect(claude.color, const Color(0xFFD97757));

      final vodafone = resolveSubscriptionStyle(name: 'Vodafone Red');
      expect(vodafone.color, const Color(0xFFE60000));
    });

    test('honors explicit custom iconKey and colorHex overrides', () {
      final custom = resolveSubscriptionStyle(
        name: 'Özel Üyelik',
        iconKey: 'fitness',
        colorHex: '#8B5CF6',
      );
      expect(custom.icon, kSubscriptionIconOptions['fitness']);
      expect(custom.color, const Color(0xFF8B5CF6));
      expect(custom.iconKey, 'fitness');
      expect(custom.colorHex, '#8B5CF6');
    });
  });
}
