import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../models/editor_element.dart';

/// Shared display string (applies uppercase toggle when enabled).
String displayElementText(EditorElement e) =>
    e.uppercase ? e.text.toUpperCase() : e.text;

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
  final shadows = <Shadow>[
    if (e.textShadow)
      Shadow(
        offset: Offset(e.shadowOffsetX * scale, e.shadowOffsetY * scale),
        blurRadius: e.shadowBlur * scale,
        color: e.shadowColor,
      ),
    if (e.textStrokeWidth > 0 && e.textStrokeColor != null)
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
    fontSize: e.fontSize * scale,
    fontFamily: e.fontFamily,
    height: e.lineHeight,
    letterSpacing: e.letterSpacing * scale,
    wordSpacing: e.wordSpacing * scale,
    fontVariations: isVariable
        ? [FontVariation('wght', e.bold ? 700 : 400)]
        : null,
    color: e.color,
    backgroundColor: e.textBgColor,
    fontWeight: e.bold ? FontWeight.bold : FontWeight.normal,
    fontStyle: e.italic ? FontStyle.italic : FontStyle.normal,
    decoration: decorations.isEmpty
        ? null
        : TextDecoration.combine(decorations),
    shadows: shadows.isEmpty ? null : shadows,
  );
}

/// Applies brightness, contrast, blur, flip H/V, and rounded corners to an
/// image widget consistently across the editor and previews.
Widget applyElementImageEffects(
  Widget child,
  EditorElement e,
  double scale, {
  required bool isCircle,
}) {
  Widget out = child;
  final hasColorAdjust =
      (e.brightness).abs() > 0.005 || (e.contrast - 1.0).abs() > 0.005;
  if (hasColorAdjust) {
    final c = e.contrast.clamp(0.2, 2.5);
    final b = e.brightness.clamp(-0.8, 0.8) * 255.0;
    final t = 128.0 * (1.0 - c) + b;
    out = ColorFiltered(
      colorFilter: ColorFilter.matrix(<double>[
        c, 0, 0, 0, t, //
        0, c, 0, 0, t,
        0, 0, c, 0, t,
        0, 0, 0, 1, 0,
      ]),
      child: out,
    );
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
  if (isCircle) {
    return ClipOval(child: out);
  }
  if (e.borderRadius > 0.1) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(e.borderRadius * scale),
      child: out,
    );
  }
  return out;
}
