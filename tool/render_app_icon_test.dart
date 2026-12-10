// Renders the app icon and the in-app logo from HouseLogoPainter.
// Run: flutter test tool/render_app_icon_test.dart
// Then: dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_app/core/widgets/house_logo.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _render(
  String path, {
  required double size,
  double cornerRatio = 0,
  HouseLogoPainter painter = const HouseLogoPainter(),
  double glyphScale = 1,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final rect = Rect.fromLTWH(0, 0, size, size);
  if (cornerRatio > 0) {
    canvas.clipRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(size * cornerRatio)),
    );
  }
  canvas.translate(size * (1 - glyphScale) / 2, size * (1 - glyphScale) / 2);
  painter.paint(canvas, Size.square(size * glyphScale));
  final image = await recorder.endRecording().toImage(
    size.toInt(),
    size.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path)..createSync(recursive: true);
  file.writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  test('render app icon and logo', () async {
    // iOS app icons must be square and opaque; iOS rounds the corners.
    await _render('assets/icon/app_icon.png', size: 1024);
    // In-app logo keeps its own rounded corners.
    await _render('assets/images/logo.png', size: 512, cornerRatio: 0.2237);
    // Android adaptive foreground: glyph only, shrunk into the safe zone.
    await _render(
      'assets/icon/app_icon_foreground.png',
      size: 1024,
      painter: const HouseLogoPainter(background: null),
      glyphScale: 0.68,
    );
  });
}
