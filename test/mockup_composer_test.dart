import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_maker/data/mockups.dart';
import 'package:design_maker/services/mockup_composer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

Future<Uint8List> _solidPng(int width, int height, Color color) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
    Paint()..color = color,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('mockup composer maps the design into the screen cut-out', () async {
    final scene = mockupScenes.first;
    final design = await _solidPng(300, 600, const Color(0xFFD62828));
    final out = await MockupComposer.composePng(
      designPng: design,
      mockup: scene,
    );
    final decoded = img.decodePng(out)!;
    expect(decoded.width, 2048);
    expect(decoded.height, 2048);

    // Inside the screen the red design shows through the transparent cut-out.
    final center = decoded.getPixel(1024, 1000);
    expect(center.r.toInt(), greaterThan(180));
    expect(center.g.toInt(), lessThan(80));

    // The Dynamic Island is opaque and stays on top of the design.
    final island = decoded.getPixel(1024, 350);
    expect(island.r.toInt(), lessThan(60));
    expect(island.a.toInt(), 255);

    // Outside the phone the scene background is untouched.
    final corner = decoded.getPixel(100, 100);
    expect(corner.a.toInt(), 255);
  });
}
