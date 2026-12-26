import '../../models/editor_element.dart';

/// Copies visual style fields from [src] onto [target], including type-specific
/// typography or image-adjustment properties when both share the same type.
void applyCopiedElementStyle(EditorElement target, EditorElement src) {
  target.opacity = src.opacity;
  target.blendMode = src.blendMode;
  target.color = src.color;
  target.gradientEndColor = src.gradientEndColor;
  target.gradientStyle = src.gradientStyle;
  target.strokeColor = src.strokeColor;
  target.strokeWidth = src.strokeWidth;
  target.strokeStyle = src.strokeStyle;
  target.borderRadius = src.borderRadius;
  target.shadowEnabled = src.shadowEnabled;
  target.shadowColor = src.shadowColor;
  target.shadowOffsetX = src.shadowOffsetX;
  target.shadowOffsetY = src.shadowOffsetY;
  target.shadowBlur = src.shadowBlur;
  if (target.type == ElementType.text && src.type == ElementType.text) {
    target.fontFamily = src.fontFamily;
    target.fontSize = src.fontSize;
    target.bold = src.bold;
    target.italic = src.italic;
    target.textAlign = src.textAlign;
    target.lineHeight = src.lineHeight;
    target.letterSpacing = src.letterSpacing;
    target.wordSpacing = src.wordSpacing;
    target.uppercase = src.uppercase;
    target.textBgColor = src.textBgColor;
    target.textShadow = src.textShadow;
    target.textStrokeColor = src.textStrokeColor;
    target.textStrokeWidth = src.textStrokeWidth;
    target.textUnderline = src.textUnderline;
    target.textStrikethrough = src.textStrikethrough;
    target.textVerticalAlign = src.textVerticalAlign;
    target.textListMode = src.textListMode;
    target.textCurve = src.textCurve;
    target.textScript = src.textScript;
    target.textEffect = src.textEffect;
  } else if (target.type == ElementType.image &&
      src.type == ElementType.image) {
    target.brightness = src.brightness;
    target.contrast = src.contrast;
    target.blur = src.blur;
    target.saturation = src.saturation;
    target.temperature = src.temperature;
    target.tint = src.tint;
    target.vignette = src.vignette;
    target.highlights = src.highlights;
    target.shadows = src.shadows;
    target.whites = src.whites;
    target.blacks = src.blacks;
    target.vibrance = src.vibrance;
    target.sharpness = src.sharpness;
    target.clarity = src.clarity;
    target.duotoneColor = src.duotoneColor;
    target.flipX = src.flipX;
    target.flipY = src.flipY;
  }
}
