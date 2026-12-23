import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Splits [source] into dashes of [dash] length separated by [gap].
Path dashPath(Path source, {required double dash, required double gap}) {
  final out = Path();
  for (final metric in source.computeMetrics()) {
    var distance = 0.0;
    while (distance < metric.length) {
      final end = math.min(distance + dash, metric.length);
      out.addPath(metric.extractPath(distance, end), Offset.zero);
      distance = end + gap;
    }
  }
  return out;
}
