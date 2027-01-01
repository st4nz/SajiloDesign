import 'package:flutter/material.dart';

enum ElementType { text, shape, image, chart, table, video }

/// Visual style for [ElementType.chart] elements.
enum ChartType {
  // Bar charts
  bar,
  horizontalBar,
  categoricalBar,
  categoricalRow,
  groupedBar,
  groupedRow,
  stackedBar,
  stackedRow,
  stackedProportionalBar,
  stackedProportionalRow,
  // Line charts
  line,
  multiLine,
  // Pie and donut charts
  pie,
  donut,
  // Infographics
  progressRing,
  radialProgress,
  // Other charts
  histogram,
  radar,
  scatterPlot,
}

/// One labeled slice/bar inside a [ElementType.chart] element.
class ChartDatum {
  const ChartDatum({
    required this.label,
    required this.value,
    required this.color,
    this.values,
  });

  final String label;
  final double value;
  final Color color;

  /// Optional extra series values for grouped, stacked, or multi-line charts.
  final List<double>? values;

  ChartDatum copyWith({
    String? label,
    double? value,
    Color? color,
    List<double>? values,
  }) => ChartDatum(
    label: label ?? this.label,
    value: value ?? this.value,
    color: color ?? this.color,
    values: values ?? this.values,
  );

  /// Returns a 3-series list derived from [values] (or sensible defaults
  /// scaled from [value]) so multi-series charts always render out of the box.
  List<double> seriesValues({int count = 3}) {
    final v = values;
    if (v != null && v.isNotEmpty) {
      return [
        for (var i = 0; i < count; i++) i < v.length ? v[i] : 0.0,
      ];
    }
    final factors = const [1.0, 0.72, 0.46];
    return [
      for (var i = 0; i < count; i++)
        (value * factors[i % factors.length]).roundToDouble(),
    ];
  }

  Map<String, dynamic> toJson() => {
    'label': label,
    'value': value,
    'color': color.toARGB32(),
    if (values != null) 'values': values,
  };

  factory ChartDatum.fromJson(Map<String, dynamic> json) => ChartDatum(
    label: json['label'] as String? ?? 'Item',
    value: (json['value'] as num?)?.toDouble() ?? 0.0,
    color: json['color'] == null
        ? const Color(0xFFD62828)
        : Color(json['color'] as int),
    values: json['values'] is List
        ? [
            for (final n in json['values'] as List)
              (n as num).toDouble(),
          ]
        : null,
  );
}

const defaultChartData = <ChartDatum>[
  ChartDatum(label: 'Q1', value: 42, color: Color(0xFFD62828)),
  ChartDatum(label: 'Q2', value: 68, color: Color(0xFF2563EB)),
  ChartDatum(label: 'Q3', value: 54, color: Color(0xFF0F766E)),
  ChartDatum(label: 'Q4', value: 85, color: Color(0xFFEA580C)),
];

/// How a shape's border is drawn: no border, solid, or a broken pattern.
enum StrokeStyle { none, solid, longDash, shortDash, dotted }

/// Direction/shape of an element's two-stop gradient.
enum GradientStyle { fade, vertical, horizontal, diagonal, diagonalUp, radial }

enum ShapeType {
  // Existing shapes (order/names preserved for saved drafts).
  rectangle,
  roundedRect,
  circle,
  triangle,
  rightTriangle,
  diamond,
  pentagon,
  hexagon,
  octagon,
  star,
  burst,
  heart,
  arrowRight,
  arrowLeft,
  doubleArrow,
  speechBubble,
  line,
  dashedLine,
  arrowLine,
  cross,
  polygon,
  // Lines
  dottedLine,
  doubleArrowLine,
  elbowLine,
  // Basic shapes
  oval,
  // Polygons
  heptagon,
  parallelogram,
  trapezoid,
  // Stars
  star4,
  star6,
  star8,
  sparkle,
  // Arrows
  arrowUp,
  arrowDown,
  chevronRight,
  // Flowchart shapes
  flowProcess,
  flowDecision,
  flowTerminator,
  flowDocument,
  flowData,
  flowDatabase,
  // Speech bubbles
  speechOval,
  thoughtBubble,
  speechSquare,
  calloutPointer,
  // Clouds
  cloud,
  cloudOutline,
  cloudFluffy,
  cloudPuff,
  // Hearts
  heartTall,
  heartWide,
  heartDouble,
  // Banners
  bannerRibbon,
  bannerFlag,
  bannerBookmark,
  bannerTag,
  // Teardrops
  teardrop,
  teardropWide,
  dropPin,
  teardropLeaf,
  // Cogs
  cog6,
  cog8,
  cog12,
  gearSoft,
  // Square stars
  squareStar4,
  squareStar8,
  squareStar12,
  squircleStar,
  // Organic shapes
  blob1,
  blob2,
  blob3,
  pebble,
  kidney,
  // Abstract shapes
  arch,
  semicircle,
  quarterCircle,
  crescent,
  wave,
  curvedLine,
}

class EditorElement {
  EditorElement({
    required this.id,
    required this.type,
    this.x = 0,
    this.y = 0,
    this.width = 200,
    this.height = 100,
    this.rotation = 0,
    this.opacity = 1,
    this.blendMode = 'normal',
    this.zIndex = 0,
    this.visible = true,
    this.locked = false,
    this.groupId,
    this.gridId,
    this.gridCell,
    this.gridSpacingRatio,
    this.text = 'Text',
    this.name,
    this.fontSize = 32,
    this.fontFamily,
    this.textAlign = 'center',
    this.lineHeight = 1.2,
    this.letterSpacing = 0.0,
    this.uppercase = false,
    this.textBgColor,
    this.textShadow = false,
    this.textStrokeColor,
    this.textStrokeWidth = 0,
    this.textUnderline = false,
    this.textStrikethrough = false,
    this.textVerticalAlign = 'middle',
    this.textListMode = 'none',
    this.textCurve = 0.0,
    this.textScript = 'normal',
    this.textEffect = 'none',
    this.shadowColor = const Color(0x73000000),
    this.shadowOffsetX = 0,
    this.shadowOffsetY = 2,
    this.shadowBlur = 8,
    this.wordSpacing = 0.0,
    this.bold = false,
    this.italic = false,
    this.color = const Color(0xFF111111),
    this.gradientEndColor,
    this.gradientStyle = GradientStyle.fade,
    this.strokeColor,
    this.strokeWidth = 0,
    this.strokeStyle = StrokeStyle.solid,
    this.borderRadius = 0,
    this.filled = true,
    this.shadowEnabled = false,
    this.flipX = false,
    this.flipY = false,
    this.brightness = 0,
    this.contrast = 1,
    this.blur = 0,
    this.saturation = 1.0,
    this.temperature = 0.0,
    this.tint = 0.0,
    this.vignette = 0.0,
    this.highlights = 0.0,
    this.shadows = 0.0,
    this.whites = 0.0,
    this.blacks = 0.0,
    this.vibrance = 0.0,
    this.sharpness = 0.0,
    this.clarity = 0.0,
    this.duotoneColor,
    this.shape = ShapeType.rectangle,
    this.sides = 4,
    this.imagePath,
    this.imageRole,
    this.imageFit = 'cover',
    this.imageZoom = 1.0,
    this.imageOffsetX = 0.0,
    this.imageOffsetY = 0.0,
    this.cropLeft = 0.0,
    this.cropTop = 0.0,
    this.cropRight = 0.0,
    this.cropBottom = 0.0,
    this.lockAspect = false,
    this.mockupAsset,
    this.mockupScreen,
    this.mockupQuad,
    this.frameId,
    this.chartType = ChartType.bar,
    this.chartData,
    this.chartShowLabels = true,
    this.chartShowValues = true,
    this.tableRows = 3,
    this.tableCols = 3,
    this.tableHeaderRow = true,
    this.tableCells,
    this.tableHeaderColor,
    this.tableCellColor,
    this.videoPath,
    this.videoThumbPath,
    this.videoDurationMs = 0,
    this.videoTrimStartMs = 0,
    this.videoTrimEndMs = 0,
    this.videoVolume = 1.0,
    this.videoMuted = false,
    this.videoSpeed = 1.0,
    this.videoIsOverlay = false,
    this.timelineStartMs = 0,
    this.imageDurationMs = 0,
    this.transition = 'none',
    this.transitionDurationMs = 500,
  });

  final String id;
  final ElementType type;
  double x;
  double y;
  double width;
  double height;
  double rotation;
  double opacity;
  String blendMode;
  int zIndex;
  bool visible;
  bool locked;
  String? groupId;
  String? gridId;
  Rect? gridCell;
  double? gridSpacingRatio;
  String text;
  String? name;
  double fontSize;
  String? fontFamily;
  String textAlign;
  double lineHeight;
  double letterSpacing;
  bool uppercase;
  Color? textBgColor;
  bool textShadow;
  Color? textStrokeColor;
  double textStrokeWidth;
  bool textUnderline;
  bool textStrikethrough;
  String textVerticalAlign;
  String textListMode;
  double textCurve;
  String textScript;
  String textEffect;
  Color shadowColor;
  double shadowOffsetX;
  double shadowOffsetY;
  double shadowBlur;
  double wordSpacing;
  bool bold;
  bool italic;
  Color color;
  Color? gradientEndColor;
  GradientStyle gradientStyle;
  Color? strokeColor;
  double strokeWidth;
  StrokeStyle strokeStyle;
  double borderRadius;
  bool filled;
  bool shadowEnabled;
  bool flipX;
  bool flipY;
  double brightness;
  double contrast;
  double blur;
  double saturation;
  double temperature;
  double tint;
  double vignette;
  double highlights;
  double shadows;
  double whites;
  double blacks;
  double vibrance;
  double sharpness;
  double clarity;
  Color? duotoneColor;
  ShapeType? shape;

  /// Number of sides used when [shape] is [ShapeType.polygon] (3..17).
  int sides;
  String? imagePath;

  /// Optional role for non-photo PNG layers (`'drawing'`, `'signature'`).
  /// Keeps photo-only contextual actions hidden while reusing image layout.
  String? imageRole;
  String imageFit;
  double imageZoom;
  double imageOffsetX;
  double imageOffsetY;
  double cropLeft;
  double cropTop;
  double cropRight;
  double cropBottom;
  bool lockAspect;

  /// When set, this image element is a mockup: [imagePath] fills the screen
  /// cut-out and [mockupAsset] is drawn on top as the scene overlay.
  String? mockupAsset;

  /// Screen cut-out in normalized (0..1) scene coordinates.
  Rect? mockupScreen;

  /// Optional 4-corner perspective quad `[TL, TR, BR, BL]` in normalized
  /// (0..1) scene coordinates for tilted mockup screens.
  List<Offset>? mockupQuad;

  /// Optional frame definition ID from `elementFrames` when this image element
  /// uses a Canva-style shape, Polaroid, film, device, or torn-paper frame.
  String? frameId;

  /// Chart configuration used when [type] is [ElementType.chart].
  ChartType chartType;
  List<ChartDatum>? chartData;
  bool chartShowLabels;
  bool chartShowValues;

  /// Table configuration used when [type] is [ElementType.table].
  int tableRows;
  int tableCols;
  bool tableHeaderRow;
  List<String>? tableCells;
  Color? tableHeaderColor;
  Color? tableCellColor;

  /// Video configuration used when [type] is [ElementType.video].
  String? videoPath;
  String? videoThumbPath;
  int videoDurationMs;
  int videoTrimStartMs;
  /// `0` means "use full [videoDurationMs]".
  int videoTrimEndMs;
  double videoVolume;
  bool videoMuted;
  double videoSpeed;
  bool videoIsOverlay;
  int timelineStartMs;

  /// When > 0 on an image element, the image is a timed clip on the video
  /// timeline rather than a static canvas layer.
  int imageDurationMs;

  /// Incoming transition for a timeline clip: none, dissolve, slide,
  /// circleWipe, colorWipe, lineWipe, matchMove, flow, stack, chop.
  String transition;
  int transitionDurationMs;

  bool get isTimelineClip =>
      type == ElementType.video ||
      (type == ElementType.image && imageDurationMs > 0);

  /// Progress (0..1) through this clip's incoming transition, or null when
  /// the playhead is outside the transition window or the clip has none.
  double? transitionProgressAt(int playheadMs) {
    if (transition == 'none' || transitionDurationMs <= 0) return null;
    final local = playheadMs - timelineStartMs;
    if (local < 0 || local >= transitionDurationMs) return null;
    return local / transitionDurationMs;
  }

  int get timelineClipDurationMs =>
      type == ElementType.image ? imageDurationMs : trimmedVideoDurationMs;

  int get effectiveVideoTrimEndMs =>
      videoTrimEndMs > videoTrimStartMs ? videoTrimEndMs : videoDurationMs;

  int get trimmedVideoDurationMs {
    final end = effectiveVideoTrimEndMs;
    final raw = (end - videoTrimStartMs).clamp(0, 1 << 30);
    final spd = videoSpeed <= 0 ? 1.0 : videoSpeed;
    return (raw / spd).round();
  }

  int get timelineEndMs => timelineStartMs + timelineClipDurationMs;

  /// Deep copy through the JSON form, so a new field can never be forgotten
  /// here (duplicate and undo depend on this being complete).
  EditorElement copy({String? id}) =>
      EditorElement.fromJson({...toJson(), 'id': id ?? this.id});

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation,
    'opacity': opacity,
    if (blendMode != 'normal') 'blendMode': blendMode,
    'zIndex': zIndex,
    'visible': visible,
    'locked': locked,
    'groupId': groupId,
    if (gridId != null) 'gridId': gridId,
    if (gridCell != null)
      'gridCell': [
        gridCell!.left,
        gridCell!.top,
        gridCell!.right,
        gridCell!.bottom,
      ],
    if (gridSpacingRatio != null) 'gridSpacingRatio': gridSpacingRatio,
    'text': text,
    'name': name,
    'fontSize': fontSize,
    'fontFamily': fontFamily,
    'textAlign': textAlign,
    'lineHeight': lineHeight,
    'letterSpacing': letterSpacing,
    'uppercase': uppercase,
    'textBgColor': textBgColor?.toARGB32(),
    'textShadow': textShadow,
    'textStrokeColor': textStrokeColor?.toARGB32(),
    'textStrokeWidth': textStrokeWidth,
    'textUnderline': textUnderline,
    'textStrikethrough': textStrikethrough,
    'textVerticalAlign': textVerticalAlign,
    if (textListMode != 'none') 'textListMode': textListMode,
    if (textCurve != 0.0) 'textCurve': textCurve,
    if (textScript != 'normal') 'textScript': textScript,
    if (textEffect != 'none') 'textEffect': textEffect,
    'shadowColor': shadowColor.toARGB32(),
    'shadowOffsetX': shadowOffsetX,
    'shadowOffsetY': shadowOffsetY,
    'shadowBlur': shadowBlur,
    'wordSpacing': wordSpacing,
    'bold': bold,
    'italic': italic,
    'color': color.toARGB32(),
    'gradientEndColor': gradientEndColor?.toARGB32(),
    'gradientStyle': gradientStyle.name,
    'strokeColor': strokeColor?.toARGB32(),
    'strokeWidth': strokeWidth,
    'strokeStyle': strokeStyle.name,
    'borderRadius': borderRadius,
    'filled': filled,
    'shadowEnabled': shadowEnabled,
    'flipX': flipX,
    'flipY': flipY,
    'brightness': brightness,
    'contrast': contrast,
    'blur': blur,
    'saturation': saturation,
    'temperature': temperature,
    'tint': tint,
    'vignette': vignette,
    if (highlights != 0.0) 'highlights': highlights,
    if (shadows != 0.0) 'shadows': shadows,
    if (whites != 0.0) 'whites': whites,
    if (blacks != 0.0) 'blacks': blacks,
    if (vibrance != 0.0) 'vibrance': vibrance,
    if (sharpness != 0.0) 'sharpness': sharpness,
    if (clarity != 0.0) 'clarity': clarity,
    'duotoneColor': duotoneColor?.toARGB32(),
    'shape': shape?.name,
    'sides': sides,
    'imagePath': imagePath,
    if (imageRole != null) 'imageRole': imageRole,
    if (imageDurationMs > 0) 'imageDurationMs': imageDurationMs,
    if (imageDurationMs > 0 && timelineStartMs != 0)
      'timelineStartMs': timelineStartMs,
    if (transition != 'none') 'transition': transition,
    if (transitionDurationMs != 500)
      'transitionDurationMs': transitionDurationMs,
    'imageFit': imageFit,
    'imageZoom': imageZoom,
    'imageOffsetX': imageOffsetX,
    'imageOffsetY': imageOffsetY,
    if (cropLeft != 0.0) 'cropLeft': cropLeft,
    if (cropTop != 0.0) 'cropTop': cropTop,
    if (cropRight != 0.0) 'cropRight': cropRight,
    if (cropBottom != 0.0) 'cropBottom': cropBottom,
    'lockAspect': lockAspect,
    if (mockupAsset != null) 'mockupAsset': mockupAsset,
    if (mockupScreen != null)
      'mockupScreen': [
        mockupScreen!.left,
        mockupScreen!.top,
        mockupScreen!.right,
        mockupScreen!.bottom,
      ],
    if (mockupQuad != null && mockupQuad!.length == 4)
      'mockupQuad': [
        for (final p in mockupQuad!) ...[p.dx, p.dy],
      ],
    if (frameId != null) 'frameId': frameId,
    if (type == ElementType.chart || chartData != null) ...{
      'chartType': chartType.name,
      if (chartData != null)
        'chartData': [for (final d in chartData!) d.toJson()],
      if (!chartShowLabels) 'chartShowLabels': chartShowLabels,
      if (!chartShowValues) 'chartShowValues': chartShowValues,
    },
    if (type == ElementType.table || tableCells != null) ...{
      'tableRows': tableRows,
      'tableCols': tableCols,
      if (!tableHeaderRow) 'tableHeaderRow': tableHeaderRow,
      if (tableCells != null) 'tableCells': tableCells,
      if (tableHeaderColor != null)
        'tableHeaderColor': tableHeaderColor!.toARGB32(),
      if (tableCellColor != null) 'tableCellColor': tableCellColor!.toARGB32(),
    },
    if (type == ElementType.video || videoPath != null) ...{
      if (videoPath != null) 'videoPath': videoPath,
      if (videoThumbPath != null) 'videoThumbPath': videoThumbPath,
      if (videoDurationMs != 0) 'videoDurationMs': videoDurationMs,
      if (videoTrimStartMs != 0) 'videoTrimStartMs': videoTrimStartMs,
      if (videoTrimEndMs != 0) 'videoTrimEndMs': videoTrimEndMs,
      if (videoVolume != 1.0) 'videoVolume': videoVolume,
      if (videoMuted) 'videoMuted': videoMuted,
      if (videoSpeed != 1.0) 'videoSpeed': videoSpeed,
      if (videoIsOverlay) 'videoIsOverlay': videoIsOverlay,
      if (timelineStartMs != 0) 'timelineStartMs': timelineStartMs,
    },
  };

  factory EditorElement.fromJson(Map<String, dynamic> json) {
    Color c(int? v, Color fallback) => v == null ? fallback : Color(v);
    return EditorElement(
      id: json['id'] as String? ?? '',
      type: ElementType.values.firstWhere(
        (e) => e.name == (json['type'] as String? ?? 'text'),
        orElse: () => ElementType.text,
      ),
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      width: (json['width'] as num?)?.toDouble() ?? 200,
      height: (json['height'] as num?)?.toDouble() ?? 100,
      rotation: (json['rotation'] as num?)?.toDouble() ?? 0,
      opacity: (json['opacity'] as num?)?.toDouble() ?? 1,
      blendMode: json['blendMode'] as String? ?? 'normal',
      zIndex: (json['zIndex'] as num?)?.toInt() ?? 0,
      visible: json['visible'] as bool? ?? true,
      locked: json['locked'] as bool? ?? false,
      groupId: json['groupId'] as String?,
      gridId: json['gridId'] as String?,
      gridCell:
          json['gridCell'] is List && (json['gridCell'] as List).length == 4
          ? Rect.fromLTRB(
              ((json['gridCell'] as List)[0] as num).toDouble(),
              ((json['gridCell'] as List)[1] as num).toDouble(),
              ((json['gridCell'] as List)[2] as num).toDouble(),
              ((json['gridCell'] as List)[3] as num).toDouble(),
            )
          : null,
      gridSpacingRatio: (json['gridSpacingRatio'] as num?)?.toDouble(),
      text: json['text'] as String? ?? 'Text',
      name: json['name'] as String?,
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 32,
      fontFamily: json['fontFamily'] as String?,
      textAlign: json['textAlign'] as String? ?? 'center',
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.2,
      letterSpacing: (json['letterSpacing'] as num?)?.toDouble() ?? 0.0,
      uppercase: json['uppercase'] as bool? ?? false,
      textBgColor: json['textBgColor'] == null
          ? null
          : Color(json['textBgColor'] as int),
      textShadow: json['textShadow'] as bool? ?? false,
      textStrokeColor: json['textStrokeColor'] == null
          ? null
          : Color(json['textStrokeColor'] as int),
      textStrokeWidth: (json['textStrokeWidth'] as num?)?.toDouble() ?? 0,
      textUnderline: json['textUnderline'] as bool? ?? false,
      textStrikethrough: json['textStrikethrough'] as bool? ?? false,
      textVerticalAlign: json['textVerticalAlign'] as String? ?? 'middle',
      textListMode: json['textListMode'] as String? ?? 'none',
      textCurve: ((json['textCurve'] as num?)?.toDouble() ?? 0.0).clamp(
        -100.0,
        100.0,
      ),
      textScript: json['textScript'] as String? ?? 'normal',
      textEffect: json['textEffect'] as String? ?? 'none',
      shadowColor: c(json['shadowColor'] as int?, const Color(0x73000000)),
      shadowOffsetX: (json['shadowOffsetX'] as num?)?.toDouble() ?? 0,
      shadowOffsetY: (json['shadowOffsetY'] as num?)?.toDouble() ?? 2,
      shadowBlur: (json['shadowBlur'] as num?)?.toDouble() ?? 8,
      wordSpacing: (json['wordSpacing'] as num?)?.toDouble() ?? 0.0,
      bold: json['bold'] as bool? ?? false,
      italic: json['italic'] as bool? ?? false,
      color: c(json['color'] as int?, const Color(0xFF111111)),
      gradientEndColor: json['gradientEndColor'] == null
          ? null
          : Color(json['gradientEndColor'] as int),
      gradientStyle: GradientStyle.values.firstWhere(
        (g) => g.name == json['gradientStyle'],
        orElse: () => GradientStyle.fade,
      ),
      strokeColor: json['strokeColor'] == null
          ? null
          : Color(json['strokeColor'] as int),
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 0,
      strokeStyle: StrokeStyle.values.firstWhere(
        (s) => s.name == json['strokeStyle'],
        orElse: () => StrokeStyle.solid,
      ),
      borderRadius: (json['borderRadius'] as num?)?.toDouble() ?? 0,
      filled: json['filled'] as bool? ?? true,
      shadowEnabled: json['shadowEnabled'] as bool? ?? false,
      flipX: json['flipX'] as bool? ?? false,
      flipY: json['flipY'] as bool? ?? false,
      brightness: (json['brightness'] as num?)?.toDouble() ?? 0,
      contrast: (json['contrast'] as num?)?.toDouble() ?? 1,
      blur: (json['blur'] as num?)?.toDouble() ?? 0,
      saturation: (json['saturation'] as num?)?.toDouble() ?? 1.0,
      temperature: (json['temperature'] as num?)?.toDouble() ?? 0.0,
      tint: (json['tint'] as num?)?.toDouble() ?? 0.0,
      vignette: (json['vignette'] as num?)?.toDouble() ?? 0.0,
      highlights: (json['highlights'] as num?)?.toDouble() ?? 0.0,
      shadows: (json['shadows'] as num?)?.toDouble() ?? 0.0,
      whites: (json['whites'] as num?)?.toDouble() ?? 0.0,
      blacks: (json['blacks'] as num?)?.toDouble() ?? 0.0,
      vibrance: (json['vibrance'] as num?)?.toDouble() ?? 0.0,
      sharpness: (json['sharpness'] as num?)?.toDouble() ?? 0.0,
      clarity: (json['clarity'] as num?)?.toDouble() ?? 0.0,
      duotoneColor: json['duotoneColor'] == null
          ? null
          : Color(json['duotoneColor'] as int),
      shape: json['shape'] == null
          ? null
          : ShapeType.values.firstWhere(
              (e) => e.name == json['shape'],
              orElse: () => ShapeType.rectangle,
            ),
      sides: ((json['sides'] as num?)?.toInt() ?? 4).clamp(3, 17),
      imagePath: migrateTemplateImagePath(json['imagePath'] as String?),
      imageRole: json['imageRole'] as String?,
      imageDurationMs: (json['imageDurationMs'] as num?)?.toInt() ?? 0,
      transition: json['transition'] as String? ?? 'none',
      transitionDurationMs:
          (json['transitionDurationMs'] as num?)?.toInt() ?? 500,
      imageFit: json['imageFit'] as String? ?? 'cover',
      imageZoom: (json['imageZoom'] as num?)?.toDouble() ?? 1.0,
      imageOffsetX: (json['imageOffsetX'] as num?)?.toDouble() ?? 0.0,
      imageOffsetY: (json['imageOffsetY'] as num?)?.toDouble() ?? 0.0,
      cropLeft: ((json['cropLeft'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.45,
      ),
      cropTop: ((json['cropTop'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.45),
      cropRight: ((json['cropRight'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.45,
      ),
      cropBottom: ((json['cropBottom'] as num?)?.toDouble() ?? 0.0).clamp(
        0.0,
        0.45,
      ),
      lockAspect: json['lockAspect'] as bool? ?? false,
      mockupAsset: _migrateMockupAsset(json['mockupAsset'] as String?),
      mockupScreen:
          json['mockupScreen'] is List &&
              (json['mockupScreen'] as List).length == 4
          ? Rect.fromLTRB(
              ((json['mockupScreen'] as List)[0] as num).toDouble(),
              ((json['mockupScreen'] as List)[1] as num).toDouble(),
              ((json['mockupScreen'] as List)[2] as num).toDouble(),
              ((json['mockupScreen'] as List)[3] as num).toDouble(),
            )
          : null,
      mockupQuad:
          json['mockupQuad'] is List &&
              (json['mockupQuad'] as List).length == 8
          ? [
              for (var i = 0; i < 8; i += 2)
                Offset(
                  ((json['mockupQuad'] as List)[i] as num).toDouble(),
                  ((json['mockupQuad'] as List)[i + 1] as num).toDouble(),
                ),
            ]
          : null,
      frameId: json['frameId'] as String?,
      chartType: ChartType.values.firstWhere(
        (c) => c.name == json['chartType'],
        orElse: () => ChartType.bar,
      ),
      chartData: json['chartData'] is List
          ? [
              for (final raw in json['chartData'] as List)
                if (raw is Map<String, dynamic>) ChartDatum.fromJson(raw),
            ]
          : null,
      chartShowLabels: json['chartShowLabels'] as bool? ?? true,
      chartShowValues: json['chartShowValues'] as bool? ?? true,
      tableRows: ((json['tableRows'] as num?)?.toInt() ?? 3).clamp(1, 12),
      tableCols: ((json['tableCols'] as num?)?.toInt() ?? 3).clamp(1, 12),
      tableHeaderRow: json['tableHeaderRow'] as bool? ?? true,
      tableCells: json['tableCells'] is List
          ? [for (final v in json['tableCells'] as List) v?.toString() ?? '']
          : null,
      tableHeaderColor: json['tableHeaderColor'] == null
          ? null
          : Color(json['tableHeaderColor'] as int),
      tableCellColor: json['tableCellColor'] == null
          ? null
          : Color(json['tableCellColor'] as int),
      videoPath: json['videoPath'] as String?,
      videoThumbPath: json['videoThumbPath'] as String?,
      videoDurationMs: (json['videoDurationMs'] as num?)?.toInt() ?? 0,
      videoTrimStartMs: (json['videoTrimStartMs'] as num?)?.toInt() ?? 0,
      videoTrimEndMs: (json['videoTrimEndMs'] as num?)?.toInt() ?? 0,
      videoVolume: ((json['videoVolume'] as num?)?.toDouble() ?? 1.0).clamp(
        0.0,
        1.0,
      ),
      videoMuted: json['videoMuted'] as bool? ?? false,
      videoSpeed: ((json['videoSpeed'] as num?)?.toDouble() ?? 1.0).clamp(
        0.25,
        4.0,
      ),
      videoIsOverlay: json['videoIsOverlay'] as bool? ?? false,
      timelineStartMs: (json['timelineStartMs'] as num?)?.toInt() ?? 0,
    );
  }
}

String? _migrateMockupAsset(String? path) {
  if (path == null) return null;
  if (path.startsWith('assets/mockups/') && path.endsWith('.png')) {
    return '${path.substring(0, path.length - 4)}.webp';
  }
  return path;
}

/// Rewrite legacy flat or PNG/JPEG template artwork references to the current
/// organized `.webp` asset subfolder so old saved drafts keep loading.
String? migrateTemplateImagePath(String? path) {
  const prefix = 'asset:assets/templates/images/';
  if (path == null || !path.startsWith(prefix)) return path;
  var rel = path.substring(prefix.length);
  if (!rel.endsWith('.webp')) {
    final dot = rel.lastIndexOf('.');
    if (dot > rel.lastIndexOf('/')) {
      rel = '${rel.substring(0, dot)}.webp';
    }
  }
  if (!rel.contains('/')) {
    if (rel.startsWith('news_')) {
      rel = 'news/$rel';
    } else if (rel.startsWith('marriage_')) {
      rel = 'marriage/$rel';
    } else if (rel.startsWith('tamu_')) {
      rel = 'festivals/tamu_lhosar/$rel';
    } else if (rel.contains('new_year') || rel == 'boudhanath_himalaya.webp') {
      rel = 'festivals/new_year/$rel';
    }
  }
  return '$prefix$rel';
}

List<EditorElement> decodeElements(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(EditorElement.fromJson)
      .where((e) => e.id.isNotEmpty)
      .toList();
}
