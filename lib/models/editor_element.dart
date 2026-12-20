import 'package:flutter/material.dart';

enum ElementType { text, shape, image }

enum ShapeType {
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
    this.zIndex = 0,
    this.visible = true,
    this.locked = false,
    this.text = 'Text',
    this.fontSize = 32,
    this.fontFamily,
    this.textAlign = 'center',
    this.lineHeight = 1.2,
    this.bold = false,
    this.italic = false,
    this.color = const Color(0xFF111111),
    this.gradientEndColor,
    this.strokeColor,
    this.strokeWidth = 0,
    this.shape = ShapeType.rectangle,
    this.imagePath,
    this.imageFit = 'cover',
    this.lockAspect = false,
  });

  final String id;
  final ElementType type;
  double x;
  double y;
  double width;
  double height;
  double rotation;
  double opacity;
  int zIndex;
  bool visible;
  bool locked;
  String text;
  double fontSize;
  String? fontFamily;
  String textAlign;
  double lineHeight;
  bool bold;
  bool italic;
  Color color;
  Color? gradientEndColor;
  Color? strokeColor;
  double strokeWidth;
  ShapeType? shape;
  String? imagePath;
  String imageFit;
  bool lockAspect;

  EditorElement copy({String? id}) => EditorElement(
    id: id ?? this.id,
    type: type,
    x: x,
    y: y,
    width: width,
    height: height,
    rotation: rotation,
    opacity: opacity,
    zIndex: zIndex,
    visible: visible,
    locked: locked,
    text: text,
    fontSize: fontSize,
    fontFamily: fontFamily,
    textAlign: textAlign,
    lineHeight: lineHeight,
    bold: bold,
    italic: italic,
    color: color,
    gradientEndColor: gradientEndColor,
    strokeColor: strokeColor,
    strokeWidth: strokeWidth,
    shape: shape,
    imagePath: imagePath,
    imageFit: imageFit,
    lockAspect: lockAspect,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'x': x,
    'y': y,
    'width': width,
    'height': height,
    'rotation': rotation,
    'opacity': opacity,
    'zIndex': zIndex,
    'visible': visible,
    'locked': locked,
    'text': text,
    'fontSize': fontSize,
    'fontFamily': fontFamily,
    'textAlign': textAlign,
    'lineHeight': lineHeight,
    'bold': bold,
    'italic': italic,
    'color': color.toARGB32(),
    'gradientEndColor': gradientEndColor?.toARGB32(),
    'strokeColor': strokeColor?.toARGB32(),
    'strokeWidth': strokeWidth,
    'shape': shape?.name,
    'imagePath': imagePath,
    'imageFit': imageFit,
    'lockAspect': lockAspect,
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
      zIndex: (json['zIndex'] as num?)?.toInt() ?? 0,
      visible: json['visible'] as bool? ?? true,
      locked: json['locked'] as bool? ?? false,
      text: json['text'] as String? ?? 'Text',
      fontSize: (json['fontSize'] as num?)?.toDouble() ?? 32,
      fontFamily: json['fontFamily'] as String?,
      textAlign: json['textAlign'] as String? ?? 'center',
      lineHeight: (json['lineHeight'] as num?)?.toDouble() ?? 1.2,
      bold: json['bold'] as bool? ?? false,
      italic: json['italic'] as bool? ?? false,
      color: c(json['color'] as int?, const Color(0xFF111111)),
      gradientEndColor: json['gradientEndColor'] == null
          ? null
          : Color(json['gradientEndColor'] as int),
      strokeColor: json['strokeColor'] == null
          ? null
          : Color(json['strokeColor'] as int),
      strokeWidth: (json['strokeWidth'] as num?)?.toDouble() ?? 0,
      shape: json['shape'] == null
          ? null
          : ShapeType.values.firstWhere(
              (e) => e.name == json['shape'],
              orElse: () => ShapeType.rectangle,
            ),
      imagePath: json['imagePath'] as String?,
      imageFit: json['imageFit'] as String? ?? 'cover',
      lockAspect: json['lockAspect'] as bool? ?? false,
    );
  }
}

List<EditorElement> decodeElements(dynamic raw) {
  if (raw is! List) return [];
  return raw
      .whereType<Map<String, dynamic>>()
      .map(EditorElement.fromJson)
      .where((e) => e.id.isNotEmpty)
      .toList();
}
