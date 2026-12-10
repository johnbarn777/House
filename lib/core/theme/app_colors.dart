import 'package:flutter/material.dart';
import 'house_tokens.dart';

/// Legacy color names that older screens still use while they're rebuilt.
///
/// The old pirate palette has been mapped onto neutral House tokens, keeping
/// the old light/dark pairings so text stays readable (anything that used to
/// sit on "wood" now sits on the dark hero color). Light mode only.
/// New code must use `context.colors` (see design-system/MASTER.md).
class AppColors {
  static const _c = HouseColors.light;

  static const primarySea = Color(0xFF0A6E78);
  static const secondaryGold = Color(0xFFE8B339);
  static const accentRed = Color(0xFFC62828);
  static const accentGreen = Color(0xFF2E7D32);

  static const backgroundParchment = Color(0xFFF2F2F7);
  static const surfaceWood = Color(0xFF0F2A33);
  static const surfaceWoodDark = Color(0xFF0B1F26);

  static const textInk = Color(0xFF111114);
  static const textParchment = Color(0xFF6B6B73);
  static const textLight = Color(0xFFFFFFFF);

  static const success = Color(0xFF2E7D32);
  static const warning = Color(0xFFB45309);
  static const error = Color(0xFFC62828);
  static const info = Color(0xFF0A6E78);

  static Color get surface => _c.surface;
}
