import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;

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
  'Lines',
  'Basic shapes',
  'Polygons',
  'Stars',
  'Arrows',
  'Flowchart shapes',
  'Speech bubbles',
  'Clouds',
  'Hearts',
  'Banners',
  'Teardrops',
  'Cogs',
  'Square stars',
  'Organic shapes',
  'Abstract shapes',
];

const elementShapes = <ShapeDefinition>[
  // ── Lines ──────────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.line,
    label: 'Line',
    group: 'Lines',
    keywords: ['divider', 'rule', 'stroke', 'straight'],
  ),
  ShapeDefinition(
    shape: ShapeType.dashedLine,
    label: 'Dashed',
    group: 'Lines',
    keywords: ['line', 'divider', 'dash', 'rule'],
  ),
  ShapeDefinition(
    shape: ShapeType.dottedLine,
    label: 'Dotted',
    group: 'Lines',
    keywords: ['line', 'divider', 'dots', 'rule'],
  ),
  ShapeDefinition(
    shape: ShapeType.arrowLine,
    label: 'Arrow line',
    group: 'Lines',
    keywords: ['line', 'arrow', 'connector', 'right'],
  ),
  ShapeDefinition(
    shape: ShapeType.doubleArrowLine,
    label: 'Double arrow',
    group: 'Lines',
    keywords: ['line', 'arrow', 'both', 'connector', 'range'],
  ),
  ShapeDefinition(
    shape: ShapeType.elbowLine,
    label: 'Elbow',
    group: 'Lines',
    keywords: ['line', 'connector', 'angle', 'corner', 'flowchart'],
  ),
  ShapeDefinition(
    shape: ShapeType.curvedLine,
    label: 'Curved',
    group: 'Lines',
    keywords: ['line', 'connector', 'curve', 'bend', 'arc'],
  ),

  // ── Basic shapes ───────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.rectangle,
    label: 'Square',
    group: 'Basic shapes',
    keywords: ['box', 'rect', 'rectangle', 'frame'],
  ),
  ShapeDefinition(
    shape: ShapeType.roundedRect,
    label: 'Rounded',
    group: 'Basic shapes',
    keywords: ['card', 'pill', 'rectangle', 'button'],
  ),
  ShapeDefinition(
    shape: ShapeType.circle,
    label: 'Circle',
    group: 'Basic shapes',
    keywords: ['round', 'dot', 'disc'],
  ),
  ShapeDefinition(
    shape: ShapeType.oval,
    label: 'Oval',
    group: 'Basic shapes',
    keywords: ['ellipse', 'round', 'egg'],
  ),
  ShapeDefinition(
    shape: ShapeType.triangle,
    label: 'Triangle',
    group: 'Basic shapes',
    keywords: ['pyramid', 'delta'],
  ),
  ShapeDefinition(
    shape: ShapeType.rightTriangle,
    label: 'Right tri',
    group: 'Basic shapes',
    keywords: ['corner', 'triangle', 'wedge'],
  ),

  // ── Polygons ───────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.diamond,
    label: 'Diamond',
    group: 'Polygons',
    keywords: ['rhombus', 'gem', 'polygon'],
  ),
  ShapeDefinition(
    shape: ShapeType.pentagon,
    label: 'Pentagon',
    group: 'Polygons',
    keywords: ['polygon', '5', 'five'],
  ),
  ShapeDefinition(
    shape: ShapeType.hexagon,
    label: 'Hexagon',
    group: 'Polygons',
    keywords: ['polygon', '6', 'six', 'honeycomb'],
  ),
  ShapeDefinition(
    shape: ShapeType.heptagon,
    label: 'Heptagon',
    group: 'Polygons',
    keywords: ['polygon', '7', 'seven'],
  ),
  ShapeDefinition(
    shape: ShapeType.octagon,
    label: 'Octagon',
    group: 'Polygons',
    keywords: ['polygon', '8', 'eight', 'stop'],
  ),
  ShapeDefinition(
    shape: ShapeType.parallelogram,
    label: 'Parallelogram',
    group: 'Polygons',
    keywords: ['slant', 'skew', 'polygon', 'quad'],
  ),
  ShapeDefinition(
    shape: ShapeType.trapezoid,
    label: 'Trapezoid',
    group: 'Polygons',
    keywords: ['trapezium', 'polygon', 'quad'],
  ),
  ShapeDefinition(
    shape: ShapeType.polygon,
    label: 'Polygon',
    group: 'Polygons',
    keywords: ['sides', 'n-gon', 'ngon', 'custom'],
  ),

  // ── Stars ──────────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.star4,
    label: '4-point',
    group: 'Stars',
    keywords: ['star', 'spark', 'shine', 'four'],
  ),
  ShapeDefinition(
    shape: ShapeType.star,
    label: 'Star',
    group: 'Stars',
    keywords: ['5-point', 'rating', 'favorite', 'spark'],
  ),
  ShapeDefinition(
    shape: ShapeType.star6,
    label: '6-point',
    group: 'Stars',
    keywords: ['star', 'six', 'hexagram'],
  ),
  ShapeDefinition(
    shape: ShapeType.star8,
    label: '8-point',
    group: 'Stars',
    keywords: ['star', 'eight', 'seal'],
  ),
  ShapeDefinition(
    shape: ShapeType.burst,
    label: 'Burst',
    group: 'Stars',
    keywords: ['star', 'badge', 'seal', 'sticker', 'sale', 'new'],
  ),
  ShapeDefinition(
    shape: ShapeType.sparkle,
    label: 'Sparkle',
    group: 'Stars',
    keywords: ['star', 'magic', 'twinkle', 'glitter', 'ai'],
  ),

  // ── Arrows ─────────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.arrowRight,
    label: 'Arrow →',
    group: 'Arrows',
    keywords: ['right', 'next', 'pointer', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.arrowLeft,
    label: 'Arrow ←',
    group: 'Arrows',
    keywords: ['left', 'back', 'pointer', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.arrowUp,
    label: 'Arrow ↑',
    group: 'Arrows',
    keywords: ['up', 'top', 'north', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.arrowDown,
    label: 'Arrow ↓',
    group: 'Arrows',
    keywords: ['down', 'bottom', 'south', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.doubleArrow,
    label: 'Arrow ↔',
    group: 'Arrows',
    keywords: ['both', 'compare', 'swap', 'direction'],
  ),
  ShapeDefinition(
    shape: ShapeType.chevronRight,
    label: 'Chevron',
    group: 'Arrows',
    keywords: ['arrow', 'next', 'angle', 'step', 'right'],
  ),

  // ── Flowchart shapes ───────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.flowProcess,
    label: 'Process',
    group: 'Flowchart shapes',
    keywords: ['flowchart', 'step', 'box', 'action', 'rect'],
  ),
  ShapeDefinition(
    shape: ShapeType.flowDecision,
    label: 'Decision',
    group: 'Flowchart shapes',
    keywords: ['flowchart', 'diamond', 'branch', 'if', 'condition'],
  ),
  ShapeDefinition(
    shape: ShapeType.flowTerminator,
    label: 'Terminator',
    group: 'Flowchart shapes',
    keywords: ['flowchart', 'start', 'end', 'pill', 'stadium'],
  ),
  ShapeDefinition(
    shape: ShapeType.flowDocument,
    label: 'Document',
    group: 'Flowchart shapes',
    keywords: ['flowchart', 'page', 'report', 'wave', 'file'],
  ),
  ShapeDefinition(
    shape: ShapeType.flowData,
    label: 'Data',
    group: 'Flowchart shapes',
    keywords: ['flowchart', 'input', 'output', 'io', 'parallelogram'],
  ),
  ShapeDefinition(
    shape: ShapeType.flowDatabase,
    label: 'Database',
    group: 'Flowchart shapes',
    keywords: ['flowchart', 'cylinder', 'storage', 'db', 'data'],
  ),

  // ── Speech bubbles ─────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.speechBubble,
    label: 'Callout',
    group: 'Speech bubbles',
    keywords: ['speech', 'bubble', 'quote', 'chat', 'talk'],
  ),
  ShapeDefinition(
    shape: ShapeType.speechOval,
    label: 'Oval chat',
    group: 'Speech bubbles',
    keywords: ['speech', 'bubble', 'comic', 'talk', 'round'],
  ),
  ShapeDefinition(
    shape: ShapeType.thoughtBubble,
    label: 'Thought',
    group: 'Speech bubbles',
    keywords: ['speech', 'bubble', 'think', 'idea', 'cloud'],
  ),
  ShapeDefinition(
    shape: ShapeType.speechSquare,
    label: 'Box chat',
    group: 'Speech bubbles',
    keywords: ['speech', 'bubble', 'square', 'comment', 'message'],
  ),
  ShapeDefinition(
    shape: ShapeType.calloutPointer,
    label: 'Pointer',
    group: 'Speech bubbles',
    keywords: ['speech', 'bubble', 'tooltip', 'center', 'callout'],
  ),

  // ── Clouds ─────────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.cloud,
    label: 'Cloud',
    group: 'Clouds',
    keywords: ['weather', 'sky', 'soft', 'puff'],
  ),
  ShapeDefinition(
    shape: ShapeType.cloudOutline,
    label: 'Outline',
    group: 'Clouds',
    keywords: ['cloud', 'stroke', 'weather', 'sky'],
  ),
  ShapeDefinition(
    shape: ShapeType.cloudFluffy,
    label: 'Fluffy',
    group: 'Clouds',
    keywords: ['cloud', 'cumulus', 'weather', 'sky'],
  ),
  ShapeDefinition(
    shape: ShapeType.cloudPuff,
    label: 'Puff',
    group: 'Clouds',
    keywords: ['cloud', 'smoke', 'thought', 'soft'],
  ),

  // ── Hearts ─────────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.heart,
    label: 'Heart',
    group: 'Hearts',
    keywords: ['love', 'like', 'favorite', 'valentine'],
  ),
  ShapeDefinition(
    shape: ShapeType.heartTall,
    label: 'Slim heart',
    group: 'Hearts',
    keywords: ['heart', 'love', 'tall', 'cute'],
  ),
  ShapeDefinition(
    shape: ShapeType.heartWide,
    label: 'Wide heart',
    group: 'Hearts',
    keywords: ['heart', 'love', 'chubby', 'bold'],
  ),
  ShapeDefinition(
    shape: ShapeType.heartDouble,
    label: 'Twin hearts',
    group: 'Hearts',
    keywords: ['heart', 'love', 'pair', 'two', 'double'],
  ),

  // ── Banners ────────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.bannerRibbon,
    label: 'Ribbon',
    group: 'Banners',
    keywords: ['banner', 'label', 'title', 'header', 'notch'],
  ),
  ShapeDefinition(
    shape: ShapeType.bannerFlag,
    label: 'Flag',
    group: 'Banners',
    keywords: ['banner', 'pennant', 'tag', 'arrow'],
  ),
  ShapeDefinition(
    shape: ShapeType.bannerBookmark,
    label: 'Bookmark',
    group: 'Banners',
    keywords: ['banner', 'ribbon', 'save', 'tag'],
  ),
  ShapeDefinition(
    shape: ShapeType.bannerTag,
    label: 'Tag',
    group: 'Banners',
    keywords: ['banner', 'price', 'label', 'sale', 'badge'],
  ),

  // ── Teardrops ──────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.teardrop,
    label: 'Teardrop',
    group: 'Teardrops',
    keywords: ['drop', 'water', 'rain', 'liquid'],
  ),
  ShapeDefinition(
    shape: ShapeType.teardropWide,
    label: 'Wide drop',
    group: 'Teardrops',
    keywords: ['teardrop', 'drop', 'oil', 'water'],
  ),
  ShapeDefinition(
    shape: ShapeType.dropPin,
    label: 'Map pin',
    group: 'Teardrops',
    keywords: ['teardrop', 'location', 'marker', 'pin'],
  ),
  ShapeDefinition(
    shape: ShapeType.teardropLeaf,
    label: 'Leaf drop',
    group: 'Teardrops',
    keywords: ['teardrop', 'leaf', 'petal', 'nature'],
  ),

  // ── Cogs ───────────────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.cog6,
    label: 'Cog 6',
    group: 'Cogs',
    keywords: ['gear', 'settings', 'wheel', 'mechanical'],
  ),
  ShapeDefinition(
    shape: ShapeType.cog8,
    label: 'Cog 8',
    group: 'Cogs',
    keywords: ['gear', 'settings', 'wheel', 'mechanical'],
  ),
  ShapeDefinition(
    shape: ShapeType.cog12,
    label: 'Cog 12',
    group: 'Cogs',
    keywords: ['gear', 'settings', 'wheel', 'mechanical'],
  ),
  ShapeDefinition(
    shape: ShapeType.gearSoft,
    label: 'Soft gear',
    group: 'Cogs',
    keywords: ['cog', 'settings', 'flower', 'badge'],
  ),

  // ── Square stars ───────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.squareStar4,
    label: 'Square 4',
    group: 'Square stars',
    keywords: ['star', 'diamond', 'frame', 'badge', 'cross'],
  ),
  ShapeDefinition(
    shape: ShapeType.squareStar8,
    label: 'Square 8',
    group: 'Square stars',
    keywords: ['star', 'badge', 'seal', 'eight', 'frame'],
  ),
  ShapeDefinition(
    shape: ShapeType.squareStar12,
    label: 'Square 12',
    group: 'Square stars',
    keywords: ['star', 'badge', 'seal', 'sticker', 'sale'],
  ),
  ShapeDefinition(
    shape: ShapeType.squircleStar,
    label: 'Squircle',
    group: 'Square stars',
    keywords: ['star', 'square', 'soft', 'badge', 'frame'],
  ),

  // ── Organic shapes ─────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.blob1,
    label: 'Blob 1',
    group: 'Organic shapes',
    keywords: ['organic', 'wave', 'liquid', 'abstract', 'stain'],
  ),
  ShapeDefinition(
    shape: ShapeType.blob2,
    label: 'Blob 2',
    group: 'Organic shapes',
    keywords: ['organic', 'splash', 'liquid', 'soft'],
  ),
  ShapeDefinition(
    shape: ShapeType.blob3,
    label: 'Blob 3',
    group: 'Organic shapes',
    keywords: ['organic', 'smooth', 'fluid', 'spot'],
  ),
  ShapeDefinition(
    shape: ShapeType.pebble,
    label: 'Pebble',
    group: 'Organic shapes',
    keywords: ['organic', 'stone', 'rock', 'smooth'],
  ),
  ShapeDefinition(
    shape: ShapeType.kidney,
    label: 'Bean',
    group: 'Organic shapes',
    keywords: ['organic', 'kidney', 'blob', 'curve'],
  ),

  // ── Abstract shapes ────────────────────────────────────────────────────────
  ShapeDefinition(
    shape: ShapeType.arch,
    label: 'Arch',
    group: 'Abstract shapes',
    keywords: ['abstract', 'door', 'window', 'dome', 'portal'],
  ),
  ShapeDefinition(
    shape: ShapeType.semicircle,
    label: 'Half circle',
    group: 'Abstract shapes',
    keywords: ['abstract', 'semi', 'half', 'dome'],
  ),
  ShapeDefinition(
    shape: ShapeType.quarterCircle,
    label: 'Quarter',
    group: 'Abstract shapes',
    keywords: ['abstract', 'corner', 'sector', 'wedge'],
  ),
  ShapeDefinition(
    shape: ShapeType.crescent,
    label: 'Crescent',
    group: 'Abstract shapes',
    keywords: ['abstract', 'moon', 'arc', 'night'],
  ),
  ShapeDefinition(
    shape: ShapeType.wave,
    label: 'Wave',
    group: 'Abstract shapes',
    keywords: ['abstract', 'curve', 'ribbon', 'flow'],
  ),
  ShapeDefinition(
    shape: ShapeType.cross,
    label: 'Plus',
    group: 'Abstract shapes',
    keywords: ['cross', 'add', 'medical', 'abstract'],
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
    final resolvedGridId = gridId;

    return [
      for (var i = 0; i < cells.length; i++)
        () {
          final c = cells[i];
          final left = c.left * canvasWidth + (c.left > 0.001 ? gap / 2 : 0);
          final top = c.top * canvasHeight + (c.top > 0.001 ? gap / 2 : 0);
          final right =
              c.right * canvasWidth - (c.right < 0.999 ? gap / 2 : 0);
          final bottom =
              c.bottom * canvasHeight - (c.bottom < 0.999 ? gap / 2 : 0);
          return EditorElement(
            id: newId(),
            type: ElementType.image,
            shape: ShapeType.rectangle,
            gridId: resolvedGridId,
            gridCell: c,
            gridSpacingRatio: gapRatio,
            x: left,
            y: top,
            width: (right - left).clamp(16.0, canvasWidth),
            height: (bottom - top).clamp(16.0, canvasHeight),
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

class GradientPreset {
  const GradientPreset({
    required this.id,
    required this.label,
    required this.startColor,
    required this.endColor,
    required this.style,
    this.keywords = const <String>[],
  });

  final String id;
  final String label;
  final Color startColor;
  final Color endColor;
  final GradientStyle style;
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return label.toLowerCase().contains(q) ||
        id.toLowerCase().contains(q) ||
        style.name.toLowerCase().contains(q) ||
        'gradient'.contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

const elementGradients = <GradientPreset>[
  GradientPreset(
    id: 'dark_fade',
    label: 'Dark Fade',
    startColor: Color(0x00000000),
    endColor: Color(0xE6000000),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'black', 'transparent', 'shadow', 'bottom'],
  ),
  GradientPreset(
    id: 'red_fade',
    label: 'Red Fade',
    startColor: Color(0x00D62828),
    endColor: Color(0xE6D62828),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'news', 'crimson', 'transparent'],
  ),
  GradientPreset(
    id: 'white_fade',
    label: 'White Fade',
    startColor: Color(0x00FFFFFF),
    endColor: Color(0xE6FFFFFF),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'light', 'bright', 'transparent'],
  ),
  GradientPreset(
    id: 'navy_fade',
    label: 'Navy Fade',
    startColor: Color(0x000F172A),
    endColor: Color(0xE60F172A),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'dark', 'blue', 'slate', 'transparent'],
  ),
  GradientPreset(
    id: 'blue_fade',
    label: 'Blue Fade',
    startColor: Color(0x002563EB),
    endColor: Color(0xE62563EB),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'royal', 'sports', 'transparent'],
  ),
  GradientPreset(
    id: 'green_fade',
    label: 'Green Fade',
    startColor: Color(0x0015803D),
    endColor: Color(0xE615803D),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'emerald', 'nature', 'transparent'],
  ),
  GradientPreset(
    id: 'gold_fade',
    label: 'Gold Fade',
    startColor: Color(0x00F59E0B),
    endColor: Color(0xE6F59E0B),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'yellow', 'amber', 'warm', 'transparent'],
  ),
  GradientPreset(
    id: 'orange_fade',
    label: 'Orange Fade',
    startColor: Color(0x00EA580C),
    endColor: Color(0xE6EA580C),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'warm', 'sunset', 'transparent'],
  ),
  GradientPreset(
    id: 'pink_fade',
    label: 'Pink Fade',
    startColor: Color(0x00DB2777),
    endColor: Color(0xE6DB2777),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'magenta', 'rose', 'transparent'],
  ),
  GradientPreset(
    id: 'purple_fade',
    label: 'Purple Fade',
    startColor: Color(0x007C3AED),
    endColor: Color(0xE67C3AED),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'violet', 'transparent'],
  ),
  GradientPreset(
    id: 'teal_fade',
    label: 'Teal Fade',
    startColor: Color(0x000F766E),
    endColor: Color(0xE60F766E),
    style: GradientStyle.fade,
    keywords: ['scrim', 'overlay', 'cyan', 'aqua', 'transparent'],
  ),
  GradientPreset(
    id: 'top_dark_fade',
    label: 'Top Fade',
    startColor: Color(0xE6000000),
    endColor: Color(0x00000000),
    style: GradientStyle.vertical,
    keywords: ['scrim', 'overlay', 'dark', 'black', 'top', 'header', 'transparent'],
  ),
  GradientPreset(
    id: 'side_dark_fade',
    label: 'Side Fade',
    startColor: Color(0xE6000000),
    endColor: Color(0x00000000),
    style: GradientStyle.horizontal,
    keywords: ['scrim', 'overlay', 'dark', 'black', 'left', 'side', 'transparent'],
  ),
  GradientPreset(
    id: 'vignette_fade',
    label: 'Vignette',
    startColor: Color(0x00000000),
    endColor: Color(0xD9000000),
    style: GradientStyle.radial,
    keywords: ['scrim', 'overlay', 'dark', 'black', 'radial', 'edge', 'fade', 'transparent'],
  ),
];

GradientPreset? findGradientPreset(String id) {
  for (final g in elementGradients) {
    if (g.id == id) return g;
  }
  return null;
}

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

Future<List<String>>? _cachedManifestPaths;

/// Loads the bundled asset manifest list once per session so Home and Elements
/// share a single parsed index.
Future<List<String>> loadAssetManifestPaths() =>
    _cachedManifestPaths ??= AssetManifest.loadFromAssetBundle(rootBundle)
        .then((manifest) => List<String>.unmodifiable(manifest.listAssets()))
        .catchError((Object e) {
          _cachedManifestPaths = null;
          throw e;
        });
