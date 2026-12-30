import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../data/catalog.dart';
import '../models/editor_element.dart';

/// Supported Canva-style layer compositing modes.
const elementBlendModes = <(String id, String label)>[
  ('normal', 'Normal'),
  ('multiply', 'Multiply'),
  ('screen', 'Screen'),
  ('overlay', 'Overlay'),
  ('darken', 'Darken'),
  ('lighten', 'Lighten'),
];

BlendMode parseElementBlendMode(String name) => switch (name) {
  'multiply' => BlendMode.multiply,
  'screen' => BlendMode.screen,
  'overlay' => BlendMode.overlay,
  'darken' => BlendMode.darken,
  'lighten' => BlendMode.lighten,
  _ => BlendMode.srcOver,
};

/// Composites [child] with [blendMode] against layers underneath it. Returns
/// [child] unchanged for `'normal'` so resting layers pay zero saveLayer cost.
Widget applyElementBlendMode(Widget child, String blendMode) {
  final mode = parseElementBlendMode(blendMode);
  if (mode == BlendMode.srcOver) return child;
  return _BlendModeLayer(blendMode: mode, child: child);
}

class _BlendModeLayer extends SingleChildRenderObjectWidget {
  const _BlendModeLayer({required this.blendMode, required super.child});

  final BlendMode blendMode;

  @override
  _RenderBlendModeLayer createRenderObject(BuildContext context) =>
      _RenderBlendModeLayer(blendMode);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderBlendModeLayer renderObject,
  ) {
    renderObject.blendMode = blendMode;
  }
}

class _RenderBlendModeLayer extends RenderProxyBox {
  _RenderBlendModeLayer(this._blendMode);

  BlendMode _blendMode;
  set blendMode(BlendMode value) {
    if (_blendMode == value) return;
    _blendMode = value;
    markNeedsPaint();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) return;
    final paint = Paint()..blendMode = _blendMode;
    context.canvas.saveLayer(offset & size, paint);
    context.paintChild(child!, offset);
    context.canvas.restore();
  }
}

/// Renders single-line or flattened text along a circular arc controlled by
/// [curve] in `-100..100` (positive arches upward, negative smiles downward).
class CurvedTextPainter extends CustomPainter {
  const CurvedTextPainter({
    required this.text,
    required this.style,
    required this.curve,
  });

  final String text;
  final TextStyle style;
  final double curve;

  static const _maxGlyphCache = 256;
  static final Map<(String, TextStyle), TextPainter> _glyphCache = {};

  static TextPainter _layoutGlyph(String ch, TextStyle style) {
    final key = (ch, style);
    final cached = _glyphCache[key];
    if (cached != null) return cached;
    if (_glyphCache.length >= _maxGlyphCache) {
      for (final tp in _glyphCache.values) {
        tp.dispose();
      }
      _glyphCache.clear();
    }
    final tp = TextPainter(
      text: TextSpan(text: ch, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    _glyphCache[key] = tp;
    return tp;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final flat = text.replaceAll('\n', ' ');
    if (flat.isEmpty) return;
    final chars = flat.characters.toList();
    if (chars.isEmpty) return;

    final painters = <TextPainter>[];
    var totalWidth = 0.0;
    var maxHeight = 0.0;
    for (final ch in chars) {
      final tp = _layoutGlyph(ch, style);
      painters.add(tp);
      totalWidth += tp.width;
      if (tp.height > maxHeight) maxHeight = tp.height;
    }
    if (totalWidth <= 0.1) return;

    final clamped = curve.clamp(-100.0, 100.0);
    if (clamped.abs() < 1.0) {
      var x = (size.width - totalWidth) / 2;
      final y = (size.height - maxHeight) / 2;
      for (final tp in painters) {
        tp.paint(canvas, Offset(x, y));
        x += tp.width;
      }
      return;
    }

    final sweep = (clamped.abs() / 100.0) * math.pi * 1.8;
    final radius = math.max(maxHeight * 0.6, totalWidth / sweep);
    final upward = clamped > 0;
    final center = Offset(
      size.width / 2,
      upward ? size.height / 2 + radius : size.height / 2 - radius,
    );

    var consumed = 0.0;
    for (final tp in painters) {
      final halfW = tp.width / 2;
      final progress = (consumed + halfW) / totalWidth - 0.5;
      final angle = progress * sweep;
      consumed += tp.width;

      canvas.save();
      canvas.translate(center.dx, center.dy);
      if (upward) {
        canvas.rotate(angle);
        tp.paint(canvas, Offset(-halfW, -radius - tp.height / 2));
      } else {
        canvas.rotate(-angle);
        tp.paint(canvas, Offset(-halfW, radius - tp.height / 2));
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CurvedTextPainter oldDelegate) =>
      oldDelegate.text != text ||
      oldDelegate.style != style ||
      oldDelegate.curve != curve;
}

/// Shared display string (applies uppercase and bullet/numbered list prefixing).
String displayElementText(EditorElement e) {
  final base = e.uppercase ? e.text.toUpperCase() : e.text;
  if (e.textListMode == 'none') return base;
  final lines = base.split('\n');
  var index = 0;
  return lines
      .map((line) {
        if (line.trim().isEmpty) return line;
        index += 1;
        return e.textListMode == 'numbered' ? '$index. $line' : '• $line';
      })
      .join('\n');
}

/// Shared [TextStyle] builder used by editor canvas, inline editing, and
/// miniature previews so typography stays identical everywhere.
TextStyle buildElementTextStyle(EditorElement e, double scale) {
  final isVariable = editorFonts.any(
    (f) => f.family == e.fontFamily && f.variableWeight,
  );
  final decorations = <TextDecoration>[
    if (e.textUnderline) TextDecoration.underline,
    if (e.textStrikethrough) TextDecoration.lineThrough,
  ];
  final isHollow = e.textEffect == 'hollow';
  final isGlitch = e.textEffect == 'glitch';
  final isNeon = e.textEffect == 'neon';
  final isScript = e.textScript == 'sub' || e.textScript == 'super';
  final scriptScale = isScript ? 0.62 : 1.0;
  final shadows = <Shadow>[
    if (isGlitch) ...[
      Shadow(
        offset: Offset(-2.5 * scale, 0),
        blurRadius: 0,
        color: const Color(0xCC00F0FF),
      ),
      Shadow(
        offset: Offset(2.5 * scale, 0),
        blurRadius: 0,
        color: const Color(0xCCFF0055),
      ),
    ],
    if (isNeon) ...[
      Shadow(
        offset: Offset.zero,
        blurRadius: 8 * scale,
        color: e.color.withValues(alpha: 0.95),
      ),
      Shadow(
        offset: Offset.zero,
        blurRadius: 20 * scale,
        color: e.color.withValues(alpha: 0.75),
      ),
    ],
    if (e.textShadow && !isNeon)
      Shadow(
        offset: Offset(e.shadowOffsetX * scale, e.shadowOffsetY * scale),
        blurRadius: e.shadowBlur * scale,
        color: e.shadowColor,
      ),
    if (e.textStrokeWidth > 0 && e.textStrokeColor != null && !isHollow)
      for (final dir in const [
        Offset(-1, 0),
        Offset(1, 0),
        Offset(0, -1),
        Offset(0, 1),
        Offset(-1, -1),
        Offset(1, -1),
        Offset(-1, 1),
        Offset(1, 1),
      ])
        Shadow(
          offset: dir * (e.textStrokeWidth * scale),
          blurRadius: 0,
          color: e.textStrokeColor!,
        ),
  ];
  return TextStyle(
    fontSize: e.fontSize * scale * scriptScale,
    fontFamily: e.fontFamily,
    height: e.lineHeight,
    letterSpacing: e.letterSpacing * scale,
    wordSpacing: e.wordSpacing * scale,
    fontVariations: isVariable
        ? [FontVariation('wght', e.bold ? 700 : 400)]
        : null,
    color: isHollow ? null : e.color,
    foreground: isHollow
        ? (Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (e.textStrokeWidth > 0 ? e.textStrokeWidth : 1.6) *
                scale
            ..color = e.textStrokeColor ?? e.color)
        : null,
    backgroundColor: e.textBgColor,
    fontWeight: e.bold ? FontWeight.bold : FontWeight.normal,
    fontStyle: e.italic ? FontStyle.italic : FontStyle.normal,
    decoration: decorations.isEmpty
        ? null
        : TextDecoration.combine(decorations),
    shadows: shadows.isEmpty ? null : shadows,
  );
}

/// A named look made only of the adjustable image fields, Canva-style.
class ImageFilterPreset {
  const ImageFilterPreset(
    this.id,
    this.label, {
    this.brightness = 0,
    this.contrast = 1,
    this.saturation = 1,
    this.temperature = 0,
    this.tint = 0,
    this.vignette = 0,
    this.duotoneColor,
  });

  final String id;
  final String label;
  final double brightness;
  final double contrast;
  final double saturation;
  final double temperature;
  final double tint;
  final double vignette;
  final Color? duotoneColor;

  void applyTo(EditorElement e) {
    e.brightness = brightness;
    e.contrast = contrast;
    e.saturation = saturation;
    e.temperature = temperature;
    e.tint = tint;
    e.vignette = vignette;
    e.duotoneColor = duotoneColor;
  }
}

const imageFilterPresets = <ImageFilterPreset>[
  ImageFilterPreset('natural', 'Natural'),
  ImageFilterPreset(
    'warm',
    'Warm',
    brightness: 0.02,
    contrast: 1.02,
    saturation: 1.08,
    temperature: 0.35,
  ),
  ImageFilterPreset(
    'cool',
    'Cool',
    contrast: 1.02,
    saturation: 1.05,
    temperature: -0.35,
  ),
  ImageFilterPreset('mono', 'Mono', contrast: 1.05, saturation: 0),
  ImageFilterPreset(
    'faded',
    'Faded',
    brightness: 0.08,
    contrast: 0.85,
    saturation: 0.85,
    temperature: 0.1,
    vignette: 0.2,
  ),
  ImageFilterPreset(
    'vivid',
    'Vivid',
    contrast: 1.15,
    saturation: 1.35,
    temperature: 0.05,
  ),
  ImageFilterPreset(
    'dramatic',
    'Dramatic',
    contrast: 1.25,
    saturation: 0.9,
    vignette: 0.4,
  ),
  ImageFilterPreset(
    'sunset',
    'Sunset',
    contrast: 1.05,
    saturation: 1.15,
    temperature: 0.4,
    tint: 0.1,
    duotoneColor: Color(0xFFFFB36B),
  ),
];

List<double> _identityMatrix() => <double>[
  1, 0, 0, 0, 0, //
  0, 1, 0, 0, 0,
  0, 0, 1, 0, 0,
  0, 0, 0, 1, 0,
];

/// Composes two 4x5 color matrices: `first` is applied after `second`.
List<double> _multiplyMatrix(List<double> first, List<double> second) {
  final out = List<double>.filled(20, 0);
  for (var row = 0; row < 4; row++) {
    for (var col = 0; col < 5; col++) {
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        sum += first[row * 5 + k] * second[k * 5 + col];
      }
      if (col == 4) sum += first[row * 5 + 4];
      out[row * 5 + col] = sum;
    }
  }
  return out;
}

List<double> _contrastBrightness(double contrast, double brightness) {
  final c = contrast.clamp(0.2, 2.5);
  final b = brightness.clamp(-0.8, 0.8) * 255.0;
  final t = 128.0 * (1.0 - c) + b;
  return <double>[
    c, 0, 0, 0, t, //
    0, c, 0, 0, t,
    0, 0, c, 0, t,
    0, 0, 0, 1, 0,
  ];
}

List<double> _saturationMatrix(double saturation) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final s = saturation.clamp(0.0, 3.0);
  final inv = 1 - s;
  return <double>[
    r * inv + s, g * inv, b * inv, 0, 0, //
    r * inv, g * inv + s, b * inv, 0, 0,
    r * inv, g * inv, b * inv + s, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

List<double> _whiteBalanceMatrix(double temperature, double tint) {
  final t = temperature.clamp(-1.0, 1.0);
  final g = tint.clamp(-1.0, 1.0);
  final r = 1 + t * 0.20 + g * 0.05;
  final green = 1 - g * 0.10;
  final b = 1 - t * 0.20 + g * 0.05;
  return <double>[
    r, 0, 0, 0, 0, //
    0, green, 0, 0, 0,
    0, 0, b, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

List<double> _duotoneMatrix(Color light) {
  const r = 0.2126, g = 0.7152, b = 0.0722;
  final lr = light.r, lg = light.g, lb = light.b;
  return <double>[
    lr * r, lr * g, lr * b, 0, 0, //
    lg * r, lg * g, lg * b, 0, 0,
    lb * r, lb * g, lb * b, 0, 0,
    0, 0, 0, 1, 0,
  ];
}

List<double>? _imageMatrix(EditorElement e) {
  var matrix = _identityMatrix();
  var changed = false;
  if (e.brightness.abs() > 0.005 ||
      (e.contrast - 1.0).abs() > 0.005 ||
      e.highlights.abs() > 0.005 ||
      e.shadows.abs() > 0.005 ||
      e.whites.abs() > 0.005 ||
      e.blacks.abs() > 0.005 ||
      e.clarity.abs() > 0.005 ||
      e.sharpness > 0.005) {
    final effectiveContrast =
        e.contrast +
        e.clarity * 0.25 +
        e.sharpness * 0.14 +
        (e.whites - e.blacks) * 0.12;
    final effectiveBrightness =
        e.brightness +
        e.highlights * 0.10 +
        e.shadows * 0.14 +
        (e.whites + e.blacks) * 0.08;
    matrix = _multiplyMatrix(
      _contrastBrightness(effectiveContrast, effectiveBrightness),
      matrix,
    );
    changed = true;
  }
  if ((e.saturation - 1.0).abs() > 0.005 ||
      e.vibrance.abs() > 0.005 ||
      e.clarity.abs() > 0.005) {
    final effectiveSat = e.saturation + e.vibrance * 0.45 + e.clarity * 0.08;
    matrix = _multiplyMatrix(_saturationMatrix(effectiveSat), matrix);
    changed = true;
  }
  if (e.temperature.abs() > 0.005 || e.tint.abs() > 0.005) {
    matrix = _multiplyMatrix(
      _whiteBalanceMatrix(e.temperature, e.tint),
      matrix,
    );
    changed = true;
  }
  final duotone = e.duotoneColor;
  if (duotone != null) {
    matrix = _multiplyMatrix(_duotoneMatrix(duotone), matrix);
    changed = true;
  }
  return changed ? matrix : null;
}

/// Paints a blurred, colored silhouette behind [child] when the element has a
/// shadow enabled. Reuses the child's alpha, so it follows any shape or image.
Widget applyElementShadow(Widget child, EditorElement e, double scale) {
  if (!e.shadowEnabled) return child;
  return Stack(
    fit: StackFit.passthrough,
    clipBehavior: Clip.none,
    children: [
      Transform.translate(
        offset: Offset(e.shadowOffsetX * scale, e.shadowOffsetY * scale),
        child: ImageFiltered(
          imageFilter: ui.ImageFilter.blur(
            sigmaX: e.shadowBlur * scale,
            sigmaY: e.shadowBlur * scale,
          ),
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(e.shadowColor, BlendMode.srcIn),
            child: child,
          ),
        ),
      ),
      child,
    ],
  );
}

/// Returns the color matrix for [preset] so filter thumbnails render the real
/// image with the exact same math as the canvas.
List<double>? presetColorMatrix(ImageFilterPreset preset) {
  final probe = EditorElement(id: '_probe', type: ElementType.image);
  preset.applyTo(probe);
  return _imageMatrix(probe);
}

/// Applies color adjusts, blur, flip H/V, rounded corners, crop inset and
/// vignette to an image widget consistently across the editor and previews.
Widget applyElementImageEffects(
  Widget child,
  EditorElement e,
  double scale, {
  required bool isCircle,
  bool applyCrop = true,
}) {
  Widget out = child;
  final matrix = _imageMatrix(e);
  if (matrix != null) {
    out = ColorFiltered(colorFilter: ColorFilter.matrix(matrix), child: out);
  }
  if (e.blur > 0.05) {
    final sigma = e.blur * scale;
    out = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
      child: out,
    );
  }
  if (e.flipX || e.flipY) {
    out = Transform.scale(
      scaleX: e.flipX ? -1.0 : 1.0,
      scaleY: e.flipY ? -1.0 : 1.0,
      child: out,
    );
  }
  if (applyCrop &&
      (e.cropLeft > 0.001 ||
          e.cropTop > 0.001 ||
          e.cropRight > 0.001 ||
          e.cropBottom > 0.001)) {
    out = ClipRect(
      clipper: _InsetCropClipper(
        left: e.cropLeft,
        top: e.cropTop,
        right: e.cropRight,
        bottom: e.cropBottom,
      ),
      child: out,
    );
  }
  if (isCircle) {
    out = ClipOval(child: out);
  } else if (e.borderRadius > 0.1) {
    out = ClipRRect(
      borderRadius: BorderRadius.circular(e.borderRadius * scale),
      child: out,
    );
  }
  if (e.vignette > 0.01) {
    out = Stack(
      fit: StackFit.passthrough,
      children: [
        out,
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.9,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: e.vignette.clamp(0.0, 0.85)),
                  ],
                  stops: const [0.55, 1],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
  return out;
}

class _InsetCropClipper extends CustomClipper<Rect> {
  const _InsetCropClipper({
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  final double left;
  final double top;
  final double right;
  final double bottom;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(
    size.width * left.clamp(0.0, 0.45),
    size.height * top.clamp(0.0, 0.45),
    size.width * (1.0 - right.clamp(0.0, 0.45)),
    size.height * (1.0 - bottom.clamp(0.0, 0.45)),
  );

  @override
  bool shouldReclip(covariant _InsetCropClipper oldClipper) =>
      oldClipper.left != left ||
      oldClipper.top != top ||
      oldClipper.right != right ||
      oldClipper.bottom != bottom;
}
