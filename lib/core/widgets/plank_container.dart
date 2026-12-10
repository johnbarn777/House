import 'package:flutter/material.dart';
import '../theme/house_tokens.dart';

/// Legacy name for a dark card. Older screens put light text on it, so it
/// keeps a dark fill (the hero color). New code uses the design-system widgets.
class PlankContainer extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool light;

  const PlankContainer({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.light = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: context.colors.hero,
        borderRadius: BorderRadius.circular(Radii.group),
      ),
      child: child,
    );
  }
}
