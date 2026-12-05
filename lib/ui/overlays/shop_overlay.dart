import 'package:flutter/material.dart';

import '../../core/game_constants.dart';
import '../../services/ad_service.dart';
import '../../services/audio_service.dart';
import '../../services/purchase_service.dart';
import '../../services/storage_service.dart';

class ShopOverlay extends StatelessWidget {
  const ShopOverlay({
    super.key,
    required this.storage,
    required this.adService,
    required this.purchaseService,
    required this.audio,
    required this.onClose,
  });

  final StorageService storage;
  final AdService adService;
  final PurchaseService purchaseService;
  final AudioService audio;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        color: Colors.black.withValues(alpha: 0.72),
        alignment: Alignment.center,
        child: Container(
        width: 320,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: const Color(0xFF171B33),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: ListenableBuilder(
          listenable: Listenable.merge([storage, adService, purchaseService]),
          builder: (context, _) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(Icons.storefront_rounded,
                        color: Color(0xFFFFB703)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'SHOP & BOOSTS',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        audio.playClick();
                        onClose();
                      },
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.white70),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Remove Ads Card
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        const Color(0xFFFFB703).withValues(alpha: 0.2),
                        const Color(0xFFFF851B).withValues(alpha: 0.12),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFFB703).withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Remove Forced Ads',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Removes all banner & interstitial ads forever. Rewarded boosts stay optional.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: storage.adsRemoved || purchaseService.isBusy
                              ? null
                              : () async {
                                  audio.playClick();
                                  final started =
                                      await purchaseService.buyRemoveAds();
                                  if (!started && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Store unavailable in offline/debug mode.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFFFFB703),
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            storage.adsRemoved
                                ? 'Owned - Ads Removed!'
                                : 'Unlock (${purchaseService.removeAdsPrice})',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                // Free Coins via Rewarded Ad
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: adService.isRewardedReady
                        ? () async {
                            audio.playClick();
                            await adService.showRewardedAd(
                              onRewardEarned: () {
                                storage.addCoins(
                                  GameConstants.rewardedCoinsAmount,
                                );
                                audio.playPowerUp();
                              },
                            );
                          }
                        : null,
                    icon: const Icon(Icons.monetization_on_rounded),
                    label: Text(
                      adService.isRewardedReady
                          ? '+${GameConstants.rewardedCoinsAmount} Free Coins (Watch Ad)'
                          : 'Ad Loading...',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF38B000),
                      disabledBackgroundColor:
                          Colors.white.withValues(alpha: 0.1),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: purchaseService.isBusy
                      ? null
                      : () async {
                          audio.playClick();
                          await purchaseService.restorePurchases();
                        },
                  child: Text(
                    'Restore Purchases',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
    );
  }
}
