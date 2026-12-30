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
        ..color = Colors.black.withValues(alpha: .06)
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
      const thickness = 18.0;
      final bg = Paint()..color = Colors.white.withValues(alpha: .94);
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, thickness), bg);
      canvas.drawRect(Rect.fromLTWH(0, 0, thickness, size.height), bg);
      final edge = Paint()
        ..color = Colors.black.withValues(alpha: .10)
        ..strokeWidth = 1;
      canvas.drawLine(
        Offset(0, thickness),
        Offset(size.width, thickness),
        edge,
      );
      canvas.drawLine(
        Offset(thickness, 0),
        Offset(thickness, size.height),
        edge,
      );
      final tick = Paint()
        ..color = const Color(0xFF6B7280)
        ..strokeWidth = 1;
      const step = 50.0;
      for (var x = 0.0; x <= designSize.width; x += step) {
        final px = x * scale;
        final major = x % 200 == 0;
        canvas.drawLine(
          Offset(px, thickness),
          Offset(px, major ? 4 : 11),
          tick,
        );
        if (major && px + 24 < size.width) {
          _label(canvas, x.round().toString(), Offset(px + 3, 3));
        }
      }
      for (var y = 0.0; y <= designSize.height; y += step) {
        final py = y * scale;
        final major = y % 200 == 0;
        canvas.drawLine(
          Offset(thickness, py),
          Offset(major ? 4 : 11, py),
          tick,
        );
        if (major && py + 24 < size.height) {
          canvas.save();
          canvas.translate(3, py + 18);
          canvas.rotate(-math.pi / 2);
          _label(canvas, y.round().toString(), Offset.zero);
          canvas.restore();
        }
      }
    }
  }

  static const _maxLabelCache = 64;
  static final Map<String, TextPainter> _labelCache = {};

  void _label(Canvas canvas, String text, Offset at) {
    var painter = _labelCache[text];
    if (painter == null) {
      if (_labelCache.length >= _maxLabelCache) {
        for (final tp in _labelCache.values) {
          tp.dispose();
        }
        _labelCache.clear();
      }
      painter = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 8,
            fontWeight: FontWeight.w500,
            color: Color(0xFF4B5563),
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      _labelCache[text] = painter;
    }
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
