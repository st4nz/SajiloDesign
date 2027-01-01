import 'dart:io';

import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import '../data/frames.dart';
import '../data/mockups.dart';
import '../models/draft.dart';
import '../models/editor_element.dart';
import 'chart_painter.dart';
import 'element_image.dart';
import 'element_style_helpers.dart';
import 'grid_placeholder_painter.dart';
import 'shape_painter.dart';
import 'table_painter.dart';

export 'shape_painter.dart' show buildSmoothFadeGradient;

/// Standard Canva-style preview height for aspect-normalized design cards.
const double kNormalizedDesignCardHeight = 196;

/// Returns a card width matching [width] × [height] at [cardHeight], clamped
/// so extreme banners and tall layouts remain balanced and tappable.
double normalizedDesignCardWidth(
  int width,
  int height, {
  double cardHeight = kNormalizedDesignCardHeight,
}) {
  final aspect = (width > 0 && height > 0) ? width / height : 1.0;
  return (cardHeight * aspect).clamp(cardHeight * 0.54, cardHeight * 1.78);
}

/// Template layers are immutable preview content: build once per template so
/// Home rails don't re-allocate every element on each rebuild.
final Map<TemplateItem, List<EditorElement>> _templatePreviewElements = {};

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

    final w = template.width.toDouble();
    final h = template.height.toDouble();
    final elements = _templatePreviewElements[template] ??= () {
      var idx = 0;
      return builder(w, h, () => 'preview_${idx++}');
    }();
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
    this.fullResolution = false,
  });

  final Draft draft;
  final BorderRadius borderRadius;
  final bool fullResolution;

  @override
  Widget build(BuildContext context) {
    return DesignPreview(
      width: draft.width.toDouble(),
      height: draft.height.toDouble(),
      backgroundColor: draft.backgroundColor,
      backgroundGradientEnd: draft.backgroundGradientEnd,
      backgroundImagePath: draft.backgroundImagePath,
      elements: draft.elements,
      borderRadius: borderRadius,
      fullResolution: fullResolution,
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
    this.backgroundGradientEnd,
    this.backgroundImagePath,
    this.borderRadius = BorderRadius.zero,
    this.fullResolution = false,
  });

  final double width;
  final double height;
  final Color backgroundColor;
  final Color? backgroundGradientEnd;
  final String? backgroundImagePath;
  final List<EditorElement> elements;
  final BorderRadius borderRadius;
  final bool fullResolution;

  static List<EditorElement> _sortedByZ(List<EditorElement> elements) {
    for (var i = 1; i < elements.length; i++) {
      if (elements[i].zIndex < elements[i - 1].zIndex) {
        return [...elements]..sort((a, b) => a.zIndex.compareTo(b.zIndex));
      }
    }
    return elements;
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sortedByZ(elements);
    final imagePath = backgroundImagePath;
    final hasImage = imagePath != null && imagePath.isNotEmpty;
    final gradient = backgroundGradientEnd;
    final hasGradient = !hasImage && gradient != null;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: borderRadius,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scaleX = constraints.maxWidth / width;
            final scaleY = constraints.maxHeight / height;
            final scale = scaleX < scaleY ? scaleX : scaleY;
            final offsetX = (constraints.maxWidth - width * scale) / 2;
            final offsetY = (constraints.maxHeight - height * scale) / 2;
            final bgProvider = hasImage
                ? (fullResolution
                      ? FileImage(File(imagePath)) as ImageProvider
                      : ResizeImage.resizeIfNeeded(
                          (constraints.maxWidth * dpr)
                              .round()
                              .clamp(128, 1080),
                          null,
                          FileImage(File(imagePath)),
                        ))
                : null;
            return Container(
              decoration: BoxDecoration(
                color: hasGradient ? null : backgroundColor,
                gradient: hasGradient
                    ? LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [backgroundColor, gradient],
                      )
                    : null,
                image: bgProvider != null
                    ? DecorationImage(
                        image: bgProvider,
                        fit: BoxFit.cover,
                        onError: (_, _) {},
                      )
                    : null,
              ),
              child: Stack(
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
                                child: () {
                                  final layer = applyElementBlendMode(
                                    e.opacity >= 0.999
                                        ? _PreviewLayer(element: e, scale: scale)
                                        : Opacity(
                                            opacity: e.opacity.clamp(0.0, 1.0),
                                            child: _PreviewLayer(
                                              element: e,
                                              scale: scale,
                                            ),
                                          ),
                                    e.blendMode,
                                  );
                                  return e.rotation.abs() < 1e-4
                                      ? layer
                                      : Transform.rotate(
                                          angle: e.rotation,
                                          child: layer,
                                        );
                                }(),
                              ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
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
        final displayText = displayElementText(e);
        final textStyle = buildElementTextStyle(e, scale);
        if (e.textCurve.abs() >= 1.0) {
          return CustomPaint(
            painter: CurvedTextPainter(
              text: displayText,
              style: textStyle,
              curve: e.textCurve,
            ),
          );
        }
        return Container(
          alignment: boxAlign,
          child: Text(
            displayText,
            textAlign: align,
            style: textStyle,
          ),
        );
      case ElementType.shape:
        return CustomPaint(painter: EditorShapePainter(e, scale));
      case ElementType.image:
        if (e.mockupAsset != null) {
          final quad = e.mockupQuad;
          final screen =
              e.mockupScreen ??
              const Rect.fromLTRB(0.3423, 0.1519, 0.6572, 0.8477);
          final pw = e.width * scale;
          final ph = e.height * scale;
          final cacheWidth =
              (e.width * scale * MediaQuery.devicePixelRatioOf(context))
                  .round()
                  .clamp(32, 2048);
          final path = e.imagePath;
          final content = path != null && path.isNotEmpty
              ? ElementImage(
                  path: path,
                  fit: BoxFit.cover,
                  cacheWidth: cacheWidth,
                )
              : const ColoredBox(color: Color(0xFFE5E7EB));
          final hasQuad = quad != null && quad.length == 4;
          final qSize = hasQuad ? mockupQuadSize(quad, pw, ph) : null;
          final matrix = hasQuad
              ? mockupQuadMatrix(quad, pw, ph, qSize!.width, qSize.height)
              : null;
          return Stack(
            fit: StackFit.expand,
            children: [
              if (matrix != null)
                Positioned(
                  left: 0,
                  top: 0,
                  width: qSize!.width,
                  height: qSize.height,
                  child: Transform(
                    alignment: Alignment.topLeft,
                    transform: matrix,
                    child: content,
                  ),
                )
              else
                Positioned(
                  left: screen.left * pw,
                  top: screen.top * ph,
                  width: screen.width * pw,
                  height: screen.height * ph,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(
                      screen.width * pw * 0.1,
                    ),
                    child: content,
                  ),
                ),
              Positioned.fill(
                child: Image.asset(
                  e.mockupAsset!,
                  fit: BoxFit.fill,
                  cacheWidth: cacheWidth,
                ),
              ),
            ],
          );
        }
        final frame = e.frameId != null ? findFrameDefinition(e.frameId!) : null;
        if (frame != null) {
          final path = e.imagePath;
          final cacheWidth =
              (e.width * scale * MediaQuery.devicePixelRatioOf(context))
                  .round()
                  .clamp(32, 2048);
          final frameChild = path != null && path.isNotEmpty
              ? ElementImage(
                  path: path,
                  fit: e.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
                  fallbackColor: e.color,
                  cacheWidth: cacheWidth,
                )
              : const CustomPaint(painter: CanvaPlaceholderPainter());
          return FrameGraphic(frame: frame, child: frameChild);
        }
        final isCircle = e.shape == ShapeType.circle;
        final stroke = e.strokeWidth * scale;
        final path = e.imagePath;
        final content = path != null && path.isNotEmpty
            ? ElementImage(
                path: path,
                fit: e.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
                fallbackColor: e.color,
                // Decode near the on-screen size: a full-resolution photo in
                // a 100 px card wastes memory and frame time.
                cacheWidth:
                    (e.width * scale * MediaQuery.devicePixelRatioOf(context))
                        .round()
                        .clamp(32, 2048),
                fallbackIconSize: (e.width * scale * (isCircle ? 0.34 : 0.16))
                    .clamp(8.0, 28.0),
              )
            : (e.gridId != null
                  ? const CustomPaint(painter: CanvaPlaceholderPainter())
                  : Container(
                      color: e.color,
                      alignment: (!isCircle && e.height > e.width * 0.9)
                          ? const Alignment(0, -0.58)
                          : Alignment.center,
                      child: Icon(
                        TablerIcons.photo,
                        size: (e.width * scale * (isCircle ? 0.34 : 0.16))
                            .clamp(8.0, 28.0),
                        color: const Color(0xFF171513).withValues(alpha: .38),
                      ),
                    ));
        final clipped = applyElementImageEffects(
          content,
          e,
          scale,
          isCircle: isCircle,
        );
        if (stroke <= 0 || e.strokeColor == null) return clipped;
        return Stack(
          fit: StackFit.expand,
          children: [
            clipped,
            DecoratedBox(
              decoration: BoxDecoration(
                shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: !isCircle && e.borderRadius > 0.1
                    ? BorderRadius.circular(e.borderRadius * scale)
                    : null,
                border: Border.all(color: e.strokeColor!, width: stroke),
              ),
            ),
          ],
        );
      case ElementType.chart:
        return CustomPaint(
          painter: ChartPainter(
            chartType: e.chartType,
            data: e.chartData ?? defaultChartData,
            showLabels: e.chartShowLabels,
            showValues: e.chartShowValues,
            textColor: e.color,
            scale: scale,
          ),
        );
      case ElementType.table:
        return CustomPaint(
          painter: TablePainter(
            rows: e.tableRows,
            cols: e.tableCols,
            headerRow: e.tableHeaderRow,
            cells: e.tableCells,
            headerColor: e.tableHeaderColor ?? const Color(0xFFE2E8F0),
            cellColor: e.tableCellColor ?? const Color(0xFFFFFFFF),
            borderColor: e.strokeColor ?? const Color(0xFF334155),
            textColor: e.color,
            borderWidth: e.strokeWidth > 0 ? e.strokeWidth : 2.0,
            scale: scale,
          ),
        );
      case ElementType.video:
        if (e.videoThumbPath != null && e.videoThumbPath!.isNotEmpty) {
          return ElementImage(
            path: e.videoThumbPath,
            width: e.width * scale,
            height: e.height * scale,
            fit: BoxFit.cover,
          );
        }
        return const ColoredBox(
          color: Color(0xFF18181B),
          child: Center(
            child: Icon(Icons.play_arrow_rounded, color: Colors.white70),
          ),
        );
    }
  }
}
