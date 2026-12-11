import 'package:flutter/material.dart';
import 'house_text.dart';
import 'house_tokens.dart';

class AppTheme {
  static ThemeData get light => _build(Brightness.light, HouseColors.light);

  static ThemeData get dark => _build(Brightness.dark, HouseColors.dark);

  /// Kept for callers that predate light/dark support.
  static ThemeData get theme => light;

  /// Toasts stay dark in both modes, a step lighter in dark mode so they
  /// still stand out from dark surfaces.
  static Color toastColor(Brightness brightness) =>
      brightness == Brightness.dark
      ? const Color(0xFF3A3A3C)
      : const Color(0xFF1C1C1E);

  static ThemeData _build(Brightness brightness, HouseColors c) {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: c.accent,
          brightness: brightness,
        ).copyWith(
          primary: c.accent,
          onPrimary: c.onAccent,
          secondary: c.accent,
          onSecondary: c.onAccent,
          surface: c.surface,
          onSurface: c.ink,
          onSurfaceVariant: c.inkSecondary,
          surfaceContainerHighest: c.surfaceSecondary,
          outline: c.separator,
          outlineVariant: c.separator,
          error: c.danger,
        );

    final pill = WidgetStatePropertyAll<OutlinedBorder>(
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
    );
    const buttonSize = WidgetStatePropertyAll(Size(64, Sizes.button));
    final buttonText = WidgetStatePropertyAll(HouseText.headline);

    final field = OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.field),
      borderSide: BorderSide.none,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.background,
      canvasColor: c.background,
      splashFactory: InkSparkle.splashFactory,
      extensions: [c],
      textTheme: TextTheme(
        displaySmall: HouseText.largeTitle.copyWith(color: c.ink),
        headlineMedium: HouseText.largeTitle.copyWith(color: c.ink),
        headlineSmall: HouseText.title.copyWith(color: c.ink),
        titleLarge: HouseText.title2.copyWith(color: c.ink),
        titleMedium: HouseText.headline.copyWith(color: c.ink),
        titleSmall: HouseText.subhead.copyWith(
          color: c.ink,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: HouseText.body.copyWith(color: c.ink),
        bodyMedium: HouseText.subhead.copyWith(color: c.ink),
        bodySmall: HouseText.footnote.copyWith(color: c.inkSecondary),
        labelLarge: HouseText.headline.copyWith(color: c.ink),
        labelMedium: HouseText.footnote.copyWith(color: c.inkSecondary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        foregroundColor: c.ink,
        titleTextStyle: HouseText.headline.copyWith(color: c.ink),
        iconTheme: IconThemeData(color: c.accent),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.group),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: c.separator,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.accent,
        textColor: c.ink,
        minVerticalPadding: 10,
        titleTextStyle: HouseText.body.copyWith(color: c.ink),
        subtitleTextStyle: HouseText.footnote.copyWith(color: c.inkSecondary),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceSecondary,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: field,
        enabledBorder: field,
        focusedBorder: field.copyWith(
          borderSide: BorderSide(color: c.accent, width: 2),
        ),
        errorBorder: field.copyWith(
          borderSide: BorderSide(color: c.danger, width: 2),
        ),
        focusedErrorBorder: field.copyWith(
          borderSide: BorderSide(color: c.danger, width: 2),
        ),
        labelStyle: HouseText.subhead.copyWith(color: c.inkSecondary),
        floatingLabelStyle: HouseText.footnote.copyWith(color: c.accent),
        hintStyle: HouseText.body.copyWith(color: c.inkSecondary),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          shape: pill,
          textStyle: buttonText,
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? c.accent.withValues(alpha: 0.3)
                : c.accent,
          ),
          foregroundColor: WidgetStatePropertyAll(c.onAccent),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          shape: pill,
          textStyle: buttonText,
          elevation: const WidgetStatePropertyAll(0),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled)
                ? c.accent.withValues(alpha: 0.3)
                : c.accent,
          ),
          foregroundColor: WidgetStatePropertyAll(c.onAccent),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: buttonSize,
          shape: pill,
          textStyle: buttonText,
          foregroundColor: WidgetStatePropertyAll(c.accent),
          side: WidgetStatePropertyAll(
            BorderSide(color: c.separator, width: 1.5),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(Sizes.minTouch, Sizes.minTouch),
          ),
          textStyle: buttonText,
          foregroundColor: WidgetStatePropertyAll(c.accent),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(Sizes.minTouch, Sizes.minTouch),
          ),
          foregroundColor: WidgetStatePropertyAll(c.accent),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.accent,
        foregroundColor: c.onAccent,
        elevation: 4,
        shape: const CircleBorder(),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: const CircleBorder(),
        side: BorderSide(color: c.inkTertiary, width: 1.5),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : null,
        ),
        checkColor: WidgetStatePropertyAll(c.onAccent),
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.accent : null,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceSecondary,
        selectedColor: c.accentSoft,
        side: BorderSide.none,
        labelStyle: HouseText.subhead.copyWith(color: c.ink),
        shape: const StadiumBorder(),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: toastColor(brightness),
        contentTextStyle: HouseText.subhead.copyWith(color: Colors.white),
        actionTextColor: const Color(0xFF7FD3D9),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        insetPadding: const EdgeInsets.fromLTRB(24, 0, 24, 104),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        titleTextStyle: HouseText.headline.copyWith(color: c.ink),
        contentTextStyle: HouseText.subhead.copyWith(color: c.ink),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        showDragHandle: true,
        dragHandleColor: c.separator,
        dragHandleSize: const Size(38, 5),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(Radii.sheet),
          ),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? c.accent
                : c.surfaceSecondary,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? c.onAccent : c.ink,
          ),
          side: const WidgetStatePropertyAll(BorderSide.none),
        ),
      ),
    );
  }
}
