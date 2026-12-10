import 'package:flutter/material.dart';
import '../theme/house_tokens.dart';

/// Legacy name for a plain surface card. Older screens still use it while
/// they're rebuilt; new code uses [GroupedList] or a [Card].
class ParchmentCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  const ParchmentCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: context.colors.surface,
        borderRadius: BorderRadius.circular(Radii.group),
      ),
      child: child,
    );
  }
}
