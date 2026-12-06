import 'dart:io';

import 'package:flutter/foundation.dart';

/// Central configuration for physics world, gameplay tuning, ads, and IAP.
class GameConstants {
  GameConstants._();

  // Forge2D World dimensions (in meters)
  static const double worldWidth = 8.4;
  static const double worldHeight = 13.6;

  // Jar bounds inside the world
  static const double jarLeft = -3.75;
  static const double jarRight = 3.75;
  static const double jarBottom = 5.75;
  static const double jarTop = -3.65;
  static const double dangerLineY = -3.0;
  static const double spawnY = -4.55;

  // Gameplay timing
  static const double dropCooldownSeconds = 0.42;
  static const double dangerGraceSeconds = 2.2;
  static const double orbSettleGraceSeconds = 1.15;
  static const double comboWindowSeconds = 1.15;
  static const int maxDropTier = 5; // Only tiers 1..5 spawn at the top
  static const int specialOrbEveryNDrops = 16;
  static const double feverDurationSeconds = 10.0;
  static const double bombBlastRadius = 2.05;

  // Power-up coin costs (or free via Rewarded Ad)
  static const int shakeCostCoins = 30;
  static const int popSmallestCostCoins = 50;
  static const int rewardedCoinsAmount = 60;

  // Interstitial pacing: never show on first game; show every 3rd game over
  static const int interstitialEveryNGames = 3;

  // In-App Purchase Product IDs (configure matching IDs in Play Console & App Store Connect)
  static const String removeAdsProductId = 'orb_merge_remove_ads';

  // Hosted Privacy Policy URL (GitHub Pages)
  static const String privacyPolicyUrl =
      'https://meetk123.github.io/orb_merge_game/';

  // Uses Google official test ads in debug builds to protect your AdMob account,
  // and your live production Ad Unit IDs in release builds.
  static String get bannerAdUnitId {
    if (Platform.isAndroid) {
      return kDebugMode
          ? 'ca-app-pub-3940256099942544/6300978111'
          : 'ca-app-pub-5404544632680501/1934440212';
    }
    return 'ca-app-pub-3940256099942544/2934735716';
  }

  static String get interstitialAdUnitId {
    if (Platform.isAndroid) {
      return kDebugMode
          ? 'ca-app-pub-3940256099942544/1033173712'
          : 'ca-app-pub-5404544632680501/7010847936';
    }
    return 'ca-app-pub-3940256099942544/4411468910';
  }

  static String get rewardedAdUnitId {
    if (Platform.isAndroid) {
      return kDebugMode
          ? 'ca-app-pub-3940256099942544/5224354917'
          : 'ca-app-pub-5404544632680501/3839770019';
    }
    return 'ca-app-pub-3940256099942544/1712485313';
  }
}
