import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:orb_merge/core/orb_tier.dart';
import 'package:orb_merge/services/audio_service.dart';
import 'package:orb_merge/services/purchase_service.dart';
import 'package:orb_merge/services/storage_service.dart';
import 'package:orb_merge/ui/overlays/pause_overlay.dart';
import 'package:orb_merge/ui/overlays/settings_overlay.dart';

void main() {
  test('OrbTier progression has 11 strictly increasing radii and scores', () {
    expect(OrbTier.tiers.length, OrbTier.maxTier);
    for (var i = 1; i < OrbTier.tiers.length; i++) {
      expect(
        OrbTier.tiers[i].radius,
        greaterThan(OrbTier.tiers[i - 1].radius),
      );
      expect(
        OrbTier.tiers[i].scoreValue,
        greaterThan(OrbTier.tiers[i - 1].scoreValue),
      );
    }
  });

  test('StorageService persists high score, coins, and adsRemoved', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();

    expect(storage.highScore, 0);
    expect(storage.coins, 60);
    expect(storage.adsRemoved, false);

    final isNew = await storage.updateHighScore(500);
    expect(isNew, true);
    expect(storage.highScore, 500);

    final spent = await storage.spendCoins(30);
    expect(spent, true);
    expect(storage.coins, 30);

    await storage.setAdsRemoved(true);
    expect(storage.adsRemoved, true);

    expect(storage.maxUnlockedTier, 5);
    expect(await storage.unlockTier(6), true);
    expect(storage.maxUnlockedTier, 6);
    expect(await storage.unlockTier(4), false);
    expect(storage.maxUnlockedTier, 6);
  });

  testWidgets('PauseOverlay and SettingsOverlay render cleanly',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = StorageService();
    await storage.init();
    final audio = AudioService(storage);
    final purchase = PurchaseService(storage);

    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            PauseOverlay(
              storage: storage,
              audio: audio,
              onResume: () {},
              onRestart: () {},
              onOpenSettings: () {},
              onOpenShop: () {},
              onHome: () {},
            ),
          ],
        ),
      ),
    );

    expect(find.text('PAUSED'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            SettingsOverlay(
              storage: storage,
              audio: audio,
              purchaseService: purchase,
              onClose: () {},
              onOpenHowToPlay: () {},
              onOpenShop: () {},
            ),
          ],
        ),
      ),
    );

    expect(find.text('SETTINGS'), findsOneWidget);
    expect(find.byType(Switch), findsNWidgets(2));
  });
}
