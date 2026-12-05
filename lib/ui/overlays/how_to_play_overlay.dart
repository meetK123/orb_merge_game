import 'package:flutter/material.dart';

import '../../core/orb_tier.dart';
import '../widgets/orb_preview_badge.dart';

class HowToPlayOverlay extends StatelessWidget {
  const HowToPlayOverlay({
    super.key,
    required this.onClose,
  });

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: Container(
        color: Colors.black.withValues(alpha: 0.78),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: const Color(0xFF171B33),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: const Color(0xFF6C8EFF).withValues(alpha: 0.4),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.6),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'HOW TO PLAY',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              _StepCard(
                step: '1',
                title: 'Aim & Drop',
                description:
                    'Drag left or right to aim the orb at the top rail, then release (or tap) to drop it into the jar.',
                trailing: OrbPreviewBadge(tier: OrbTier.byTier(2), size: 34),
              ),
              const SizedBox(height: 12),
              _StepCard(
                step: '2',
                title: 'Merge Matching Orbs',
                description:
                    'When two identical orbs touch, they merge into the next tier! Chain merges quickly for COMBO multipliers.',
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OrbPreviewBadge(tier: OrbTier.byTier(1), size: 22),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3),
                      child: Icon(Icons.add, size: 14, color: Colors.white54),
                    ),
                    OrbPreviewBadge(tier: OrbTier.byTier(1), size: 22),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 3),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: Color(0xFF00F5D4),
                      ),
                    ),
                    OrbPreviewBadge(tier: OrbTier.byTier(2), size: 28),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const _StepCard(
                step: '3',
                title: 'Don\'t Cross the Red Line',
                description:
                    'If orbs pile above the dashed warning line for too long, the jar overflows! Use Shake Jar or Pop Small to save your run.',
                trailing: Icon(
                  Icons.warning_amber_rounded,
                  color: Color(0xFFFF3B5C),
                  size: 30,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: onClose,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF00F5D4),
                    foregroundColor: const Color(0xFF0B0E1E),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'GOT IT, LET\'S PLAY!',
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      letterSpacing: 0.6,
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

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.step,
    required this.title,
    required this.description,
    required this.trailing,
  });

  final String step;
  final String title;
  final String description;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFF4361EE),
            ),
            child: Text(
              step,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.72),
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          trailing,
        ],
      ),
    );
  }
}
