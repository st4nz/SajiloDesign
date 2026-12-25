import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../models/editor_element.dart';

/// Unique opaque colors currently used on the active page (background +
/// elements), ordered so the user sees their design's palette first.
List<Color> collectDocumentColors({
  required Color background,
  required Color? backgroundGradientEnd,
  required Iterable<EditorElement> elements,
}) {
  final seen = <int>{};
  final out = <Color>[];
  void add(Color? c) {
    if (c == null || c.a <= 0.01) return;
    final opaque = c.withValues(alpha: 1);
    if (seen.add(opaque.toARGB32())) out.add(opaque);
  }

  add(background);
  add(backgroundGradientEnd);
  for (final e in elements) {
    if (e.type != ElementType.image) add(e.color);
    add(e.gradientEndColor);
    add(e.strokeColor);
    add(e.textBgColor);
    add(e.textStrokeColor);
  }
  return out;
}

/// Captures the [canvasKey] artboard once and lets the user tap/drag to sample
/// an exact pixel color directly from the canvas.
Future<Color?> sampleColorFromCanvas(
  BuildContext context,
  GlobalKey canvasKey,
) async {
  final boundary =
      canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (boundary == null || overlay == null) return null;

  final boxRect = boundary.localToGlobal(Offset.zero) & boundary.size;
  if (boxRect.isEmpty) return null;

  ui.Image? snapshot;
  ByteData? rgba;
  try {
    snapshot = await boundary.toImage(pixelRatio: 1.0);
    rgba = await snapshot.toByteData(format: ui.ImageByteFormat.rawRgba);
  } catch (_) {
    snapshot?.dispose();
    return null;
  }
  if (rgba == null || !context.mounted) {
    snapshot.dispose();
    return null;
  }
  final width = snapshot.width;
  final height = snapshot.height;
  final bytes = rgba;

  Color sampleAt(Offset globalPos) {
    final nx = ((globalPos.dx - boxRect.left) / boxRect.width).clamp(0.0, 1.0);
    final ny = ((globalPos.dy - boxRect.top) / boxRect.height).clamp(0.0, 1.0);
    final px = (nx * (width - 1)).round().clamp(0, width - 1);
    final py = (ny * (height - 1)).round().clamp(0, height - 1);
    final i = (py * width + px) * 4;
    return Color.fromARGB(
      255,
      bytes.getUint8(i),
      bytes.getUint8(i + 1),
      bytes.getUint8(i + 2),
    );
  }

  final completer = Completer<Color?>();
  Offset pointer = boxRect.center;
  Color current = sampleAt(pointer);
  late OverlayEntry entry;

  void finish(Color? color) {
    if (!completer.isCompleted) {
      completer.complete(color);
      entry.remove();
      snapshot?.dispose();
    }
  }

  entry = OverlayEntry(
    builder: (_) => StatefulBuilder(
      builder: (ctx, setOverlay) {
        final hex =
            '#${current.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
        final screen = MediaQuery.sizeOf(ctx);
        final badgeLeft = (pointer.dx - 44).clamp(12.0, screen.width - 100);
        final badgeTop = (pointer.dy - 88).clamp(48.0, screen.height - 100);
        return Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (d) {
                    current = sampleAt(d.globalPosition);
                    finish(current);
                  },
                  onPanStart: (d) {
                    setOverlay(() {
                      pointer = d.globalPosition;
                      current = sampleAt(pointer);
                    });
                  },
                  onPanUpdate: (d) {
                    setOverlay(() {
                      pointer = d.globalPosition;
                      current = sampleAt(pointer);
                    });
                  },
                  onPanEnd: (_) => finish(current),
                ),
              ),
              Positioned(
                left: pointer.dx - 22,
                top: pointer.dy - 22,
                child: IgnorePointer(
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: .35),
                          blurRadius: 8,
                        ),
                      ],
                      color: current,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: badgeLeft,
                top: badgeTop,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      hex,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: MediaQuery.paddingOf(ctx).top + 12,
                left: 0,
                right: 0,
                child: Center(
                  child: ActionChip(
                    backgroundColor: Colors.black87,
                    label: const Text(
                      'Tap or drag canvas · Cancel',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                    onPressed: () => finish(null),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  overlay.insert(entry);
  return completer.future;
}
