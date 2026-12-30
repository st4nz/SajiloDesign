import 'package:flutter/material.dart';

import '../models/editor_element.dart';
import 'brand_kit_store.dart';

/// Pure-Dart helper that applies a [BrandKit]'s colors (Canva-style "Shuffle")
/// and typography hierarchy across a canvas page in one undoable step.
abstract final class BrandStyleApplier {
  /// Relative WCAG-style contrast ratio between two opaque colors (1..21).
  static double contrastRatio(Color a, Color b) {
    final l1 = a.computeLuminance();
    final l2 = b.computeLuminance();
    final hi = l1 > l2 ? l1 : l2;
    final lo = l1 > l2 ? l2 : l1;
    return (hi + 0.05) / (lo + 0.05);
  }

  /// Picks the highest-contrast color in [palette] against [background].
  static Color bestForeground(Color background, List<Color> palette) {
    Color best = palette.first;
    var bestRatio = -1.0;
    for (final c in palette) {
      final ratio = contrastRatio(background, c);
      if (ratio > bestRatio) {
        bestRatio = ratio;
        best = c;
      }
    }
    if (bestRatio < 2.2) {
      return background.computeLuminance() > 0.45
          ? const Color(0xFF111214)
          : Colors.white;
    }
    return best;
  }

  /// Applies [palette] rotated by [step] to [elements] and returns the new
  /// page background color. Respects locked elements and preserves element alpha
  /// when invisible.
  static Color shuffleColors({
    required List<Color> palette,
    required int step,
    required List<EditorElement> elements,
  }) {
    if (palette.isEmpty) return Colors.white;
    final count = palette.length;
    final rotated = <Color>[
      for (var i = 0; i < count; i++) palette[(i + step) % count],
    ];
    final background = rotated.first;
    final accents = count > 1 ? rotated.sublist(1) : rotated;
    final textPrimary = bestForeground(background, rotated);

    var shapeIdx = 0;
    var chartIdx = 0;
    for (final el in elements) {
      if (el.locked) continue;
      switch (el.type) {
        case ElementType.text:
          // Keep intentional highlight pill legible if set.
          if (el.textBgColor != null) {
            final pill = accents[shapeIdx % accents.length];
            el.textBgColor = pill;
            el.color = bestForeground(pill, rotated);
            shapeIdx++;
          } else {
            el.color = textPrimary;
          }
          el.gradientEndColor = null;
        case ElementType.shape:
          if (el.color.a > 0.01) {
            el.color = accents[shapeIdx % accents.length];
            el.gradientEndColor = null;
            shapeIdx++;
          }
          if (el.strokeWidth > 0 && el.strokeStyle != StrokeStyle.none) {
            el.strokeColor = bestForeground(background, rotated);
          }
        case ElementType.chart:
          el.color = textPrimary;
          final data = el.chartData ?? defaultChartData;
          el.chartData = [
            for (var i = 0; i < data.length; i++)
              data[i].copyWith(
                color: accents[(chartIdx + i) % accents.length],
              ),
          ];
          chartIdx++;
        case ElementType.table:
          el.color = textPrimary;
          el.tableHeaderColor = accents[shapeIdx % accents.length];
          el.strokeColor = bestForeground(background, rotated);
          shapeIdx++;
        case ElementType.image:
        case ElementType.video:
          if (el.strokeWidth > 0 && el.strokeColor != null) {
            el.strokeColor = accents[shapeIdx % accents.length];
            shapeIdx++;
          }
      }
    }
    return background;
  }

  /// Maps unlocked text elements on a page to [kit]'s configured font families
  /// based on their relative font size hierarchy (Heading vs Body/Subheading).
  static int applyFonts({
    required BrandKit kit,
    required List<EditorElement> elements,
  }) {
    final texts = [
      for (final e in elements)
        if (!e.locked && e.type == ElementType.text) e,
    ];
    if (texts.isEmpty) return 0;

    final maxSize = texts
        .map((e) => e.fontSize)
        .reduce((a, b) => a > b ? a : b);
    final headingFam = kit.styleFor(BrandTextRole.heading).family;
    final subFam =
        kit.styleFor(BrandTextRole.subheading).family ?? headingFam;
    final bodyFam = kit.styleFor(BrandTextRole.body).family;
    final captionFam = kit.styleFor(BrandTextRole.caption).family ?? bodyFam;

    var updated = 0;
    for (final el in texts) {
      final ratio = maxSize <= 0 ? 1.0 : el.fontSize / maxSize;
      final String? target;
      if (ratio >= 0.85 || el.bold) {
        target = headingFam;
      } else if (ratio >= 0.6) {
        target = subFam;
      } else if (ratio <= 0.35) {
        target = captionFam;
      } else {
        target = bodyFam;
      }
      if (target != null && target.isNotEmpty) {
        el.fontFamily = target;
        updated++;
      }
    }
    return updated;
  }
}
