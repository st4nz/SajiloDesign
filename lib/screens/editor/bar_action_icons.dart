import 'package:flutter/material.dart';

import '../../widgets/checkerboard.dart';
import '../../widgets/dash_path.dart';

/// Custom contextual-bar icon for Transparency: a rounded checkerboard,
/// the universal "transparent" pattern.
class TransparencyGlyph extends StatelessWidget {
  const TransparencyGlyph({super.key});

  @override
  Widget build(BuildContext context) {
    final borderColor = Theme.of(context).colorScheme.onSurface.withValues(
      alpha: 0.85,
    );
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _CheckerGlyphPainter(borderColor)),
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
    final ink = Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: 24,
      height: 22,
      child: CustomPaint(
        painter: _StrokeGlyphPainter(
          color: color ?? ink,
          visible: visible && color != null,
          ink: ink,
        ),
      ),
    );
  }
}

/// Custom contextual-bar icon for Eraser: an angled eraser block with a wipe
/// baseline underneath.
class EraserGlyph extends StatelessWidget {
  const EraserGlyph({super.key, this.color, this.size = 22});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? Theme.of(context).colorScheme.onSurface;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _EraserGlyphPainter(resolved)),
    );
  }
}

/// Custom contextual-bar icon for Shadow: a rounded square with a clear offset
/// drop shadow behind it (distinct from Layers and Blur).
class ShadowGlyph extends StatelessWidget {
  const ShadowGlyph({super.key, this.color, this.size = 22});

  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final resolved = color ?? scheme.onSurface;
    final cardFill = Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFF20222A)
        : Colors.white;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ShadowGlyphPainter(resolved, cardFill)),
    );
  }
}

/// Custom contextual-bar icon for Photo colors: a tiny cluster of real
/// extracted colors from the selected photo.
class PhotoColorsGlyph extends StatelessWidget {
  const PhotoColorsGlyph({super.key, required this.colors});

  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    final shown = colors.isEmpty
        ? const [Color(0xFFD62828), Color(0xFF2563EB), Color(0xFFF59E0B)]
        : colors.take(3).toList();
    return SizedBox(
      width: 28,
      height: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(
              left: i * 6.0 + 1,
              child: Container(
                width: 15,
                height: 15,
                decoration: BoxDecoration(
                  color: shown[i],
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 2,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CheckerGlyphPainter extends CustomPainter {
  const _CheckerGlyphPainter(this.borderColor);

  final Color borderColor;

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
        ..color = borderColor,
    );
  }

  @override
  bool shouldRepaint(covariant _CheckerGlyphPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}

class _StrokeGlyphPainter extends CustomPainter {
  const _StrokeGlyphPainter({
    required this.color,
    required this.visible,
    required this.ink,
  });

  final Color color;
  final bool visible;
  final Color ink;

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
        ..color = ink.withValues(alpha: 0.42)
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
    // Thin outline keeps light colors legible on the bar.
    final outline = Paint()
      ..color = ink.withValues(alpha: .2)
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
      oldDelegate.color != color ||
      oldDelegate.visible != visible ||
      oldDelegate.ink != ink;
}

class _EraserGlyphPainter extends CustomPainter {
  const _EraserGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.65
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Angled eraser body.
    canvas.save();
    canvas.translate(s * 0.5, s * 0.46);
    canvas.rotate(-0.78);
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: s * 0.62, height: s * 0.36),
      Radius.circular(s * 0.08),
    );
    canvas.drawRRect(body, stroke);
    // Sleeve divider line.
    canvas.drawLine(
      Offset(-s * 0.06, -s * 0.18),
      Offset(-s * 0.06, s * 0.18),
      stroke,
    );
    canvas.restore();

    // Baseline wipe mark.
    canvas.drawLine(
      Offset(s * 0.36, s * 0.84),
      Offset(s * 0.86, s * 0.84),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _EraserGlyphPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ShadowGlyphPainter extends CustomPainter {
  const _ShadowGlyphPainter(this.color, this.cardFill);

  final Color color;
  final Color cardFill;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // Offset soft shadow silhouette behind the square.
    final back = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.28, s * 0.28, s * 0.60, s * 0.60),
      Radius.circular(s * 0.14),
    );
    canvas.drawRRect(back, Paint()..color = color.withValues(alpha: 0.28));

    // Crisp foreground card.
    final front = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.12, s * 0.12, s * 0.60, s * 0.60),
      Radius.circular(s * 0.14),
    );
    canvas.drawRRect(front, Paint()..color = cardFill);
    canvas.drawRRect(
      front,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.65,
    );
  }

  @override
  bool shouldRepaint(covariant _ShadowGlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.cardFill != cardFill;
}
