import 'dart:math';

import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../../core/orb_tier.dart';
import '../orb_merge_game.dart';

/// Physics-driven orb component with glossy vector rendering and merge detection.
class OrbBody extends BodyComponent<OrbMergeGame> with ContactCallbacks {
  OrbBody({
    required this.tierData,
    required this.initialPosition,
    this.fromMerge = false,
    this.specialType = OrbSpecialType.normal,
  }) : super(renderBody: false);

  final OrbTier tierData;
  final Vector2 initialPosition;
  final bool fromMerge;
  final OrbSpecialType specialType;

  bool isMerging = false;
  double age = 0;
  double _animTime = 0;
  double _squashTime = 0;
  double _excitedTime = 0;
  late final double _blinkOffset =
      (initialPosition.x.abs() * 1.37 + tierData.tier * 0.73) % 3.5;
  late final double _blinkPeriod = 2.8 + (tierData.tier % 4) * 0.65;
  static const double _animDuration = 0.24;
  static const double _squashDuration = 0.18;

  @override
  Body createBody() {
    final shapeDef = ShapeDef(
      density: 1.0,
      material: SurfaceMaterial(friction: 0.24, restitution: 0.42),
      enableContactEvents: true,
    );
    final bodyDef = BodyDef(
      type: BodyType.dynamic,
      position: initialPosition,
      linearDamping: 0.08,
      angularDamping: 0.30,
      userData: this,
    );
    return world.createBody(bodyDef)
      ..createShape(Circle(radius: tierData.radius), shapeDef);
  }

  @override
  void update(double dt) {
    super.update(dt);
    age += dt;
    if (_animTime < _animDuration) {
      _animTime = (_animTime + dt).clamp(0.0, _animDuration);
    }
    if (_squashTime > 0) {
      _squashTime = max(0.0, _squashTime - dt);
    }
    if (_excitedTime > 0) {
      _excitedTime = max(0.0, _excitedTime - dt);
    }
  }

  @override
  void beginContact(Object other, Contact contact) {
    if (isMerging) return;

    if (specialType == OrbSpecialType.bomb) {
      game.queueBombDetonation(this);
      return;
    }

    // Trigger subtle bounce squash & happy reaction on noticeable impacts
    if (body.linearVelocity.length > 2.4) {
      _squashTime = _squashDuration;
      _excitedTime = 0.42;
    }

    if (other is OrbBody && !other.isMerging) {
      if (other.specialType == OrbSpecialType.bomb) return;

      if (specialType == OrbSpecialType.wildcard ||
          other.specialType == OrbSpecialType.wildcard) {
        game.queueWildcardMerge(this, other);
        return;
      }

      if (other.tierData.tier == tierData.tier) {
        game.queueMerge(this, other);
      }
    }
  }

  double get _currentScale {
    if (!fromMerge || _animTime >= _animDuration) return 1.0;
    final t = _animTime / _animDuration;
    // Elastic overshoot curve: 0.38 -> 1.14 -> 1.0
    if (t < 0.65) {
      final p = t / 0.65;
      return 0.38 + (1.14 - 0.38) * Curves.easeOut.transform(p);
    }
    final p = (t - 0.65) / 0.35;
    return 1.14 - 0.14 * Curves.easeInOut.transform(p);
  }

  bool get _isBlinking {
    final cycle = (age + _blinkOffset) % _blinkPeriod;
    return cycle < 0.14;
  }

  @override
  void render(Canvas canvas) {
    final scale = _currentScale;
    var sx = scale;
    var sy = scale;

    if (_squashTime > 0) {
      final p = _squashTime / _squashDuration;
      final squash = sin(p * pi) * 0.11;
      sx *= 1.0 + squash;
      sy *= 1.0 - squash * 0.85;
    }

    if (sx != 1.0 || sy != 1.0) {
      canvas.save();
      canvas.scale(sx, sy);
    }

    if (specialType == OrbSpecialType.normal) {
      drawOrbGraphic(
        canvas,
        tierData,
        tierData.radius,
        isBlinking: _isBlinking,
        isExcited: _excitedTime > 0 || fromMerge && age < 0.55,
        pulsePhase: age,
      );
    } else {
      drawSpecialOrbGraphic(canvas, specialType, tierData.radius, pulsePhase: age);
    }

    if (sx != 1.0 || sy != 1.0) {
      canvas.restore();
    }
  }

  /// Renders Wildcard (rainbow + star) or Bomb (crimson core + fuse spark).
  static void drawSpecialOrbGraphic(
    Canvas canvas,
    OrbSpecialType specialType,
    double r, {
    double pulsePhase = 0.0,
  }) {
    if (specialType == OrbSpecialType.wildcard) {
      // Rainbow sweep glow
      final glowPaint = Paint()
        ..color = const Color(0xFF00F5D4).withValues(alpha: 0.35)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.32);
      canvas.drawCircle(Offset.zero, r * 1.08, glowPaint);

      final sweepPaint = Paint()
        ..shader = SweepGradient(
          transform: GradientRotation(pulsePhase * 1.8),
          colors: const [
            Color(0xFFFF4D6D),
            Color(0xFFFFB703),
            Color(0xFF00F5D4),
            Color(0xFF4361EE),
            Color(0xFFF15BB5),
            Color(0xFFFF4D6D),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
      canvas.drawCircle(Offset.zero, r, sweepPaint);

      final rimPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(0.03, r * 0.08)
        ..color = Colors.white.withValues(alpha: 0.75);
      canvas.drawCircle(Offset.zero, r - rimPaint.strokeWidth * 0.5, rimPaint);

      // Center white star
      canvas.save();
      canvas.rotate(pulsePhase * 1.2);
      final starPaint = Paint()..color = Colors.white;
      final path = Path();
      final s = r * 0.48;
      for (var i = 0; i < 8; i++) {
        final angle = i * pi / 4;
        final rad = i.isEven ? s : s * 0.42;
        final x = cos(angle) * rad;
        final y = sin(angle) * rad;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      canvas.drawPath(path, starPaint);
      canvas.restore();
      return;
    }

    // Bomb orb
    final pulse = 0.5 + 0.5 * sin(pulsePhase * 8.0);
    final glowPaint = Paint()
      ..color = const Color(0xFFFF3B5C).withValues(alpha: 0.32 + 0.2 * pulse)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.32);
    canvas.drawCircle(Offset.zero, r * 1.08, glowPaint);

    final bodyPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        radius: 0.95,
        colors: [
          Color(0xFF5C2434),
          Color(0xFF2B1321),
          Color(0xFF140910),
        ],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, bodyPaint);

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.03, r * 0.07)
      ..color = const Color(0xFFFF3B5C).withValues(alpha: 0.85);
    canvas.drawCircle(Offset.zero, r - rimPaint.strokeWidth * 0.5, rimPaint);

    // Inner danger core + pulsing fuse spark
    final corePaint = Paint()
      ..color = Color.lerp(
        const Color(0xFFFF3B5C),
        const Color(0xFFFF851B),
        pulse,
      )!;
    canvas.drawCircle(Offset.zero, r * (0.34 + 0.05 * pulse), corePaint);
    final sparkPaint = Paint()..color = const Color(0xFFFFD60A);
    canvas.drawCircle(
      Offset(r * 0.38, -r * 0.38),
      r * (0.15 + 0.06 * pulse),
      sparkPaint,
    );
  }

  /// Shared procedural renderer used both in-world and in UI preview badges.
  static void drawOrbGraphic(
    Canvas canvas,
    OrbTier tier,
    double r, {
    bool isBlinking = false,
    bool isExcited = false,
    double pulsePhase = 0.0,
  }) {
    // 1. Subtle outer glow for higher tiers
    if (tier.tier >= 7) {
      final glowPaint = Paint()
        ..color = tier.primaryColor.withValues(alpha: 0.28)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.28);
      canvas.drawCircle(Offset.zero, r * 1.05, glowPaint);
    }

    // 2. Main 3D radial gradient sphere
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.32, -0.35),
        radius: 0.95,
        colors: [
          tier.highlightColor,
          tier.primaryColor,
          tier.shadowColor,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    canvas.drawCircle(Offset.zero, r, bodyPaint);

    // 3. Crisp rim stroke
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.025, r * 0.045)
      ..color = Colors.white.withValues(alpha: 0.32);
    canvas.drawCircle(Offset.zero, r - rimPaint.strokeWidth * 0.5, rimPaint);

    // 4. Glossy top-left specular highlight
    canvas.save();
    canvas.translate(-r * 0.32, -r * 0.34);
    canvas.rotate(-0.55);
    final specPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: r * 0.46,
        height: r * 0.24,
      ),
      specPaint,
    );
    canvas.restore();

    // 5. Cute expressive face
    _drawFace(
      canvas,
      tier,
      r,
      isBlinking: isBlinking,
      isExcited: isExcited,
      pulsePhase: pulsePhase,
    );
  }

  static void _drawFace(
    Canvas canvas,
    OrbTier tier,
    double r, {
    bool isBlinking = false,
    bool isExcited = false,
    double pulsePhase = 0.0,
  }) {
    final eyeY = -r * 0.06;
    final eyeX = r * 0.27;
    final eyeR = r * 0.095;

    final darkPaint = Paint()
      ..color = const Color(0xFF1A1625)
      ..style = PaintingStyle.fill;

    final linePaint = Paint()
      ..color = const Color(0xFF1A1625)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(0.025, r * 0.065)
      ..strokeCap = StrokeCap.round;

    if (isBlinking) {
      // Closed happy blink arcs
      canvas.drawArc(
        Rect.fromCircle(center: Offset(-eyeX, eyeY), radius: eyeR * 1.15),
        0.15,
        pi - 0.3,
        false,
        linePaint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: Offset(eyeX, eyeY), radius: eyeR * 1.15),
        0.15,
        pi - 0.3,
        false,
        linePaint,
      );
    } else {
      switch (tier.eyeStyle) {
        case OrbEyeStyle.dot:
          canvas.drawCircle(Offset(-eyeX, eyeY), eyeR, darkPaint);
          canvas.drawCircle(Offset(eyeX, eyeY), eyeR, darkPaint);
          _drawEyeGlint(canvas, -eyeX, eyeY, eyeR);
          _drawEyeGlint(canvas, eyeX, eyeY, eyeR);
        case OrbEyeStyle.happy:
          canvas.drawArc(
            Rect.fromCircle(
                center: Offset(-eyeX, eyeY + eyeR * 0.3), radius: eyeR * 1.15),
            pi * 1.1,
            pi * 0.8,
            false,
            linePaint,
          );
          canvas.drawArc(
            Rect.fromCircle(
                center: Offset(eyeX, eyeY + eyeR * 0.3), radius: eyeR * 1.15),
            pi * 1.1,
            pi * 0.8,
            false,
            linePaint,
          );
        case OrbEyeStyle.wink:
          canvas.drawCircle(Offset(-eyeX, eyeY), eyeR, darkPaint);
          _drawEyeGlint(canvas, -eyeX, eyeY, eyeR);
          canvas.drawArc(
            Rect.fromCircle(
                center: Offset(eyeX, eyeY + eyeR * 0.3), radius: eyeR * 1.15),
            pi * 1.1,
            pi * 0.8,
            false,
            linePaint,
          );
        case OrbEyeStyle.sparkle:
        case OrbEyeStyle.crown:
          canvas.drawCircle(Offset(-eyeX, eyeY), eyeR * 1.1, darkPaint);
          canvas.drawCircle(Offset(eyeX, eyeY), eyeR * 1.1, darkPaint);
          _drawEyeGlint(canvas, -eyeX, eyeY, eyeR * 1.1);
          _drawEyeGlint(canvas, eyeX, eyeY, eyeR * 1.1);
      }
    }

    // Rosy cheeks (brighter when excited/bouncing)
    final cheekPaint = Paint()
      ..color = const Color(0xFFFF4D6D).withValues(alpha: isExcited ? 0.48 : 0.28);
    canvas.drawCircle(Offset(-eyeX * 1.35, r * 0.14), r * 0.11, cheekPaint);
    canvas.drawCircle(Offset(eyeX * 1.35, r * 0.14), r * 0.11, cheekPaint);

    // Smile (open happy "D" smile when excited, classic smile at rest)
    if (isExcited) {
      final mouthRect = Rect.fromCenter(
        center: Offset(0, r * 0.15),
        width: r * 0.34,
        height: r * 0.26,
      );
      canvas.drawArc(mouthRect, 0, pi, true, darkPaint);
    } else {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(0, r * 0.14),
          width: r * 0.32,
          height: r * 0.22,
        ),
        0.15,
        pi - 0.3,
        false,
        linePaint,
      );
    }

    // Crown / star emblem on top tiers (subtle pulse)
    if (tier.eyeStyle == OrbEyeStyle.crown) {
      final starScale = 1.0 + 0.08 * sin(pulsePhase * 4.0);
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.92);
      final path = Path();
      final cy = -r * 0.48;
      final s = r * 0.16 * starScale;
      path.moveTo(0, cy - s);
      path.lineTo(s * 0.35, cy - s * 0.3);
      path.lineTo(s, cy);
      path.lineTo(s * 0.35, cy + s * 0.3);
      path.lineTo(0, cy + s);
      path.lineTo(-s * 0.35, cy + s * 0.3);
      path.lineTo(-s, cy);
      path.lineTo(-s * 0.35, cy - s * 0.3);
      path.close();
      canvas.drawPath(path, starPaint);
    }
  }

  static void _drawEyeGlint(Canvas canvas, double x, double y, double r) {
    final glintPaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(x - r * 0.28, y - r * 0.28), r * 0.34, glintPaint);
  }
}
