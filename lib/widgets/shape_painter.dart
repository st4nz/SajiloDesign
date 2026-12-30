import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/editor_element.dart';
import 'dash_path.dart';

/// Smooth cubic-eased vertical scrim gradient (eliminates banding/kinks).
LinearGradient buildSmoothFadeGradient(Color start, Color end) {
  final (stops, colors) = _easedStops(start, end);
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
    case ShapeType.dottedLine:
      final y = size.height / 2;
      final gap = math.max(lineWidth * 2.1, 8.0 * scale);
      final paint = Paint()
        ..color = color
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round;
      var x = lineWidth / 2;
      while (x <= size.width - lineWidth / 2) {
        canvas.drawLine(Offset(x, y), Offset(x + 0.1, y), paint);
        x += gap;
      }
      return;
    case ShapeType.doubleArrowLine:
      final y = size.height / 2;
      final head = math.min(size.height * 0.42, size.width * 0.24);
      final paint = Paint()
        ..color = color
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(head * 0.2, y),
        Offset(size.width - head * 0.2, y),
        paint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(head, y - head * 0.65)
          ..lineTo(0, y)
          ..lineTo(head, y + head * 0.65),
        paint,
      );
      canvas.drawPath(
        Path()
          ..moveTo(size.width - head, y - head * 0.65)
          ..lineTo(size.width, y)
          ..lineTo(size.width - head, y + head * 0.65),
        paint,
      );
      return;
    case ShapeType.elbowLine:
      final paint = Paint()
        ..color = color
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(
        Path()
          ..moveTo(lineWidth / 2, size.height * 0.2)
          ..lineTo(size.width * 0.5, size.height * 0.2)
          ..lineTo(size.width * 0.5, size.height * 0.8)
          ..lineTo(size.width - lineWidth / 2, size.height * 0.8),
        paint,
      );
      return;
    case ShapeType.curvedLine:
      final paint = Paint()
        ..color = color
        ..strokeWidth = lineWidth
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      canvas.drawPath(
        Path()
          ..moveTo(lineWidth / 2, size.height * 0.85)
          ..quadraticBezierTo(
            size.width * 0.22,
            size.height * 0.15,
            size.width - lineWidth / 2,
            size.height * 0.15,
          ),
        paint,
      );
      return;
    case ShapeType.cloudOutline:
      final path = _cloudPath(size, style: 0);
      final outlineW = scaledStroke > 0 ? scaledStroke : math.max(size.shortestSide * 0.08, 2.0 * scale);
      canvas.drawPath(
        path,
        Paint()
          ..color = strokeColor ?? color
          ..style = PaintingStyle.stroke
          ..strokeWidth = outlineW
          ..strokeJoin = StrokeJoin.round,
      );
      return;
    case ShapeType.flowDatabase:
      final rx = size.width * 0.46;
      final ry = size.height * 0.14;
      final cx = size.width / 2;
      final body = Path()
        ..moveTo(cx - rx, ry)
        ..lineTo(cx - rx, size.height - ry)
        ..arcTo(
          Rect.fromCenter(center: Offset(cx, size.height - ry), width: rx * 2, height: ry * 2),
          math.pi,
          -math.pi,
          false,
        )
        ..lineTo(cx + rx, ry)
        ..arcTo(
          Rect.fromCenter(center: Offset(cx, ry), width: rx * 2, height: ry * 2),
          0,
          -math.pi,
          false,
        )
        ..close();
      canvas.drawPath(body, fill);
      strokePath(body);
      final ringPaint = Paint()
        ..color = strokeColor ?? (color.computeLuminance() > 0.5 ? Colors.black26 : Colors.white54)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(size.shortestSide * 0.045, 1.5 * scale);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(cx, ry), width: rx * 2, height: ry * 2),
        0,
        math.pi,
        false,
        ringPaint,
      );
      return;
    case ShapeType.triangle:
    case ShapeType.rightTriangle:
    case ShapeType.oval:
    case ShapeType.diamond:
    case ShapeType.pentagon:
    case ShapeType.hexagon:
    case ShapeType.heptagon:
    case ShapeType.octagon:
    case ShapeType.parallelogram:
    case ShapeType.trapezoid:
    case ShapeType.star:
    case ShapeType.star4:
    case ShapeType.star6:
    case ShapeType.star8:
    case ShapeType.sparkle:
    case ShapeType.burst:
    case ShapeType.heart:
    case ShapeType.heartTall:
    case ShapeType.heartWide:
    case ShapeType.heartDouble:
    case ShapeType.arrowRight:
    case ShapeType.arrowLeft:
    case ShapeType.arrowUp:
    case ShapeType.arrowDown:
    case ShapeType.doubleArrow:
    case ShapeType.chevronRight:
    case ShapeType.flowProcess:
    case ShapeType.flowDecision:
    case ShapeType.flowTerminator:
    case ShapeType.flowDocument:
    case ShapeType.flowData:
    case ShapeType.speechBubble:
    case ShapeType.speechOval:
    case ShapeType.thoughtBubble:
    case ShapeType.speechSquare:
    case ShapeType.calloutPointer:
    case ShapeType.cloud:
    case ShapeType.cloudFluffy:
    case ShapeType.cloudPuff:
    case ShapeType.bannerRibbon:
    case ShapeType.bannerFlag:
    case ShapeType.bannerBookmark:
    case ShapeType.bannerTag:
    case ShapeType.teardrop:
    case ShapeType.teardropWide:
    case ShapeType.dropPin:
    case ShapeType.teardropLeaf:
    case ShapeType.cog6:
    case ShapeType.cog8:
    case ShapeType.cog12:
    case ShapeType.gearSoft:
    case ShapeType.squareStar4:
    case ShapeType.squareStar8:
    case ShapeType.squareStar12:
    case ShapeType.squircleStar:
    case ShapeType.blob1:
    case ShapeType.blob2:
    case ShapeType.blob3:
    case ShapeType.pebble:
    case ShapeType.kidney:
    case ShapeType.arch:
    case ShapeType.semicircle:
    case ShapeType.quarterCircle:
    case ShapeType.crescent:
    case ShapeType.wave:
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
    ShapeType.heptagon => (7, -math.pi / 2),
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
  canvas.drawPath(dashPath(path, dash: dash, gap: gap), paint);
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
    case ShapeType.oval:
      return Path()..addOval(Rect.fromLTWH(0, h * 0.16, w, h * 0.68));
    case ShapeType.heptagon:
      return _regularPolygon(size, 7, startAngle: -math.pi / 2);
    case ShapeType.parallelogram:
      return Path()
        ..moveTo(w * 0.2, h * 0.12)
        ..lineTo(w, h * 0.12)
        ..lineTo(w * 0.8, h * 0.88)
        ..lineTo(0, h * 0.88)
        ..close();
    case ShapeType.trapezoid:
      return Path()
        ..moveTo(w * 0.2, h * 0.14)
        ..lineTo(w * 0.8, h * 0.14)
        ..lineTo(w, h * 0.86)
        ..lineTo(0, h * 0.86)
        ..close();
    case ShapeType.star:
      return _starPath(size, points: 5, innerRatio: 0.42);
    case ShapeType.star4:
      return _starPath(size, points: 4, innerRatio: 0.36);
    case ShapeType.star6:
      return _starPath(size, points: 6, innerRatio: 0.5);
    case ShapeType.star8:
      return _starPath(size, points: 8, innerRatio: 0.56);
    case ShapeType.sparkle:
      return Path()
        ..moveTo(w * 0.5, 0)
        ..quadraticBezierTo(w * 0.54, h * 0.46, w, h * 0.5)
        ..quadraticBezierTo(w * 0.54, h * 0.54, w * 0.5, h)
        ..quadraticBezierTo(w * 0.46, h * 0.54, 0, h * 0.5)
        ..quadraticBezierTo(w * 0.46, h * 0.46, w * 0.5, 0)
        ..close();
    case ShapeType.burst:
      return _starPath(size, points: 12, innerRatio: 0.72);
    case ShapeType.heart:
      return _heartPath(size, topY: 0.14, sideX: 0.0, bottomY: 0.9);
    case ShapeType.heartTall:
      return _heartPath(size, topY: 0.04, sideX: 0.12, bottomY: 0.98);
    case ShapeType.heartWide:
      return _heartPath(size, topY: 0.22, sideX: -0.02, bottomY: 0.84);
    case ShapeType.heartDouble:
      return Path()
        ..addPath(
          _heartPath(Size(w * 0.68, h * 0.68), topY: 0.14, sideX: 0.0, bottomY: 0.9)
              .shift(Offset(0, h * 0.08)),
          Offset.zero,
        )
        ..addPath(
          _heartPath(Size(w * 0.58, h * 0.58), topY: 0.14, sideX: 0.0, bottomY: 0.9)
              .shift(Offset(w * 0.42, h * 0.34)),
          Offset.zero,
        );
    case ShapeType.arrowUp:
      return Path()
        ..moveTo(w * 0.5, 0)
        ..lineTo(w * 0.92, h * 0.42)
        ..lineTo(w * 0.7, h * 0.42)
        ..lineTo(w * 0.7, h)
        ..lineTo(w * 0.3, h)
        ..lineTo(w * 0.3, h * 0.42)
        ..lineTo(w * 0.08, h * 0.42)
        ..close();
    case ShapeType.arrowDown:
      return Path()
        ..moveTo(w * 0.3, 0)
        ..lineTo(w * 0.7, 0)
        ..lineTo(w * 0.7, h * 0.58)
        ..lineTo(w * 0.92, h * 0.58)
        ..lineTo(w * 0.5, h)
        ..lineTo(w * 0.08, h * 0.58)
        ..lineTo(w * 0.3, h * 0.58)
        ..close();
    case ShapeType.chevronRight:
      return Path()
        ..moveTo(w * 0.14, h * 0.1)
        ..lineTo(w * 0.46, h * 0.1)
        ..lineTo(w * 0.88, h * 0.5)
        ..lineTo(w * 0.46, h * 0.9)
        ..lineTo(w * 0.14, h * 0.9)
        ..lineTo(w * 0.54, h * 0.5)
        ..close();
    case ShapeType.flowProcess:
      return Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, h * 0.16, w, h * 0.68),
            Radius.circular(math.min(w, h) * 0.08),
          ),
        );
    case ShapeType.flowDecision:
      return Path()
        ..moveTo(w * 0.5, h * 0.06)
        ..lineTo(w, h * 0.5)
        ..lineTo(w * 0.5, h * 0.94)
        ..lineTo(0, h * 0.5)
        ..close();
    case ShapeType.flowTerminator:
      return Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(0, h * 0.22, w, h * 0.56),
            Radius.circular(h * 0.28),
          ),
        );
    case ShapeType.flowDocument:
      return Path()
        ..moveTo(0, h * 0.14)
        ..lineTo(w, h * 0.14)
        ..lineTo(w, h * 0.78)
        ..cubicTo(w * 0.72, h * 0.66, w * 0.28, h * 0.98, 0, h * 0.82)
        ..close();
    case ShapeType.flowData:
      return Path()
        ..moveTo(w * 0.18, h * 0.18)
        ..lineTo(w, h * 0.18)
        ..lineTo(w * 0.82, h * 0.82)
        ..lineTo(0, h * 0.82)
        ..close();
    case ShapeType.flowDatabase:
      return Path()..addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, h), Radius.circular(w * 0.2)));
    case ShapeType.speechOval:
      return Path()
        ..addOval(Rect.fromLTWH(0, 0, w, h * 0.76))
        ..moveTo(w * 0.28, h * 0.66)
        ..lineTo(w * 0.16, h)
        ..lineTo(w * 0.46, h * 0.72)
        ..close();
    case ShapeType.thoughtBubble:
      return _cloudPath(Size(w, h * 0.74), style: 1)
        ..addOval(Rect.fromCenter(center: Offset(w * 0.34, h * 0.8), width: w * 0.16, height: h * 0.14))
        ..addOval(Rect.fromCenter(center: Offset(w * 0.22, h * 0.93), width: w * 0.1, height: h * 0.09));
    case ShapeType.speechSquare:
      return Path()
        ..addRect(Rect.fromLTWH(0, 0, w, h * 0.74))
        ..moveTo(w * 0.62, h * 0.74)
        ..lineTo(w * 0.8, h)
        ..lineTo(w * 0.46, h * 0.74)
        ..close();
    case ShapeType.calloutPointer:
      final bubble = Rect.fromLTWH(0, 0, w, h * 0.74);
      final r = Radius.circular(math.min(w, h) * 0.14);
      return Path()
        ..addRRect(RRect.fromRectAndRadius(bubble, r))
        ..moveTo(w * 0.36, h * 0.72)
        ..lineTo(w * 0.5, h)
        ..lineTo(w * 0.64, h * 0.72)
        ..close();
    case ShapeType.cloud:
    case ShapeType.cloudOutline:
      return _cloudPath(size, style: 0);
    case ShapeType.cloudFluffy:
      return _cloudPath(size, style: 1);
    case ShapeType.cloudPuff:
      return _cloudPath(size, style: 2);
    case ShapeType.bannerRibbon:
      return Path()
        ..moveTo(0, h * 0.22)
        ..lineTo(w, h * 0.22)
        ..lineTo(w * 0.86, h * 0.5)
        ..lineTo(w, h * 0.78)
        ..lineTo(0, h * 0.78)
        ..lineTo(w * 0.14, h * 0.5)
        ..close();
    case ShapeType.bannerFlag:
      return Path()
        ..moveTo(0, h * 0.2)
        ..lineTo(w * 0.76, h * 0.2)
        ..lineTo(w, h * 0.5)
        ..lineTo(w * 0.76, h * 0.8)
        ..lineTo(0, h * 0.8)
        ..close();
    case ShapeType.bannerBookmark:
      return Path()
        ..moveTo(w * 0.16, 0)
        ..lineTo(w * 0.84, 0)
        ..lineTo(w * 0.84, h)
        ..lineTo(w * 0.5, h * 0.74)
        ..lineTo(w * 0.16, h)
        ..close();
    case ShapeType.bannerTag:
      return Path()
        ..moveTo(0, h * 0.24)
        ..lineTo(w * 0.72, h * 0.24)
        ..lineTo(w, h * 0.5)
        ..lineTo(w * 0.72, h * 0.76)
        ..lineTo(0, h * 0.76)
        ..close();
    case ShapeType.teardrop:
      return Path()
        ..moveTo(w * 0.5, h * 0.04)
        ..cubicTo(w * 0.86, h * 0.48, w * 0.9, h * 0.96, w * 0.5, h * 0.96)
        ..cubicTo(w * 0.1, h * 0.96, w * 0.14, h * 0.48, w * 0.5, h * 0.04)
        ..close();
    case ShapeType.teardropWide:
      return Path()
        ..moveTo(w * 0.5, h * 0.1)
        ..cubicTo(w * 0.98, h * 0.46, w * 0.98, h * 0.96, w * 0.5, h * 0.96)
        ..cubicTo(w * 0.02, h * 0.96, w * 0.02, h * 0.46, w * 0.5, h * 0.1)
        ..close();
    case ShapeType.dropPin:
      final outer = Path()
        ..moveTo(w * 0.5, h)
        ..cubicTo(w * 0.12, h * 0.62, w * 0.12, h * 0.06, w * 0.5, h * 0.04)
        ..cubicTo(w * 0.88, h * 0.06, w * 0.88, h * 0.62, w * 0.5, h)
        ..close();
      outer.fillType = PathFillType.evenOdd;
      outer.addOval(
        Rect.fromCenter(center: Offset(w * 0.5, h * 0.36), width: w * 0.28, height: h * 0.28),
      );
      return outer;
    case ShapeType.teardropLeaf:
      return Path()
        ..moveTo(w * 0.12, h * 0.88)
        ..cubicTo(w * 0.06, h * 0.24, w * 0.52, h * 0.06, w * 0.9, h * 0.1)
        ..cubicTo(w * 0.92, h * 0.56, w * 0.72, h * 0.94, w * 0.12, h * 0.88)
        ..close();
    case ShapeType.cog6:
      return _cogPath(size, teeth: 6, innerHole: 0.24);
    case ShapeType.cog8:
      return _cogPath(size, teeth: 8, innerHole: 0.22);
    case ShapeType.cog12:
      return _cogPath(size, teeth: 12, innerHole: 0.26);
    case ShapeType.gearSoft:
      return _cogPath(size, teeth: 8, innerHole: 0.0, innerRatio: 0.78);
    case ShapeType.squareStar4:
      return _squareStarPath(size, points: 4, innerRatio: 0.52);
    case ShapeType.squareStar8:
      return _squareStarPath(size, points: 8, innerRatio: 0.7);
    case ShapeType.squareStar12:
      return _squareStarPath(size, points: 12, innerRatio: 0.8);
    case ShapeType.squircleStar:
      return _cogPath(size, teeth: 4, innerHole: 0.0, innerRatio: 0.74);
    case ShapeType.blob1:
      return _blobPath(size, seed: 1);
    case ShapeType.blob2:
      return _blobPath(size, seed: 2);
    case ShapeType.blob3:
      return _blobPath(size, seed: 3);
    case ShapeType.pebble:
      return _blobPath(size, seed: 4);
    case ShapeType.kidney:
      return Path()
        ..moveTo(w * 0.28, h * 0.14)
        ..cubicTo(w * 0.72, h * 0.02, w * 1.0, h * 0.3, w * 0.88, h * 0.66)
        ..cubicTo(w * 0.76, h * 0.98, w * 0.2, h * 0.98, w * 0.12, h * 0.68)
        ..cubicTo(w * 0.04, h * 0.44, w * 0.48, h * 0.56, w * 0.46, h * 0.4)
        ..cubicTo(w * 0.44, h * 0.26, w * 0.04, h * 0.26, w * 0.28, h * 0.14)
        ..close();
    case ShapeType.arch:
      final r = w * 0.48;
      return Path()
        ..moveTo(w * 0.02, h)
        ..lineTo(w * 0.02, r)
        ..arcTo(Rect.fromLTWH(w * 0.02, 0, r * 2, r * 2), math.pi, math.pi, false)
        ..lineTo(w * 0.98, h)
        ..close();
    case ShapeType.semicircle:
      return Path()
        ..moveTo(0, h * 0.78)
        ..arcTo(Rect.fromLTWH(0, h * 0.22, w, h * 1.12), math.pi, math.pi, false)
        ..close();
    case ShapeType.quarterCircle:
      return Path()
        ..moveTo(w * 0.08, h * 0.92)
        ..lineTo(w * 0.08, h * 0.08)
        ..arcTo(
          Rect.fromLTWH(w * 0.08 - w * 0.84, h * 0.08, w * 1.68, h * 1.68),
          -math.pi / 2,
          math.pi / 2,
          false,
        )
        ..close();
    case ShapeType.crescent:
      final outer = Path()..addOval(Rect.fromLTWH(w * 0.08, h * 0.06, w * 0.86, h * 0.88));
      final cutout = Path()..addOval(Rect.fromLTWH(w * 0.34, h * 0.04, w * 0.72, h * 0.78));
      return Path.combine(PathOperation.difference, outer, cutout);
    case ShapeType.wave:
      return Path()
        ..moveTo(0, h * 0.34)
        ..cubicTo(w * 0.28, h * 0.02, w * 0.72, h * 0.66, w, h * 0.34)
        ..lineTo(w, h * 0.74)
        ..cubicTo(w * 0.72, h * 1.04, w * 0.28, h * 0.42, 0, h * 0.74)
        ..close();
    case ShapeType.dottedLine:
    case ShapeType.doubleArrowLine:
    case ShapeType.elbowLine:
    case ShapeType.curvedLine:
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

Path _heartPath(
  Size size, {
  required double topY,
  required double sideX,
  required double bottomY,
}) {
  final w = size.width;
  final h = size.height;
  return Path()
    ..moveTo(w * 0.5, h * bottomY)
    ..cubicTo(w * (0.05 + sideX), h * 0.62, w * sideX, h * 0.25, w * 0.26, h * topY)
    ..cubicTo(w * 0.4, h * (topY - 0.06), w * 0.5, h * (topY + 0.06), w * 0.5, h * (topY + 0.16))
    ..cubicTo(w * 0.5, h * (topY + 0.06), w * 0.6, h * (topY - 0.06), w * 0.74, h * topY)
    ..cubicTo(w * (1 - sideX), h * 0.25, w * (0.95 - sideX), h * 0.62, w * 0.5, h * bottomY)
    ..close();
}

Path _cloudPath(Size size, {required int style}) {
  final w = size.width;
  final h = size.height;
  final p = Path();
  if (style == 1) {
    p.addOval(Rect.fromCenter(center: Offset(w * 0.28, h * 0.58), width: w * 0.44, height: h * 0.48));
    p.addOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.36), width: w * 0.46, height: h * 0.48));
    p.addOval(Rect.fromCenter(center: Offset(w * 0.72, h * 0.58), width: w * 0.44, height: h * 0.48));
    p.addOval(Rect.fromCenter(center: Offset(w * 0.5, h * 0.64), width: w * 0.56, height: h * 0.4));
    return p;
  }
  if (style == 2) {
    p.addOval(Rect.fromCenter(center: Offset(w * 0.24, h * 0.56), width: w * 0.34, height: h * 0.36));
    p.addOval(Rect.fromCenter(center: Offset(w * 0.44, h * 0.38), width: w * 0.38, height: h * 0.42));
    p.addOval(Rect.fromCenter(center: Offset(w * 0.68, h * 0.44), width: w * 0.34, height: h * 0.38));
    p.addOval(Rect.fromCenter(center: Offset(w * 0.78, h * 0.64), width: w * 0.32, height: h * 0.32));
    p.addOval(Rect.fromCenter(center: Offset(w * 0.48, h * 0.66), width: w * 0.56, height: h * 0.36));
    return p;
  }
  // Classic flat-bottom cloud.
  p.addRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.06, h * 0.46, w * 0.88, h * 0.36),
      Radius.circular(h * 0.18),
    ),
  );
  p.addOval(Rect.fromCenter(center: Offset(w * 0.34, h * 0.46), width: w * 0.36, height: h * 0.38));
  p.addOval(Rect.fromCenter(center: Offset(w * 0.58, h * 0.38), width: w * 0.42, height: h * 0.48));
  return p;
}

Path _cogPath(
  Size size, {
  required int teeth,
  required double innerHole,
  double innerRatio = 0.76,
}) {
  final cx = size.width / 2;
  final cy = size.height / 2;
  final rx = size.width / 2;
  final ry = size.height / 2;
  final steps = teeth * 4;
  final path = Path();
  for (var i = 0; i < steps; i++) {
    final slot = i % 4;
    final rScale = (slot == 1 || slot == 2) ? 1.0 : innerRatio;
    final angle = (2 * math.pi * i / steps) - math.pi / 2;
    final x = cx + rx * rScale * math.cos(angle);
    final y = cy + ry * rScale * math.sin(angle);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  if (innerHole > 0) {
    path.fillType = PathFillType.evenOdd;
    path.addOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: size.width * innerHole * 2,
        height: size.height * innerHole * 2,
      ),
    );
  }
  return path;
}

Path _squareStarPath(
  Size size, {
  required int points,
  required double innerRatio,
}) {
  final cx = size.width / 2;
  final cy = size.height / 2;
  final rx = size.width / 2;
  final ry = size.height / 2;
  final total = points * 2;
  final path = Path();
  for (var i = 0; i < total; i++) {
    final angle = (i * math.pi / points) - math.pi / 4;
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

Path _blobPath(Size size, {required int seed}) {
  final cx = size.width / 2;
  final cy = size.height / 2;
  final rx = size.width * 0.44;
  final ry = size.height * 0.44;
  final radii = switch (seed) {
    1 => const [1.05, 0.84, 1.1, 0.78, 1.06, 0.9, 1.08, 0.82],
    2 => const [0.85, 1.12, 0.82, 1.08, 0.76, 1.1, 0.88, 1.02],
    3 => const [1.08, 0.96, 0.74, 1.04, 1.12, 0.82, 0.9, 1.06],
    _ => const [1.04, 0.98, 0.92, 1.06, 1.0, 0.88, 0.96, 1.02],
  };
  final pts = <Offset>[
    for (var i = 0; i < radii.length; i++)
      Offset(
        cx + rx * radii[i] * math.cos(2 * math.pi * i / radii.length),
        cy + ry * radii[i] * math.sin(2 * math.pi * i / radii.length),
      ),
  ];
  final path = Path();
  final n = pts.length;
  final start = Offset((pts[n - 1].dx + pts[0].dx) / 2, (pts[n - 1].dy + pts[0].dy) / 2);
  path.moveTo(start.dx, start.dy);
  for (var i = 0; i < n; i++) {
    final next = pts[(i + 1) % n];
    final mid = Offset((pts[i].dx + next.dx) / 2, (pts[i].dy + next.dy) / 2);
    path.quadraticBezierTo(pts[i].dx, pts[i].dy, mid.dx, mid.dy);
  }
  path.close();
  return path;
}

/// Returns true for horizontal line/connector shapes that use flat sizing.
bool isLineShape(ShapeType shape) =>
    shape == ShapeType.line ||
    shape == ShapeType.dashedLine ||
    shape == ShapeType.dottedLine ||
    shape == ShapeType.arrowLine ||
    shape == ShapeType.doubleArrowLine ||
    shape == ShapeType.elbowLine ||
    shape == ShapeType.curvedLine;

/// Compact live thumbnail widget for any [ShapeType] in the Elements picker.
class ShapeIconPreview extends StatelessWidget {
  const ShapeIconPreview({
    super.key,
    required this.shape,
    this.color,
    this.size = 38,
  });

  final ShapeType shape;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isLine = isLineShape(shape);
    return SizedBox(
      width: size,
      height: isLine ? size * 0.6 : size,
      child: CustomPaint(
        painter: _IconShapePainter(
          shape: shape,
          color: color ?? Theme.of(context).colorScheme.onSurface,
        ),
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
          isLineShape(element.shape ?? ShapeType.rectangle),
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
