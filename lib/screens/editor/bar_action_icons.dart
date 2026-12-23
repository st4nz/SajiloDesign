import 'package:flutter/material.dart';

/// Custom contextual-bar icon for Transparency: a rounded checkerboard,
/// the universal "transparent" pattern.
class TransparencyGlyph extends StatelessWidget {
  const TransparencyGlyph({super.key});

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _CheckerGlyphPainter()),
    );
  }
}

/// Custom contextual-bar icon for Stroke color: a brush-like stroke in the
/// shape's current stroke color, or a faint dashed line when no stroke is on.
class StrokeColorGlyph extends StatelessWidget {
  const StrokeColorGlyph({
    super.key,
    required this.color,
    required this.visible,
  });

  final Color? color;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 24,
      height: 22,
      child: CustomPaint(
        painter: _StrokeGlyphPainter(
          color: color ?? Colors.black,
          visible: visible && color != null,
        ),
      ),
    );
  }
}

class _CheckerGlyphPainter extends CustomPainter {
  const _CheckerGlyphPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(5));
    canvas.save();
    canvas.clipRRect(rrect);
    const cells = 5;
    final cw = size.width / cells;
    final ch = size.height / cells;
    final light = Paint()..color = const Color(0xFFE5E7EB);
    final dark = Paint()..color = const Color(0xFF9CA3AF);
    for (var y = 0; y < cells; y++) {
      for (var x = 0; x < cells; x++) {
        final even = (x + y).isEven;
        canvas.drawRect(
          Rect.fromLTWH(x * cw, y * ch, cw + 0.5, ch + 0.5),
          even ? light : dark,
        );
      }
    }
    canvas.restore();
    canvas.drawRRect(
      rrect.deflate(0.7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = Colors.black87,
    );
  }

  @override
  bool shouldRepaint(covariant _CheckerGlyphPainter oldDelegate) => false;
}

class _StrokeGlyphPainter extends CustomPainter {
  const _StrokeGlyphPainter({required this.color, required this.visible});

  final Color color;
  final bool visible;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // A quick brush stroke: bottom-left to top-right with a soft bend.
    final path = Path()
      ..moveTo(2.5, h - 5)
      ..quadraticBezierTo(w * 0.42, h - 1, w - 3, 5.5);
    if (!visible) {
      final paint = Paint()
        ..color = Colors.black38
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      // Dashed curve drawn by sampling the path metric.
      for (final metric in path.computeMetrics()) {
        var d = 0.0;
        while (d < metric.length) {
          final end = (d + 3.2).clamp(0.0, metric.length);
          canvas.drawPath(metric.extractPath(d, end), paint);
          d = end + 3.2;
        }
      }
      return;
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, paint);
    // Thin outline keeps light colors legible on the white bar.
    final outline = Paint()
      ..color = Colors.black.withValues(alpha: .18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.4
      ..strokeCap = StrokeCap.round;
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawPath(path, outline);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _StrokeGlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.visible != visible;
}
