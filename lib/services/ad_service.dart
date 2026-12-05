import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/game_constants.dart';
import 'storage_service.dart';

/// Manages AdMob initialization, preloading, and display for Android & iOS.
class AdService extends ChangeNotifier {
  AdService(this._storage);

  final StorageService _storage;

  bool _initialized = false;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  bool _isLoadingInterstitial = false;
  bool _isLoadingRewarded = false;

  bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  bool get isRewardedReady => _rewardedAd != null;

  Future<void> init() async {
    if (_initialized || !isSupportedPlatform) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      if (!_storage.adsRemoved) {
        _loadInterstitial();
      }
      _loadRewarded();
    } catch (e) {
      debugPrint('AdService init skipped: $e');
    }
  }

  void _loadInterstitial() {
    if (!isSupportedPlatform || _storage.adsRemoved || _isLoadingInterstitial) {
      return;
    }
    _isLoadingInterstitial = true;
    InterstitialAd.load(
      adUnitId: GameConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isLoadingInterstitial = false;
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isLoadingInterstitial = false;
          debugPrint('Interstitial load failed: ${error.message}');
        },
      ),
    );
  }

  void _loadRewarded() {
    if (!isSupportedPlatform || _isLoadingRewarded) return;
    _isLoadingRewarded = true;
    RewardedAd.load(
      adUnitId: GameConstants.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoadingRewarded = false;
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          _rewardedAd = null;
          _isLoadingRewarded = false;
          notifyListeners();
          debugPrint('Rewarded load failed: ${error.message}');
        },
      ),
    );
  }

  /// Shows an interstitial ad only if ads are enabled and cooldown criteria match.
  Future<void> maybeShowInterstitial(int gamesPlayed) async {
    if (_storage.adsRemoved || !isSupportedPlatform) return;
    if (gamesPlayed <= 1 ||
        gamesPlayed % GameConstants.interstitialEveryNGames != 0) {
      return;
    }

    final ad = _interstitialAd;
    if (ad == null) {
      _loadInterstitial();
      return;
    }

    _interstitialAd = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadInterstitial();
      },
    );
    await ad.show();
  }

  /// Shows a rewarded video ad and invokes [onRewardEarned] when completed.
  /// Returns true if the ad was shown, false if not ready yet.
  Future<bool> showRewardedAd({required VoidCallback onRewardEarned}) async {
    if (!isSupportedPlatform) return false;
    final ad = _rewardedAd;
    if (ad == null) {
      _loadRewarded();
      return false;
    }

    _rewardedAd = null;
    notifyListeners();

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _loadRewarded();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        _loadRewarded();
      },
    );

    await ad.show(
      onUserEarnedReward: (ad, reward) {
        onRewardEarned();
      },
    );
    return true;
  }

  @override
  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    super.dispose();
  }
}

/// Reusable adaptive-height banner ad slot that collapses cleanly when ads are removed.
class BannerAdSlot extends StatefulWidget {
  const BannerAdSlot({
    super.key,
    required this.storage,
    required this.adService,
  });

  final StorageService storage;
  final AdService adService;

  @override
  State<BannerAdSlot> createState() => _BannerAdSlotState();
}

class _BannerAdSlotState extends State<BannerAdSlot> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    widget.storage.addListener(_onStorageChanged);
    _loadBannerIfNeeded();
  }

  void _onStorageChanged() {
    if (widget.storage.adsRemoved && _bannerAd != null) {
      _bannerAd?.dispose();
      _bannerAd = null;
      if (mounted) setState(() => _isLoaded = false);
    }
  }

  void _loadBannerIfNeeded() {
    if (widget.storage.adsRemoved || !widget.adService.isSupportedPlatform) {
      return;
    }
    _bannerAd = BannerAd(
      adUnitId: GameConstants.bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _bannerAd = null;
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    widget.storage.removeListener(_onStorageChanged);
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.storage.adsRemoved || !_isLoaded || _bannerAd == null) {
      return const SizedBox(height: 8);
    }
    return SafeArea(
      top: false,
      child: SizedBox(
        width: _bannerAd!.size.width.toDouble(),
        height: _bannerAd!.size.height.toDouble(),
        child: AdWidget(ad: _bannerAd!),
      ),
    );
  }
}
