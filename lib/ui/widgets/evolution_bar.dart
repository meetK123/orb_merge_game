import 'package:flutter/material.dart';

import '../../core/orb_tier.dart';
import 'orb_preview_badge.dart';

/// Compact horizontal strip showing the 11-tier orb progression.
/// Orbs above [maxUnlockedTier] appear as mystery silhouettes until discovered.
class EvolutionBar extends StatelessWidget {
  const EvolutionBar({
    super.key,
    this.maxUnlockedTier = OrbTier.maxTier,
  });

  final int maxUnlockedTier;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < OrbTier.tiers.length; i++) ...[
              OrbPreviewBadge(
                tier: OrbTier.tiers[i],
                size: 16 + i * 0.9,
                isLocked: OrbTier.tiers[i].tier > maxUnlockedTier,
              ),
              if (i < OrbTier.tiers.length - 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 12,
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
