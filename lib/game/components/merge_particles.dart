import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Expanding shockwave ring and sparks spawned when two orbs merge.
class MergeParticles extends PositionComponent {
  MergeParticles({
    required Vector2 position,
    required this.color,
    required this.highlightColor,
    required this.radius,
  }) : super(position: position, priority: 20);

  final Color color;
  final Color highlightColor;
  final double radius;

  double _elapsed = 0;
  static const double _duration = 0.42;

  late final List<_Spark> _sparks = List.generate(12, (i) {
    final angle = (i / 12) * pi * 2 + (i.isEven ? 0.1 : -0.1);
    final speed = radius * (3.0 + (i % 3) * 1.1);
    return _Spark(
      angle: angle,
      speed: speed,
      size: radius * (0.14 + (i % 2) * 0.06),
      isHighlight: i.isEven,
    );
  });

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    if (_elapsed >= _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final eased = Curves.easeOut.transform(t);
    final alpha = (1.0 - t).clamp(0.0, 1.0);

    // Expanding ring
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = (1.0 - t) * radius * 0.16
      ..color = highlightColor.withValues(alpha: alpha * 0.85);
    canvas.drawCircle(Offset.zero, radius * (0.85 + eased * 1.15), ringPaint);

    // Radial sparks
    for (final s in _sparks) {
      final dist = s.speed * eased * 0.45;
      final dx = cos(s.angle) * dist;
      final dy = sin(s.angle) * dist;
      final sparkPaint = Paint()
        ..color = (s.isHighlight ? highlightColor : color)
            .withValues(alpha: alpha);
      canvas.drawCircle(
        Offset(dx, dy),
        s.size * (1.0 - t * 0.6),
        sparkPaint,
      );
    }
  }
}

class _Spark {
  const _Spark({
    required this.angle,
    required this.speed,
    required this.size,
    required this.isHighlight,
  });

  final double angle;
  final double speed;
  final double size;
  final bool isHighlight;
}
