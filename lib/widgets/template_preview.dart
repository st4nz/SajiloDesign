import 'dart:io';

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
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

/// Renders a scaled miniature preview of a [TemplateItem]'s actual layers.
class TemplatePreview extends StatelessWidget {
  const TemplatePreview({
    super.key,
    required this.template,
    this.borderRadius = BorderRadius.zero,
  });

  final TemplateItem template;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final builder = template.buildElements;
    if (builder == null) {
      return ClipRRect(
        borderRadius: borderRadius,
        child: Container(
          color: template.color,
          alignment: Alignment.center,
          child: Icon(template.icon, color: Colors.white, size: 36),
        ),
      );
    }

    var idx = 0;
    final w = template.width.toDouble();
    final h = template.height.toDouble();
    final elements = builder(w, h, () => 'preview_${idx++}');
    return DesignPreview(
      width: w,
      height: h,
      backgroundColor: template.backgroundColor,
      elements: elements,
      borderRadius: borderRadius,
    );
  }
}

/// Renders a scaled miniature preview of any [Draft]'s actual layers.
class DraftPreview extends StatelessWidget {
  const DraftPreview({
    super.key,
    required this.draft,
    this.borderRadius = BorderRadius.zero,
  });

  final Draft draft;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return DesignPreview(
      width: draft.width.toDouble(),
      height: draft.height.toDouble(),
      backgroundColor: draft.backgroundColor,
      elements: draft.elements,
      borderRadius: borderRadius,
    );
  }
}

/// Shared scaled miniature renderer for templates and saved drafts.
class DesignPreview extends StatelessWidget {
  const DesignPreview({
    super.key,
    required this.width,
    required this.height,
    required this.backgroundColor,
    required this.elements,
    this.borderRadius = BorderRadius.zero,
  });

  final double width;
  final double height;
  final Color backgroundColor;
  final List<EditorElement> elements;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final sorted = [...elements]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        color: backgroundColor,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scaleX = constraints.maxWidth / width;
            final scaleY = constraints.maxHeight / height;
            final scale = scaleX < scaleY ? scaleX : scaleY;
            final offsetX = (constraints.maxWidth - width * scale) / 2;
            final offsetY = (constraints.maxHeight - height * scale) / 2;
            return Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  left: offsetX,
                  top: offsetY,
                  width: width * scale,
                  height: height * scale,
                  child: ClipRect(
                    child: Stack(
                      children: [
                        for (final e in sorted)
                          if (e.visible)
                            Positioned(
                              left: e.x * scale,
                              top: e.y * scale,
                              width: e.width * scale,
                              height: e.height * scale,
                              child: _PreviewLayer(element: e, scale: scale),
                            ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PreviewLayer extends StatelessWidget {
  const _PreviewLayer({required this.element, required this.scale});

  final EditorElement element;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final e = element;
    switch (e.type) {
      case ElementType.text:
        final isVariable = editorFonts.any(
          (f) => f.family == e.fontFamily && f.variableWeight,
        );
        final align = switch (e.textAlign) {
          'left' => TextAlign.left,
          'right' => TextAlign.right,
          _ => TextAlign.center,
        };
        final boxAlign = switch (e.textAlign) {
          'left' => Alignment.centerLeft,
          'right' => Alignment.centerRight,
          _ => Alignment.center,
        };
        return Container(
          alignment: boxAlign,
          child: Text(
            e.text,
            textAlign: align,
            style: TextStyle(
              fontSize: e.fontSize * scale,
              fontFamily: e.fontFamily,
              height: e.lineHeight,
              fontVariations: isVariable
                  ? [FontVariation('wght', e.bold ? 700 : 400)]
                  : null,
              color: e.color,
              fontWeight: e.bold ? FontWeight.bold : FontWeight.normal,
              fontStyle: e.italic ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        );
      case ElementType.shape:
        return CustomPaint(painter: _PreviewShapePainter(e, scale));
      case ElementType.image:
        final isCircle = e.shape == ShapeType.circle;
        final stroke = e.strokeWidth * scale;
        final path = e.imagePath;
        final content = path != null && path.startsWith('asset:')
            ? Image.asset(path.substring(6), fit: BoxFit.cover)
            : (path != null && File(path).existsSync())
            ? Image.file(File(path), fit: BoxFit.cover)
            : Container(
                color: e.color,
                alignment: (!isCircle && e.height > e.width * 0.9)
                    ? const Alignment(0, -0.58)
                    : Alignment.center,
                child: Icon(
                  PhosphorIconsRegular.image,
                  size: (e.width * scale * (isCircle ? 0.34 : 0.16)).clamp(
                    8.0,
                    28.0,
                  ),
                  color: const Color(0xFF171513).withValues(alpha: .38),
                ),
              );
        final clipped = isCircle ? ClipOval(child: content) : content;
        if (stroke <= 0 || e.strokeColor == null) return clipped;
        return Stack(
          fit: StackFit.expand,
          children: [
            clipped,
            DecoratedBox(
              decoration: BoxDecoration(
                shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                border: Border.all(color: e.strokeColor!, width: stroke),
              ),
            ),
          ],
        );
    }
  }
}

class _PreviewShapePainter extends CustomPainter {
  _PreviewShapePainter(this.e, this.scale);
  final EditorElement e;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..style = PaintingStyle.fill;
    if (e.gradientEndColor != null) {
      paint.shader = buildSmoothFadeGradient(
        e.color,
        e.gradientEndColor!,
      ).createShader(rect);
    } else {
      paint.color = e.color;
    }
    final scaledStroke = e.strokeWidth * scale;
    final strokeRect = scaledStroke > 0 ? rect.deflate(scaledStroke / 2) : rect;
    final stroke = Paint()
      ..color = e.strokeColor ?? Colors.transparent
      ..style = PaintingStyle.stroke
      ..strokeWidth = scaledStroke;
    if (e.shape == ShapeType.circle) {
      canvas.drawOval(rect, paint);
      if (scaledStroke > 0) canvas.drawOval(strokeRect, stroke);
    } else {
      canvas.drawRect(rect, paint);
      if (scaledStroke > 0) canvas.drawRect(strokeRect, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _PreviewShapePainter oldDelegate) =>
      oldDelegate.e != e || oldDelegate.scale != scale;
}
