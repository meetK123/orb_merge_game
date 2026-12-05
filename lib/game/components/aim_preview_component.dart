import 'package:flame/components.dart';
import 'package:flutter/material.dart';

import '../../core/game_constants.dart';
import '../../core/orb_tier.dart';
import '../orb_merge_game.dart';
import 'orb_body.dart';

/// Renders the current orb poised on the dropper rail, glowing ring, and aim guide.
class AimPreviewComponent extends PositionComponent
    with HasGameReference<OrbMergeGame> {
  AimPreviewComponent() : super(priority: 15);

  @override
  void render(Canvas canvas) {
    if (!game.canAimPreview) return;

    final orb = game.currentOrb;
    final special = game.currentSpecialType;
    final aimX = game.aimX;

    final guideColor = special == OrbSpecialType.bomb
        ? const Color(0xFFFF3B5C)
        : (special == OrbSpecialType.wildcard
              ? const Color(0xFF00F5D4)
              : orb.highlightColor);

    // Dotted vertical aim guide down into the jar
    final guidePaint = Paint()..color = guideColor.withValues(alpha: 0.45);
    var y = GameConstants.spawnY + orb.radius + 0.18;
    while (y < GameConstants.jarBottom - 0.2) {
      canvas.drawCircle(Offset(aimX, y), 0.04, guidePaint);
      y += 0.34;
    }

    // Glowing dropper halo ring around the ready orb
    final haloPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.05
      ..color = guideColor.withValues(alpha: 0.65);
    canvas.drawCircle(
      Offset(aimX, GameConstants.spawnY),
      orb.radius + 0.11,
      haloPaint,
    );

    // Ready-to-drop orb
    canvas.save();
    canvas.translate(aimX, GameConstants.spawnY);
    if (special == OrbSpecialType.normal) {
      OrbBody.drawOrbGraphic(canvas, orb, orb.radius);
    } else {
      OrbBody.drawSpecialOrbGraphic(canvas, special, orb.radius);
    }
    canvas.restore();
  }
}
