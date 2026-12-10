import 'package:flutter/material.dart';
import '../theme/house_tokens.dart';

/// The House mark: a rounded house with a check mark for a door, on the
/// teal accent. The app icon is rendered from this same painter
/// (tool/render_app_icon_test.dart), so the two never drift apart.
class HouseLogo extends StatelessWidget {
  const HouseLogo({this.size = 84, this.semanticLabel = 'House', super.key});

  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      image: true,
      child: ClipRRect(
        // iOS app icon corner ratio.
        borderRadius: BorderRadius.circular(size * 0.2237),
        child: CustomPaint(
          size: Size.square(size),
          painter: const HouseLogoPainter(),
        ),
      ),
    );
  }
}

class HouseLogoPainter extends CustomPainter {
  const HouseLogoPainter({
    this.background = HouseLogoColors.background,
    this.house = HouseLogoColors.house,
    this.check = HouseLogoColors.check,
  });

  /// Null leaves the background transparent (for the glyph alone).
  final Color? background;
  final Color house;
  final Color check;

  @override
  void paint(Canvas canvas, Size size) {
    // All geometry is in a 1024 × 1024 design space.
    final s = size.shortestSide / 1024;
    canvas.save();
    canvas.scale(s);

    if (background != null) {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 1024, 1024),
        Paint()..color = background!,
      );
    }

    // House: a pentagon with rounded corners. Fill an inset pentagon, then
    // stroke it with round joins; the stroke's half-width is the corner radius.
    const r = 54.0;
    final body = Path()
      ..moveTo(512, 226 + r * 1.32)
      ..lineTo(820 - r * 1.05, 486 + r * 0.25)
      ..lineTo(820 - r, 806 - r)
      ..lineTo(204 + r, 806 - r)
      ..lineTo(204 + r * 1.05, 486 + r * 0.25)
      ..close();
    final housePaint = Paint()
      ..color = house
      ..isAntiAlias = true;
    canvas.drawPath(body, housePaint..style = PaintingStyle.fill);
    canvas.drawPath(
      body,
      housePaint
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * 2
        ..strokeJoin = StrokeJoin.round,
    );

    // Check mark, cut in the accent color.
    final tick = Path()
      ..moveTo(378, 616)
      ..lineTo(470, 706)
      ..lineTo(650, 526);
    canvas.drawPath(
      tick,
      Paint()
        ..color = check
        ..style = PaintingStyle.stroke
        ..strokeWidth = 74
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(HouseLogoPainter old) =>
      old.background != background || old.house != house || old.check != check;
}

abstract final class HouseLogoColors {
  static const background = Color(0xFF0A6E78);
  static const house = Color(0xFFFFFFFF);
  static const check = Color(0xFF0A6E78);
}

/// Kept in step with [HouseColors.light.accent].
const houseBrandAccent = HouseLogoColors.background;
