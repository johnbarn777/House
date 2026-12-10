import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'house_text.dart';

/// Legacy text style names that older screens still use while they're rebuilt.
/// They now map onto the system-font type scale in [HouseText].
/// New code must use [HouseText] with `context.colors`.
class AppTextStyles {
  static TextStyle get title =>
      HouseText.largeTitle.copyWith(color: AppColors.textInk);

  static TextStyle get moduleTitle =>
      HouseText.title2.copyWith(color: AppColors.textInk);

  /// Used on dark surfaces.
  static TextStyle get cardTitle =>
      HouseText.title2.copyWith(color: AppColors.textLight);

  static TextStyle get body =>
      HouseText.body.copyWith(color: AppColors.textInk);

  /// Used on dark surfaces.
  static TextStyle get bodyLight =>
      HouseText.body.copyWith(color: AppColors.textLight);

  static TextStyle get caption =>
      HouseText.footnote.copyWith(color: AppColors.textParchment);

  /// No color: buttons supply their own foreground.
  static TextStyle get button => HouseText.headline;

  static TextStyle get error =>
      HouseText.subhead.copyWith(color: AppColors.error);
}
