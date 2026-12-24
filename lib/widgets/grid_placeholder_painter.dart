import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Paints Canva's iconic photo-slot placeholder (sky gradient, fluffy white
/// cloud, and rolling two-tone green hills) clipped cleanly to any rect.
void paintCanvaPlaceholder(Canvas canvas, Rect rect) {
  if (rect.width <= 0 || rect.height <= 0) return;
  canvas.save();
  canvas.clipRect(rect);

  final w = rect.width;
  final h = rect.height;
  final ox = rect.left;
  final oy = rect.top;

  // Sky gradient.
  final skyPaint = Paint()
    ..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFC5EBFF), Color(0xFFEAF8FF), Color(0xFFFFFFFF)],
      stops: [0.0, 0.58, 1.0],
    ).createShader(rect);
  canvas.drawRect(rect, skyPaint);

  // Fluffy cloud scaled proportionally to the shorter dimension.
  final maxCloudW = w * 0.72;
  final minCloudW = math.min(10.0, maxCloudW);
  final cloudW = math.min(w * 0.52, h * 0.92).clamp(minCloudW, maxCloudW);
  final cloudH = cloudW * 0.44;
  final cx = ox + w * 0.40;
  final cy = oy + math.min(h * 0.28, h * 0.50);
  final cloudPaint = Paint()..color = Colors.white;
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy + cloudH * 0.16),
        width: cloudW,
        height: cloudH * 0.54,
      ),
      Radius.circular(cloudH * 0.28),
    ),
    cloudPaint,
  );
  canvas.drawCircle(
    Offset(cx - cloudW * 0.22, cy + cloudH * 0.04),
    cloudH * 0.34,
    cloudPaint,
  );
  canvas.drawCircle(
    Offset(cx - cloudW * 0.02, cy - cloudH * 0.12),
    cloudH * 0.42,
    cloudPaint,
  );
  canvas.drawCircle(
    Offset(cx + cloudW * 0.22, cy + cloudH * 0.02),
    cloudH * 0.32,
    cloudPaint,
  );

  // Back soft-green hill.
  final backHill = Path()
    ..moveTo(ox, oy + h)
    ..lineTo(ox, oy + h * 0.74)
    ..quadraticBezierTo(
      ox + w * 0.22,
      oy + h * 0.62,
      ox + w * 0.48,
      oy + h * 0.75,
    )
    ..quadraticBezierTo(ox + w * 0.78, oy + h * 0.87, ox + w, oy + h * 0.72)
    ..lineTo(ox + w, oy + h)
    ..close();
  canvas.drawPath(backHill, Paint()..color = const Color(0xFFC5DF8E));

  // Front olive-green rolling hill.
  final frontHill = Path()
    ..moveTo(ox, oy + h)
    ..lineTo(ox, oy + h * 0.80)
    ..quadraticBezierTo(
      ox + w * 0.28,
      oy + h * 0.90,
      ox + w * 0.58,
      oy + h * 0.76,
    )
    ..quadraticBezierTo(ox + w * 0.82, oy + h * 0.66, ox + w, oy + h * 0.79)
    ..lineTo(ox + w, oy + h)
    ..close();
  canvas.drawPath(frontHill, Paint()..color = const Color(0xFF7FA30E));

  canvas.restore();
}

class CanvaPlaceholderPainter extends CustomPainter {
  const CanvaPlaceholderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    paintCanvaPlaceholder(canvas, Offset.zero & size);
  }

  @override
  bool shouldRepaint(covariant CanvaPlaceholderPainter oldDelegate) => false;
}
