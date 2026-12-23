import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/editor_element.dart';

/// Smooth cubic-eased vertical scrim gradient (eliminates banding/kinks).
LinearGradient buildSmoothFadeGradient(Color start, Color end) {
  const steps = 11;
  const solidAt = 0.68;
  final stops = <double>[];
  final colors = <Color>[];
  for (var i = 0; i < steps; i++) {
    final t = (i / (steps - 1)) * solidAt;
    final u = i / (steps - 1);
    final eased = u * u * (3 - 2 * u); // smoothstep
    stops.add(t);
    colors.add(Color.lerp(start, end, eased)!);
  }
  stops.add(1.0);
  colors.add(end);
  return LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    stops: stops,
    colors: colors,
  );
}

/// Eased multi-stop colors between [start] and [end]; kills banding.
(List<double>, List<Color>) _easedStops(Color start, Color end) {
  const steps = 11;
  const solidAt = 0.68;
  final stops = <double>[];
  final colors = <Color>[];
  for (var i = 0; i < steps; i++) {
    final t = (i / (steps - 1)) * solidAt;
    final u = i / (steps - 1);
    final eased = u * u * (3 - 2 * u); // smoothstep
    stops.add(t);
    colors.add(Color.lerp(start, end, eased)!);
  }
  stops.add(1.0);
  colors.add(end);
  return (stops, colors);
}

/// Element gradient honoring the Canva-style [GradientStyle] presets.
Shader buildElementGradient(
  Color start,
  Color end,
  GradientStyle style,
  Rect rect,
) {
  switch (style) {
    case GradientStyle.fade:
      return buildSmoothFadeGradient(start, end).createShader(rect);
    case GradientStyle.vertical:
      return LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [start, end],
      ).createShader(rect);
    case GradientStyle.horizontal:
      return LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [start, end],
      ).createShader(rect);
    case GradientStyle.diagonal:
      return LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [start, end],
      ).createShader(rect);
    case GradientStyle.diagonalUp:
      return LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [start, end],
      ).createShader(rect);
    case GradientStyle.radial:
      final (stops, colors) = _easedStops(start, end);
      return RadialGradient(stops: stops, colors: colors).createShader(rect);
  }
}

/// Shared vector renderer for every [ShapeType] across editor, previews,
/// and the Elements picker.
void paintEditorShape(
  Canvas canvas,
  Size size, {
  required ShapeType shape,
  required Color color,
  Color? gradientEndColor,
  GradientStyle gradientStyle = GradientStyle.fade,
  Color? strokeColor,
  double strokeWidth = 0,
  StrokeStyle strokeStyle = StrokeStyle.solid,
  double borderRadius = 0,
  int sides = 4,
  double scale = 1.0,
}) {
  final rect = Rect.fromLTWH(0, 0, size.width, size.height);
  final fill = Paint()..style = PaintingStyle.fill;
  if (gradientEndColor != null) {
    fill.shader = buildElementGradient(
      color,
      gradientEndColor,
      gradientStyle,
      rect,
    );
  } else {
    fill.color = color;
  }

  final scaledStroke = strokeWidth * scale;
  final hasStroke =
      scaledStroke > 0 && strokeColor != null && strokeStyle != StrokeStyle.none;
  final stroke = Paint()
    ..color = strokeColor ?? Colors.transparent
    ..style = PaintingStyle.stroke
    ..strokeWidth = scaledStroke
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = strokeStyle == StrokeStyle.dotted
        ? StrokeCap.round
        : StrokeCap.butt;

  void strokePath(Path path) {
    if (!hasStroke) return;
    _drawStyledStroke(canvas, path, stroke, strokeStyle, scaledStroke);
  }

  final lineWidth = scaledStroke == 0 ? 4.0 * scale : scaledStroke;

  switch (shape) {
    case ShapeType.rectangle:
      final r = Radius.circular(borderRadius > 0.1 ? borderRadius * scale : 0);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, r), fill);
      if (hasStroke) {
        strokePath(
          Path()
            ..addRRect(
              RRect.fromRectAndRadius(rect.deflate(scaledStroke / 2), r),
            ),
        );
      }
      return;
    case ShapeType.roundedRect:
      final r = Radius.circular(math.min(size.width, size.height) * 0.22);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, r), fill);
      if (hasStroke) {
        strokePath(
          Path()
            ..addRRect(
              RRect.fromRectAndRadius(rect.deflate(scaledStroke / 2), r),
            ),
        );
      }
      return;
    case ShapeType.circle:
      canvas.drawOval(rect, fill);
      if (hasStroke) {
        strokePath(Path()..addOval(rect.deflate(scaledStroke / 2)));
      }
      return;
    case ShapeType.line:
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        Paint()
          ..color = color
          ..strokeWidth = lineWidth
          ..strokeCap = StrokeCap.round,
      );
      return;
    case ShapeType.dashedLine:
      final y = size.height / 2;
      final dash = math.max(lineWidth * 2.2, 6.0 * scale);
      final gap = math.max(lineWidth * 1.4, 4.0 * scale);
      final paint = Paint()
        ..color = color
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round;
      var x = 0.0;
      while (x < size.width) {
        final end = math.min(x + dash, size.width);
        canvas.drawLine(Offset(x, y), Offset(end, y), paint);
        x += dash + gap;
      }
      return;
    case ShapeType.arrowLine:
      final y = size.height / 2;
      final head = math.min(size.height * 0.42, size.width * 0.28);
      final paint = Paint()
        ..color = color
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(Offset(0, y), Offset(size.width - head * 0.2, y), paint);
      final tip = Path()
        ..moveTo(size.width - head, y - head * 0.65)
        ..lineTo(size.width, y)
        ..lineTo(size.width - head, y + head * 0.65);
      canvas.drawPath(tip, paint);
      return;
    case ShapeType.triangle:
    case ShapeType.rightTriangle:
    case ShapeType.diamond:
    case ShapeType.pentagon:
    case ShapeType.hexagon:
    case ShapeType.octagon:
    case ShapeType.star:
    case ShapeType.burst:
    case ShapeType.heart:
    case ShapeType.arrowRight:
    case ShapeType.arrowLeft:
    case ShapeType.doubleArrow:
    case ShapeType.speechBubble:
    case ShapeType.cross:
    case ShapeType.polygon:
      final path = _shapeOutline(
        shape,
        size,
        sides: sides,
        cornerRadius: borderRadius * scale,
      );
      canvas.drawPath(path, fill);
      strokePath(path);
      return;
  }
}

/// Corner rounding radius makes the straight-edged shapes rounded. Shapes
/// without a regular polygon stack (hearts, arrows, cross, right triangle)
/// ignore it.
Path _shapeOutline(
  ShapeType shape,
  Size size, {
  required int sides,
  required double cornerRadius,
}) {
  if (shape == ShapeType.polygon) {
    return _roundedPolygon(
      size,
      sides.clamp(3, 17),
      cornerRadius,
      startAngle: -math.pi / 2,
    );
  }
  final (int count, double start)? regular = switch (shape) {
    ShapeType.triangle => (3, -math.pi / 2),
    ShapeType.diamond => (4, -math.pi / 2),
    ShapeType.pentagon => (5, -math.pi / 2),
    ShapeType.hexagon => (6, 0),
    ShapeType.octagon => (8, math.pi / 8),
    _ => null,
  };
  if (regular != null && cornerRadius > 0.1) {
    return _roundedPolygon(
      size,
      regular.$1,
      cornerRadius,
      startAngle: regular.$2,
    );
  }
  return buildShapePath(shape, size, sides: sides);
}

/// Draws [path] with a solid, dashed, or dotted stroke. Dotted uses a tiny
/// dash plus round caps so each dash renders as a dot.
void _drawStyledStroke(
  Canvas canvas,
  Path path,
  Paint paint,
  StrokeStyle style,
  double width,
) {
  if (style == StrokeStyle.solid) {
    canvas.drawPath(path, paint);
    return;
  }
  final double dash;
  final double gap;
  switch (style) {
    case StrokeStyle.longDash:
      dash = math.max(width * 3.2, 6.0);
      gap = math.max(width * 1.6, 4.0);
    case StrokeStyle.shortDash:
      dash = math.max(width * 1.2, 3.0);
      gap = math.max(width * 1.0, 3.0);
    case StrokeStyle.dotted:
      dash = 0.1;
      gap = math.max(width * 1.8, 3.0);
    case StrokeStyle.solid:
    case StrokeStyle.none:
      canvas.drawPath(path, paint);
      return;
  }
  canvas.drawPath(_dashPath(path, dash: dash, gap: gap), paint);
}

/// Splits [source] into dashes of [dash] length separated by [gap].
Path _dashPath(Path source, {required double dash, required double gap}) {
  final out = Path();
  for (final metric in source.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final end = math.min(distance + dash, metric.length);
      out.addPath(metric.extractPath(distance, end), Offset.zero);
      distance = end + gap;
    }
  }
  return out;
}

/// Builds a closed vector [Path] for polygon/callout/symbol shapes.
Path buildShapePath(ShapeType shape, Size size, {int sides = 4}) {
  final w = size.width;
  final h = size.height;
  switch (shape) {
    case ShapeType.triangle:
      return Path()
        ..moveTo(w / 2, 0)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
    case ShapeType.rightTriangle:
      return Path()
        ..moveTo(0, 0)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
    case ShapeType.diamond:
      return Path()
        ..moveTo(w / 2, 0)
        ..lineTo(w, h / 2)
        ..lineTo(w / 2, h)
        ..lineTo(0, h / 2)
        ..close();
    case ShapeType.polygon:
      return _regularPolygon(size, sides.clamp(3, 17), startAngle: -math.pi / 2);
    case ShapeType.pentagon:
      return _regularPolygon(size, 5, startAngle: -math.pi / 2);
    case ShapeType.hexagon:
      return _regularPolygon(size, 6, startAngle: 0);
    case ShapeType.octagon:
      return _regularPolygon(size, 8, startAngle: math.pi / 8);
    case ShapeType.star:
      return _starPath(size, points: 5, innerRatio: 0.42);
    case ShapeType.burst:
      return _starPath(size, points: 12, innerRatio: 0.72);
    case ShapeType.heart:
      return Path()
        ..moveTo(w * 0.5, h * 0.9)
        ..cubicTo(w * 0.05, h * 0.62, 0, h * 0.25, w * 0.26, h * 0.14)
        ..cubicTo(w * 0.4, h * 0.08, w * 0.5, h * 0.2, w * 0.5, h * 0.3)
        ..cubicTo(w * 0.5, h * 0.2, w * 0.6, h * 0.08, w * 0.74, h * 0.14)
        ..cubicTo(w, h * 0.25, w * 0.95, h * 0.62, w * 0.5, h * 0.9)
        ..close();
    case ShapeType.arrowRight:
      return Path()
        ..moveTo(0, h * 0.3)
        ..lineTo(w * 0.58, h * 0.3)
        ..lineTo(w * 0.58, h * 0.08)
        ..lineTo(w, h * 0.5)
        ..lineTo(w * 0.58, h * 0.92)
        ..lineTo(w * 0.58, h * 0.7)
        ..lineTo(0, h * 0.7)
        ..close();
    case ShapeType.arrowLeft:
      return Path()
        ..moveTo(w, h * 0.3)
        ..lineTo(w * 0.42, h * 0.3)
        ..lineTo(w * 0.42, h * 0.08)
        ..lineTo(0, h * 0.5)
        ..lineTo(w * 0.42, h * 0.92)
        ..lineTo(w * 0.42, h * 0.7)
        ..lineTo(w, h * 0.7)
        ..close();
    case ShapeType.doubleArrow:
      return Path()
        ..moveTo(0, h * 0.5)
        ..lineTo(w * 0.26, h * 0.12)
        ..lineTo(w * 0.26, h * 0.34)
        ..lineTo(w * 0.74, h * 0.34)
        ..lineTo(w * 0.74, h * 0.12)
        ..lineTo(w, h * 0.5)
        ..lineTo(w * 0.74, h * 0.88)
        ..lineTo(w * 0.74, h * 0.66)
        ..lineTo(w * 0.26, h * 0.66)
        ..lineTo(w * 0.26, h * 0.88)
        ..close();
    case ShapeType.speechBubble:
      final bubble = Rect.fromLTWH(0, 0, w, h * 0.76);
      final r = Radius.circular(math.min(w, h) * 0.18);
      final path = Path()..addRRect(RRect.fromRectAndRadius(bubble, r));
      path
        ..moveTo(w * 0.24, h * 0.72)
        ..lineTo(w * 0.16, h)
        ..lineTo(w * 0.42, h * 0.72)
        ..close();
      return path;
    case ShapeType.cross:
      return Path()
        ..moveTo(w * 0.34, 0)
        ..lineTo(w * 0.66, 0)
        ..lineTo(w * 0.66, h * 0.34)
        ..lineTo(w, h * 0.34)
        ..lineTo(w, h * 0.66)
        ..lineTo(w * 0.66, h * 0.66)
        ..lineTo(w * 0.66, h)
        ..lineTo(w * 0.34, h)
        ..lineTo(w * 0.34, h * 0.66)
        ..lineTo(0, h * 0.66)
        ..lineTo(0, h * 0.34)
        ..lineTo(w * 0.34, h * 0.34)
        ..close();
    case ShapeType.rectangle:
    case ShapeType.roundedRect:
    case ShapeType.circle:
    case ShapeType.line:
    case ShapeType.dashedLine:
    case ShapeType.arrowLine:
      return Path()..addRect(Rect.fromLTWH(0, 0, w, h));
  }
}

Path _regularPolygon(Size size, int sides, {double startAngle = 0}) {
  final cx = size.width / 2;
  final cy = size.height / 2;
  final rx = size.width / 2;
  final ry = size.height / 2;
  final path = Path();
  for (var i = 0; i < sides; i++) {
    final angle = startAngle + (2 * math.pi * i / sides);
    final x = cx + rx * math.cos(angle);
    final y = cy + ry * math.sin(angle);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}

/// Regular [sides]-gon inscribed in [size] with rounded corners. Each vertex
/// is trimmed by [radius] along its edges and joined with a quadratic curve
/// through the corner.
Path _roundedPolygon(
  Size size,
  int sides,
  double radius, {
  double startAngle = 0,
}) {
  final cx = size.width / 2;
  final cy = size.height / 2;
  final rx = size.width / 2;
  final ry = size.height / 2;
  final points = <Offset>[
    for (var i = 0; i < sides; i++)
      Offset(
        cx + rx * math.cos(startAngle + 2 * math.pi * i / sides),
        cy + ry * math.sin(startAngle + 2 * math.pi * i / sides),
      ),
  ];
  final path = Path();
  for (var i = 0; i < points.length; i++) {
    final prev = points[(i - 1 + points.length) % points.length];
    final corner = points[i];
    final next = points[(i + 1) % points.length];
    final toPrev = prev - corner;
    final toNext = next - corner;
    final lenPrev = toPrev.distance;
    final lenNext = toNext.distance;
    if (lenPrev == 0 || lenNext == 0) continue;
    final trim = math.min(radius, math.min(lenPrev, lenNext) / 2);
    final before = corner + toPrev / lenPrev * trim;
    final after = corner + toNext / lenNext * trim;
    if (i == 0) {
      path.moveTo(before.dx, before.dy);
    } else {
      path.lineTo(before.dx, before.dy);
    }
    if (trim > 0.01) {
      path.quadraticBezierTo(corner.dx, corner.dy, after.dx, after.dy);
    } else {
      path.lineTo(after.dx, after.dy);
    }
  }
  path.close();
  return path;
}

Path _starPath(Size size, {required int points, required double innerRatio}) {
  final cx = size.width / 2;
  final cy = size.height / 2;
  final rx = size.width / 2;
  final ry = size.height / 2;
  final total = points * 2;
  final path = Path();
  for (var i = 0; i < total; i++) {
    final angle = (i * math.pi / points) - math.pi / 2;
    final scale = i.isEven ? 1.0 : innerRatio;
    final x = cx + rx * scale * math.cos(angle);
    final y = cy + ry * scale * math.sin(angle);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}

/// Compact live thumbnail widget for any [ShapeType] in the Elements picker.
class ShapeIconPreview extends StatelessWidget {
  const ShapeIconPreview({
    super.key,
    required this.shape,
    this.color = const Color(0xFF171513),
    this.size = 38,
  });

  final ShapeType shape;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isLine =
        shape == ShapeType.line ||
        shape == ShapeType.dashedLine ||
        shape == ShapeType.arrowLine;
    return SizedBox(
      width: size,
      height: isLine ? size * 0.6 : size,
      child: CustomPaint(
        painter: _IconShapePainter(shape: shape, color: color),
      ),
    );
  }
}

/// Shared [CustomPainter] for rendering an [EditorElement] shape in both the
/// live editor canvas and scaled miniature previews.
class EditorShapePainter extends CustomPainter {
  /// Snapshots the painted properties at construction. Elements are mutated
  /// in place (no copies), so old and new painters would otherwise share the
  /// same object and shouldRepaint could never detect a change — which made
  /// color edits invisible until some other repaint (e.g. a resize).
  EditorShapePainter(EditorElement element, this.scale)
    : _shape = element.shape ?? ShapeType.rectangle,
      _showFill =
          element.filled ||
          element.shape == ShapeType.line ||
          element.shape == ShapeType.dashedLine ||
          element.shape == ShapeType.arrowLine,
      _color = element.color,
      _gradientEndColor = element.gradientEndColor,
      _gradientStyle = element.gradientStyle,
      _strokeColor = element.strokeColor,
      _strokeWidth = element.strokeWidth,
      _strokeStyle = element.strokeStyle,
      _borderRadius = element.borderRadius,
      _sides = element.sides;

  final ShapeType _shape;
  final bool _showFill;
  final Color _color;
  final Color? _gradientEndColor;
  final GradientStyle _gradientStyle;
  final Color? _strokeColor;
  final double _strokeWidth;
  final StrokeStyle _strokeStyle;
  final double _borderRadius;
  final int _sides;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    paintEditorShape(
      canvas,
      size,
      shape: _shape,
      color: _showFill ? _color : Colors.transparent,
      gradientEndColor: _showFill ? _gradientEndColor : null,
      gradientStyle: _gradientStyle,
      strokeColor: _strokeColor,
      strokeWidth: _strokeWidth,
      strokeStyle: _strokeStyle,
      borderRadius: _borderRadius,
      sides: _sides,
      scale: scale,
    );
  }

  @override
  bool shouldRepaint(covariant EditorShapePainter oldDelegate) =>
      oldDelegate.scale != scale ||
      oldDelegate._shape != _shape ||
      oldDelegate._showFill != _showFill ||
      oldDelegate._color != _color ||
      oldDelegate._gradientEndColor != _gradientEndColor ||
      oldDelegate._gradientStyle != _gradientStyle ||
      oldDelegate._strokeColor != _strokeColor ||
      oldDelegate._strokeWidth != _strokeWidth ||
      oldDelegate._strokeStyle != _strokeStyle ||
      oldDelegate._borderRadius != _borderRadius ||
      oldDelegate._sides != _sides;
}

class _IconShapePainter extends CustomPainter {
  const _IconShapePainter({required this.shape, required this.color});

  final ShapeType shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    paintEditorShape(
      canvas,
      size,
      shape: shape,
      color: color,
      strokeWidth: 3.2,
      sides: shape == ShapeType.polygon ? 7 : 4,
      scale: 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant _IconShapePainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.color != color;
}
