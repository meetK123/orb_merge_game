import 'package:flame/game.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../core/game_constants.dart';
import '../core/orb_tier.dart';
import '../game/orb_merge_game.dart';
import '../services/ad_service.dart';
import '../services/audio_service.dart';
import '../services/purchase_service.dart';
import '../services/storage_service.dart';
import 'overlays/game_over_overlay.dart';
import 'overlays/how_to_play_overlay.dart';
import 'overlays/pause_overlay.dart';
import 'overlays/settings_overlay.dart';
import 'overlays/shop_overlay.dart';
import 'widgets/evolution_bar.dart';
import 'widgets/orb_preview_badge.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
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
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final OrbMergeGame _game;

  int _score = 0;
  int _bestBeforeRun = 0;
  OrbTier _nextOrb = OrbTier.byTier(1);
  OrbSpecialType _nextSpecialType = OrbSpecialType.normal;
  OrbTier? _discoveredOrb;
  final ValueNotifier<(double, double)> _feverNotifier = ValueNotifier((
    0.0,
    0.0,
  ));
  bool _showPause = false;
  bool _showShop = false;
  bool _showSettings = false;
  bool _showGameOver = false;
  bool _showHowToPlay = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bestBeforeRun = widget.storage.highScore;
    _showHowToPlay = !widget.storage.hasSeenTutorial;
    _game = OrbMergeGame(
      storage: widget.storage,
      audio: widget.audio,
      onScoreChanged: (s) {
        _safeSetState(() => _score = s);
      },
      onNextOrbChanged: (tier, special) {
        _safeSetState(() {
          _nextOrb = tier;
          _nextSpecialType = special;
        });
      },
      onOrbDiscovered: _showDiscoveryBanner,
      onFeverChanged: (charge, seconds) {
        if (!mounted) return;
        if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _feverNotifier.value = (charge, seconds);
          });
        } else {
          _feverNotifier.value = (charge, seconds);
        }
      },
      onGameOver: _handleGameOver,
    )..isPaused = _showHowToPlay;
  }

  void _safeSetState(VoidCallback fn) {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase != SchedulerPhase.idle) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(fn);
      });
    } else {
      setState(fn);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_showGameOver) {
      _pauseGame();
    }
  }

  void _handleGameOver() {
    _safeSetState(() => _showGameOver = true);
    widget.adService.maybeShowInterstitial(widget.storage.gamesPlayed);
  }

  void _pauseGame() {
    _game.isPaused = true;
    setState(() => _showPause = true);
  }

  void _resumeGame() {
    _game.isPaused = false;
    setState(() {
      _showPause = false;
      _showShop = false;
    });
  }

  void _restartRun() {
    _bestBeforeRun = widget.storage.highScore;
    _game.restartGame();
    setState(() {
      _score = 0;
      _showPause = false;
      _showGameOver = false;
    });
  }

  Future<void> _useShakePowerUp() async {
    if (_game.isGameOver || _game.isPaused) return;
    widget.audio.playClick();

    if (await widget.storage.spendCoins(GameConstants.shakeCostCoins)) {
      _game.shakeJar();
      return;
    }

    if (widget.adService.isRewardedReady) {
      await widget.adService.showRewardedAd(
        onRewardEarned: () => _game.shakeJar(),
      );
    } else if (mounted) {
      _showInfo('Need ${GameConstants.shakeCostCoins} coins (or watch an ad).');
    }
  }

  Future<void> _usePopSmallestPowerUp() async {
    if (_game.isGameOver || _game.isPaused) return;
    widget.audio.playClick();

    if (widget.storage.coins >= GameConstants.popSmallestCostCoins) {
      final popped = _game.popSmallestOrbs();
      if (popped > 0) {
        await widget.storage.spendCoins(GameConstants.popSmallestCostCoins);
      } else {
        _showInfo('No small orbs to pop right now!');
      }
      return;
    }

    if (widget.adService.isRewardedReady) {
      await widget.adService.showRewardedAd(
        onRewardEarned: () => _game.popSmallestOrbs(),
      );
    } else if (mounted) {
      _showInfo(
        'Need ${GameConstants.popSmallestCostCoins} coins (or watch an ad).',
      );
    }
  }

  Future<void> _handleRevive() async {
    widget.audio.playClick();
    await widget.adService.showRewardedAd(
      onRewardEarned: () {
        _game.reviveFromGameOver();
        if (mounted) {
          setState(() => _showGameOver = false);
        }
      },
    );
  }

  void _showInfo(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  void dispose() {
    _feverNotifier.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _showDiscoveryBanner(OrbTier tier) {
    _safeSetState(() => _discoveredOrb = tier);
    Future<void>.delayed(const Duration(seconds: 2), () {
      if (mounted && _discoveredOrb?.tier == tier.tier) {
        setState(() => _discoveredOrb = null);
      }
    });
  }

  void _handleGameBack() {
    if (_showSettings) {
      widget.audio.playClick();
      _game.isPaused = false;
      setState(() => _showSettings = false);
      return;
    }
    if (_showHowToPlay) {
      widget.audio.playClick();
      widget.storage.markTutorialSeen();
      _game.isPaused = false;
      setState(() => _showHowToPlay = false);
      return;
    }
    if (_showShop) {
      widget.audio.playClick();
      _game.isPaused = false;
      setState(() => _showShop = false);
      return;
    }
    if (_showPause) {
      widget.audio.playClick();
      _resumeGame();
      return;
    }
    if (_showGameOver) {
      Navigator.of(context).pop();
      return;
    }
    widget.audio.playClick();
    _pauseGame();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleGameBack();
      },
      child: Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0C1026), Color(0xFF151B3B), Color(0xFF0A0D1E)],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              Column(
                children: [
                  _buildTopHud(),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: ListenableBuilder(
                      listenable: widget.storage,
                      builder: (context, _) => EvolutionBar(
                        maxUnlockedTier: widget.storage.maxUnlockedTier,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  _buildFeverBar(),
                  const SizedBox(height: 2),
                  Expanded(
                    child: Stack(
                      children: [
                        GameWidget<OrbMergeGame>(game: _game),
                        if (_discoveredOrb != null)
                          Positioned(
                            top: 8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF171B33)
                                      .withValues(alpha: 0.92),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: _discoveredOrb!.highlightColor,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    OrbPreviewBadge(
                                      tier: _discoveredOrb!,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'UNLOCKED: ${_discoveredOrb!.name.toUpperCase()}!',
                                      style: TextStyle(
                                        color: _discoveredOrb!.highlightColor,
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                        letterSpacing: 0.8,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _buildPowerUpBar(),
                  const SizedBox(height: 6),
                  BannerAdSlot(
                    storage: widget.storage,
                    adService: widget.adService,
                  ),
                ],
              ),
              if (_showPause)
                PauseOverlay(
                  storage: widget.storage,
                  audio: widget.audio,
                  onResume: _resumeGame,
                  onRestart: _restartRun,
                  onOpenSettings: () => setState(() {
                    _showPause = false;
                    _showSettings = true;
                  }),
                  onOpenShop: () => setState(() {
                    _showPause = false;
                    _showShop = true;
                  }),
                  onHome: () => Navigator.of(context).pop(),
                ),
              if (_showSettings)
                SettingsOverlay(
                  storage: widget.storage,
                  audio: widget.audio,
                  purchaseService: widget.purchaseService,
                  onClose: () {
                    _game.isPaused = false;
                    setState(() => _showSettings = false);
                  },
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
                    widget.storage.markTutorialSeen();
                    _game.isPaused = false;
                    setState(() => _showHowToPlay = false);
                  },
                ),
              if (_showShop)
                ShopOverlay(
                  storage: widget.storage,
                  adService: widget.adService,
                  purchaseService: widget.purchaseService,
                  audio: widget.audio,
                  onClose: () {
                    _game.isPaused = false;
                    setState(() => _showShop = false);
                  },
                ),
              if (_showGameOver)
                ListenableBuilder(
                  listenable: widget.adService,
                  builder: (context, _) {
                    return GameOverOverlay(
                      score: _score,
                      highScore: widget.storage.highScore,
                      isNewBest: _score > 0 && _score > _bestBeforeRun,
                      canRevive: !_game.hasUsedRevive,
                      isRewardedReady: widget.adService.isRewardedReady,
                      onRevive: _handleRevive,
                      onPlayAgain: () {
                        widget.audio.playClick();
                        _restartRun();
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _buildTopHud() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
      child: Row(
        children: [
          // Score & Best
          Expanded(
            child: ListenableBuilder(
              listenable: widget.storage,
              builder: (context, _) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '$_score',
                        maxLines: 1,
                        softWrap: false,
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1.05,
                        ),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'BEST ${widget.storage.highScore}',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: const Color(0xFF00F5D4).withValues(alpha: 0.85),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // Coins pill (opens shop)
          ListenableBuilder(
            listenable: widget.storage,
            builder: (context, _) {
              return GestureDetector(
                onTap: () {
                  widget.audio.playClick();
                  _game.isPaused = true;
                  setState(() => _showShop = true);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB703).withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFB703).withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.monetization_on_rounded,
                        color: Color(0xFFFFB703),
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${widget.storage.coins}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 10),

          // Next Orb indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'NEXT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(width: 6),
                OrbPreviewBadge(
                  tier: _nextOrb,
                  size: 24,
                  specialType: _nextSpecialType,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),

          // Pause button
          IconButton.filledTonal(
            onPressed: () {
              widget.audio.playClick();
              _pauseGame();
            },
            style: IconButton.styleFrom(
              backgroundColor: Colors.white.withValues(alpha: 0.1),
              foregroundColor: Colors.white,
              minimumSize: const Size(38, 38),
              padding: EdgeInsets.zero,
            ),
            icon: const Icon(Icons.pause_rounded, size: 20),
          ),
        ],
      ),
    );
  }

  Widget _buildFeverBar() {
    return ValueListenableBuilder<(double, double)>(
      valueListenable: _feverNotifier,
      builder: (context, state, _) {
        final charge = state.$1;
        final feverSeconds = state.$2;
        final isFever = feverSeconds > 0;
        final progress = isFever
            ? (feverSeconds / GameConstants.feverDurationSeconds)
                .clamp(0.0, 1.0)
            : charge.clamp(0.0, 1.0);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          child: Row(
            children: [
              Icon(
                isFever
                    ? Icons.local_fire_department_rounded
                    : Icons.bolt_rounded,
                size: 15,
                color:
                    isFever ? const Color(0xFFFFD60A) : const Color(0xFF00F5D4),
              ),
              const SizedBox(width: 5),
              Text(
                isFever
                    ? 'FEVER 2x! ${feverSeconds.toStringAsFixed(1)}s'
                    : 'FEVER',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.9,
                  color: isFever
                      ? const Color(0xFFFFD60A)
                      : Colors.white.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white.withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      isFever
                          ? const Color(0xFFFFD60A)
                          : const Color(0xFFF15BB5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPowerUpBar() {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.storage, widget.adService]),
      builder: (context, _) {
        final canAffordShake =
            widget.storage.coins >= GameConstants.shakeCostCoins;
        final canAffordPop =
            widget.storage.coins >= GameConstants.popSmallestCostCoins;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: BoxDecoration(
            color: const Color(0xFF171E3E),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(22)),
            border: Border(
              top: BorderSide(
                color: const Color(0xFF6C8EFF).withValues(alpha: 0.45),
                width: 1.5,
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 16,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      'POWER-UPS',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                        color: Colors.white.withValues(alpha: 0.55),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Tap a boost when the jar fills up',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.white.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _PowerUpButton(
                        icon: Icons.waves_rounded,
                        label: 'Shake Jar',
                        subtitle: 'Mix & unstick orbs',
                        costText: canAffordShake
                            ? '${GameConstants.shakeCostCoins} coins'
                            : (widget.adService.isRewardedReady
                                  ? 'Free Ad'
                                  : '${GameConstants.shakeCostCoins} coins'),
                        accentColor: const Color(0xFF00B4D8),
                        onTap: _useShakePowerUp,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _PowerUpButton(
                        icon: Icons.auto_fix_high_rounded,
                        label: 'Pop Small',
                        subtitle: 'Clear Tier 1–2 orbs',
                        costText: canAffordPop
                            ? '${GameConstants.popSmallestCostCoins} coins'
                            : (widget.adService.isRewardedReady
                                  ? 'Free Ad'
                                  : '${GameConstants.popSmallestCostCoins} coins'),
                        accentColor: const Color(0xFFF15BB5),
                        onTap: _usePopSmallestPowerUp,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PowerUpButton extends StatelessWidget {
  const _PowerUpButton({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.costText,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final String costText;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: accentColor.withValues(alpha: 0.18),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accentColor.withValues(alpha: 0.55)),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accentColor, size: 20),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: accentColor.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            costText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontWeight: FontWeight.w500,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
