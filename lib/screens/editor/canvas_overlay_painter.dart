import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Non-exported canvas aids: grid, margin guides and rulers.
class CanvasOverlayPainter extends CustomPainter {
  CanvasOverlayPainter({
    required this.scale,
    required this.designSize,
    required this.grid,
    required this.margins,
    required this.rulers,
  });

  final double scale;
  final Size designSize;
  final bool grid;
  final bool margins;
  final bool rulers;

  @override
  void paint(Canvas canvas, Size size) {
    if (grid) {
      final paint = Paint()
        ..color = Colors.black.withValues(alpha: .08)
        ..strokeWidth = 1;
      const step = 100.0;
      for (var x = step; x < designSize.width; x += step) {
        canvas.drawLine(
          Offset(x * scale, 0),
          Offset(x * scale, size.height),
          paint,
        );
      }
      for (var y = step; y < designSize.height; y += step) {
        canvas.drawLine(
          Offset(0, y * scale),
          Offset(size.width, y * scale),
          paint,
        );
      }
    }
    if (margins) {
      final rect = Rect.fromLTWH(
        size.width * .05,
        size.height * .05,
        size.width * .9,
        size.height * .9,
      );
      final paint = Paint()
        ..color = const Color(0xFFE11D48).withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      _dashedRect(canvas, rect, paint);
    }
    if (rulers) {
      const thickness = 16.0;
      final bg = Paint()..color = Colors.white.withValues(alpha: .85);
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, thickness), bg);
      canvas.drawRect(Rect.fromLTWH(0, 0, thickness, size.height), bg);
      final tick = Paint()
        ..color = Colors.black54
        ..strokeWidth = 1;
      const step = 50.0;
      for (var x = 0.0; x <= designSize.width; x += step) {
        final px = x * scale;
        final major = x % 200 == 0;
        canvas.drawLine(Offset(px, thickness), Offset(px, major ? 3 : 9), tick);
        if (major) _label(canvas, x.round().toString(), Offset(px + 2, 3));
      }
      for (var y = 0.0; y <= designSize.height; y += step) {
        final py = y * scale;
        final major = y % 200 == 0;
        canvas.drawLine(Offset(thickness, py), Offset(major ? 3 : 9, py), tick);
        if (major) {
          canvas.save();
          canvas.translate(3, py + 2);
          canvas.rotate(-math.pi / 2);
          _label(canvas, y.round().toString(), Offset.zero);
          canvas.restore();
        }
      }
    }
  }

  void _label(Canvas canvas, String text, Offset at) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 7, color: Colors.black54),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  void _dashedRect(Canvas canvas, Rect rect, Paint paint) {
    const dash = 6.0;
    const gap = 4.0;
    void dashedLine(Offset a, Offset b) {
      final total = (b - a).distance;
      if (total == 0) return;
      final dir = (b - a) / total;
      var t = 0.0;
      while (t < total) {
        final end = math.min(t + dash, total);
        canvas.drawLine(a + dir * t, a + dir * end, paint);
        t = end + gap;
      }
    }

    dashedLine(rect.topLeft, rect.topRight);
    dashedLine(rect.topRight, rect.bottomRight);
    dashedLine(rect.bottomRight, rect.bottomLeft);
    dashedLine(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(covariant CanvasOverlayPainter old) =>
      old.scale != scale ||
      old.grid != grid ||
      old.margins != margins ||
      old.rulers != rulers ||
      old.designSize != designSize;
}
