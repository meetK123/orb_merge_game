import 'dart:math';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../../core/game_constants.dart';
import '../../core/orb_tier.dart';
import '../../services/audio_service.dart';
import '../../services/storage_service.dart';
import 'components/aim_preview_component.dart';
import 'components/container_walls.dart';
import 'components/floating_score.dart';
import 'components/merge_particles.dart';
import 'components/orb_body.dart';

class _MergeRequest {
  _MergeRequest(this.a, this.b);
  final OrbBody a;
  final OrbBody b;
}

/// Core Forge2D physics game for Orb Merge.
class OrbMergeGame extends Forge2DGame with PanDetector {
  OrbMergeGame({
    required this.storage,
    required this.audio,
    required this.onScoreChanged,
    required this.onNextOrbChanged,
    this.onOrbDiscovered,
    this.onFeverChanged,
    required this.onGameOver,
  }) : super(
          gravity: Vector2(0, 18.5),
          metersToPixels: 38.0,
        );

  final StorageService storage;
  final AudioService audio;
  final ValueChanged<int> onScoreChanged;
  final void Function(OrbTier tier, OrbSpecialType special) onNextOrbChanged;
  final ValueChanged<OrbTier>? onOrbDiscovered;
  final void Function(double charge, double feverSeconds)? onFeverChanged;
  final VoidCallback onGameOver;

  final Random _rng = Random();
  final List<_MergeRequest> _mergeQueue = [];
  final List<_MergeRequest> _wildcardQueue = [];
  final List<OrbBody> _bombQueue = [];

  int score = 0;
  int highestTierReached = 5;
  bool isGameOver = false;
  bool isPaused = false;
  bool hasUsedRevive = false;

  late OrbTier currentOrb;
  late OrbTier nextOrb;
  OrbSpecialType currentSpecialType = OrbSpecialType.normal;
  OrbSpecialType nextSpecialType = OrbSpecialType.normal;
  int _dropCount = 0;

  double aimX = 0.0;
  double _dropCooldown = 0.0;
  double _dangerTimer = 0.0;
  double _comboTimer = 0.0;
  int _comboCount = 0;
  double _feverCharge = 0.0;
  double _feverTimeRemaining = 0.0;
  double _timeSinceLastMerge = 0.0;
  double _shakeTime = 0.0;
  double _shakeIntensity = 0.0;

  bool get isFeverActive => _feverTimeRemaining > 0;

  bool get canAimPreview => !isGameOver && !isPaused && _dropCooldown <= 0;

  double get dangerProgress =>
      (_dangerTimer / GameConstants.dangerGraceSeconds).clamp(0.0, 1.0);

  @override
  Color backgroundColor() => Colors.transparent;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (size.x > 0 && size.y > 0) {
      final scaleX = size.x / GameConstants.worldWidth;
      final scaleY = size.y / GameConstants.worldHeight;
      metersToPixels = min(scaleX, scaleY);
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder.anchor = Anchor.center;
    camera.viewfinder.position = Vector2(0, 0.35);

    _rollInitialOrbs();
    await world.add(ContainerWalls());
    await world.add(AimPreviewComponent());
  }

  void _rollInitialOrbs() {
    _dropCount = 0;
    currentOrb = _randomDropOrb();
    currentSpecialType = OrbSpecialType.normal;
    nextOrb = _randomDropOrb();
    nextSpecialType = OrbSpecialType.normal;
    aimX = 0.0;
    onNextOrbChanged(nextOrb, nextSpecialType);
  }

  OrbTier _randomDropOrb() {
    // Weighted toward tiers 1-3 for better early game flow
    final roll = _rng.nextDouble();
    if (roll < 0.34) return OrbTier.byTier(1);
    if (roll < 0.64) return OrbTier.byTier(2);
    if (roll < 0.84) return OrbTier.byTier(3);
    if (roll < 0.94) return OrbTier.byTier(4);
    return OrbTier.byTier(GameConstants.maxDropTier);
  }

  void _clampAimX() {
    final margin = currentOrb.radius + 0.08;
    aimX = aimX.clamp(
      GameConstants.jarLeft + margin,
      GameConstants.jarRight - margin,
    );
  }

  Vector2 _screenToWorld(Vector2 screenPos) {
    return camera.globalToLocal(screenPos);
  }

  @override
  void onPanDown(DragDownInfo info) {
    if (!canAimPreview) return;
    aimX = _screenToWorld(info.eventPosition.widget).x;
    _clampAimX();
  }

  @override
  void onPanStart(DragStartInfo info) {
    if (!canAimPreview) return;
    aimX = _screenToWorld(info.eventPosition.widget).x;
    _clampAimX();
  }

  @override
  void onPanUpdate(DragUpdateInfo info) {
    if (!canAimPreview) return;
    aimX = _screenToWorld(info.eventPosition.widget).x;
    _clampAimX();
  }

  @override
  void onPanEnd(DragEndInfo info) {
    if (!canAimPreview) return;
    _dropCurrentOrb();
  }

  @override
  void onPanCancel() {
    if (!canAimPreview) return;
    _dropCurrentOrb();
  }

  void _dropCurrentOrb() {
    if (_dropCooldown > 0 || isGameOver || isPaused) return;
    _clampAimX();

    final orb = OrbBody(
      tierData: currentOrb,
      initialPosition: Vector2(aimX, GameConstants.spawnY),
      specialType: currentSpecialType,
    );
    world.add(orb);
    audio.playDrop();

    _dropCount++;
    _dropCooldown = GameConstants.dropCooldownSeconds;
    currentOrb = nextOrb;
    currentSpecialType = nextSpecialType;

    // Every N drops, queue a Wildcard or Bomb orb!
    final upcomingDropNumber = _dropCount + 2;
    if (upcomingDropNumber % GameConstants.specialOrbEveryNDrops == 0) {
      final cycle = upcomingDropNumber ~/ GameConstants.specialOrbEveryNDrops;
      nextSpecialType =
          cycle.isOdd ? OrbSpecialType.wildcard : OrbSpecialType.bomb;
      nextOrb = OrbTier.byTier(3); // Medium size for special orbs
    } else {
      nextSpecialType = OrbSpecialType.normal;
      nextOrb = _randomDropOrb();
    }

    _clampAimX();
    onNextOrbChanged(nextOrb, nextSpecialType);
  }

  void queueMerge(OrbBody a, OrbBody b) {
    if (a.isMerging || b.isMerging || isGameOver) return;
    a.isMerging = true;
    b.isMerging = true;
    _mergeQueue.add(_MergeRequest(a, b));
  }

  void queueWildcardMerge(OrbBody a, OrbBody b) {
    if (a.isMerging || b.isMerging || isGameOver) return;
    a.isMerging = true;
    b.isMerging = true;
    _wildcardQueue.add(_MergeRequest(a, b));
  }

  void queueBombDetonation(OrbBody bomb) {
    if (bomb.isMerging || isGameOver) return;
    bomb.isMerging = true;
    _bombQueue.add(bomb);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isPaused || isGameOver) return;

    if (_dropCooldown > 0) {
      _dropCooldown = max(0.0, _dropCooldown - dt);
    }

    if (_comboTimer > 0) {
      _comboTimer -= dt;
      if (_comboTimer <= 0) {
        _comboCount = 0;
      }
    }

    _updateFever(dt);
    _processMerges();
    _processWildcardMerges();
    _processBombDetonations();
    _updateDangerCheck(dt);
    _updateCameraShake(dt);
  }

  void _updateFever(double dt) {
    if (_feverTimeRemaining > 0) {
      _feverTimeRemaining = max(0.0, _feverTimeRemaining - dt);
      onFeverChanged?.call(1.0, _feverTimeRemaining);
      if (_feverTimeRemaining == 0.0) {
        _feverCharge = 0.0;
        onFeverChanged?.call(0.0, 0.0);
      }
      return;
    }

    _timeSinceLastMerge += dt;
    if (_timeSinceLastMerge > 3.5 && _feverCharge > 0) {
      _feverCharge = max(0.0, _feverCharge - dt * 0.06);
      onFeverChanged?.call(_feverCharge, 0.0);
    }
  }

  void _chargeFever(int combo) {
    _timeSinceLastMerge = 0.0;
    if (_feverTimeRemaining > 0) return;
    _feverCharge = min(1.0, _feverCharge + 0.14 + (combo - 1) * 0.06);
    if (_feverCharge >= 1.0) {
      _feverTimeRemaining = GameConstants.feverDurationSeconds;
      audio.playPowerUp();
      _triggerShake(0.12, 0.28);
    }
    onFeverChanged?.call(_feverCharge, _feverTimeRemaining);
  }

  void _processMerges() {
    if (_mergeQueue.isEmpty) return;
    final batch = List<_MergeRequest>.from(_mergeQueue);
    _mergeQueue.clear();

    for (final req in batch) {
      if (!req.a.isMounted || !req.b.isMounted) continue;

      final mid = (req.a.body.position + req.b.body.position) / 2;
      final tier = req.a.tierData.tier;

      req.a.removeFromParent();
      req.b.removeFromParent();

      _comboCount = _comboTimer > 0 ? _comboCount + 1 : 1;
      _comboTimer = GameConstants.comboWindowSeconds;
      _chargeFever(_comboCount);

      if (tier >= OrbTier.maxTier) {
        // Supernova clear when two Cosmic orbs meet!
        final feverMult = isFeverActive ? 2 : 1;
        final bonus =
            OrbTier.byTier(OrbTier.maxTier).scoreValue * 2 * feverMult;
        _addScore(bonus, mid, OrbTier.byTier(OrbTier.maxTier).primaryColor,
            label: 'SUPERNOVA +$bonus');
        world.add(
          MergeParticles(
            position: mid,
            color: OrbTier.byTier(OrbTier.maxTier).primaryColor,
            highlightColor: Colors.white,
            radius: 2.2,
          ),
        );
        audio.playMerge(OrbTier.maxTier, combo: _comboCount);
        _triggerShake(0.18, 0.25);
        storage.addCoins(10);
        continue;
      }

      final nextTier = OrbTier.byTier(tier + 1);
      final clampedX = mid.x.clamp(
        GameConstants.jarLeft + nextTier.radius + 0.04,
        GameConstants.jarRight - nextTier.radius - 0.04,
      );
      final spawnPos = Vector2(clampedX, mid.y);

      world.add(
        OrbBody(
          tierData: nextTier,
          initialPosition: spawnPos,
          fromMerge: true,
        ),
      );
      world.add(
        MergeParticles(
          position: spawnPos,
          color: nextTier.primaryColor,
          highlightColor: nextTier.highlightColor,
          radius: nextTier.radius,
        ),
      );

      final multiplier = (_comboCount >= 2 ? _comboCount : 1) *
          (isFeverActive ? 2 : 1);
      final pts = nextTier.scoreValue * multiplier;
      final label = isFeverActive
          ? '+$pts 2x!'
          : (_comboCount >= 2 ? '+$pts  x$_comboCount!' : '+$pts');
      _addScore(
        pts,
        spawnPos,
        isFeverActive ? const Color(0xFFFFD60A) : nextTier.highlightColor,
        label: label,
        isCombo: _comboCount >= 2 || isFeverActive,
      );

      audio.playMerge(nextTier.tier, combo: _comboCount);
      storage.unlockTier(nextTier.tier);
      if (nextTier.tier > highestTierReached) {
        highestTierReached = nextTier.tier;
        onOrbDiscovered?.call(nextTier);
      }
      if (nextTier.tier >= 6) {
        _triggerShake(0.08 + nextTier.tier * 0.008, 0.16);
      }
      if (nextTier.tier >= 5) {
        storage.addCoins(nextTier.tier - 3);
      }
    }
  }

  void _processWildcardMerges() {
    if (_wildcardQueue.isEmpty) return;
    final batch = List<_MergeRequest>.from(_wildcardQueue);
    _wildcardQueue.clear();

    for (final req in batch) {
      if (!req.a.isMounted || !req.b.isMounted) continue;

      final normalOrb =
          req.a.specialType == OrbSpecialType.wildcard ? req.b : req.a;
      final pos = normalOrb.body.position.clone();
      final tier = normalOrb.tierData.tier;

      req.a.removeFromParent();
      req.b.removeFromParent();

      _comboCount = _comboTimer > 0 ? _comboCount + 1 : 1;
      _comboTimer = GameConstants.comboWindowSeconds;
      _chargeFever(_comboCount);

      if (tier >= OrbTier.maxTier) {
        final bonus =
            OrbTier.byTier(OrbTier.maxTier).scoreValue * (isFeverActive ? 4 : 2);
        _addScore(bonus, pos, const Color(0xFF00F5D4),
            label: 'WILDCARD +$bonus', isCombo: true);
        audio.playMerge(OrbTier.maxTier, combo: _comboCount);
        _triggerShake(0.18, 0.25);
        continue;
      }

      final nextTier = OrbTier.byTier(tier + 1);
      final clampedX = pos.x.clamp(
        GameConstants.jarLeft + nextTier.radius + 0.04,
        GameConstants.jarRight - nextTier.radius - 0.04,
      );
      final spawnPos = Vector2(clampedX, pos.y);

      world.add(
        OrbBody(
          tierData: nextTier,
          initialPosition: spawnPos,
          fromMerge: true,
        ),
      );
      world.add(
        MergeParticles(
          position: spawnPos,
          color: const Color(0xFF00F5D4),
          highlightColor: Colors.white,
          radius: nextTier.radius * 1.15,
        ),
      );

      final pts = nextTier.scoreValue * (isFeverActive ? 2 : 1);
      _addScore(pts, spawnPos, const Color(0xFF00F5D4),
          label: 'WILD +$pts', isCombo: true);
      audio.playMerge(nextTier.tier, combo: _comboCount);
      storage.unlockTier(nextTier.tier);
      if (nextTier.tier > highestTierReached) {
        highestTierReached = nextTier.tier;
        onOrbDiscovered?.call(nextTier);
      }
    }
  }

  void _processBombDetonations() {
    if (_bombQueue.isEmpty) return;
    final batch = List<OrbBody>.from(_bombQueue);
    _bombQueue.clear();

    for (final bomb in batch) {
      if (!bomb.isMounted) continue;
      final center = bomb.body.position.clone();
      bomb.removeFromParent();

      world.add(
        MergeParticles(
          position: center,
          color: const Color(0xFFFF3B5C),
          highlightColor: const Color(0xFFFFD60A),
          radius: GameConstants.bombBlastRadius,
        ),
      );

      var cleared = 0;
      for (final orb in world.children.whereType<OrbBody>().toList()) {
        if (orb.isMerging) continue;
        final delta = orb.body.position - center;
        final dist = delta.length;
        if (dist <= GameConstants.bombBlastRadius) {
          if (orb.tierData.tier <= 4) {
            cleared++;
            world.add(
              MergeParticles(
                position: orb.body.position.clone(),
                color: orb.tierData.primaryColor,
                highlightColor: Colors.white,
                radius: orb.tierData.radius,
              ),
            );
            orb.removeFromParent();
          } else {
            final dir = dist > 0.01 ? delta.normalized() : Vector2(0, -1);
            orb.body.linearVelocity = orb.body.linearVelocity + dir * 8.0;
          }
        }
      }

      final bonus = max(25, cleared * 20) * (isFeverActive ? 2 : 1);
      _addScore(bonus, center, const Color(0xFFFF3B5C),
          label: 'BOOM +$bonus', isCombo: true);
      audio.playPowerUp();
      _triggerShake(0.22, 0.35);
    }
  }

  void _addScore(
    int pts,
    Vector2 pos,
    Color color, {
    required String label,
    bool isCombo = false,
  }) {
    score += pts;
    onScoreChanged(score);
    storage.updateHighScore(score);
    world.add(
      FloatingScore(
        position: pos.clone(),
        text: label,
        color: color,
        isCombo: isCombo,
      ),
    );
  }

  void _updateDangerCheck(double dt) {
    bool anyAbove = false;
    for (final orb in world.children.whereType<OrbBody>()) {
      if (orb.isMerging || orb.age < GameConstants.orbSettleGraceSeconds) {
        continue;
      }
      final topEdge = orb.body.position.y - orb.tierData.radius * 0.5;
      if (topEdge < GameConstants.dangerLineY) {
        anyAbove = true;
        break;
      }
    }

    if (anyAbove) {
      _dangerTimer += dt;
      if (_dangerTimer >= GameConstants.dangerGraceSeconds) {
        _triggerGameOver();
      }
    } else {
      _dangerTimer = max(0.0, _dangerTimer - dt * 2.0);
    }
  }

  void _triggerGameOver() {
    if (isGameOver) return;
    isGameOver = true;
    _dangerTimer = GameConstants.dangerGraceSeconds;
    audio.playGameOver();
    storage.updateHighScore(score);
    storage.incrementGamesPlayed();
    onGameOver();
  }

  void _triggerShake(double intensity, double duration) {
    _shakeIntensity = max(_shakeIntensity, intensity);
    _shakeTime = max(_shakeTime, duration);
  }

  void _updateCameraShake(double dt) {
    if (_shakeTime > 0) {
      _shakeTime -= dt;
      final dx = (_rng.nextDouble() * 2 - 1) * _shakeIntensity;
      final dy = (_rng.nextDouble() * 2 - 1) * _shakeIntensity;
      camera.viewfinder.position = Vector2(dx, 0.35 + dy);
    } else {
      camera.viewfinder.position = Vector2(0, 0.35);
      _shakeIntensity = 0;
    }
  }

  /// Power-Up 1: Shake the jar to unstick orbs and trigger chain merges.
  void shakeJar() {
    if (isGameOver) return;
    for (final orb in world.children.whereType<OrbBody>()) {
      final vx = (_rng.nextDouble() * 2 - 1) * 4.5;
      final vy = -3.8 - _rng.nextDouble() * 2.5;
      orb.body.linearVelocity = orb.body.linearVelocity + Vector2(vx, vy);
    }
    audio.playPowerUp();
    _triggerShake(0.14, 0.35);
  }

  /// Power-Up 2: Pop all Tier 1 & 2 orbs to free up space.
  int popSmallestOrbs() {
    if (isGameOver) return 0;
    final targets = world.children
        .whereType<OrbBody>()
        .where((o) => !o.isMerging && o.tierData.tier <= 2)
        .toList();

    for (final orb in targets) {
      world.add(
        MergeParticles(
          position: orb.body.position.clone(),
          color: orb.tierData.primaryColor,
          highlightColor: orb.tierData.highlightColor,
          radius: orb.tierData.radius,
        ),
      );
      orb.removeFromParent();
    }
    if (targets.isNotEmpty) {
      audio.playPowerUp();
      _triggerShake(0.08, 0.2);
    }
    return targets.length;
  }

  /// Revive: Clears top orbs above y = -0.8 so the player can continue their run.
  void reviveFromGameOver() {
    if (!isGameOver || hasUsedRevive) return;
    hasUsedRevive = true;
    isGameOver = false;
    _dangerTimer = 0;

    final highOrbs = world.children
        .whereType<OrbBody>()
        .where((o) => o.body.position.y < -0.5)
        .toList();

    for (final orb in highOrbs) {
      world.add(
        MergeParticles(
          position: orb.body.position.clone(),
          color: orb.tierData.primaryColor,
          highlightColor: Colors.white,
          radius: orb.tierData.radius,
        ),
      );
      orb.removeFromParent();
    }
    audio.playPowerUp();
    _triggerShake(0.12, 0.3);
  }

  void restartGame() {
    for (final orb in world.children.whereType<OrbBody>().toList()) {
      orb.removeFromParent();
    }
    for (final p in world.children.whereType<MergeParticles>().toList()) {
      p.removeFromParent();
    }
    for (final f in world.children.whereType<FloatingScore>().toList()) {
      f.removeFromParent();
    }

    _mergeQueue.clear();
    _wildcardQueue.clear();
    _bombQueue.clear();
    score = 0;
    highestTierReached = 5;
    isGameOver = false;
    isPaused = false;
    hasUsedRevive = false;
    _dropCooldown = 0;
    _dangerTimer = 0;
    _comboTimer = 0;
    _comboCount = 0;
    _feverCharge = 0.0;
    _feverTimeRemaining = 0.0;
    _timeSinceLastMerge = 0.0;
    onScoreChanged(0);
    onFeverChanged?.call(0.0, 0.0);
    _rollInitialOrbs();
  }
}
