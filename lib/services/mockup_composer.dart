import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../data/mockups.dart';

/// Composites a rendered design onto a [MockupScene] using a 4-point
/// perspective transform, then draws the scene's transparent-screen overlay
/// on top (bezel, Dynamic Island, hand).
class MockupComposer {
  MockupComposer._();

  /// Composes [designPng] into [mockup] and returns a PNG at the scene's
  /// native resolution.
  static Future<Uint8List> composePng({
    required Uint8List designPng,
    required MockupScene mockup,
  }) async {
    final design = await _decode(designPng);
    final sceneData = await rootBundle.load(mockup.assetPath);
    final scene = await _decode(
      sceneData.buffer.asUint8List(
        sceneData.offsetInBytes,
        sceneData.lengthInBytes,
      ),
    );
    try {
      final out = await compose(design: design, scene: scene, mockup: mockup);
      try {
        final data = await out.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('Failed to encode mockup PNG.');
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        out.dispose();
      }
    } finally {
      design.dispose();
      scene.dispose();
    }
  }

  static Future<ui.Image> compose({
    required ui.Image design,
    required ui.Image scene,
    required MockupScene mockup,
  }) async {
    final sceneW = scene.width.toDouble();
    final sceneH = scene.height.toDouble();
    final quad = [
      for (final p in mockup.quad) Offset(p.dx * sceneW, p.dy * sceneH),
    ];
    final screenW =
        (_distance(quad[0], quad[1]) + _distance(quad[3], quad[2])) / 2;
    final screenH =
        (_distance(quad[0], quad[3]) + _distance(quad[1], quad[2])) / 2;
    final screenAspect = screenW / screenH;

    // BoxFit.cover crop of the design into the screen's aspect ratio.
    final designW = design.width.toDouble();
    final designH = design.height.toDouble();
    final designAspect = designW / designH;
    double cropW, cropH;
    if (designAspect > screenAspect) {
      cropH = designH;
      cropW = designH * screenAspect;
    } else {
      cropW = designW;
      cropH = designW / screenAspect;
    }
    final cropLeft = (designW - cropW) / 2;
    final cropTop = (designH - cropH) / 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImage(scene, Offset.zero, Paint());

    canvas.save();
    canvas.clipPath(
      Path()
        ..moveTo(quad[0].dx, quad[0].dy)
        ..lineTo(quad[1].dx, quad[1].dy)
        ..lineTo(quad[2].dx, quad[2].dy)
        ..lineTo(quad[3].dx, quad[3].dy)
        ..close(),
    );
    canvas.transform(_squareToQuad(quad));
    canvas.scale(1 / cropW, 1 / cropH);
    canvas.translate(-cropLeft, -cropTop);
    final paint = Paint()..filterQuality = FilterQuality.high;
    canvas.drawImageRect(
      design,
      Rect.fromLTWH(0, 0, designW, designH),
      Rect.fromLTWH(0, 0, designW, designH),
      paint,
    );
    canvas.restore();

    // Overlay pass: bezel, Dynamic Island, hand and background on top.
    canvas.drawImage(scene, Offset.zero, Paint());

    final picture = recorder.endRecording();
    try {
      return await picture.toImage(scene.width, scene.height);
    } finally {
      picture.dispose();
    }
  }

  static double _distance(Offset a, Offset b) =>
      math.sqrt(math.pow(a.dx - b.dx, 2) + math.pow(a.dy - b.dy, 2));

  static Future<ui.Image> _decode(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      return frame.image;
    } finally {
      codec.dispose();
    }
  }

  /// Column-major 4x4 matrix mapping the unit square (0,0)-(1,1) to [quad].
  static Float64List _squareToQuad(List<Offset> quad) {
    const src = [
      Offset(0, 0),
      Offset(1, 0),
      Offset(1, 1),
      Offset(0, 1),
    ];
    // Solve the 8x8 linear system for the homography (h22 = 1).
    final a = List.generate(8, (_) => List<double>.filled(9, 0));
    for (var i = 0; i < 4; i++) {
      final u = src[i].dx, v = src[i].dy;
      final x = quad[i].dx, y = quad[i].dy;
      a[2 * i][0] = u;
      a[2 * i][1] = v;
      a[2 * i][2] = 1;
      a[2 * i][6] = -u * x;
      a[2 * i][7] = -v * x;
      a[2 * i][8] = x;
      a[2 * i + 1][3] = u;
      a[2 * i + 1][4] = v;
      a[2 * i + 1][5] = 1;
      a[2 * i + 1][6] = -u * y;
      a[2 * i + 1][7] = -v * y;
      a[2 * i + 1][8] = y;
    }
    for (var col = 0; col < 8; col++) {
      var pivot = col;
      for (var r = col + 1; r < 8; r++) {
        if (a[r][col].abs() > a[pivot][col].abs()) pivot = r;
      }
      if (a[pivot][col].abs() < 1e-12) continue;
      final swap = a[col];
      a[col] = a[pivot];
      a[pivot] = swap;
      final div = a[col][col];
      for (var c = col; c < 9; c++) {
        a[col][c] /= div;
      }
      for (var r = 0; r < 8; r++) {
        if (r == col) continue;
        final f = a[r][col];
        if (f == 0) continue;
        for (var c = col; c < 9; c++) {
          a[r][c] -= f * a[col][c];
        }
      }
    }
    final h = [for (var i = 0; i < 8; i++) a[i][8]];
    return Float64List.fromList([
      h[0], h[3], 0, h[6], //
      h[1], h[4], 0, h[7],
      0, 0, 1, 0,
      h[2], h[5], 0, 1,
    ]);
  }
}
