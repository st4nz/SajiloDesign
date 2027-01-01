import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../widgets/glass_surface.dart';

import '../../models/editor_element.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/editor_slider.dart';

/// Available freehand brush tools matching Canva's floating Draw dock.
enum DrawBrush { pen, marker, highlighter, eraser }

extension DrawBrushDefaults on DrawBrush {
  double get defaultWidth => switch (this) {
    DrawBrush.pen => 4.0,
    DrawBrush.marker => 10.0,
    DrawBrush.highlighter => 22.0,
    DrawBrush.eraser => 24.0,
  };

  double get opacity => this == DrawBrush.highlighter ? 0.42 : 1.0;

  Color get defaultColor => switch (this) {
    DrawBrush.pen => const Color(0xFF2563EB),
    DrawBrush.marker => const Color(0xFFEF4444),
    DrawBrush.highlighter => const Color(0xFFFACC15),
    DrawBrush.eraser => const Color(0xFFF472B6),
  };

  StrokeCap get strokeCap =>
      this == DrawBrush.highlighter ? StrokeCap.square : StrokeCap.round;

  bool get isEraser => this == DrawBrush.eraser;
}

/// One freehand ink stroke stored in normalized `[0..1]` artboard coordinates.
class CanvasDrawStroke {
  CanvasDrawStroke({
    required this.color,
    required this.widthRatio,
    this.opacity = 1.0,
    this.isEraser = false,
    this.cap = StrokeCap.round,
    Offset? first,
  }) {
    if (first != null) points.add(first);
  }

  final Color color;
  final double widthRatio;
  final double opacity;
  final bool isEraser;
  final StrokeCap cap;
  final List<Offset> points = [];
}

/// Renders [strokes] onto a canvas of [size].
void paintDrawStrokes(
  Canvas canvas,
  Size size,
  List<CanvasDrawStroke> strokes, {
  Offset offset = Offset.zero,
}) {
  if (strokes.isEmpty) return;
  final needsLayer = strokes.any((s) => s.isEraser);
  if (needsLayer) {
    canvas.saveLayer(Offset.zero & size, Paint());
  }
  final minDim = math.min(size.width, size.height);
  for (final s in strokes) {
    if (s.points.isEmpty) continue;
    final sw = math.max(1.5, s.widthRatio * minDim);
    final paint = Paint()
      ..color = s.isEraser
          ? Colors.black
          : s.color.withValues(alpha: s.opacity.clamp(0.05, 1.0))
      ..blendMode = s.isEraser ? BlendMode.clear : BlendMode.srcOver
      ..strokeWidth = sw
      ..strokeCap = s.cap
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    if (s.points.length == 1) {
      final p = Offset(
        s.points.first.dx * size.width - offset.dx,
        s.points.first.dy * size.height - offset.dy,
      );
      canvas.drawCircle(
        p,
        sw / 2,
        Paint()
          ..color = paint.color
          ..blendMode = paint.blendMode,
      );
      continue;
    }
    final path = Path()
      ..moveTo(
        s.points.first.dx * size.width - offset.dx,
        s.points.first.dy * size.height - offset.dy,
      );
    for (final pt in s.points.skip(1)) {
      path.lineTo(pt.dx * size.width - offset.dx, pt.dy * size.height - offset.dy);
    }
    canvas.drawPath(path, paint);
  }
  if (needsLayer) {
    canvas.restore();
  }
}

/// Rasterizes [strokes] cropped tightly around their bounds to a transparent
/// PNG inside `uploads/` and returns the file path plus target artboard rect.
Future<({String path, Rect rect})?> exportDrawStrokesToPng({
  required List<CanvasDrawStroke> strokes,
  required double designWidth,
  required double designHeight,
  String prefix = 'draw',
}) async {
  if (strokes.isEmpty) return null;
  final fullSize = Size(designWidth, designHeight);
  final minDim = math.min(designWidth, designHeight);

  // Compute crop bounds from ink strokes only so eraser strokes outside the
  // drawing never inflate the PNG or produce an invisible blank element.
  double minX = double.infinity;
  double minY = double.infinity;
  double maxX = double.negativeInfinity;
  double maxY = double.negativeInfinity;
  for (final s in strokes) {
    if (s.isEraser || s.points.isEmpty) continue;
    final pad = math.max(4.0, s.widthRatio * minDim) * 0.7 + 6.0;
    for (final pt in s.points) {
      final px = pt.dx * designWidth;
      final py = pt.dy * designHeight;
      if (px - pad < minX) minX = px - pad;
      if (py - pad < minY) minY = py - pad;
      if (px + pad > maxX) maxX = px + pad;
      if (py + pad > maxY) maxY = py + pad;
    }
  }
  if (!minX.isFinite || maxX <= minX || maxY <= minY) return null;

  final cropRect = Rect.fromLTRB(
    minX.clamp(0.0, designWidth),
    minY.clamp(0.0, designHeight),
    maxX.clamp(0.0, designWidth),
    maxY.clamp(0.0, designHeight),
  );
  final outW = math.max(2, cropRect.width.ceil());
  final outH = math.max(2, cropRect.height.ceil());

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paintDrawStrokes(canvas, fullSize, strokes, offset: cropRect.topLeft);
  final picture = recorder.endRecording();
  final image = await picture.toImage(outW, outH);
  try {
    if (strokes.any((s) => s.isEraser)) {
      final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (raw == null) return null;
      final rgba = raw.buffer.asUint8List();
      var hasVisiblePixel = false;
      for (var i = 3; i < rgba.length; i += 4) {
        if (rgba[i] > 0) {
          hasVisiblePixel = true;
          break;
        }
      }
      if (!hasVisiblePixel) return null;
    }
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    if (data == null) return null;
    final bytes = data.buffer.asUint8List();
    if (kIsWeb) {
      return (
        path: 'data:image/png;base64,${base64Encode(bytes)}',
        rect: cropRect,
      );
    }
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/uploads');
    if (!await dir.exists()) await dir.create(recursive: true);
    final file = File(
      '${dir.path}/${prefix}_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(bytes, flush: true);
    return (path: file.path, rect: cropRect);
  } finally {
    picture.dispose();
    image.dispose();
  }
}

/// Interactive drawing overlay placed over the artboard while Draw mode is on.
class CanvasDrawOverlay extends StatelessWidget {
  const CanvasDrawOverlay({
    super.key,
    required this.strokes,
    required this.version,
    this.repaintListenable,
    required this.color,
    required this.widthRatio,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
    this.onStrokeCancel,
  });

  final List<CanvasDrawStroke> strokes;
  final int version;
  final Listenable? repaintListenable;
  final Color color;
  final double widthRatio;
  final ValueChanged<Offset> onStrokeStart;
  final ValueChanged<Offset> onStrokeUpdate;
  final VoidCallback onStrokeEnd;
  final VoidCallback? onStrokeCancel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        Offset norm(Offset local) => Offset(
          (local.dx / math.max(1.0, size.width)).clamp(0.0, 1.0),
          (local.dy / math.max(1.0, size.height)).clamp(0.0, 1.0),
        );
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (d) => onStrokeStart(norm(d.localPosition)),
          onPanUpdate: (d) => onStrokeUpdate(norm(d.localPosition)),
          onPanEnd: (_) => onStrokeEnd(),
          onPanCancel: () => (onStrokeCancel ?? onStrokeEnd)(),
          child: RepaintBoundary(
            child: CustomPaint(
              size: size,
              painter: _DrawStrokesPainter(
                strokes: strokes,
                version: version,
                repaint: repaintListenable,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DrawStrokesPainter extends CustomPainter {
  const _DrawStrokesPainter({
    required this.strokes,
    required this.version,
    super.repaint,
  });

  final List<CanvasDrawStroke> strokes;
  final int version;

  @override
  void paint(Canvas canvas, Size size) => paintDrawStrokes(canvas, size, strokes);

  @override
  bool shouldRepaint(covariant _DrawStrokesPainter oldDelegate) =>
      oldDelegate.version != version || oldDelegate.strokes != strokes;
}

/// Compact Canva-style Tools strip docked above the editor bottom bar:
/// Select · Draw · Shapes · Lines · Sticky note · Text · Signature · Table.
class ToolsStrip extends StatelessWidget {
  const ToolsStrip({
    super.key,
    required this.selectActive,
    required this.drawActive,
    required this.shapesOpen,
    required this.linesOpen,
    required this.stickyOpen,
    required this.activeBrush,
    required this.brushMenuOpen,
    required this.drawColor,
    required this.drawWidth,
    required this.canUndoDraw,
    required this.onSelect,
    required this.onToggleDraw,
    required this.onBrushSelected,
    required this.onToggleBrushMenu,
    required this.onToggleShapes,
    required this.onToggleLines,
    required this.onToggleSticky,
    required this.onAddShape,
    required this.onAddStickyNote,
    required this.onAddText,
    required this.onOpenSignature,
    required this.onOpenTable,
    required this.onDrawColorChanged,
    required this.onDrawWidthChanged,
    required this.onUndoDraw,
    required this.onClearDraw,
    required this.onFinishDraw,
  });

  final bool selectActive;
  final bool drawActive;
  final bool shapesOpen;
  final bool linesOpen;
  final bool stickyOpen;
  final DrawBrush activeBrush;
  final bool brushMenuOpen;
  final Color drawColor;
  final double drawWidth;
  final bool canUndoDraw;
  final VoidCallback onSelect;
  final VoidCallback onToggleDraw;
  final ValueChanged<DrawBrush> onBrushSelected;
  final VoidCallback onToggleBrushMenu;
  final VoidCallback onToggleShapes;
  final VoidCallback onToggleLines;
  final VoidCallback onToggleSticky;
  final ValueChanged<ShapeType> onAddShape;
  final ValueChanged<Color> onAddStickyNote;
  final VoidCallback onAddText;
  final VoidCallback onOpenSignature;
  final VoidCallback onOpenTable;
  final ValueChanged<Color> onDrawColorChanged;
  final ValueChanged<double> onDrawWidthChanged;
  final VoidCallback onUndoDraw;
  final VoidCallback onClearDraw;
  final VoidCallback onFinishDraw;

  static const _quickShapes = <(ShapeType, IconData, String)>[
    (ShapeType.rectangle, TablerIcons.square, 'Rectangle'),
    (ShapeType.roundedRect, TablerIcons.squareRounded, 'Rounded'),
    (ShapeType.circle, TablerIcons.circle, 'Circle'),
    (ShapeType.triangle, TablerIcons.triangle, 'Triangle'),
    (ShapeType.diamond, TablerIcons.diamond, 'Diamond'),
    (ShapeType.star, TablerIcons.star, 'Star'),
    (ShapeType.heart, TablerIcons.heart, 'Heart'),
    (ShapeType.hexagon, TablerIcons.hexagon, 'Hexagon'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF18191E) : scheme.surfaceContainer;
    final pillBg = isDark ? const Color(0xFF1E2028) : Colors.white;
    final activePill = isDark
        ? const Color(0xFF3E3561)
        : scheme.primary.withValues(alpha: 0.14);

    final Widget? floatingDock;
    if (drawActive) {
      floatingDock = Padding(
        key: const ValueKey('tools-floating-draw'),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
        child: _FloatingDrawPill(
          activeBrush: activeBrush,
          drawColor: drawColor,
          brushMenuOpen: brushMenuOpen,
          pillBg: pillBg,
          isDark: isDark,
          onBrushSelected: onBrushSelected,
          onColorTap: () async {
            final picked = await ColorPickerSheet.show(
              context,
              initial: drawColor,
              allowGradient: false,
              title: 'Brush color',
            );
            if (picked != null) onDrawColorChanged(picked.color);
          },
          onToggleBrushMenu: onToggleBrushMenu,
        ),
      );
    } else if (linesOpen) {
      floatingDock = Padding(
        key: const ValueKey('tools-floating-lines'),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
        child: _FloatingLinesPill(
          pillBg: pillBg,
          isDark: isDark,
          onSelectLine: onAddShape,
        ),
      );
    } else if (stickyOpen) {
      floatingDock = Padding(
        key: const ValueKey('tools-floating-sticky'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
        child: _FloatingStickyPill(
          pillBg: pillBg,
          isDark: isDark,
          onSelectColor: onAddStickyNote,
        ),
      );
    } else {
      floatingDock = null;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 170),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.14),
                end: Offset.zero,
              ).animate(anim),
              child: child,
            ),
          ),
          child: (drawActive && brushMenuOpen)
              ? RepaintBoundary(
                  key: const ValueKey('tools-brush-menu'),
                  child: Container(
                    margin: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                    padding: const EdgeInsets.fromLTRB(14, 10, 10, 8),
                    decoration: BoxDecoration(
                      color: pillBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: scheme.outlineVariant),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: isDark ? 0.35 : 0.10,
                          ),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EditorSlider(
                          label: 'Size',
                          valueText: '${drawWidth.round()}',
                          value: drawWidth,
                          min: 2,
                          max: 40,
                          onChanged: onDrawWidthChanged,
                        ),
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Undo stroke',
                              visualDensity: VisualDensity.compact,
                              onPressed: canUndoDraw ? onUndoDraw : null,
                              icon: const Icon(
                                TablerIcons.arrowBackUp,
                                size: 19,
                              ),
                            ),
                            IconButton(
                              tooltip: 'Clear drawing',
                              visualDensity: VisualDensity.compact,
                              onPressed: canUndoDraw ? onClearDraw : null,
                              icon: const Icon(TablerIcons.trash, size: 18),
                            ),
                            const Spacer(),
                            FilledButton(
                              onPressed: onFinishDraw,
                              style: FilledButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text(
                                'Done',
                                style: TextStyle(fontSize: 12.5),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(key: ValueKey('tools-brush-menu-empty')),
        ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 190),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.bottomCenter,
            clipBehavior: Clip.none,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          ),
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.16),
                end: Offset.zero,
              ).animate(anim),
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
          ),
          child: floatingDock != null
              ? RepaintBoundary(key: floatingDock.key, child: floatingDock)
              : const SizedBox.shrink(key: ValueKey('tools-floating-empty')),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(kAppSheetTopRadius),
            ),
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: (!drawActive && shapesOpen)
                    ? Padding(
                        key: const ValueKey('tools-quick-shapes'),
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final (shape, icon, label) in _quickShapes)
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Tooltip(
                                    message: label,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () => onAddShape(shape),
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: scheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Icon(
                                          icon,
                                          size: 22,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Row(
              children: [
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-select'),
                  tooltip: 'Select',
                  active: selectActive,
                  activeBg: activePill,
                  onTap: onSelect,
                  child: Icon(
                    TablerIcons.pointer,
                    size: 24,
                    color: scheme.onSurface,
                  ),
                ),
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-draw'),
                  tooltip: 'Draw',
                  active: drawActive,
                  activeBg: const Color(0xFFEF4444).withValues(alpha: 0.16),
                  onTap: onToggleDraw,
                  child: const Icon(
                    TablerIcons.scribble,
                    size: 25,
                    color: Color(0xFFEF4444),
                  ),
                ),
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-shapes'),
                  tooltip: 'Shapes',
                  active: shapesOpen,
                  activeBg: scheme.surfaceContainerHighest,
                  onTap: onToggleShapes,
                  child: SizedBox(
                    width: 26,
                    height: 26,
                    child: Stack(
                      children: [
                        Positioned(
                          right: 1,
                          bottom: 1,
                          child: Container(
                            width: 15,
                            height: 15,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFFE5E7EB)
                                  : const Color(0xFF475569),
                              borderRadius: BorderRadius.circular(3.5),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 1,
                          top: 1,
                          child: Container(
                            width: 16,
                            height: 16,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF94A3B8),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: bg,
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-line'),
                  tooltip: 'Line',
                  active: linesOpen,
                  activeBg: isDark
                      ? const Color(0xFF333640)
                      : scheme.surfaceContainerHighest,
                  onTap: onToggleLines,
                  child: Transform.rotate(
                    angle: -math.pi / 4,
                    child: Container(
                      width: 24,
                      height: 3.5,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-sticky'),
                  tooltip: 'Sticky note',
                  active: stickyOpen,
                  activeBg: isDark
                      ? const Color(0xFF333640)
                      : scheme.surfaceContainerHighest,
                  onTap: onToggleSticky,
                  child: const CustomPaint(
                    size: Size(24, 24),
                    painter: _StickyNoteGlyphPainter(
                      color: Color(0xFFFFD60A),
                      foldColor: Color(0xFFEA8C00),
                    ),
                  ),
                ),
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-text'),
                  tooltip: 'Text',
                  onTap: onAddText,
                  child: const Text(
                    'T',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF9333EA),
                      height: 1.0,
                    ),
                  ),
                ),
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-signature'),
                  tooltip: 'Signature',
                  onTap: onOpenSignature,
                  child: Icon(
                    TablerIcons.signature,
                    size: 26,
                    color: scheme.onSurface,
                  ),
                ),
                _ToolIconButton(
                  key: const ValueKey('canvas-tool-table'),
                  tooltip: 'Table',
                  onTap: onOpenTable,
                  child: Icon(
                    TablerIcons.table,
                    size: 25,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Floating 6-color Sticky note pill matching Canva (`IMG_0730.jpg`).
class _FloatingStickyPill extends StatelessWidget {
  const _FloatingStickyPill({
    required this.pillBg,
    required this.isDark,
    required this.onSelectColor,
  });

  final Color pillBg;
  final bool isDark;
  final ValueChanged<Color> onSelectColor;

  static const _swatches = <(String, Color, Color)>[
    ('yellow', Color(0xFFFFD60A), Color(0xFFEA8C00)),
    ('orange', Color(0xFFFFA940), Color(0xFFD97706)),
    ('pink', Color(0xFFFF6B81), Color(0xFFE11D48)),
    ('blue', Color(0xFF60A5FA), Color(0xFF2563EB)),
    ('green', Color(0xFF4ADE80), Color(0xFF16A34A)),
    ('purple', Color(0xFFC084FC), Color(0xFF7C3AED)),
  ];

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : scheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (name, body, fold) in _swatches)
            Tooltip(
              message: '${name[0].toUpperCase()}${name.substring(1)} note',
              child: InkWell(
                key: ValueKey('tools-sticky-$name'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => onSelectColor(body),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                  child: CustomPaint(
                    size: const Size(26, 26),
                    painter: _StickyNoteGlyphPainter(
                      color: body,
                      foldColor: fold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StickyNoteGlyphPainter extends CustomPainter {
  const _StickyNoteGlyphPainter({
    required this.color,
    required this.foldColor,
  });

  final Color color;
  final Color foldColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final r = w * 0.18;
    final curl = w * 0.30;

    final body = Path()
      ..moveTo(r, 0)
      ..lineTo(w - r, 0)
      ..quadraticBezierTo(w, 0, w, r)
      ..lineTo(w, h - curl)
      ..lineTo(w - curl, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
    canvas.drawPath(body, Paint()..color = color);

    final fold = Path()
      ..moveTo(w - curl, h)
      ..lineTo(w - curl, h - curl + r * 0.5)
      ..quadraticBezierTo(w - curl, h - curl, w - curl + r * 0.5, h - curl)
      ..lineTo(w, h - curl)
      ..close();
    canvas.drawPath(fold, Paint()..color = foldColor);
  }

  @override
  bool shouldRepaint(covariant _StickyNoteGlyphPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.foldColor != foldColor;
}

/// Floating 3-option Lines pill matching Canva (`IMG_0729.jpg`):
/// Straight, Elbow, and Curved connectors with hollow circle endpoints.
class _FloatingLinesPill extends StatelessWidget {
  const _FloatingLinesPill({
    required this.pillBg,
    required this.isDark,
    required this.onSelectLine,
  });

  final Color pillBg;
  final bool isDark;
  final ValueChanged<ShapeType> onSelectLine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strokeColor = isDark ? Colors.white : const Color(0xFF1E293B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : scheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (shape, label) in const [
            (ShapeType.line, 'Straight line'),
            (ShapeType.elbowLine, 'Elbow line'),
            (ShapeType.curvedLine, 'Curved line'),
          ])
            Tooltip(
              message: label,
              child: InkWell(
                key: ValueKey('tools-line-${shape.name}'),
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelectLine(shape),
                child: SizedBox(
                  width: 56,
                  height: 48,
                  child: Center(
                    child: CustomPaint(
                      size: const Size(32, 32),
                      painter: _LineGlyphPainter(
                        shape: shape,
                        color: strokeColor,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LineGlyphPainter extends CustomPainter {
  const _LineGlyphPainter({required this.shape, required this.color});

  final ShapeType shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    const nodeR = 3.6;

    void node(Offset c) {
      canvas.drawCircle(c, nodeR, stroke);
    }

    switch (shape) {
      case ShapeType.elbowLine:
        final a = Offset(5, size.height - 5);
        final b = Offset(size.width - 5, 5);
        final path = Path()
          ..moveTo(a.dx + 2, a.dy - 2.5)
          ..quadraticBezierTo(a.dx + 4, size.height / 2, size.width / 2, size.height / 2)
          ..quadraticBezierTo(b.dx - 4, size.height / 2, b.dx - 2, b.dy + 2.5);
        canvas.drawPath(path, stroke);
        node(a);
        node(b);
      case ShapeType.curvedLine:
        final a = Offset(5, size.height - 5);
        final b = Offset(size.width - 5, 6);
        final mid = Offset(11, 9);
        canvas.drawPath(
          Path()
            ..moveTo(a.dx + 1, a.dy - 3.5)
            ..quadraticBezierTo(mid.dx - 2, mid.dy + 3, mid.dx + 2, mid.dy)
            ..quadraticBezierTo(b.dx - 4, b.dy, b.dx - 3.5, b.dy),
          stroke,
        );
        node(a);
        node(mid);
        node(b);
      default:
        final a = Offset(5, size.height - 5);
        final b = Offset(size.width - 5, 5);
        canvas.drawLine(Offset(a.dx + 2.6, a.dy - 2.6), Offset(b.dx - 2.6, b.dy + 2.6), stroke);
        node(a);
        node(b);
    }
  }

  @override
  bool shouldRepaint(covariant _LineGlyphPainter oldDelegate) =>
      oldDelegate.shape != shape || oldDelegate.color != color;
}

/// Floating brush dock matching Canva (`IMG_0728.jpg`): Pen, Marker,
/// Highlighter, Eraser, active color swatch, and stroke-weight menu.
class _FloatingDrawPill extends StatelessWidget {
  const _FloatingDrawPill({
    required this.activeBrush,
    required this.drawColor,
    required this.brushMenuOpen,
    required this.pillBg,
    required this.isDark,
    required this.onBrushSelected,
    required this.onColorTap,
    required this.onToggleBrushMenu,
  });

  final DrawBrush activeBrush;
  final Color drawColor;
  final bool brushMenuOpen;
  final Color pillBg;
  final bool isDark;
  final ValueChanged<DrawBrush> onBrushSelected;
  final VoidCallback onColorTap;
  final VoidCallback onToggleBrushMenu;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lineColor = isDark ? Colors.white : const Color(0xFF1E293B);
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: pillBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : scheme.outlineVariant,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.12),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final brush in DrawBrush.values) ...[
            GestureDetector(
              key: ValueKey('draw-brush-${brush.name}'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onBrushSelected(brush),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutBack,
                transform: Matrix4.translationValues(
                  0,
                  activeBrush == brush ? -16.0 : 0.0,
                  0,
                ),
                width: 44,
                height: 64,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                child: CustomPaint(
                  painter: _BrushIconPainter(
                    brush: brush,
                    accent: brush == activeBrush && !brush.isEraser
                        ? drawColor
                        : brush.defaultColor,
                    isDark: isDark,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: 8),
          Center(
            child: Tooltip(
              message: activeBrush.isEraser
                  ? 'Eraser has no color'
                  : 'Brush color',
              child: Opacity(
                opacity: activeBrush.isEraser ? 0.3 : 1.0,
                child: GestureDetector(
                  key: const ValueKey('draw-color-swatch'),
                  onTap: activeBrush.isEraser ? null : onColorTap,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: drawColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.28)
                            : Colors.black.withValues(alpha: 0.18),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Center(
            child: Tooltip(
              message: 'Brush size & actions',
              child: InkWell(
                key: const ValueKey('draw-weight-menu'),
                borderRadius: BorderRadius.circular(10),
                onTap: onToggleBrushMenu,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: brushMenuOpen
                        ? (isDark
                              ? Colors.white.withValues(alpha: 0.12)
                              : Colors.black.withValues(alpha: 0.08))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 20,
                        height: 2,
                        decoration: BoxDecoration(
                          color: lineColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 20,
                        height: 3.2,
                        decoration: BoxDecoration(
                          color: lineColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 20,
                        height: 4.6,
                        decoration: BoxDecoration(
                          color: lineColor,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws crisp Canva-style upright marker/pen/highlighter/eraser silhouettes.
class _BrushIconPainter extends CustomPainter {
  const _BrushIconPainter({
    required this.brush,
    required this.accent,
    required this.isDark,
  });

  final DrawBrush brush;
  final Color accent;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final bodyPaint = Paint()
      ..color = isDark ? const Color(0xFFFFFFFF) : const Color(0xFFF8FAFC);
    final outlinePaint = Paint()
      ..color = isDark ? Colors.transparent : const Color(0xFFCBD5E1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    final accentPaint = Paint()..color = accent;

    switch (brush) {
      case DrawBrush.pen:
        // Fine pointed nib + white tapered barrel + color ring.
        final tip = Path()
          ..moveTo(cx, 6)
          ..lineTo(cx - 4, 18)
          ..lineTo(cx + 4, 18)
          ..close();
        canvas.drawPath(tip, accentPaint);
        final collar = Path()
          ..moveTo(cx - 4, 18)
          ..lineTo(cx + 4, 18)
          ..lineTo(cx + 10, 34)
          ..lineTo(cx - 10, 34)
          ..close();
        canvas.drawPath(collar, bodyPaint);
        if (!isDark) canvas.drawPath(collar, outlinePaint);
        final body = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - 10, 34, 20, size.height - 32),
          topLeft: const Radius.circular(1),
          topRight: const Radius.circular(1),
        );
        canvas.drawRRect(body, bodyPaint);
        if (!isDark) canvas.drawRRect(body, outlinePaint);
        canvas.drawRect(Rect.fromLTWH(cx - 10, 42, 20, 3.5), accentPaint);
      case DrawBrush.marker:
        // Rounded felt tip + wider barrel + color band + tiny squiggle mark.
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(cx - 5.5, 4, 11, 14),
            topLeft: const Radius.circular(6),
            topRight: const Radius.circular(6),
          ),
          accentPaint,
        );
        final shoulder = Path()
          ..moveTo(cx - 6, 17)
          ..lineTo(cx + 6, 17)
          ..lineTo(cx + 11.5, 29)
          ..lineTo(cx - 11.5, 29)
          ..close();
        canvas.drawPath(shoulder, bodyPaint);
        if (!isDark) canvas.drawPath(shoulder, outlinePaint);
        final barrel = Rect.fromLTWH(cx - 11.5, 29, 23, size.height - 27);
        canvas.drawRect(barrel, bodyPaint);
        if (!isDark) canvas.drawRect(barrel, outlinePaint);
        canvas.drawRect(Rect.fromLTWH(cx - 11.5, 36, 23, 3.2), accentPaint);
        final squiggle = Path()
          ..moveTo(cx - 3, 56)
          ..quadraticBezierTo(cx + 3, 53, cx - 1, 50)
          ..quadraticBezierTo(cx - 4, 47, cx + 2, 45);
        canvas.drawPath(
          squiggle,
          Paint()
            ..color = accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
      case DrawBrush.highlighter:
        // Angled chisel tip + stubby barrel + color band.
        final tip = Path()
          ..moveTo(cx - 6, 12)
          ..lineTo(cx + 6, 15)
          ..lineTo(cx + 6, 25)
          ..lineTo(cx - 6, 25)
          ..close();
        canvas.drawPath(tip, accentPaint);
        final shoulder = Path()
          ..moveTo(cx - 7, 25)
          ..lineTo(cx + 7, 25)
          ..lineTo(cx + 11.5, 34)
          ..lineTo(cx - 11.5, 34)
          ..close();
        canvas.drawPath(shoulder, bodyPaint);
        if (!isDark) canvas.drawPath(shoulder, outlinePaint);
        final barrel = Rect.fromLTWH(cx - 11.5, 34, 23, size.height - 32);
        canvas.drawRect(barrel, bodyPaint);
        if (!isDark) canvas.drawRect(barrel, outlinePaint);
        canvas.drawRect(Rect.fromLTWH(cx - 11.5, 42, 23, 3.2), accentPaint);
      case DrawBrush.eraser:
        // Pink rounded block eraser with crisp white band.
        final block = RRect.fromRectAndCorners(
          Rect.fromLTWH(cx - 12, 16, 24, size.height - 14),
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
        );
        canvas.drawRRect(block, Paint()..color = const Color(0xFFFB7185));
        canvas.drawRect(
          Rect.fromLTWH(cx - 12, 23, 24, 3.0),
          Paint()..color = Colors.white.withValues(alpha: 0.72),
        );
    }
  }

  @override
  bool shouldRepaint(covariant _BrushIconPainter oldDelegate) =>
      oldDelegate.brush != brush ||
      oldDelegate.accent != accent ||
      oldDelegate.isDark != isDark;
}

class _ToolIconButton extends StatelessWidget {
  const _ToolIconButton({
    super.key,
    required this.tooltip,
    required this.onTap,
    required this.child,
    this.active = false,
    this.activeBg,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;
  final bool active;
  final Color? activeBg;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            width: 48,
            height: 46,
            decoration: BoxDecoration(
              color: active ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}
