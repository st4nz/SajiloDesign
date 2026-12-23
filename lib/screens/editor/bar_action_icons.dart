import 'package:flutter/material.dart';

import '../../widgets/checkerboard.dart';
import '../../widgets/dash_path.dart';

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
    paintCheckerboard(
      canvas,
      size,
      cell: size.width / 5,
      dark: const Color(0xFF9CA3AF),
    );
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
      canvas.drawPath(dashPath(path, dash: 3.2, gap: 3.2), paint);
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
