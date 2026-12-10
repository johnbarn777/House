import 'package:flutter/material.dart';
import '../theme/house_text.dart';
import '../theme/house_tokens.dart';

/// Shows a bottom sheet with a drag handle, safe-area padding and room for the
/// keyboard. Use it for every sheet so they all look and move the same.
Future<T?> showHouseSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  String? title,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    // Above the tab bar and + button, which live in the shell.
    useRootNavigator: true,
    useSafeArea: true,
    showDragHandle: true,
    sheetAnimationStyle: const AnimationStyle(
      duration: Motion.sheet,
      reverseDuration: Motion.standard,
    ),
    builder: (sheetContext) {
      final c = sheetContext.colors;
      final insets = MediaQuery.viewInsetsOf(sheetContext);
      return Padding(
        padding: EdgeInsets.only(bottom: insets.bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xl, 0, Space.xl, Space.xxl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null) ...[
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: HouseText.title.copyWith(color: c.ink),
                  ),
                ),
                const SizedBox(height: Space.l),
              ],
              builder(sheetContext),
            ],
          ),
        ),
      );
    },
  );
}
