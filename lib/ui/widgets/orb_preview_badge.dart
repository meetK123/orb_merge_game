import 'package:flutter/material.dart';

import '../../core/orb_tier.dart';
import '../../game/components/orb_body.dart';

/// Renders an [OrbTier] at any UI size, or a mystery silhouette when [isLocked].
class OrbPreviewBadge extends StatelessWidget {
  const OrbPreviewBadge({
    super.key,
    required this.tier,
    this.size = 36,
    this.isLocked = false,
    this.specialType = OrbSpecialType.normal,
  });

  final OrbTier tier;
  final double size;
  final bool isLocked;
  final OrbSpecialType specialType;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _OrbBadgePainter(
          tier,
          isLocked: isLocked,
          specialType: specialType,
        ),
      ),
    );
  }
}

class _OrbBadgePainter extends CustomPainter {
  _OrbBadgePainter(
    this.tier, {
    required this.isLocked,
    required this.specialType,
  });

  final OrbTier tier;
  final bool isLocked;
  final OrbSpecialType specialType;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.shortestSide / 2 * 0.92;
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);

    if (isLocked) {
      final fillPaint = Paint()..color = const Color(0xFF252B4A);
      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.22);
      canvas.drawCircle(Offset.zero, r, fillPaint);
      canvas.drawCircle(Offset.zero, r, borderPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: '?',
          style: TextStyle(
            fontSize: r * 1.05,
            fontWeight: FontWeight.w900,
            color: Colors.white.withValues(alpha: 0.35),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    } else if (specialType != OrbSpecialType.normal) {
      OrbBody.drawSpecialOrbGraphic(canvas, specialType, r);
    } else {
      OrbBody.drawOrbGraphic(canvas, tier, r);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _OrbBadgePainter oldDelegate) =>
      oldDelegate.tier.tier != tier.tier ||
      oldDelegate.isLocked != isLocked ||
      oldDelegate.specialType != specialType;
}
