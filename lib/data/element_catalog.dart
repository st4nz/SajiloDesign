import 'package:flutter/material.dart';

import '../models/editor_element.dart';

class ShapeDefinition {
  const ShapeDefinition({
    required this.shape,
    required this.label,
    required this.group,
    this.keywords = const <String>[],
  });

  final ShapeType shape;
  final String label;
  final String group;
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return label.toLowerCase().contains(q) ||
        group.toLowerCase().contains(q) ||
        shape.name.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// Ordered shape groups shown inside Elements → Shapes.
const shapeGroups = <String>[
  'Basic',
  'Stars & Badges',
  'Arrows & Callouts',
  'Lines',
];

const elementShapes = <ShapeDefinition>[
  ShapeDefinition(
    shape: ShapeType.rectangle,
    label: 'Square',
    group: 'Basic',
    keywords: ['box', 'rect', 'rectangle', 'frame'],
  ),
  ShapeDefinition(
    shape: ShapeType.roundedRect,
    label: 'Rounded',
    group: 'Basic',
    keywords: ['card', 'pill', 'rectangle', 'button'],
  ),
  ShapeDefinition(
    shape: ShapeType.circle,
    label: 'Circle',
    group: 'Basic',
    keywords: ['round', 'oval', 'dot', 'ellipse'],
  ),
  ShapeDefinition(
    shape: ShapeType.triangle,
    label: 'Triangle',
    group: 'Basic',
    keywords: ['pyramid', 'polygon'],
  ),
  ShapeDefinition(
    shape: ShapeType.rightTriangle,
    label: 'Right tri',
    group: 'Basic',
    keywords: ['corner', 'triangle', 'wedge'],
  ),
  ShapeDefinition(
    shape: ShapeType.polygon,
    label: 'Polygon',
    group: 'Basic',
    keywords: ['sides', 'n-gon', 'ngon', 'polygon', 'hex'],
  ),
  ShapeDefinition(
    shape: ShapeType.diamond,
    label: 'Diamond',
    group: 'Basic',
    keywords: ['rhombus', 'gem'],
  ),
  ShapeDefinition(
    shape: ShapeType.pentagon,
    label: 'Pentagon',
    group: 'Basic',
    keywords: ['polygon', '5'],
  ),
  ShapeDefinition(
    shape: ShapeType.hexagon,
    label: 'Hexagon',
    group: 'Basic',
    keywords: ['polygon', '6', 'honeycomb'],
  ),
  ShapeDefinition(
    shape: ShapeType.octagon,
    label: 'Octagon',
    group: 'Basic',
    keywords: ['polygon', '8', 'stop'],
  ),
  ShapeDefinition(
    shape: ShapeType.star,
    label: 'Star',
    group: 'Stars & Badges',
    keywords: ['rating', 'favorite', 'spark'],
  ),
  ShapeDefinition(
    shape: ShapeType.burst,
    label: 'Burst',
    group: 'Stars & Badges',
    keywords: ['badge', 'seal', 'sticker', 'sale', 'new'],
  ),
  ShapeDefinition(
    shape: ShapeType.heart,
    label: 'Heart',
    group: 'Stars & Badges',
    keywords: ['love', 'like', 'favorite'],
  ),
  ShapeDefinition(
    shape: ShapeType.cross,
    label: 'Plus',
    group: 'Stars & Badges',
    keywords: ['cross', 'add', 'medical'],
  ),
  ShapeDefinition(
    shape: ShapeType.arrowRight,
    label: 'Arrow →',
    group: 'Arrows & Callouts',
    keywords: ['right', 'next', 'pointer', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.arrowLeft,
    label: 'Arrow ←',
    group: 'Arrows & Callouts',
    keywords: ['left', 'back', 'pointer', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.doubleArrow,
    label: 'Arrow ↔',
    group: 'Arrows & Callouts',
    keywords: ['both', 'compare', 'swap', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.speechBubble,
    label: 'Callout',
    group: 'Arrows & Callouts',
    keywords: ['speech', 'bubble', 'quote', 'chat', 'talk'],
  ),
  ShapeDefinition(
    shape: ShapeType.line,
    label: 'Line',
    group: 'Lines',
    keywords: ['divider', 'rule', 'stroke'],
  ),
  ShapeDefinition(
    shape: ShapeType.dashedLine,
    label: 'Dashed',
    group: 'Lines',
    keywords: ['line', 'divider', 'dotted'],
  ),
  ShapeDefinition(
    shape: ShapeType.arrowLine,
    label: 'Line →',
    group: 'Lines',
    keywords: ['line', 'arrow', 'connector'],
  ),
];

class GridDefinition {
  const GridDefinition({
    required this.id,
    required this.label,
    required this.cells,
    this.keywords = const <String>[],
  });

  final String id;
  final String label;

  /// Normalized cell rects inside `[0, 0, 1, 1]`.
  final List<Rect> cells;
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return label.toLowerCase().contains(q) ||
        id.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }

  /// Instantiates clean photo-slot [EditorElement]s filling the canvas with
  /// subtle gutters so users can tap/double-tap each slot to drop in a photo.
  List<EditorElement> buildElements(
    double canvasWidth,
    double canvasHeight,
    String Function() newId, {
    double gapRatio = 0.014,
    String? gridId,
  }) {
    final gap =
        (canvasWidth < canvasHeight ? canvasWidth : canvasHeight) * gapRatio;
    final outer = gap;
    final innerW = canvasWidth - outer * 2;
    final innerH = canvasHeight - outer * 2;
    final resolvedGridId = gridId;

    return [
      for (var i = 0; i < cells.length; i++)
        () {
          final c = cells[i];
          final left = outer + c.left * innerW + (c.left > 0.001 ? gap / 2 : 0);
          final top = outer + c.top * innerH + (c.top > 0.001 ? gap / 2 : 0);
          final right =
              outer + c.right * innerW - (c.right < 0.999 ? gap / 2 : 0);
          final bottom =
              outer + c.bottom * innerH - (c.bottom < 0.999 ? gap / 2 : 0);
          return EditorElement(
            id: newId(),
            type: ElementType.image,
            shape: ShapeType.rectangle,
            gridId: resolvedGridId,
            gridCell: c,
            gridSpacingRatio: gapRatio,
            x: left,
            y: top,
            width: (right - left).clamp(24.0, canvasWidth),
            height: (bottom - top).clamp(24.0, canvasHeight),
            color: const Color(0xFFC5EBFF),
            text: '',
          );
        }(),
    ];
  }
}

const elementGrids = <GridDefinition>[
  GridDefinition(
    id: '2_cols',
    label: '2 Columns',
    cells: [Rect.fromLTRB(0, 0, 0.5, 1), Rect.fromLTRB(0.5, 0, 1, 1)],
    keywords: ['split', 'vertical', 'duo', 'collage'],
  ),
  GridDefinition(
    id: '2_rows',
    label: '2 Rows',
    cells: [Rect.fromLTRB(0, 0, 1, 0.5), Rect.fromLTRB(0, 0.5, 1, 1)],
    keywords: ['split', 'horizontal', 'stack', 'duo'],
  ),
  GridDefinition(
    id: '3_cols',
    label: '3 Columns',
    cells: [
      Rect.fromLTRB(0, 0, 1 / 3, 1),
      Rect.fromLTRB(1 / 3, 0, 2 / 3, 1),
      Rect.fromLTRB(2 / 3, 0, 1, 1),
    ],
    keywords: ['strip', 'trio', 'vertical'],
  ),
  GridDefinition(
    id: '3_rows',
    label: '3 Rows',
    cells: [
      Rect.fromLTRB(0, 0, 1, 1 / 3),
      Rect.fromLTRB(0, 1 / 3, 1, 2 / 3),
      Rect.fromLTRB(0, 2 / 3, 1, 1),
    ],
    keywords: ['stack', 'trio', 'horizontal'],
  ),
  GridDefinition(
    id: 'left_two_right',
    label: 'Left + 2',
    cells: [
      Rect.fromLTRB(0, 0, 0.5, 1),
      Rect.fromLTRB(0.5, 0, 1, 0.5),
      Rect.fromLTRB(0.5, 0.5, 1, 1),
    ],
    keywords: ['collage', 'editorial', 'feature', '3'],
  ),
  GridDefinition(
    id: 'top_two_bottom',
    label: 'Top + 2',
    cells: [
      Rect.fromLTRB(0, 0, 1, 0.5),
      Rect.fromLTRB(0, 0.5, 0.5, 1),
      Rect.fromLTRB(0.5, 0.5, 1, 1),
    ],
    keywords: ['collage', 'story', 'feature', '3'],
  ),
  GridDefinition(
    id: 'grid_2x2',
    label: '2 × 2 Grid',
    cells: [
      Rect.fromLTRB(0, 0, 0.5, 0.5),
      Rect.fromLTRB(0.5, 0, 1, 0.5),
      Rect.fromLTRB(0, 0.5, 0.5, 1),
      Rect.fromLTRB(0.5, 0.5, 1, 1),
    ],
    keywords: ['four', 'square', 'quad', 'collage'],
  ),
  GridDefinition(
    id: 'grid_3x2',
    label: '3 × 2 Grid',
    cells: [
      Rect.fromLTRB(0, 0, 1 / 3, 0.5),
      Rect.fromLTRB(1 / 3, 0, 2 / 3, 0.5),
      Rect.fromLTRB(2 / 3, 0, 1, 0.5),
      Rect.fromLTRB(0, 0.5, 1 / 3, 1),
      Rect.fromLTRB(1 / 3, 0.5, 2 / 3, 1),
      Rect.fromLTRB(2 / 3, 0.5, 1, 1),
    ],
    keywords: ['six', 'gallery', 'mosaic'],
  ),
  GridDefinition(
    id: 'hero_three',
    label: 'Hero + 3',
    cells: [
      Rect.fromLTRB(0, 0, 1, 0.65),
      Rect.fromLTRB(0, 0.65, 1 / 3, 1),
      Rect.fromLTRB(1 / 3, 0.65, 2 / 3, 1),
      Rect.fromLTRB(2 / 3, 0.65, 1, 1),
    ],
    keywords: ['collage', 'showcase', '4'],
  ),
];

class EmojiDefinition {
  const EmojiDefinition(this.emoji, this.label, this.keywords);

  final String emoji;
  final String label;
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return emoji.contains(q) ||
        label.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

const elementEmojis = <EmojiDefinition>[
  EmojiDefinition('🔥', 'Fire', ['hot', 'trending', 'flame']),
  EmojiDefinition('✨', 'Sparkles', ['shine', 'stars', 'new']),
  EmojiDefinition('❤️', 'Heart', ['love', 'like']),
  EmojiDefinition('⭐', 'Star', ['rating', 'favorite']),
  EmojiDefinition('🎉', 'Party', ['celebrate', 'confetti']),
  EmojiDefinition('📸', 'Camera', ['photo', 'picture']),
  EmojiDefinition('🚀', 'Rocket', ['launch', 'fast']),
  EmojiDefinition('😀', 'Smile', ['happy', 'face']),
  EmojiDefinition('👍', 'Thumbs up', ['ok', 'approve', 'good']),
  EmojiDefinition('📍', 'Pin', ['location', 'map']),
  EmojiDefinition('📣', 'Megaphone', ['news', 'announce', 'breaking']),
  EmojiDefinition('🏆', 'Trophy', ['win', 'sports', 'award']),
];

const photoTopicChips = <String>[
  'Nepal',
  'Nature',
  'Business',
  'Studio',
  'Abstract',
  'City',
  'Food',
  'Sports',
];

ShapeDefinition? findShapeDefinition(ShapeType shape) {
  for (final s in elementShapes) {
    if (s.shape == shape) return s;
  }
  return null;
}

GridDefinition? findGridDefinition(String id) {
  for (final g in elementGrids) {
    if (g.id == id) return g;
  }
  return null;
}
