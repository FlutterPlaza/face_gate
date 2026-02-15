import 'package:flutter/material.dart';

/// Paints an oval face guide with a darkened overlay background.
class FaceOverlayPainter extends CustomPainter {
  const FaceOverlayPainter({
    this.overlayColor = const Color(0x99000000),
    this.guideColor = Colors.green,
    this.guideStrokeWidth = 3.0,
  });

  final Color overlayColor;
  final Color guideColor;
  final double guideStrokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.4);
    final ovalWidth = size.width * 0.6;
    final ovalHeight = size.height * 0.45;

    final ovalRect = Rect.fromCenter(
      center: center,
      width: ovalWidth,
      height: ovalHeight,
    );

    // Draw darkened overlay with oval cutout
    final overlayPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(ovalRect)
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      overlayPath,
      Paint()..color = overlayColor,
    );

    // Draw oval guide border
    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = guideColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = guideStrokeWidth,
    );
  }

  @override
  bool shouldRepaint(FaceOverlayPainter oldDelegate) =>
      overlayColor != oldDelegate.overlayColor ||
      guideColor != oldDelegate.guideColor ||
      guideStrokeWidth != oldDelegate.guideStrokeWidth;
}
