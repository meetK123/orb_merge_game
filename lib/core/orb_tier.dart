import 'dart:ui';

/// Defines the 11 progression tiers of orbs in the game.
class OrbTier {
  const OrbTier({
    required this.tier,
    required this.name,
    required this.radius,
    required this.primaryColor,
    required this.highlightColor,
    required this.shadowColor,
    required this.scoreValue,
    required this.eyeStyle,
  });

  final int tier;
  final String name;

  /// Radius in Forge2D world units (meters).
  final double radius;
  final Color primaryColor;
  final Color highlightColor;
  final Color shadowColor;
  final int scoreValue;
  final OrbEyeStyle eyeStyle;

  static const int maxTier = 11;

  static const List<OrbTier> tiers = [
    OrbTier(
      tier: 1,
      name: 'Berry',
      radius: 0.34,
      primaryColor: Color(0xFFFF4D6D),
      highlightColor: Color(0xFFFF9EB0),
      shadowColor: Color(0xFFA4133C),
      scoreValue: 2,
      eyeStyle: OrbEyeStyle.dot,
    ),
    OrbTier(
      tier: 2,
      name: 'Tangerine',
      radius: 0.44,
      primaryColor: Color(0xFFFF851B),
      highlightColor: Color(0xFFFFC178),
      shadowColor: Color(0xFFB84A00),
      scoreValue: 4,
      eyeStyle: OrbEyeStyle.happy,
    ),
    OrbTier(
      tier: 3,
      name: 'Lemon',
      radius: 0.55,
      primaryColor: Color(0xFFFFD60A),
      highlightColor: Color(0xFFFFF394),
      shadowColor: Color(0xFFB58900),
      scoreValue: 8,
      eyeStyle: OrbEyeStyle.wink,
    ),
    OrbTier(
      tier: 4,
      name: 'Kiwi',
      radius: 0.67,
      primaryColor: Color(0xFF38B000),
      highlightColor: Color(0xFF9EF01A),
      shadowColor: Color(0xFF006400),
      scoreValue: 16,
      eyeStyle: OrbEyeStyle.dot,
    ),
    OrbTier(
      tier: 5,
      name: 'Aqua',
      radius: 0.80,
      primaryColor: Color(0xFF00B4D8),
      highlightColor: Color(0xFF90E0EF),
      shadowColor: Color(0xFF0077B6),
      scoreValue: 32,
      eyeStyle: OrbEyeStyle.happy,
    ),
    OrbTier(
      tier: 6,
      name: 'Cobalt',
      radius: 0.94,
      primaryColor: Color(0xFF4361EE),
      highlightColor: Color(0xFF98B1FF),
      shadowColor: Color(0xFF23359B),
      scoreValue: 64,
      eyeStyle: OrbEyeStyle.sparkle,
    ),
    OrbTier(
      tier: 7,
      name: 'Plum',
      radius: 1.09,
      primaryColor: Color(0xFF9B5DE5),
      highlightColor: Color(0xFFD5B5FF),
      shadowColor: Color(0xFF5A189A),
      scoreValue: 128,
      eyeStyle: OrbEyeStyle.wink,
    ),
    OrbTier(
      tier: 8,
      name: 'Magenta',
      radius: 1.25,
      primaryColor: Color(0xFFF15BB5),
      highlightColor: Color(0xFFFFB5E2),
      shadowColor: Color(0xFFA01A6B),
      scoreValue: 256,
      eyeStyle: OrbEyeStyle.happy,
    ),
    OrbTier(
      tier: 9,
      name: 'Ruby',
      radius: 1.42,
      primaryColor: Color(0xFFE63946),
      highlightColor: Color(0xFFFF9AA2),
      shadowColor: Color(0xFF8C1420),
      scoreValue: 512,
      eyeStyle: OrbEyeStyle.sparkle,
    ),
    OrbTier(
      tier: 10,
      name: 'Solar',
      radius: 1.60,
      primaryColor: Color(0xFFFFB703),
      highlightColor: Color(0xFFFFEA85),
      shadowColor: Color(0xFFCC7000),
      scoreValue: 1024,
      eyeStyle: OrbEyeStyle.crown,
    ),
    OrbTier(
      tier: 11,
      name: 'Cosmic',
      radius: 1.82,
      primaryColor: Color(0xFF00F5D4),
      highlightColor: Color(0xFFB5FFF4),
      shadowColor: Color(0xFF008B7A),
      scoreValue: 2048,
      eyeStyle: OrbEyeStyle.crown,
    ),
  ];

  static OrbTier byTier(int tier) {
    final index = (tier - 1).clamp(0, tiers.length - 1);
    return tiers[index];
  }
}

enum OrbEyeStyle {
  dot,
  happy,
  wink,
  sparkle,
  crown,
}

enum OrbSpecialType {
  normal,
  wildcard,
  bomb,
}
