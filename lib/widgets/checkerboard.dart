import 'package:flutter/material.dart';

/// Fills [size] with a checkerboard of [cell]-sized squares in [light] and
/// [dark]. Callers clip or border the result themselves.
void paintCheckerboard(
  Canvas canvas,
  Size size, {
  double cell = 8,
  Color light = const Color(0xFFE5E7EB),
  Color dark = const Color(0xFFCBD5E1),
}) {
  final lightPaint = Paint()..color = light;
  final darkPaint = Paint()..color = dark;
  for (var row = 0; row * cell < size.height; row++) {
    for (var col = 0; col * cell < size.width; col++) {
      canvas.drawRect(
        // Half-pixel overdraw hides seams between antialiased cells.
        Rect.fromLTWH(col * cell, row * cell, cell + 0.5, cell + 0.5),
        (row + col).isEven ? lightPaint : darkPaint,
      );
    }
  }
}
