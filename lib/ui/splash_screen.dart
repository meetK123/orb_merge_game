import 'dart:async';

import 'package:flutter/material.dart';

import '../core/orb_tier.dart';
import '../services/ad_service.dart';
import '../services/audio_service.dart';
import '../services/purchase_service.dart';
import '../services/storage_service.dart';
import 'home_screen.dart';
import 'widgets/orb_preview_badge.dart';

/// Animated splash / loading screen that initializes services smoothly.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  double _progress = 0.1;
  String _statusText = 'Loading physics engine...';

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final storage = StorageService();
    await storage.init();
    if (!mounted) return;
    setState(() {
      _progress = 0.45;
      _statusText = 'Preparing sound & visuals...';
    });

    final audio = AudioService(storage)..init();
    final adService = AdService(storage);
    final purchaseService = PurchaseService(storage);

    await adService.init().timeout(
      const Duration(milliseconds: 1500),
      onTimeout: () {},
    );
    unawaited(purchaseService.init());

    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    setState(() {
      _progress = 0.85;
      _statusText = 'Ready to merge!';
    });

    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    setState(() => _progress = 1.0);

    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 420),
        pageBuilder: (_, _, _) => HomeScreen(
          storage: storage,
          audio: audio,
          adService: adService,
          purchaseService: purchaseService,
        ),
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                final bounce = Curves.easeInOut.transform(_controller.value);
                return SizedBox(
                  height: 110,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Transform.translate(
                        offset: Offset(0, -10 * bounce),
                        child: OrbPreviewBadge(
                            tier: OrbTier.byTier(1), size: 46),
                      ),
                      const SizedBox(width: 12),
                      Transform.translate(
                        offset: Offset(0, 10 * (1 - bounce)),
                        child: OrbPreviewBadge(
                            tier: OrbTier.byTier(11), size: 74),
                      ),
                      const SizedBox(width: 12),
                      Transform.translate(
                        offset: Offset(0, -10 * bounce),
                        child: OrbPreviewBadge(
                            tier: OrbTier.byTier(10), size: 52),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 22),
            const Text(
              'ORB MERGE',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                letterSpacing: 3,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'DROP • BOUNCE • EVOLVE',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 2.5,
                color: const Color(0xFF00F5D4).withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 44),
            SizedBox(
              width: 210,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 7,
                  backgroundColor: Colors.white.withValues(alpha: 0.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    Color(0xFF00F5D4),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _statusText,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.6),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
