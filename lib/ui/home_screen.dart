import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/orb_tier.dart';
import '../services/ad_service.dart';
import '../services/audio_service.dart';
import '../services/purchase_service.dart';
import '../services/storage_service.dart';
import '../services/update_service.dart';
import 'game_screen.dart';
import 'overlays/how_to_play_overlay.dart';
import 'overlays/settings_overlay.dart';
import 'overlays/shop_overlay.dart';
import 'widgets/evolution_bar.dart';
import 'widgets/orb_preview_badge.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.storage,
    required this.audio,
    required this.adService,
    required this.purchaseService,
  });

  final StorageService storage;
  final AudioService audio;
  final AdService adService;
  final PurchaseService purchaseService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatCtrl;
  bool _showHowToPlay = false;
  bool _showShop = false;
  bool _showSettings = false;
  DateTime? _lastBackPress;

  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
    unawaited(UpdateService.checkForUpdates());
  }
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    super.dispose();
  }

  void _startGame() {
    widget.audio.playClick();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GameScreen(
          storage: widget.storage,
          audio: widget.audio,
          adService: widget.adService,
          purchaseService: widget.purchaseService,
        ),
      ),
    );
  }

  void _handleHomeBack() {
    if (_showSettings) {
      widget.audio.playClick();
      setState(() => _showSettings = false);
      return;
    }
    if (_showHowToPlay) {
      widget.audio.playClick();
      setState(() => _showHowToPlay = false);
      return;
    }
    if (_showShop) {
      widget.audio.playClick();
      setState(() => _showShop = false);
      return;
    }

    final now = DateTime.now();
    if (_lastBackPress == null ||
        now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
      _lastBackPress = now;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit Orb Merge'),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleHomeBack();
      },
      child: Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0C1026),
              Color(0xFF151B3B),
              Color(0xFF090B17),
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 16),
                    // Top stats row
                    ListenableBuilder(
                      listenable: widget.storage,
                      builder: (context, _) {
                        return Row(
                          children: [
                            _StatPill(
                              icon: Icons.emoji_events_rounded,
                              iconColor: const Color(0xFF00F5D4),
                              label: 'BEST ${widget.storage.highScore}',
                            ),
                            const Spacer(),
                            _StatPill(
                              icon: Icons.monetization_on_rounded,
                              iconColor: const Color(0xFFFFB703),
                              label: '${widget.storage.coins}',
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed: () {
                                widget.audio.playClick();
                                setState(() => _showSettings = true);
                              },
                              style: IconButton.styleFrom(
                                backgroundColor:
                                    Colors.white.withValues(alpha: 0.1),
                                foregroundColor: Colors.white,
                              ),
                              icon: const Icon(Icons.settings_rounded),
                            ),
                          ],
                        );
                      },
                    ),
                    const Spacer(),
                    // Animated Hero Orbs
                    AnimatedBuilder(
                      animation: _floatCtrl,
                      builder: (context, _) {
                        final t = Curves.easeInOut.transform(_floatCtrl.value);
                        return SizedBox(
                          height: 130,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Transform.translate(
                                offset: Offset(-74, -10 + 14 * t),
                                child: OrbPreviewBadge(
                                    tier: OrbTier.byTier(5), size: 54),
                              ),
                              Transform.translate(
                                offset: Offset(74, 12 - 14 * t),
                                child: OrbPreviewBadge(
                                    tier: OrbTier.byTier(8), size: 62),
                              ),
                              Transform.translate(
                                offset: Offset(0, -6 * (1 - t)),
                                child: OrbPreviewBadge(
                                    tier: OrbTier.byTier(11), size: 96),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'ORB MERGE',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Merge orbs all the way to the Cosmic Star!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.7),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 22),
                    ListenableBuilder(
                      listenable: widget.storage,
                      builder: (context, _) => EvolutionBar(
                        maxUnlockedTier: widget.storage.maxUnlockedTier,
                      ),
                    ),
                    const Spacer(),
                    // Play CTA
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _startGame,
                        icon: const Icon(Icons.play_arrow_rounded, size: 30),
                        label: const Text(
                          'PLAY NOW',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF00F5D4),
                          foregroundColor: const Color(0xFF0B0E1E),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              widget.audio.playClick();
                              setState(() => _showHowToPlay = true);
                            },
                            icon: const Icon(Icons.help_outline_rounded),
                            label: const Text('How to Play'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              widget.audio.playClick();
                              setState(() => _showShop = true);
                            },
                            icon: const Icon(Icons.storefront_rounded,
                                color: Color(0xFFFFB703)),
                            label: const Text(
                              'Shop',
                              style: TextStyle(color: Color(0xFFFFB703)),
                            ),
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: const Color(0xFFFFB703)
                                    .withValues(alpha: 0.5),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 13),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              if (_showSettings)
                SettingsOverlay(
                  storage: widget.storage,
                  audio: widget.audio,
                  purchaseService: widget.purchaseService,
                  onClose: () => setState(() => _showSettings = false),
                  onOpenHowToPlay: () => setState(() {
                    _showSettings = false;
                    _showHowToPlay = true;
                  }),
                  onOpenShop: () => setState(() {
                    _showSettings = false;
                    _showShop = true;
                  }),
                ),
              if (_showHowToPlay)
                HowToPlayOverlay(
                  onClose: () {
                    widget.audio.playClick();
                    setState(() => _showHowToPlay = false);
                  },
                ),
              if (_showShop)
                ShopOverlay(
                  storage: widget.storage,
                  adService: widget.adService,
                  purchaseService: widget.purchaseService,
                  audio: widget.audio,
                  onClose: () => setState(() => _showShop = false),
                ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.iconColor,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 18),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
