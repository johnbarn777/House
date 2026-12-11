import 'package:flutter/material.dart';
import '../theme/house_text.dart';
import '../theme/house_tokens.dart';

enum PillStyle { filled, tinted, plain }

/// Rounded button. [busy] swaps the label for a spinner and disables taps,
/// so Firestore writes always show progress.
class PillButton extends StatelessWidget {
  const PillButton({
    required this.label,
    required this.onPressed,
    this.style = PillStyle.filled,
    this.icon,
    this.busy = false,
    this.expand = false,
    this.height = Sizes.button,
    this.background,
    this.foreground,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final PillStyle style;
  final IconData? icon;
  final bool busy;
  final bool expand;
  final double height;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = onPressed != null && !busy;
    final (bg, fg) = switch (style) {
      PillStyle.filled => (c.accent, c.onAccent),
      PillStyle.tinted => (c.accentSoft, c.accent),
      PillStyle.plain => (Colors.transparent, c.accent),
    };
    final fill = background ?? bg;
    final ink = foreground ?? fg;

    final child = AnimatedSwitcher(
      duration: Motion.standard,
      child: busy
          ? SizedBox(
              key: const ValueKey('busy'),
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: ink),
            )
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 20, color: ink),
                  const SizedBox(width: Space.s),
                ],
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: HouseText.headline.copyWith(color: ink),
                  ),
                ),
              ],
            ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      label: busy ? '$label, in progress' : null,
      child: AnimatedOpacity(
        duration: Motion.standard,
        opacity: enabled || busy ? 1 : 0.45,
        child: Material(
          color: fill,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: enabled ? onPressed : null,
            child: SizedBox(
              height: height,
              width: expand ? double.infinity : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: Space.xl),
                child: Center(widthFactor: 1, child: child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
