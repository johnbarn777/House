import 'package:flutter/material.dart';
import '../theme/house_text.dart';
import '../theme/house_tokens.dart';

/// The points coin, drawn rather than an emoji or a pirate asset.
class CoinIcon extends StatelessWidget {
  const CoinIcon({this.size = 22, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.coin,
          border: Border.all(color: c.coinRim, width: size * 0.07),
        ),
        alignment: Alignment.center,
        child: Container(
          width: size * 0.5,
          height: size * 0.5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.coinRim, width: size * 0.07),
          ),
        ),
      ),
    );
  }
}

/// Points balance in a white capsule; tapping it opens Rewards.
class PointsPill extends StatelessWidget {
  const PointsPill({required this.points, this.onTap, super.key});

  final int points;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: onTap != null,
      label: '$points points. Open rewards',
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: const StadiumBorder(),
        elevation: 0.5,
        shadowColor: Colors.black26,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: Sizes.minTouch,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CoinIcon(),
                  const SizedBox(width: 6),
                  AnimatedSwitcher(
                    duration: Motion.standard,
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                    child: Text(
                      '$points',
                      key: ValueKey(points),
                      style: HouseText.headline.copyWith(color: c.ink),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
