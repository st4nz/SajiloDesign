import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models/editor_element.dart';

/// Pure-Dart SVG 1.1 serializer for SajiloDesign canvases (zero external deps).
/// Exports solid/gradient backgrounds, shapes, text, and local raster images
/// as editable vector SVG markup.
class SvgExporter {
  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _fmt(double v) => v.toStringAsFixed(2);

  /// Async variant that pre-reads local image files off the UI thread before
  /// serializing SVG markup.
  static Future<Uint8List> buildSvgBytesAsync({
    required int width,
    required int height,
    required Color backgroundColor,
    Color? backgroundGradientEnd,
    String? backgroundImagePath,
    required List<EditorElement> elements,
    bool transparentBackground = false,
  }) async {
    final preloaded = <String, Uint8List>{};
    Future<void> preload(String? path) async {
      if (path == null ||
          path.isEmpty ||
          path.startsWith('asset:') ||
          preloaded.containsKey(path)) {
        return;
      }
      try {
        final file = File(path);
        if (await file.exists()) {
          preloaded[path] = await file.readAsBytes();
        }
      } catch (_) {
        // Skip unreadable files so vector export still succeeds.
      }
    }

    if (!transparentBackground) await preload(backgroundImagePath);
    for (final e in elements) {
      if (!e.visible) continue;
      if (e.type == ElementType.image) {
        await preload(e.imagePath);
      } else if (e.type == ElementType.video) {
        await preload(e.videoThumbPath);
      }
    }
    return Uint8List.fromList(
      utf8.encode(
        buildSvg(
          width: width,
          height: height,
          backgroundColor: backgroundColor,
          backgroundGradientEnd: backgroundGradientEnd,
          backgroundImagePath: backgroundImagePath,
          elements: elements,
          transparentBackground: transparentBackground,
          preloadedImages: preloaded,
        ),
      ),
    );
  }

  static String buildSvg({
    required int width,
    required int height,
    required Color backgroundColor,
    Color? backgroundGradientEnd,
    String? backgroundImagePath,
    required List<EditorElement> elements,
    bool transparentBackground = false,
    Map<String, Uint8List>? preloadedImages,
  }) {
    final sorted = [...elements.where((e) => e.visible)]
      ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
    final defs = StringBuffer();
    final body = StringBuffer();

    if (!transparentBackground) {
      if (backgroundGradientEnd != null) {
        defs.writeln(
          '<linearGradient id="bg-grad" x1="0" y1="0" x2="0" y2="1">'
          '<stop offset="0%" stop-color="${_hex(backgroundColor)}"/>'
          '<stop offset="100%" stop-color="${_hex(backgroundGradientEnd)}"/>'
          '</linearGradient>',
        );
        body.writeln(
          '<rect width="$width" height="$height" fill="url(#bg-grad)"/>',
        );
      } else {
        body.writeln(
          '<rect width="$width" height="$height" fill="${_hex(backgroundColor)}"/>',
        );
      }
      if (backgroundImagePath != null && backgroundImagePath.isNotEmpty) {
        _writeImageData(
          body,
          path: backgroundImagePath,
          x: 0,
          y: 0,
          width: width.toDouble(),
          height: height.toDouble(),
          preserveAspectRatio: 'xMidYMid slice',
          preloadedImages: preloadedImages,
        );
      }
    }

    for (var i = 0; i < sorted.length; i++) {
      final e = sorted[i];
      final cx = e.x + e.width / 2;
      final cy = e.y + e.height / 2;
      final attrs = <String>[
        if (e.opacity < 0.999) 'opacity="${_fmt(e.opacity.clamp(0.0, 1.0))}"',
        if (e.rotation.abs() > 0.0001)
          'transform="rotate(${_fmt(e.rotation * 180 / math.pi)} ${_fmt(cx)} ${_fmt(cy)})"',
      ];
      final openGroup = attrs.isEmpty ? '<g>' : '<g ${attrs.join(' ')}>';
      body.writeln(openGroup);

      switch (e.type) {
        case ElementType.shape:
          _writeShape(body, defs, e, 'sh_$i');
        case ElementType.text:
          _writeText(body, e);
        case ElementType.image:
          _writeImage(body, e, preloadedImages);
        case ElementType.chart:
          _writeChart(body, e);
        case ElementType.table:
          _writeTable(body, e);
        case ElementType.video:
          if (e.videoThumbPath != null) {
            _writeImage(
              body,
              e.copy()..imagePath = e.videoThumbPath,
              preloadedImages,
            );
          } else {
            body.writeln(
              '<rect x="${_fmt(e.x)}" y="${_fmt(e.y)}" '
              'width="${_fmt(e.width)}" height="${_fmt(e.height)}" '
              'fill="#18181B"/>',
            );
          }
      }
      body.writeln('</g>');
    }

    final sb = StringBuffer()
      ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
      ..writeln(
        '<svg xmlns="http://www.w3.org/2000/svg" '
        'xmlns:xlink="http://www.w3.org/1999/xlink" '
        'width="$width" height="$height" viewBox="0 0 $width $height">',
      );
    if (defs.isNotEmpty) {
      sb
        ..writeln('<defs>')
        ..write(defs)
        ..writeln('</defs>');
    }
    sb
      ..write(body)
      ..writeln('</svg>');
    return sb.toString();
  }

  static void _writeShape(
    StringBuffer body,
    StringBuffer defs,
    EditorElement e,
    String gradId,
  ) {
    final fill = () {
      if (!e.filled) return 'none';
      if (e.gradientEndColor != null) {
        defs.writeln(
          '<linearGradient id="$gradId" x1="0" y1="0" x2="1" y2="1">'
          '<stop offset="0%" stop-color="${_hex(e.color)}"/>'
          '<stop offset="100%" stop-color="${_hex(e.gradientEndColor!)}"/>'
          '</linearGradient>',
        );
        return 'url(#$gradId)';
      }
      return _hex(e.color);
    }();
    final hasStroke =
        e.strokeWidth > 0 &&
        e.strokeColor != null &&
        e.strokeStyle != StrokeStyle.none;
    final strokeAttrs = hasStroke
        ? ' stroke="${_hex(e.strokeColor!)}" stroke-width="${_fmt(e.strokeWidth)}"'
              '${e.strokeStyle == StrokeStyle.dotted
                  ? ' stroke-dasharray="${_fmt(e.strokeWidth)},${_fmt(e.strokeWidth * 2)}"'
                  : e.strokeStyle == StrokeStyle.shortDash
                  ? ' stroke-dasharray="${_fmt(e.strokeWidth * 3)},${_fmt(e.strokeWidth * 2)}"'
                  : e.strokeStyle == StrokeStyle.longDash
                  ? ' stroke-dasharray="${_fmt(e.strokeWidth * 6)},${_fmt(e.strokeWidth * 3)}"'
                  : ''}'
        : '';

    final shape = e.shape ?? ShapeType.rectangle;
    switch (shape) {
      case ShapeType.circle:
        body.writeln(
          '<ellipse cx="${_fmt(e.x + e.width / 2)}" cy="${_fmt(e.y + e.height / 2)}" '
          'rx="${_fmt(e.width / 2)}" ry="${_fmt(e.height / 2)}" '
          'fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.oval:
        body.writeln(
          '<ellipse cx="${_fmt(e.x + e.width / 2)}" cy="${_fmt(e.y + e.height / 2)}" '
          'rx="${_fmt(e.width / 2)}" ry="${_fmt(e.height * 0.34)}" '
          'fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.roundedRect:
      case ShapeType.rectangle:
        final rx = shape == ShapeType.roundedRect && e.borderRadius <= 0
            ? math.min(e.width, e.height) * 0.14
            : e.borderRadius;
        final rxAttr = rx > 0.1 ? ' rx="${_fmt(rx)}" ry="${_fmt(rx)}"' : '';
        body.writeln(
          '<rect x="${_fmt(e.x)}" y="${_fmt(e.y)}" '
          'width="${_fmt(e.width)}" height="${_fmt(e.height)}"$rxAttr '
          'fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.line:
      case ShapeType.dashedLine:
      case ShapeType.dottedLine:
      case ShapeType.arrowLine:
        final cy = e.y + e.height / 2;
        final lineColor = _hex(hasStroke ? e.strokeColor! : e.color);
        final sw = hasStroke ? e.strokeWidth : math.max(2.0, e.height * 0.15);
        final dash = shape == ShapeType.dashedLine
            ? ' stroke-dasharray="${_fmt(sw * 3)},${_fmt(sw * 2)}"'
            : shape == ShapeType.dottedLine
            ? ' stroke-dasharray="0.1,${_fmt(sw * 2)}"'
            : '';
        body.writeln(
          '<line x1="${_fmt(e.x)}" y1="${_fmt(cy)}" '
          'x2="${_fmt(e.x + e.width)}" y2="${_fmt(cy)}" '
          'stroke="$lineColor" stroke-width="${_fmt(sw)}" stroke-linecap="round"$dash/>',
        );
      case ShapeType.elbowLine:
        final lineColor = _hex(hasStroke ? e.strokeColor! : e.color);
        final sw = hasStroke ? e.strokeWidth : math.max(2.0, e.height * 0.12);
        body.writeln(
          '<path d="M ${_fmt(e.x)} ${_fmt(e.y + e.height * 0.2)} '
          'L ${_fmt(e.x + e.width * 0.5)} ${_fmt(e.y + e.height * 0.2)} '
          'L ${_fmt(e.x + e.width * 0.5)} ${_fmt(e.y + e.height * 0.8)} '
          'L ${_fmt(e.x + e.width)} ${_fmt(e.y + e.height * 0.8)}" '
          'fill="none" stroke="$lineColor" stroke-width="${_fmt(sw)}" stroke-linecap="round" stroke-linejoin="round"/>',
        );
      case ShapeType.curvedLine:
        final lineColor = _hex(hasStroke ? e.strokeColor! : e.color);
        final sw = hasStroke ? e.strokeWidth : math.max(2.0, e.height * 0.12);
        body.writeln(
          '<path d="M ${_fmt(e.x)} ${_fmt(e.y + e.height * 0.85)} '
          'Q ${_fmt(e.x + e.width * 0.22)} ${_fmt(e.y + e.height * 0.15)} '
          '${_fmt(e.x + e.width)} ${_fmt(e.y + e.height * 0.15)}" '
          'fill="none" stroke="$lineColor" stroke-width="${_fmt(sw)}" stroke-linecap="round"/>',
        );
      case ShapeType.triangle:
        body.writeln(
          '<polygon points="${_fmt(e.x + e.width / 2)},${_fmt(e.y)} '
          '${_fmt(e.x + e.width)},${_fmt(e.y + e.height)} '
          '${_fmt(e.x)},${_fmt(e.y + e.height)}" fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.rightTriangle:
        body.writeln(
          '<polygon points="${_fmt(e.x)},${_fmt(e.y)} '
          '${_fmt(e.x + e.width)},${_fmt(e.y + e.height)} '
          '${_fmt(e.x)},${_fmt(e.y + e.height)}" fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.diamond:
      case ShapeType.flowDecision:
        body.writeln(
          '<polygon points="${_fmt(e.x + e.width / 2)},${_fmt(e.y)} '
          '${_fmt(e.x + e.width)},${_fmt(e.y + e.height / 2)} '
          '${_fmt(e.x + e.width / 2)},${_fmt(e.y + e.height)} '
          '${_fmt(e.x)},${_fmt(e.y + e.height / 2)}" fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.pentagon:
      case ShapeType.hexagon:
      case ShapeType.heptagon:
      case ShapeType.octagon:
      case ShapeType.polygon:
        final (count, start) = switch (shape) {
          ShapeType.pentagon => (5, -math.pi / 2),
          ShapeType.hexagon => (6, 0.0),
          ShapeType.heptagon => (7, -math.pi / 2),
          ShapeType.octagon => (8, math.pi / 8),
          _ => (e.sides.clamp(3, 17), -math.pi / 2),
        };
        _writePolygon(body, e, count, startAngle: start, fill: fill, strokeAttrs: strokeAttrs);
      case ShapeType.parallelogram:
        body.writeln(
          '<polygon points="${_fmt(e.x + e.width * 0.2)},${_fmt(e.y + e.height * 0.12)} '
          '${_fmt(e.x + e.width)},${_fmt(e.y + e.height * 0.12)} '
          '${_fmt(e.x + e.width * 0.8)},${_fmt(e.y + e.height * 0.88)} '
          '${_fmt(e.x)},${_fmt(e.y + e.height * 0.88)}" fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.trapezoid:
        body.writeln(
          '<polygon points="${_fmt(e.x + e.width * 0.2)},${_fmt(e.y + e.height * 0.14)} '
          '${_fmt(e.x + e.width * 0.8)},${_fmt(e.y + e.height * 0.14)} '
          '${_fmt(e.x + e.width)},${_fmt(e.y + e.height * 0.86)} '
          '${_fmt(e.x)},${_fmt(e.y + e.height * 0.86)}" fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.star:
      case ShapeType.star4:
      case ShapeType.star6:
      case ShapeType.star8:
      case ShapeType.burst:
        final (points, ratio) = switch (shape) {
          ShapeType.star4 => (4, 0.36),
          ShapeType.star6 => (6, 0.5),
          ShapeType.star8 => (8, 0.56),
          ShapeType.burst => (12, 0.72),
          _ => (5, 0.42),
        };
        _writeStar(body, e, points: points, innerRatio: ratio, fill: fill, strokeAttrs: strokeAttrs);
      case ShapeType.heart:
        final x = e.x, y = e.y, w = e.width, h = e.height;
        body.writeln(
          '<path d="M ${_fmt(x + w * 0.5)} ${_fmt(y + h * 0.9)} '
          'C ${_fmt(x)} ${_fmt(y + h * 0.58)}, ${_fmt(x)} ${_fmt(y + h * 0.14)}, ${_fmt(x + w * 0.25)} ${_fmt(y + h * 0.14)} '
          'C ${_fmt(x + w * 0.4)} ${_fmt(y + h * 0.14)}, ${_fmt(x + w * 0.5)} ${_fmt(y + h * 0.28)}, ${_fmt(x + w * 0.5)} ${_fmt(y + h * 0.36)} '
          'C ${_fmt(x + w * 0.5)} ${_fmt(y + h * 0.28)}, ${_fmt(x + w * 0.6)} ${_fmt(y + h * 0.14)}, ${_fmt(x + w * 0.75)} ${_fmt(y + h * 0.14)} '
          'C ${_fmt(x + w)} ${_fmt(y + h * 0.14)}, ${_fmt(x + w)} ${_fmt(y + h * 0.58)}, ${_fmt(x + w * 0.5)} ${_fmt(y + h * 0.9)} Z" '
          'fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.arrowRight:
        _writeNormalizedPoly(body, e, const [(0, .3), (.58, .3), (.58, .08), (1, .5), (.58, .92), (.58, .7), (0, .7)], fill, strokeAttrs);
      case ShapeType.arrowLeft:
        _writeNormalizedPoly(body, e, const [(1, .3), (.42, .3), (.42, .08), (0, .5), (.42, .92), (.42, .7), (1, .7)], fill, strokeAttrs);
      case ShapeType.arrowUp:
        _writeNormalizedPoly(body, e, const [(.5, 0), (.92, .42), (.7, .42), (.7, 1), (.3, 1), (.3, .42), (.08, .42)], fill, strokeAttrs);
      case ShapeType.arrowDown:
        _writeNormalizedPoly(body, e, const [(.3, 0), (.7, 0), (.7, .58), (.92, .58), (.5, 1), (.08, .58), (.3, .58)], fill, strokeAttrs);
      case ShapeType.doubleArrow:
        _writeNormalizedPoly(body, e, const [(0, .5), (.26, .12), (.26, .34), (.74, .34), (.74, .12), (1, .5), (.74, .88), (.74, .66), (.26, .66), (.26, .88)], fill, strokeAttrs);
      case ShapeType.chevronRight:
        _writeNormalizedPoly(body, e, const [(.14, .1), (.46, .1), (.88, .5), (.46, .9), (.14, .9), (.54, .5)], fill, strokeAttrs);
      case ShapeType.bannerRibbon:
        _writeNormalizedPoly(body, e, const [(0, .22), (1, .22), (.86, .5), (1, .78), (0, .78), (.14, .5)], fill, strokeAttrs);
      case ShapeType.bannerFlag:
        _writeNormalizedPoly(body, e, const [(0, .2), (.76, .2), (1, .5), (.76, .8), (0, .8)], fill, strokeAttrs);
      case ShapeType.bannerBookmark:
        _writeNormalizedPoly(body, e, const [(.16, 0), (.84, 0), (.84, 1), (.5, .74), (.16, 1)], fill, strokeAttrs);
      case ShapeType.bannerTag:
        _writeNormalizedPoly(body, e, const [(0, .24), (.72, .24), (1, .5), (.72, .76), (0, .76)], fill, strokeAttrs);
      case ShapeType.cross:
        _writeNormalizedPoly(body, e, const [(.34, 0), (.66, 0), (.66, .34), (1, .34), (1, .66), (.66, .66), (.66, 1), (.34, 1), (.34, .66), (0, .66), (0, .34), (.34, .34)], fill, strokeAttrs);
      default:
        // shortcut: organic silhouettes (blobs, clouds, cogs, speech bubbles) export as bounding rect; export exact paths if vector parity is requested.
        final rx = e.borderRadius > 0.1
            ? ' rx="${_fmt(e.borderRadius)}" ry="${_fmt(e.borderRadius)}"'
            : '';
        body.writeln(
          '<rect x="${_fmt(e.x)}" y="${_fmt(e.y)}" '
          'width="${_fmt(e.width)}" height="${_fmt(e.height)}"$rx '
          'fill="$fill"$strokeAttrs/>',
        );
    }
  }

  static void _writeNormalizedPoly(
    StringBuffer body,
    EditorElement e,
    List<(double, double)> pts,
    String fill,
    String strokeAttrs,
  ) {
    final encoded = [
      for (final (px, py) in pts)
        '${_fmt(e.x + e.width * px)},${_fmt(e.y + e.height * py)}',
    ].join(' ');
    body.writeln('<polygon points="$encoded" fill="$fill"$strokeAttrs/>');
  }

  static void _writePolygon(
    StringBuffer body,
    EditorElement e,
    int sides, {
    required double startAngle,
    required String fill,
    required String strokeAttrs,
  }) {
    final cx = e.x + e.width / 2;
    final cy = e.y + e.height / 2;
    final rx = e.width / 2;
    final ry = e.height / 2;
    final pts = [
      for (var k = 0; k < sides; k++)
        () {
          final a = startAngle + k * 2 * math.pi / sides;
          return '${_fmt(cx + math.cos(a) * rx)},${_fmt(cy + math.sin(a) * ry)}';
        }(),
    ].join(' ');
    body.writeln('<polygon points="$pts" fill="$fill"$strokeAttrs/>');
  }

  static void _writeStar(
    StringBuffer body,
    EditorElement e, {
    required int points,
    required double innerRatio,
    required String fill,
    required String strokeAttrs,
  }) {
    final cx = e.x + e.width / 2;
    final cy = e.y + e.height / 2;
    final rx = e.width / 2;
    final ry = e.height / 2;
    final pts = [
      for (var k = 0; k < points * 2; k++)
        () {
          final a = -math.pi / 2 + k * math.pi / points;
          final f = k.isEven ? 1.0 : innerRatio;
          return '${_fmt(cx + math.cos(a) * rx * f)},${_fmt(cy + math.sin(a) * ry * f)}';
        }(),
    ].join(' ');
    body.writeln('<polygon points="$pts" fill="$fill"$strokeAttrs/>');
  }

  static void _writeText(StringBuffer body, EditorElement e) {
    final anchor = switch (e.textAlign) {
      'left' => 'start',
      'right' => 'end',
      _ => 'middle',
    };
    final tx = switch (e.textAlign) {
      'left' => e.x,
      'right' => e.x + e.width,
      _ => e.x + e.width / 2,
    };
    final raw = e.uppercase ? e.text.toUpperCase() : e.text;
    final lines = raw.split('\n');
    final lineStep = e.fontSize * e.lineHeight;
    final startY =
        e.y + e.height / 2 - ((lines.length - 1) * lineStep) / 2 + e.fontSize * 0.35;
    final family = e.fontFamily?.trim();
    final fontAttr = family != null && family.isNotEmpty
        ? ' font-family="${_esc(family)}, sans-serif"'
        : ' font-family="sans-serif"';
    final strokeAttr = e.textStrokeWidth > 0 && e.textStrokeColor != null
        ? ' stroke="${_hex(e.textStrokeColor!)}" stroke-width="${_fmt(e.textStrokeWidth)}"'
        : '';

    body.writeln(
      '<text x="${_fmt(tx)}" y="${_fmt(startY)}" text-anchor="$anchor"$fontAttr '
      'font-size="${_fmt(e.fontSize)}" '
      'font-weight="${e.bold ? 'bold' : 'normal'}" '
      'font-style="${e.italic ? 'italic' : 'normal'}" '
      'fill="${_hex(e.color)}"$strokeAttr>',
    );
    for (var i = 0; i < lines.length; i++) {
      final dy = i == 0 ? '0' : _fmt(lineStep);
      body.writeln('  <tspan x="${_fmt(tx)}" dy="$dy">${_esc(lines[i])}</tspan>');
    }
    body.writeln('</text>');
  }

  static void _writeImage(
    StringBuffer body,
    EditorElement e,
    Map<String, Uint8List>? preloadedImages,
  ) {
    final path = e.imagePath;
    if (path == null || path.isEmpty) return;
    _writeImageData(
      body,
      path: path,
      x: e.x,
      y: e.y,
      width: e.width,
      height: e.height,
      preserveAspectRatio: e.imageFit == 'contain'
          ? 'xMidYMid meet'
          : 'xMidYMid slice',
      preloadedImages: preloadedImages,
    );
  }

  static void _writeImageData(
    StringBuffer body, {
    required String path,
    required double x,
    required double y,
    required double width,
    required double height,
    required String preserveAspectRatio,
    Map<String, Uint8List>? preloadedImages,
  }) {
    if (path.isEmpty || path.startsWith('asset:')) return;
    try {
      Uint8List? bytes = preloadedImages?[path];
      if (bytes == null && preloadedImages == null) {
        final file = File(path);
        if (!file.existsSync()) return;
        bytes = file.readAsBytesSync();
      }
      if (bytes == null) return;
      final lower = path.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';
      final b64 = base64Encode(bytes);
      body.writeln(
        '<image x="${_fmt(x)}" y="${_fmt(y)}" '
        'width="${_fmt(width)}" height="${_fmt(height)}" '
        'preserveAspectRatio="$preserveAspectRatio" '
        'href="data:$mime;base64,$b64"/>',
      );
    } catch (_) {
      // Skip unreadable files so vector export still succeeds.
    }
  }

  static void _writeTable(StringBuffer body, EditorElement e) {
    final rows = e.tableRows.clamp(1, 12);
    final cols = e.tableCols.clamp(1, 12);
    final bw = e.strokeWidth > 0 ? e.strokeWidth : 2.0;
    final cw = (e.width - bw) / cols;
    final ch = (e.height - bw) / rows;
    final hFill = _hex(e.tableHeaderColor ?? const Color(0xFFE2E8F0));
    final cFill = _hex(e.tableCellColor ?? const Color(0xFFFFFFFF));
    final stroke = _hex(e.strokeColor ?? const Color(0xFF334155));
    final textHex = _hex(e.color);
    final fs = math.min(ch * 0.36, cw * 0.16).clamp(6.0, 22.0);
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final rx = e.x + bw / 2 + c * cw;
        final ry = e.y + bw / 2 + r * ch;
        final fill = (e.tableHeaderRow && r == 0) ? hFill : cFill;
        body.writeln(
          '<rect x="${_fmt(rx)}" y="${_fmt(ry)}" '
          'width="${_fmt(cw)}" height="${_fmt(ch)}" '
          'fill="$fill" stroke="$stroke" stroke-width="${_fmt(bw)}"/>',
        );
        final idx = r * cols + c;
        final val = (e.tableCells != null && idx < e.tableCells!.length)
            ? e.tableCells![idx]
            : '';
        if (val.isNotEmpty) {
          body.writeln(
            '<text x="${_fmt(rx + cw / 2)}" y="${_fmt(ry + ch / 2 + fs * 0.35)}" '
            'text-anchor="middle" font-family="sans-serif" font-size="${_fmt(fs)}" '
            'font-weight="${e.tableHeaderRow && r == 0 ? 'bold' : 'normal'}" '
            'fill="$textHex">${_esc(val)}</text>',
          );
        }
      }
    }
  }

  static void _writeChart(StringBuffer body, EditorElement e) {
    final items = (e.chartData == null || e.chartData!.isEmpty)
        ? defaultChartData
        : e.chartData!;
    if (e.chartType == ChartType.pie) {
      final total = items.fold<double>(0.0, (s, d) => s + d.value.abs());
      final safeTotal = total <= 0 ? 1.0 : total;
      final radius = math.min(e.width, e.height) * 0.42;
      final cx = e.x + radius + e.width * 0.04;
      final cy = e.y + e.height / 2;
      var angle = -math.pi / 2;
      for (final d in items) {
        final value = d.value.abs();
        if (value <= 0) continue;
        final sweep = (value / safeTotal) * math.pi * 2;
        if (sweep >= math.pi * 2 - 0.0001) {
          body.writeln(
            '<circle cx="${_fmt(cx)}" cy="${_fmt(cy)}" r="${_fmt(radius)}" '
            'fill="${_hex(d.color)}"/>',
          );
          break;
        }
        final largeArc = sweep > math.pi ? 1 : 0;
        final x1 = cx + math.cos(angle) * radius;
        final y1 = cy + math.sin(angle) * radius;
        final x2 = cx + math.cos(angle + sweep) * radius;
        final y2 = cy + math.sin(angle + sweep) * radius;
        body.writeln(
          '<path d="M ${_fmt(cx)} ${_fmt(cy)} L ${_fmt(x1)} ${_fmt(y1)} '
          'A ${_fmt(radius)} ${_fmt(radius)} 0 $largeArc 1 ${_fmt(x2)} ${_fmt(y2)} Z" '
          'fill="${_hex(d.color)}"/>',
        );
        angle += sweep;
      }
      return;
    }

    final maxVal = items
        .map((d) => d.value.abs())
        .fold<double>(1.0, math.max);
    if (e.chartType == ChartType.horizontalBar) {
      final rowH = e.height / items.length;
      final barH = math.max(4.0, rowH * 0.56);
      final labelW = e.chartShowLabels ? e.width * 0.24 : 4.0;
      final areaW = math.max(12.0, e.width - labelW - 24);
      for (var i = 0; i < items.length; i++) {
        final d = items[i];
        final cy = e.y + rowH * i + rowH / 2;
        final bw = math.max(3.0, areaW * (d.value.abs() / maxVal));
        if (e.chartShowLabels) {
          body.writeln(
            '<text x="${_fmt(e.x + labelW - 6)}" y="${_fmt(cy + 4)}" '
            'text-anchor="end" font-family="sans-serif" font-size="14" '
            'fill="${_hex(e.color)}">${_esc(d.label)}</text>',
          );
        }
        body.writeln(
          '<rect x="${_fmt(e.x + labelW)}" y="${_fmt(cy - barH / 2)}" '
          'width="${_fmt(bw)}" height="${_fmt(barH)}" rx="4" '
          'fill="${_hex(d.color)}"/>',
        );
      }
      return;
    }

    final slotW = e.width / items.length;
    final barW = slotW * 0.62;
    final bottomPad = e.chartShowLabels ? 28.0 : 8.0;
    final topPad = e.chartShowValues ? 22.0 : 8.0;
    final chartH = math.max(10.0, e.height - topPad - bottomPad);
    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final cx = e.x + slotW * i + slotW / 2;
      final bh = math.max(2.0, chartH * (d.value.abs() / maxVal));
      body.writeln(
        '<rect x="${_fmt(cx - barW / 2)}" y="${_fmt(e.y + topPad + chartH - bh)}" '
        'width="${_fmt(barW)}" height="${_fmt(bh)}" rx="4" '
        'fill="${_hex(d.color)}"/>',
      );
      if (e.chartShowLabels) {
        body.writeln(
          '<text x="${_fmt(cx)}" y="${_fmt(e.y + topPad + chartH + 18)}" '
          'text-anchor="middle" font-family="sans-serif" font-size="14" '
          'fill="${_hex(e.color)}">${_esc(d.label)}</text>',
        );
      }
    }
  }
}
