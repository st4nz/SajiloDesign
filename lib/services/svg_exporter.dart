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

  static Uint8List buildSvgBytes({
    required int width,
    required int height,
    required Color backgroundColor,
    Color? backgroundGradientEnd,
    required List<EditorElement> elements,
    bool transparentBackground = false,
  }) => Uint8List.fromList(
    utf8.encode(
      buildSvg(
        width: width,
        height: height,
        backgroundColor: backgroundColor,
        backgroundGradientEnd: backgroundGradientEnd,
        elements: elements,
        transparentBackground: transparentBackground,
      ),
    ),
  );

  static String buildSvg({
    required int width,
    required int height,
    required Color backgroundColor,
    Color? backgroundGradientEnd,
    required List<EditorElement> elements,
    bool transparentBackground = false,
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
          _writeImage(body, e);
        case ElementType.chart:
          _writeChart(body, e);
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
      case ShapeType.arrowLine:
        final cy = e.y + e.height / 2;
        final lineColor = _hex(hasStroke ? e.strokeColor! : e.color);
        final sw = hasStroke ? e.strokeWidth : math.max(2.0, e.height * 0.15);
        final dash = shape == ShapeType.dashedLine
            ? ' stroke-dasharray="${_fmt(sw * 3)},${_fmt(sw * 2)}"'
            : '';
        body.writeln(
          '<line x1="${_fmt(e.x)}" y1="${_fmt(cy)}" '
          'x2="${_fmt(e.x + e.width)}" y2="${_fmt(cy)}" '
          'stroke="$lineColor" stroke-width="${_fmt(sw)}" stroke-linecap="round"$dash/>',
        );
      case ShapeType.triangle:
        body.writeln(
          '<polygon points="${_fmt(e.x + e.width / 2)},${_fmt(e.y)} '
          '${_fmt(e.x + e.width)},${_fmt(e.y + e.height)} '
          '${_fmt(e.x)},${_fmt(e.y + e.height)}" fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.diamond:
        body.writeln(
          '<polygon points="${_fmt(e.x + e.width / 2)},${_fmt(e.y)} '
          '${_fmt(e.x + e.width)},${_fmt(e.y + e.height / 2)} '
          '${_fmt(e.x + e.width / 2)},${_fmt(e.y + e.height)} '
          '${_fmt(e.x)},${_fmt(e.y + e.height / 2)}" fill="$fill"$strokeAttrs/>',
        );
      case ShapeType.star:
        final cx = e.x + e.width / 2;
        final cy = e.y + e.height / 2;
        final rx = e.width / 2;
        final ry = e.height / 2;
        final pts = <String>[];
        for (var k = 0; k < 10; k++) {
          final a = -math.pi / 2 + k * math.pi / 5;
          final f = k.isEven ? 1.0 : 0.44;
          pts.add('${_fmt(cx + math.cos(a) * rx * f)},${_fmt(cy + math.sin(a) * ry * f)}');
        }
        body.writeln('<polygon points="${pts.join(' ')}" fill="$fill"$strokeAttrs/>');
      default:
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

  static void _writeImage(StringBuffer body, EditorElement e) {
    final path = e.imagePath;
    if (path == null || path.isEmpty || path.startsWith('asset:')) return;
    try {
      final file = File(path);
      if (!file.existsSync()) return;
      final bytes = file.readAsBytesSync();
      final lower = path.toLowerCase();
      final mime = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';
      final b64 = base64Encode(bytes);
      final preserve = e.imageFit == 'contain' ? 'xMidYMid meet' : 'xMidYMid slice';
      body.writeln(
        '<image x="${_fmt(e.x)}" y="${_fmt(e.y)}" '
        'width="${_fmt(e.width)}" height="${_fmt(e.height)}" '
        'preserveAspectRatio="$preserve" '
        'href="data:$mime;base64,$b64"/>',
      );
    } catch (_) {
      // Skip unreadable files so vector export still succeeds.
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
        final sweep = (d.value.abs() / safeTotal) * math.pi * 2;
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
