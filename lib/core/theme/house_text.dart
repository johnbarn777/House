import 'package:flutter/material.dart';

/// Type scale for the House design system (design-system/MASTER.md).
/// No font family is set, so iOS uses SF and Android uses Roboto.
/// Colors are applied where the style is used, e.g.
/// `HouseText.body.copyWith(color: context.colors.ink)`.
abstract final class HouseText {
  static const largeTitle = TextStyle(
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
  );
  static const title = TextStyle(
    fontSize: 26,
    height: 31 / 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );
  static const title2 = TextStyle(
    fontSize: 20,
    height: 25 / 20,
    fontWeight: FontWeight.w700,
  );
  static const headline = TextStyle(
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w600,
  );
  static const body = TextStyle(
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w400,
  );
  static const callout = TextStyle(
    fontSize: 16,
    height: 21 / 16,
    fontWeight: FontWeight.w400,
  );
  static const subhead = TextStyle(
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w400,
  );
  static const footnote = TextStyle(
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
  );

  /// Small uppercase label, e.g. "UP NEXT". Pass the text already uppercased.
  static const eyebrow = TextStyle(
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
  );
}
