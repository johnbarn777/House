import 'package:flutter/material.dart';

/// Semantic colors for the House design system (design-system/MASTER.md).
/// Read them with `context.colors`.
@immutable
class HouseColors extends ThemeExtension<HouseColors> {
  const HouseColors({
    required this.background,
    required this.surface,
    required this.surfaceSecondary,
    required this.ink,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.separator,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.hero,
    required this.overdue,
    required this.onHero,
    required this.points,
    required this.coin,
    required this.coinRim,
    required this.pinned,
    required this.onPinned,
    required this.away,
    required this.onAway,
    required this.danger,
    required this.scrim,
  });

  final Color background;
  final Color surface;
  final Color surfaceSecondary;
  final Color ink;
  final Color inkSecondary;
  final Color inkTertiary;
  final Color separator;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color hero;
  final Color overdue;
  final Color onHero;
  final Color points;
  final Color coin;
  final Color coinRim;
  final Color pinned;
  final Color onPinned;
  final Color away;
  final Color onAway;
  final Color danger;
  final Color scrim;

  static const avatarPalette = <Color>[
    Color(0xFF3B5BA9),
    Color(0xFF0A6E78),
    Color(0xFF9A4D8C),
    Color(0xFFA3521A),
    Color(0xFF2E7D32),
    Color(0xFF5B57C9),
  ];

  /// A stable avatar color for a member id.
  static Color avatarFor(String id) {
    var hash = 0;
    for (final unit in id.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    return avatarPalette[hash % avatarPalette.length];
  }

  static const light = HouseColors(
    background: Color(0xFFF2F2F7),
    surface: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF2F2F7),
    ink: Color(0xFF111114),
    inkSecondary: Color(0xFF6B6B73),
    inkTertiary: Color(0xFF8E8E93),
    separator: Color(0xFFE5E5EA),
    accent: Color(0xFF0A6E78),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFE3F2F1),
    hero: Color(0xFF0F2A33),
    overdue: Color(0xFF7A2410),
    onHero: Color(0xFFFFFFFF),
    points: Color(0xFF8A5A0B),
    coin: Color(0xFFE8B339),
    coinRim: Color(0xFFA86F12),
    pinned: Color(0xFFFFF6DB),
    onPinned: Color(0xFF3D2A05),
    away: Color(0xFFE3EEF7),
    onAway: Color(0xFF14304D),
    danger: Color(0xFFC62828),
    scrim: Color(0x52000000),
  );

  static const dark = HouseColors(
    background: Color(0xFF000000),
    surface: Color(0xFF1C1C1E),
    surfaceSecondary: Color(0xFF2C2C2E),
    ink: Color(0xFFF2F2F7),
    inkSecondary: Color(0xFFA1A1A8),
    inkTertiary: Color(0xFF8E8E93),
    separator: Color(0xFF38383A),
    accent: Color(0xFF4FB8C1),
    onAccent: Color(0xFF062A2E),
    accentSoft: Color(0xFF12373B),
    hero: Color(0xFF12333D),
    overdue: Color(0xFF8C2B12),
    onHero: Color(0xFFFFFFFF),
    points: Color(0xFFE8B339),
    coin: Color(0xFFE8B339),
    coinRim: Color(0xFFA86F12),
    pinned: Color(0xFF3A2F12),
    onPinned: Color(0xFFFFE9A8),
    away: Color(0xFF1B2C3D),
    onAway: Color(0xFFCFE3F5),
    danger: Color(0xFFFF6B5E),
    scrim: Color(0x8A000000),
  );

  @override
  HouseColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceSecondary,
    Color? ink,
    Color? inkSecondary,
    Color? inkTertiary,
    Color? separator,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? hero,
    Color? overdue,
    Color? onHero,
    Color? points,
    Color? coin,
    Color? coinRim,
    Color? pinned,
    Color? onPinned,
    Color? away,
    Color? onAway,
    Color? danger,
    Color? scrim,
  }) {
    return HouseColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkTertiary: inkTertiary ?? this.inkTertiary,
      separator: separator ?? this.separator,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      accentSoft: accentSoft ?? this.accentSoft,
      hero: hero ?? this.hero,
      overdue: overdue ?? this.overdue,
      onHero: onHero ?? this.onHero,
      points: points ?? this.points,
      coin: coin ?? this.coin,
      coinRim: coinRim ?? this.coinRim,
      pinned: pinned ?? this.pinned,
      onPinned: onPinned ?? this.onPinned,
      away: away ?? this.away,
      onAway: onAway ?? this.onAway,
      danger: danger ?? this.danger,
      scrim: scrim ?? this.scrim,
    );
  }

  @override
  HouseColors lerp(ThemeExtension<HouseColors>? other, double t) {
    if (other is! HouseColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return HouseColors(
      background: l(background, other.background),
      surface: l(surface, other.surface),
      surfaceSecondary: l(surfaceSecondary, other.surfaceSecondary),
      ink: l(ink, other.ink),
      inkSecondary: l(inkSecondary, other.inkSecondary),
      inkTertiary: l(inkTertiary, other.inkTertiary),
      separator: l(separator, other.separator),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentSoft: l(accentSoft, other.accentSoft),
      hero: l(hero, other.hero),
      overdue: l(overdue, other.overdue),
      onHero: l(onHero, other.onHero),
      points: l(points, other.points),
      coin: l(coin, other.coin),
      coinRim: l(coinRim, other.coinRim),
      pinned: l(pinned, other.pinned),
      onPinned: l(onPinned, other.onPinned),
      away: l(away, other.away),
      onAway: l(onAway, other.onAway),
      danger: l(danger, other.danger),
      scrim: l(scrim, other.scrim),
    );
  }
}

/// Spacing scale (logical pixels).
abstract final class Space {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double section = 28;

  /// Horizontal padding for screen content.
  static const double screen = 16;
}

abstract final class Radii {
  static const double group = 18;
  static const double hero = 26;
  static const double sheet = 32;
  static const double field = 14;
  static const double segment = 10;
}

abstract final class Sizes {
  static const double minTouch = 44;
  static const double row = 52;
  static const double button = 50;
  static const double tabBar = 62;

  /// Space to leave under scrolling content so the floating tab bar
  /// never covers the last row.
  static const double tabBarClearance = 120;
}

abstract final class Motion {
  static const fast = Duration(milliseconds: 180);
  static const standard = Duration(milliseconds: 200);
  static const sheet = Duration(milliseconds: 280);
  static const toastVisible = Duration(seconds: 4);
  static const curve = Curves.easeOutCubic;
}

extension HouseThemeContext on BuildContext {
  HouseColors get colors =>
      Theme.of(this).extension<HouseColors>() ?? HouseColors.light;
}
