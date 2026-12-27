import 'dart:math' as math;

import '../models/draft.dart';
import '../models/editor_element.dart';

/// Proportionally reflows every page and element of [draft] to fit
/// [newWidth] × [newHeight] (Canva "Resize" / smart reflow without AI).
Draft resizeDraft(
  Draft draft, {
  required int newWidth,
  required int newHeight,
}) {
  final targetW = newWidth.clamp(100, 4096);
  final targetH = newHeight.clamp(100, 4096);
  final oldW = math.max(1.0, draft.width.toDouble());
  final oldH = math.max(1.0, draft.height.toDouble());
  if (targetW == draft.width && targetH == draft.height) return draft;

  final pages = draft.pages
      .map(
        (page) => resizeCanvasPage(
          page,
          oldWidth: oldW,
          oldHeight: oldH,
          newWidth: targetW.toDouble(),
          newHeight: targetH.toDouble(),
        ),
      )
      .toList();

  final resizedBase = draft.copyWith(width: targetW, height: targetH);
  return Draft.fromPages(resizedBase, pages, updatedAt: DateTime.now());
}

/// Rescales one [CanvasPage]'s elements proportionally around the page center.
CanvasPage resizeCanvasPage(
  CanvasPage page, {
  required double oldWidth,
  required double oldHeight,
  required double newWidth,
  required double newHeight,
}) {
  final sx = newWidth / math.max(1.0, oldWidth);
  final sy = newHeight / math.max(1.0, oldHeight);
  final scale = math.min(sx, sy);

  final resizedElements = page.elements.map((orig) {
    final el = orig.copy();
    final isFullBleed =
        el.x.abs() <= 2.0 &&
        el.y.abs() <= 2.0 &&
        (el.width - oldWidth).abs() <= 2.0 &&
        (el.height - oldHeight).abs() <= 2.0;

    if (isFullBleed && el.type != ElementType.text) {
      el
        ..x = 0
        ..y = 0
        ..width = newWidth
        ..height = newHeight;
    } else {
      // Keep each element's center anchored at the same relative page position
      // while scaling dimensions uniformly so nothing stretches or distorts.
      final cx = el.x + el.width / 2;
      final cy = el.y + el.height / 2;
      final nextW = math.max(8.0, el.width * scale);
      final nextH = math.max(8.0, el.height * scale);
      el
        ..width = nextW
        ..height = nextH
        ..x = cx * sx - nextW / 2
        ..y = cy * sy - nextH / 2;
    }

    el
      ..fontSize = (el.fontSize * scale).clamp(4.0, 400.0)
      ..strokeWidth = el.strokeWidth * scale
      ..borderRadius = el.borderRadius * scale
      ..textStrokeWidth = el.textStrokeWidth * scale
      ..shadowBlur = el.shadowBlur * scale
      ..shadowOffsetX = el.shadowOffsetX * scale
      ..shadowOffsetY = el.shadowOffsetY * scale
      ..letterSpacing = el.letterSpacing * scale
      ..wordSpacing = el.wordSpacing * scale;

    return el;
  }).toList();

  return CanvasPage(
    elements: resizedElements,
    backgroundColor: page.backgroundColor,
    backgroundGradientEnd: page.backgroundGradientEnd,
    backgroundImagePath: page.backgroundImagePath,
  );
}
