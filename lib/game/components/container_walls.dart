import 'dart:math';

import 'package:flame_forge2d/flame_forge2d.dart';
import 'package:flutter/material.dart';

import '../../core/game_constants.dart';
import '../orb_merge_game.dart';

/// Static glass jar walls, animated danger line, and aim preview renderer.
class ContainerWalls extends BodyComponent<OrbMergeGame> {
  ContainerWalls() : super(priority: -5, renderBody: false);

  double _pulseTime = 0;

  @override
  Body createBody() {
    final bodyDef = BodyDef(type: BodyType.static);
    final body = world.createBody(bodyDef);

    final bottomLeft = Vector2(GameConstants.jarLeft, GameConstants.jarBottom);
    final bottomRight =
        Vector2(GameConstants.jarRight, GameConstants.jarBottom);
    final topLeft = Vector2(GameConstants.jarLeft, GameConstants.jarTop - 1.5);
    final topRight =
        Vector2(GameConstants.jarRight, GameConstants.jarTop - 1.5);

    const wallFriction = 0.25;
    final wallDef = ShapeDef(
      material: SurfaceMaterial(friction: wallFriction, restitution: 0.32),
    );

    // Floor
    body.createShape(Segment(point1: bottomLeft, point2: bottomRight), wallDef);
    // Left wall
    body.createShape(Segment(point1: bottomLeft, point2: topLeft), wallDef);
    // Right wall
    body.createShape(Segment(point1: bottomRight, point2: topRight), wallDef);

    return body;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _pulseTime += dt;
  }

  @override
  void render(Canvas canvas) {
    final jarRect = RRect.fromLTRBAndCorners(
      GameConstants.jarLeft,
      GameConstants.jarTop,
      GameConstants.jarRight,
      GameConstants.jarBottom,
      bottomLeft: const Radius.circular(0.32),
      bottomRight: const Radius.circular(0.32),
    );

    // 1. Frosted dark glass jar interior
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF1A1F38).withValues(alpha: 0.45),
          const Color(0xFF101428).withValues(alpha: 0.78),
        ],
      ).createShader(jarRect.outerRect);
    canvas.drawRRect(jarRect, bgPaint);

    // 2. Subtle vertical glass reflection strip
    final sheenPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.035);
    canvas.drawRect(
      Rect.fromLTRB(
        GameConstants.jarLeft + 0.22,
        GameConstants.jarTop + 0.1,
        GameConstants.jarLeft + 0.55,
        GameConstants.jarBottom - 0.2,
      ),
      sheenPaint,
    );

    // 3. Jar U-shaped neon glass border
    final borderPath = Path()
      ..moveTo(GameConstants.jarLeft, GameConstants.jarTop)
      ..lineTo(GameConstants.jarLeft, GameConstants.jarBottom - 0.3)
      ..quadraticBezierTo(
        GameConstants.jarLeft,
        GameConstants.jarBottom,
        GameConstants.jarLeft + 0.3,
        GameConstants.jarBottom,
      )
      ..lineTo(GameConstants.jarRight - 0.3, GameConstants.jarBottom)
      ..quadraticBezierTo(
        GameConstants.jarRight,
        GameConstants.jarBottom,
        GameConstants.jarRight,
        GameConstants.jarBottom - 0.3,
      )
      ..lineTo(GameConstants.jarRight, GameConstants.jarTop);

    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.085
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF6C8EFF).withValues(alpha: 0.55);
    canvas.drawPath(borderPath, borderPaint);

    // 4. Danger line (dashed, pulses red when orbs approach overflow)
    _drawDangerLine(canvas);

    // 5. Sleek dropper rail at top
    final railPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..strokeWidth = 0.045
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(GameConstants.jarLeft + 0.15, GameConstants.spawnY),
      Offset(GameConstants.jarRight - 0.15, GameConstants.spawnY),
      railPaint,
    );
  }

  void _drawDangerLine(Canvas canvas) {
    final danger = game.dangerProgress;
    final pulse = 0.5 + 0.5 * sin(_pulseTime * (danger > 0 ? 10.0 : 2.5));
    final lineColor = danger > 0
        ? Color.lerp(
            const Color(0xFFFF9F1C),
            const Color(0xFFFF3B5C),
            (0.4 + 0.6 * pulse).clamp(0.0, 1.0),
          )!
        : Colors.white.withValues(alpha: 0.18 + 0.07 * pulse);

    final dashPaint = Paint()
      ..color = lineColor
      ..strokeWidth = danger > 0 ? 0.065 : 0.035
      ..strokeCap = StrokeCap.round;

    const dashLen = 0.24;
    const gapLen = 0.18;
    var x = GameConstants.jarLeft + 0.18;
    final maxX = GameConstants.jarRight - 0.18;
    while (x < maxX) {
      final endX = min(x + dashLen, maxX);
      canvas.drawLine(
        Offset(x, GameConstants.dangerLineY),
        Offset(endX, GameConstants.dangerLineY),
        dashPaint,
      );
      x += dashLen + gapLen;
    }

    // Subtle danger progress bar above danger line when warning is active
    if (danger > 0) {
      final barWidth =
          (GameConstants.jarRight - GameConstants.jarLeft - 0.4) * danger;
      final barPaint = Paint()
        ..color = const Color(0xFFFF3B5C).withValues(alpha: 0.28);
      canvas.drawRect(
        Rect.fromLTWH(
          GameConstants.jarLeft + 0.2,
          GameConstants.dangerLineY - 0.14,
          barWidth,
          0.08,
        ),
        barPaint,
      );
    }
  }
}
