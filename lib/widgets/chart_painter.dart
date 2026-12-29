import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/editor_element.dart';

const _seriesPalette = <Color>[
  Color(0xFF2563EB),
  Color(0xFF06B6D4),
  Color(0xFFF59E0B),
];

/// Renders all chart types for live canvas elements, draft previews, and
/// the Elements picker (pure Canvas, zero external chart packages).
class ChartPainter extends CustomPainter {
  const ChartPainter({
    required this.chartType,
    required this.data,
    this.showLabels = true,
    this.showValues = true,
    this.textColor = const Color(0xFF1F2937),
    this.scale = 1.0,
  });

  final ChartType chartType;
  final List<ChartDatum> data;
  final bool showLabels;
  final bool showValues;
  final Color textColor;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final items = data.isEmpty ? defaultChartData : data;
    if (size.width <= 4 || size.height <= 4) return;
    switch (chartType) {
      case ChartType.bar:
        _paintVerticalBars(canvas, size, items, uniformColor: false);
      case ChartType.categoricalBar:
        _paintVerticalBars(canvas, size, items, uniformColor: false, gapRatio: 0.48);
      case ChartType.horizontalBar:
        _paintHorizontalBars(canvas, size, items);
      case ChartType.categoricalRow:
        _paintHorizontalBars(canvas, size, items, barFactor: 0.66);
      case ChartType.groupedBar:
        _paintGroupedBars(canvas, size, items, horizontal: false);
      case ChartType.groupedRow:
        _paintGroupedBars(canvas, size, items, horizontal: true);
      case ChartType.stackedBar:
        _paintStackedBars(canvas, size, items, horizontal: false, proportional: false);
      case ChartType.stackedRow:
        _paintStackedBars(canvas, size, items, horizontal: true, proportional: false);
      case ChartType.stackedProportionalBar:
        _paintStackedBars(canvas, size, items, horizontal: false, proportional: true);
      case ChartType.stackedProportionalRow:
        _paintStackedBars(canvas, size, items, horizontal: true, proportional: true);
      case ChartType.line:
        _paintLineChart(canvas, size, items, multi: false);
      case ChartType.multiLine:
        _paintLineChart(canvas, size, items, multi: true);
      case ChartType.pie:
        _paintPieOrDonut(canvas, size, items, donut: false);
      case ChartType.donut:
        _paintPieOrDonut(canvas, size, items, donut: true);
      case ChartType.progressRing:
        _paintProgressRing(canvas, size, items);
      case ChartType.radialProgress:
        _paintRadialProgress(canvas, size, items);
      case ChartType.histogram:
        _paintHistogram(canvas, size, items);
      case ChartType.radar:
        _paintRadar(canvas, size, items);
      case ChartType.scatterPlot:
        _paintScatterPlot(canvas, size, items);
    }
  }

  void _paintText(
    Canvas canvas,
    String text,
    Offset center,
    double maxWidth,
    double fontSize, {
    FontWeight weight = FontWeight.w500,
    TextAlign align = TextAlign.center,
    Color? color,
  }) {
    if (maxWidth < 8 || fontSize < 5) return;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color ?? textColor,
          fontSize: fontSize,
          fontWeight: weight,
        ),
      ),
      textAlign: align,
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);
    final dx = switch (align) {
      TextAlign.left => center.dx,
      TextAlign.right => center.dx - tp.width,
      _ => center.dx - tp.width / 2,
    };
    tp.paint(canvas, Offset(dx, center.dy - tp.height / 2));
  }

  String _formatVal(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toStringAsFixed(1);

  void _paintGridLine(Canvas canvas, Offset a, Offset b) {
    canvas.drawLine(
      a,
      b,
      Paint()
        ..color = textColor.withValues(alpha: 0.16)
        ..strokeWidth = math.max(0.8, 1.4 * scale),
    );
  }

  void _paintVerticalBars(
    Canvas canvas,
    Size size,
    List<ChartDatum> items, {
    bool uniformColor = false,
    double gapRatio = 0.62,
  }) {
    final padX = size.width * 0.06;
    final labelSize = (math.min(size.width, size.height) * 0.065).clamp(6.0, 18.0);
    final topPad = showValues ? labelSize * 1.9 : size.height * 0.06;
    final bottomPad = showLabels ? labelSize * 2.0 : size.height * 0.06;
    final chartH = math.max(8.0, size.height - topPad - bottomPad);
    final chartW = math.max(8.0, size.width - padX * 2);
    final maxVal = items.map((d) => d.value.abs()).fold<double>(1.0, math.max);

    canvas.drawLine(
      Offset(padX, topPad + chartH),
      Offset(padX + chartW, topPad + chartH),
      Paint()
        ..color = textColor.withValues(alpha: 0.22)
        ..strokeWidth = math.max(1.0, 2.0 * scale),
    );

    final slotW = chartW / items.length;
    final barW = slotW * gapRatio;
    final radius = Radius.circular(math.min(8.0, barW * 0.22));
    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final ratio = (d.value.abs() / maxVal).clamp(0.0, 1.0);
      final bh = math.max(2.0, chartH * ratio);
      final cx = padX + slotW * i + slotW / 2;
      final rect = Rect.fromLTWH(cx - barW / 2, topPad + chartH - bh, barW, bh);
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect, topLeft: radius, topRight: radius),
        Paint()..color = uniformColor ? items.first.color : d.color,
      );
      if (showValues) {
        _paintText(
          canvas,
          _formatVal(d.value),
          Offset(cx, topPad + chartH - bh - labelSize * 0.9),
          slotW * 0.95,
          labelSize,
          weight: FontWeight.w600,
        );
      }
      if (showLabels) {
        _paintText(
          canvas,
          d.label,
          Offset(cx, topPad + chartH + labelSize * 1.05),
          slotW * 0.95,
          labelSize,
        );
      }
    }
  }

  void _paintHorizontalBars(
    Canvas canvas,
    Size size,
    List<ChartDatum> items, {
    double barFactor = 0.56,
  }) {
    final labelSize = (math.min(size.width, size.height) * 0.068).clamp(6.0, 18.0);
    final labelW = showLabels ? size.width * 0.24 : size.width * 0.04;
    final valW = showValues ? size.width * 0.14 : size.width * 0.04;
    final barAreaW = math.max(12.0, size.width - labelW - valW - 12);
    final rowH = (size.height - 12) / items.length;
    final barH = math.max(4.0, rowH * barFactor);
    final maxVal = items.map((d) => d.value.abs()).fold<double>(1.0, math.max);
    final radius = Radius.circular(math.min(8.0, barH * 0.35));

    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final cy = 6 + rowH * i + rowH / 2;
      if (showLabels) {
        _paintText(
          canvas,
          d.label,
          Offset(labelW - 6, cy),
          labelW - 8,
          labelSize,
          align: TextAlign.right,
        );
      }
      final ratio = (d.value.abs() / maxVal).clamp(0.0, 1.0);
      final bw = math.max(3.0, barAreaW * ratio);
      final rect = Rect.fromLTWH(labelW + 2, cy - barH / 2, bw, barH);
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect, topRight: radius, bottomRight: radius),
        Paint()..color = d.color,
      );
      if (showValues) {
        _paintText(
          canvas,
          _formatVal(d.value),
          Offset(labelW + 6 + bw, cy),
          valW,
          labelSize,
          align: TextAlign.left,
          weight: FontWeight.w600,
        );
      }
    }
  }

  void _paintGroupedBars(
    Canvas canvas,
    Size size,
    List<ChartDatum> items, {
    required bool horizontal,
  }) {
    const seriesCount = 3;
    final labelSize = (math.min(size.width, size.height) * 0.062).clamp(6.0, 16.0);
    final allVals = [for (final d in items) ...d.seriesValues(count: seriesCount)];
    final maxVal = allVals.map((v) => v.abs()).fold<double>(1.0, math.max);

    if (horizontal) {
      final labelW = showLabels ? size.width * 0.22 : 6.0;
      final areaW = math.max(12.0, size.width - labelW - 10);
      final groupH = (size.height - 10) / items.length;
      final barH = math.max(2.0, (groupH * 0.72) / seriesCount);
      for (var i = 0; i < items.length; i++) {
        final d = items[i];
        final gy = 5 + i * groupH;
        if (showLabels) {
          _paintText(canvas, d.label, Offset(labelW - 5, gy + groupH / 2), labelW - 6, labelSize, align: TextAlign.right);
        }
        final vals = d.seriesValues(count: seriesCount);
        for (var s = 0; s < seriesCount; s++) {
          final bw = math.max(2.0, areaW * (vals[s].abs() / maxVal));
          final y = gy + groupH * 0.14 + s * barH;
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(labelW + 2, y, bw, barH * 0.85), const Radius.circular(3)),
            Paint()..color = _seriesPalette[s],
          );
        }
      }
      return;
    }

    final padX = size.width * 0.06;
    final topPad = size.height * 0.08;
    final bottomPad = showLabels ? labelSize * 1.9 : size.height * 0.08;
    final chartH = math.max(8.0, size.height - topPad - bottomPad);
    final chartW = math.max(8.0, size.width - padX * 2);
    _paintGridLine(canvas, Offset(padX, topPad + chartH), Offset(padX + chartW, topPad + chartH));

    final groupW = chartW / items.length;
    final innerW = groupW * 0.72;
    final barW = innerW / seriesCount;
    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final gx = padX + i * groupW + (groupW - innerW) / 2;
      final vals = d.seriesValues(count: seriesCount);
      for (var s = 0; s < seriesCount; s++) {
        final bh = math.max(2.0, chartH * (vals[s].abs() / maxVal));
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(gx + s * barW, topPad + chartH - bh, barW * 0.86, bh),
            topLeft: const Radius.circular(3),
            topRight: const Radius.circular(3),
          ),
          Paint()..color = _seriesPalette[s],
        );
      }
      if (showLabels) {
        _paintText(canvas, d.label, Offset(padX + i * groupW + groupW / 2, topPad + chartH + labelSize), groupW * 0.94, labelSize);
      }
    }
  }

  void _paintStackedBars(
    Canvas canvas,
    Size size,
    List<ChartDatum> items, {
    required bool horizontal,
    required bool proportional,
  }) {
    const seriesCount = 3;
    final labelSize = (math.min(size.width, size.height) * 0.062).clamp(6.0, 16.0);
    final totals = [
      for (final d in items)
        d.seriesValues(count: seriesCount).fold<double>(0.0, (s, v) => s + v.abs()),
    ];
    final maxTotal = proportional ? 1.0 : totals.fold<double>(1.0, math.max);

    if (horizontal) {
      final labelW = showLabels ? size.width * 0.22 : 6.0;
      final areaW = math.max(12.0, size.width - labelW - 10);
      final rowH = (size.height - 12) / items.length;
      final barH = math.max(4.0, rowH * 0.56);
      for (var i = 0; i < items.length; i++) {
        final d = items[i];
        final cy = 6 + i * rowH + rowH / 2;
        if (showLabels) {
          _paintText(canvas, d.label, Offset(labelW - 5, cy), labelW - 6, labelSize, align: TextAlign.right);
        }
        final vals = d.seriesValues(count: seriesCount);
        final denom = proportional ? math.max(1.0, totals[i]) : maxTotal;
        var x = labelW + 2;
        for (var s = 0; s < seriesCount; s++) {
          final segW = math.max(1.0, areaW * (vals[s].abs() / denom));
          canvas.drawRect(Rect.fromLTWH(x, cy - barH / 2, segW, barH), Paint()..color = _seriesPalette[s]);
          x += segW;
        }
      }
      return;
    }

    final padX = size.width * 0.08;
    final topPad = size.height * 0.08;
    final bottomPad = showLabels ? labelSize * 1.9 : size.height * 0.08;
    final chartH = math.max(8.0, size.height - topPad - bottomPad);
    final chartW = math.max(8.0, size.width - padX * 2);
    _paintGridLine(canvas, Offset(padX, topPad + chartH), Offset(padX + chartW, topPad + chartH));

    final slotW = chartW / items.length;
    final barW = slotW * 0.58;
    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final vals = d.seriesValues(count: seriesCount);
      final denom = proportional ? math.max(1.0, totals[i]) : maxTotal;
      final cx = padX + i * slotW + slotW / 2;
      var y = topPad + chartH;
      for (var s = 0; s < seriesCount; s++) {
        final segH = math.max(1.0, chartH * (vals[s].abs() / denom));
        y -= segH;
        canvas.drawRect(Rect.fromLTWH(cx - barW / 2, y, barW, segH), Paint()..color = _seriesPalette[s]);
      }
      if (showLabels) {
        _paintText(canvas, d.label, Offset(cx, topPad + chartH + labelSize), slotW * 0.94, labelSize);
      }
    }
  }

  void _paintLineChart(
    Canvas canvas,
    Size size,
    List<ChartDatum> items, {
    required bool multi,
  }) {
    final padX = size.width * 0.09;
    final labelSize = (math.min(size.width, size.height) * 0.062).clamp(6.0, 16.0);
    final topPad = size.height * 0.12;
    final bottomPad = showLabels ? labelSize * 1.9 : size.height * 0.1;
    final chartH = math.max(8.0, size.height - topPad - bottomPad);
    final chartW = math.max(8.0, size.width - padX * 2);

    for (var g = 0; g <= 2; g++) {
      final y = topPad + (chartH / 2) * g;
      _paintGridLine(canvas, Offset(padX, y), Offset(padX + chartW, y));
    }

    final seriesCount = multi ? 3 : 1;
    final allVals = [
      for (final d in items)
        if (multi) ...d.seriesValues(count: seriesCount) else d.value,
    ];
    final maxVal = allVals.map((v) => v.abs()).fold<double>(1.0, math.max);
    final stepX = items.length > 1 ? chartW / (items.length - 1) : 0.0;

    for (var s = 0; s < seriesCount; s++) {
      final color = multi ? _seriesPalette[s] : items.first.color;
      final path = Path();
      final pts = <Offset>[];
      for (var i = 0; i < items.length; i++) {
        final v = multi ? items[i].seriesValues(count: seriesCount)[s] : items[i].value;
        final x = padX + i * stepX;
        final y = topPad + chartH - (v.abs() / maxVal) * chartH;
        pts.add(Offset(x, y));
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.8, 3.0 * scale)
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      final dotR = math.max(2.2, math.min(size.width, size.height) * 0.025);
      for (final p in pts) {
        canvas.drawCircle(p, dotR, Paint()..color = color);
      }
    }

    if (showLabels) {
      for (var i = 0; i < items.length; i++) {
        final x = padX + i * stepX;
        _paintText(canvas, items[i].label, Offset(x, topPad + chartH + labelSize), math.max(24.0, stepX * 0.9), labelSize);
      }
    }
  }

  void _paintPieOrDonut(
    Canvas canvas,
    Size size,
    List<ChartDatum> items, {
    required bool donut,
  }) {
    final total = items.fold<double>(0.0, (s, d) => s + d.value.abs());
    final safeTotal = total <= 0 ? 1.0 : total;
    final hasLegend = showLabels || showValues;
    final pieBoxSide = hasLegend
        ? math.min(size.width * 0.62, size.height * 0.9)
        : math.min(size.width, size.height) * 0.9;
    final radius = math.max(6.0, pieBoxSide / 2);
    final center = Offset(
      hasLegend ? radius + size.width * 0.05 : size.width / 2,
      size.height / 2,
    );
    final rect = Rect.fromCircle(center: center, radius: radius);

    var angle = -math.pi / 2;
    for (final d in items) {
      final sweep = (d.value.abs() / safeTotal) * math.pi * 2;
      if (donut) {
        final strokeW = radius * 0.42;
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius - strokeW / 2),
          angle,
          sweep,
          false,
          Paint()
            ..color = d.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeW,
        );
      } else {
        canvas.drawArc(rect, angle, sweep, true, Paint()..color = d.color);
      }
      angle += sweep;
    }

    if (hasLegend) {
      final legendX = center.dx + radius + size.width * 0.06;
      final legendW = math.max(12.0, size.width - legendX - 6);
      final fontSize = (math.min(size.width, size.height) * 0.062).clamp(6.0, 17.0);
      final rowH = math.min(fontSize * 2.1, (size.height * 0.85) / items.length);
      final startY = center.dy - ((items.length - 1) * rowH) / 2;
      final dotR = math.max(2.5, fontSize * 0.34);

      for (var i = 0; i < items.length; i++) {
        final d = items[i];
        final cy = startY + i * rowH;
        canvas.drawCircle(Offset(legendX + dotR, cy), dotR, Paint()..color = d.color);
        final parts = <String>[
          if (showLabels) d.label,
          if (showValues) '${((d.value.abs() / safeTotal) * 100).round()}%',
        ];
        _paintText(
          canvas,
          parts.join(' '),
          Offset(legendX + dotR * 2 + 5, cy),
          math.max(8.0, legendW - dotR * 2 - 5),
          fontSize,
          align: TextAlign.left,
        );
      }
    }
  }

  void _paintProgressRing(Canvas canvas, Size size, List<ChartDatum> items) {
    final center = Offset(size.width / 2, size.height / 2);
    final side = math.min(size.width, size.height);
    final strokeW = math.max(4.0, side * 0.13);
    final r = math.max(6.0, side * 0.42 - strokeW / 2);
    final rect = Rect.fromCircle(center: center, radius: r);
    final pct = (items.first.value.clamp(0.0, 100.0)) / 100.0;

    canvas.drawArc(
      rect,
      0,
      math.pi * 2,
      false,
      Paint()
        ..color = textColor.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW,
    );
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * pct,
      false,
      Paint()
        ..color = items.first.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..strokeCap = StrokeCap.round,
    );
    if (showValues) {
      _paintText(
        canvas,
        '${(pct * 100).round()}%',
        center,
        r * 1.5,
        (r * 0.48).clamp(8.0, 32.0),
        weight: FontWeight.w700,
      );
    }
  }

  void _paintRadialProgress(Canvas canvas, Size size, List<ChartDatum> items) {
    final center = Offset(size.width / 2, size.height / 2);
    final side = math.min(size.width, size.height);
    final rings = items.take(4).toList();
    final maxR = side * 0.45;
    final step = maxR / (rings.length + 1.2);
    final strokeW = math.max(2.5, step * 0.62);

    for (var i = 0; i < rings.length; i++) {
      final d = rings[i];
      final r = math.max(4.0, maxR - i * step);
      final rect = Rect.fromCircle(center: center, radius: r);
      final pct = (d.value.clamp(0.0, 100.0)) / 100.0;
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = d.color.withValues(alpha: 0.18)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW,
      );
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * pct,
        false,
        Paint()
          ..color = d.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _paintHistogram(Canvas canvas, Size size, List<ChartDatum> items) {
    final padX = size.width * 0.06;
    final labelSize = (math.min(size.width, size.height) * 0.06).clamp(6.0, 15.0);
    final topPad = size.height * 0.08;
    final bottomPad = showLabels ? labelSize * 1.9 : size.height * 0.08;
    final chartH = math.max(8.0, size.height - topPad - bottomPad);
    final chartW = math.max(8.0, size.width - padX * 2);
    final maxVal = items.map((d) => d.value.abs()).fold<double>(1.0, math.max);
    final barW = chartW / items.length;
    final baseColor = items.first.color;

    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final bh = math.max(2.0, chartH * (d.value.abs() / maxVal));
      final rect = Rect.fromLTWH(padX + i * barW, topPad + chartH - bh, barW - 1.0, bh);
      canvas.drawRect(rect, Paint()..color = baseColor.withValues(alpha: 0.72 + (i % 2) * 0.2));
      if (showLabels) {
        _paintText(canvas, d.label, Offset(padX + i * barW + barW / 2, topPad + chartH + labelSize), barW * 0.94, labelSize);
      }
    }
    _paintGridLine(canvas, Offset(padX, topPad + chartH), Offset(padX + chartW, topPad + chartH));
  }

  void _paintRadar(Canvas canvas, Size size, List<ChartDatum> items) {
    final n = math.max(3, items.length);
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.34;
    final maxVal = items.map((d) => d.value.abs()).fold<double>(1.0, math.max);

    for (var ring = 1; ring <= 3; ring++) {
      final rr = r * (ring / 3);
      final web = Path();
      for (var i = 0; i < n; i++) {
        final a = -math.pi / 2 + (2 * math.pi * i / n);
        final pt = Offset(center.dx + rr * math.cos(a), center.dy + rr * math.sin(a));
        if (i == 0) {
          web.moveTo(pt.dx, pt.dy);
        } else {
          web.lineTo(pt.dx, pt.dy);
        }
      }
      web.close();
      canvas.drawPath(
        web,
        Paint()
          ..color = textColor.withValues(alpha: 0.16)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }

    final poly = Path();
    for (var i = 0; i < n; i++) {
      final d = items[i % items.length];
      final a = -math.pi / 2 + (2 * math.pi * i / n);
      final frac = (d.value.abs() / maxVal).clamp(0.12, 1.0);
      final pt = Offset(center.dx + r * frac * math.cos(a), center.dy + r * frac * math.sin(a));
      if (i == 0) {
        poly.moveTo(pt.dx, pt.dy);
      } else {
        poly.lineTo(pt.dx, pt.dy);
      }
      if (showLabels && i < items.length) {
        final lp = Offset(center.dx + (r + 12) * math.cos(a), center.dy + (r + 12) * math.sin(a));
        _paintText(canvas, d.label, lp, 42, (math.min(size.width, size.height) * 0.06).clamp(6.0, 12.0));
      }
    }
    poly.close();
    final c = items.first.color;
    canvas.drawPath(poly, Paint()..color = c.withValues(alpha: 0.28));
    canvas.drawPath(
      poly,
      Paint()
        ..color = c
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.6, 2.4 * scale),
    );
  }

  void _paintScatterPlot(Canvas canvas, Size size, List<ChartDatum> items) {
    final padX = size.width * 0.1;
    final padY = size.height * 0.12;
    final chartW = math.max(8.0, size.width - padX * 2);
    final chartH = math.max(8.0, size.height - padY * 2);
    final maxVal = items.map((d) => d.value.abs()).fold<double>(1.0, math.max);

    _paintGridLine(canvas, Offset(padX, padY + chartH), Offset(padX + chartW, padY + chartH));
    _paintGridLine(canvas, Offset(padX, padY), Offset(padX, padY + chartH));

    final dotR = math.max(3.0, math.min(size.width, size.height) * 0.045);
    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final fx = (i + 0.5) / items.length;
      final fy = (d.value.abs() / maxVal).clamp(0.08, 0.96);
      canvas.drawCircle(
        Offset(padX + fx * chartW, padY + chartH - fy * chartH),
        dotR,
        Paint()..color = d.color.withValues(alpha: 0.88),
      );
      final secondary = d.seriesValues(count: 2)[1];
      final fy2 = (secondary.abs() / maxVal).clamp(0.06, 0.92);
      canvas.drawCircle(
        Offset(padX + ((fx + 0.11) % 0.92) * chartW, padY + chartH - fy2 * chartH),
        dotR * 0.72,
        Paint()..color = _seriesPalette[i % _seriesPalette.length].withValues(alpha: 0.72),
      );
    }
  }

  @override
  bool shouldRepaint(covariant ChartPainter oldDelegate) =>
      oldDelegate.chartType != chartType ||
      oldDelegate.data != data ||
      oldDelegate.showLabels != showLabels ||
      oldDelegate.showValues != showValues ||
      oldDelegate.textColor != textColor ||
      oldDelegate.scale != scale;
}
