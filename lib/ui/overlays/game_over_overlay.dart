import 'package:flutter/material.dart';

class GameOverOverlay extends StatelessWidget {
  const GameOverOverlay({
    super.key,
    required this.score,
    required this.highScore,
    required this.isNewBest,
    required this.canRevive,
    required this.isRewardedReady,
    required this.onRevive,
    required this.onPlayAgain,
  });

  final int score;
  final int highScore;
  final bool isNewBest;
  final bool canRevive;
  final bool isRewardedReady;
  final VoidCallback onRevive;
  final VoidCallback onPlayAgain;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        color: Colors.black.withValues(alpha: 0.72),
        alignment: Alignment.center,
        child: Container(
        width: 310,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: const Color(0xFF171B33),
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: isNewBest
                ? const Color(0xFFFFB703)
                : Colors.white.withValues(alpha: 0.14),
            width: isNewBest ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.55),
              blurRadius: 28,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isNewBest)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFB703).withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFFB703)),
                ),
                child: const Text(
                  'NEW HIGH SCORE!',
                  style: TextStyle(
                    color: Color(0xFFFFB703),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            const Text(
              'JAR OVERFLOW!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: Colors.white,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              '$score',
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w900,
                color: Color(0xFF00F5D4),
              ),
            ),
            Text(
              'BEST: $highScore',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
            const SizedBox(height: 22),
            if (canRevive) ...[
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isRewardedReady ? onRevive : null,
                  icon: const Icon(Icons.play_circle_filled_rounded),
                  label: Text(
                    isRewardedReady
                        ? 'Revive & Clear Top (Ad)'
                        : 'Loading Rewarded Ad...',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF38B000),
                    disabledBackgroundColor:
                        Colors.white.withValues(alpha: 0.12),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onPlayAgain,
                icon: const Icon(Icons.replay_rounded),
                label: const Text(
                  'Play Again',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF4361EE),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}
