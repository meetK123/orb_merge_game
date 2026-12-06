import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/game_constants.dart';
import '../../services/audio_service.dart';
import '../../services/purchase_service.dart';
import '../../services/storage_service.dart';

/// Dedicated Settings modal for audio, haptics, tutorial, and purchases.
class SettingsOverlay extends StatelessWidget {
  const SettingsOverlay({
    super.key,
    required this.storage,
    required this.audio,
    required this.purchaseService,
    required this.onClose,
    required this.onOpenHowToPlay,
    required this.onOpenShop,
  });

  final StorageService storage;
  final AudioService audio;
  final PurchaseService purchaseService;
  final VoidCallback onClose;
  final VoidCallback onOpenHowToPlay;
  final VoidCallback onOpenShop;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        color: Colors.black.withValues(alpha: 0.76),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF171B33),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF6C8EFF).withValues(alpha: 0.35),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.55),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ListenableBuilder(
            listenable: Listenable.merge([storage, purchaseService]),
            builder: (context, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.settings_rounded,
                          color: Color(0xFF00F5D4)),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'SETTINGS',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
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
                  const SizedBox(height: 14),
                  _SettingSwitchTile(
                    icon: Icons.volume_up_rounded,
                    title: 'Sound Effects',
                    subtitle: 'Pop, merge & combo audio',
                    value: storage.soundEnabled,
                    onChanged: (v) {
                      storage.setSoundEnabled(v);
                      if (v) audio.playClick();
                    },
                  ),
                  const SizedBox(height: 10),
                  _SettingSwitchTile(
                    icon: Icons.vibration_rounded,
                    title: 'Vibration / Haptics',
                    subtitle: 'Tactile feedback on drops & merges',
                    value: storage.hapticsEnabled,
                    onChanged: (v) {
                      storage.setHapticsEnabled(v);
                      if (v) audio.hapticSelection();
                    },
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        audio.playClick();
                        onOpenHowToPlay();
                      },
                      icon: const Icon(Icons.help_outline_rounded),
                      label: const Text('How to Play'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.22),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        audio.playClick();
                        onOpenShop();
                      },
                      icon: const Icon(Icons.storefront_rounded,
                          color: Color(0xFFFFB703)),
                      label: Text(
                        storage.adsRemoved
                            ? 'Shop & Free Coins'
                            : 'Remove Ads & Shop',
                        style: const TextStyle(color: Color(0xFFFFB703)),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color:
                              const Color(0xFFFFB703).withValues(alpha: 0.5),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () async {
                      audio.playClick();
                      final uri = Uri.parse(GameConstants.privacyPolicyUrl);
                      final launched = await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                      if (!launched && context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not open browser. Visit https://meetk123.github.io/orb_merge_game/',
                            ),
                          ),
                        );
                      }
                    },
                    icon: Icon(
                      Icons.privacy_tip_outlined,
                      size: 16,
                      color: Colors.white.withValues(alpha: 0.7),
                    ),
                    label: Text(
                      'Privacy Policy',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.75),
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                  Text(
                    'Orb Merge • v1.0.0',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white.withValues(alpha: 0.45),
                      fontWeight: FontWeight.w600,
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

class _SettingSwitchTile extends StatelessWidget {
  const _SettingSwitchTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF00F5D4), size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeTrackColor: const Color(0xFF00F5D4),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
