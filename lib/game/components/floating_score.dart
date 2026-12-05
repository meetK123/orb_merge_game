import 'package:flame/components.dart';
import 'package:flutter/material.dart';

/// Floating score / combo popup that rises and fades out.
class FloatingScore extends PositionComponent {
  FloatingScore({
    required Vector2 position,
    required this.text,
    required this.color,
    this.isCombo = false,
  }) : super(position: position, priority: 30);

  final String text;
  final Color color;
  final bool isCombo;

  double _elapsed = 0;
  static const double _duration = 0.85;

  @override
  void update(double dt) {
    super.update(dt);
    _elapsed += dt;
    position.y -= dt * (isCombo ? 1.4 : 1.05);
    if (_elapsed >= _duration) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final t = (_elapsed / _duration).clamp(0.0, 1.0);
    final alpha = t < 0.7 ? 1.0 : (1.0 - (t - 0.7) / 0.3).clamp(0.0, 1.0);
    final scale = t < 0.15 ? 0.6 + (t / 0.15) * 0.5 : 1.0;

    canvas.save();
    canvas.scale(scale);

    // Note: world scale is ~45-55px per meter, so we draw at small world font size
    final fontSize = isCombo ? 0.44 : 0.36;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          color: color.withValues(alpha: alpha),
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: alpha * 0.75),
              blurRadius: 0.12,
              offset: const Offset(0, 0.04),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
    canvas.restore();
  }
}
