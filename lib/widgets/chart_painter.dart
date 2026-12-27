import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/editor_element.dart';

/// Renders bar, horizontal bar, and pie charts for both live canvas elements
/// and draft/elements previews (pure Canvas, zero external chart packages).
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
        _paintVerticalBars(canvas, size, items);
      case ChartType.horizontalBar:
        _paintHorizontalBars(canvas, size, items);
      case ChartType.pie:
        _paintPie(canvas, size, items);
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

  void _paintVerticalBars(Canvas canvas, Size size, List<ChartDatum> items) {
    final padX = size.width * 0.06;
    final labelSize = (math.min(size.width, size.height) * 0.065).clamp(
      6.0,
      18.0,
    );
    final topPad = showValues ? labelSize * 1.9 : size.height * 0.06;
    final bottomPad = showLabels ? labelSize * 2.0 : size.height * 0.06;
    final chartH = math.max(8.0, size.height - topPad - bottomPad);
    final chartW = math.max(8.0, size.width - padX * 2);
    final maxVal = items
        .map((d) => d.value.abs())
        .fold<double>(1.0, math.max);

    // Baseline.
    canvas.drawLine(
      Offset(padX, topPad + chartH),
      Offset(padX + chartW, topPad + chartH),
      Paint()
        ..color = textColor.withValues(alpha: 0.22)
        ..strokeWidth = math.max(1.0, 2.0 * scale),
    );

    final slotW = chartW / items.length;
    final barW = slotW * 0.62;
    final radius = Radius.circular(math.min(8.0, barW * 0.22));
    for (var i = 0; i < items.length; i++) {
      final d = items[i];
      final ratio = (d.value.abs() / maxVal).clamp(0.0, 1.0);
      final bh = math.max(2.0, chartH * ratio);
      final cx = padX + slotW * i + slotW / 2;
      final rect = Rect.fromLTWH(cx - barW / 2, topPad + chartH - bh, barW, bh);
      canvas.drawRRect(
        RRect.fromRectAndCorners(rect, topLeft: radius, topRight: radius),
        Paint()..color = d.color,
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

  void _paintHorizontalBars(Canvas canvas, Size size, List<ChartDatum> items) {
    final labelSize = (math.min(size.width, size.height) * 0.068).clamp(
      6.0,
      18.0,
    );
    final labelW = showLabels ? size.width * 0.24 : size.width * 0.04;
    final valW = showValues ? size.width * 0.14 : size.width * 0.04;
    final barAreaW = math.max(12.0, size.width - labelW - valW - 12);
    final rowH = (size.height - 12) / items.length;
    final barH = math.max(4.0, rowH * 0.56);
    final maxVal = items
        .map((d) => d.value.abs())
        .fold<double>(1.0, math.max);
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

  void _paintPie(Canvas canvas, Size size, List<ChartDatum> items) {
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
      canvas.drawArc(rect, angle, sweep, true, Paint()..color = d.color);
      angle += sweep;
    }

    if (hasLegend) {
      final legendX = center.dx + radius + size.width * 0.06;
      final legendW = math.max(12.0, size.width - legendX - 6);
      final fontSize = (math.min(size.width, size.height) * 0.062).clamp(
        6.0,
        17.0,
      );
      final rowH = math.min(fontSize * 2.1, (size.height * 0.85) / items.length);
      final startY = center.dy - ((items.length - 1) * rowH) / 2;
      final dotR = math.max(2.5, fontSize * 0.34);

      for (var i = 0; i < items.length; i++) {
        final d = items[i];
        final cy = startY + i * rowH;
        canvas.drawCircle(
          Offset(legendX + dotR, cy),
          dotR,
          Paint()..color = d.color,
        );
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

  @override
  bool shouldRepaint(covariant ChartPainter oldDelegate) =>
      oldDelegate.chartType != chartType ||
      oldDelegate.data != data ||
      oldDelegate.showLabels != showLabels ||
      oldDelegate.showValues != showValues ||
      oldDelegate.textColor != textColor ||
      oldDelegate.scale != scale;
}
