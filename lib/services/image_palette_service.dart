import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

/// Local, offline dominant-color extractor powered by the bundled `image`
/// package. Downsamples images to 48px max, caches results per path, and
/// publishes [activeCanvasColors] so every color picker suggests colors from
/// images currently on the canvas.
abstract final class ImagePaletteService {
  static const _maxCacheEntries = 64;
  static final Map<String, List<Color>> _cache = {};

  static void _storeCache(String path, List<Color> colors) {
    if (_cache.length >= _maxCacheEntries && !_cache.containsKey(path)) {
      _cache.remove(_cache.keys.first);
    }
    _cache[path] = colors;
  }

  /// Colors extracted from images on the active canvas page. Updated by the
  /// editor whenever images load, change, or pages switch.
  static List<Color> activeCanvasColors = const [];

  /// Returns cached colors for [path] immediately if already extracted.
  static List<Color>? cached(String path) => _cache[path];

  /// Extracts up to [maxColors] distinct dominant colors from a local image
  /// file path. Returns an empty list on web or unreadable files.
  static Future<List<Color>> extractFromPath(
    String path, {
    int maxColors = 6,
  }) async {
    if (path.isEmpty) return const [];
    final hit = _cache[path];
    if (hit != null) return hit;
    if (kIsWeb) return const [];
    try {
      final file = File(path);
      if (!await file.exists()) return const [];
      final bytes = await file.readAsBytes();
      final colors = await compute(
        _extractColorsJob,
        (bytes: bytes, maxColors: maxColors),
      );
      _storeCache(path, colors);
      return colors;
    } catch (_) {
      return const [];
    }
  }

  /// Extracts up to [maxColors] distinct dominant colors from raw encoded
  /// image bytes (PNG, JPEG, WebP, etc.).
  static List<Color> extractFromBytes(Uint8List bytes, {int maxColors = 6}) {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return const [];
    final maxDim = math.max(decoded.width, decoded.height);
    final img.Image small = maxDim > 48
        ? img.copyResize(
            decoded,
            width: decoded.width >= decoded.height ? 48 : null,
            height: decoded.height > decoded.width ? 48 : null,
          )
        : decoded;

    final buckets = <int, _ColorBucket>{};
    for (var y = 0; y < small.height; y++) {
      for (var x = 0; x < small.width; x++) {
        final p = small.getPixel(x, y);
        if (p.a < 128) continue;
        final r = p.r.toInt();
        final g = p.g.toInt();
        final b = p.b.toInt();
        final key = ((r ~/ 24) << 10) | ((g ~/ 24) << 5) | (b ~/ 24);
        final bucket = buckets.putIfAbsent(key, _ColorBucket.new);
        bucket.r += r;
        bucket.g += g;
        bucket.b += b;
        bucket.count += 1;
      }
    }
    if (buckets.isEmpty) return const [];

    final ranked = buckets.values.toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    final out = <Color>[];
    for (final bucket in ranked) {
      final candidate = bucket.toColor();
      final distinct = out.every((existing) => _distance(existing, candidate) >= 52);
      if (distinct) {
        out.add(candidate);
        if (out.length >= maxColors) break;
      }
    }
    return List.unmodifiable(out);
  }

  /// Combines deduplicated palettes from multiple image paths.
  static List<Color> combine(Iterable<String> paths, {int maxColors = 8}) {
    final out = <Color>[];
    for (final path in paths) {
      final list = _cache[path];
      if (list == null) continue;
      for (final c in list) {
        if (out.every((e) => _distance(e, c) >= 40)) {
          out.add(c);
          if (out.length >= maxColors) return List.unmodifiable(out);
        }
      }
    }
    return List.unmodifiable(out);
  }

  static double _distance(Color a, Color b) {
    final dr = (a.r - b.r) * 255;
    final dg = (a.g - b.g) * 255;
    final db = (a.b - b.b) * 255;
    return math.sqrt(dr * dr + dg * dg + db * db);
  }
}

class _ColorBucket {
  int r = 0;
  int g = 0;
  int b = 0;
  int count = 0;

  Color toColor() => Color.fromARGB(
    255,
    (r / count).round().clamp(0, 255),
    (g / count).round().clamp(0, 255),
    (b / count).round().clamp(0, 255),
  );

  double get score {
    final c = toColor();
    final hsv = HSVColor.fromColor(c);
    // Slightly boost colorful tones over muddy dark grays while keeping pure
    // neutrals competitive on monochrome photos.
    return count * (1.0 + hsv.saturation * 1.4);
  }
}

List<Color> _extractColorsJob(({Uint8List bytes, int maxColors}) job) =>
    ImagePaletteService.extractFromBytes(job.bytes, maxColors: job.maxColors);
