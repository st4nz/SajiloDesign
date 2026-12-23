import 'dart:ui' as ui;

import 'package:design_maker/services/canvas_exporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

Future<ui.Image> _makeTestImage() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 80, 80),
    Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFD62828), Color(0xFF1D3557)],
      ).createShader(const Rect.fromLTWH(0, 0, 80, 80)),
  );
  canvas.drawCircle(
    const Offset(40, 40),
    20,
    Paint()..color = const Color(0xFFF6C644),
  );
  final picture = recorder.endRecording();
  return picture.toImage(80, 80);
}

void main() {
  test('ExportOptions computes exact output dimensions and filename', () {
    const options = ExportOptions(
      format: ExportFormat.jpg,
      scale: 2.0,
      quality: 80,
    );
    expect(options.outputWidth(1080), 2160);
    expect(options.outputHeight(1350), 2700);
    expect(options.sizeLabel(1080, 1350), '2160 × 2700 px');
    expect(options.mimeType, 'image/jpeg');

    final name = CanvasExporter.buildFileName('News Template 1!', options);
    expect(name, startsWith('news_template_1_'));
    expect(name, endsWith('.jpg'));
  });

  test('CanvasExporter encodes PNG and quality-controlled JPG bytes', () async {
    final image = await _makeTestImage();
    addTearDown(image.dispose);

    final png = await CanvasExporter.encodeImage(
      image,
      const ExportOptions(format: ExportFormat.png),
    );
    expect(png.take(4).toList(), [0x89, 0x50, 0x4E, 0x47]);

    final highJpg = await CanvasExporter.encodeImage(
      image,
      const ExportOptions(format: ExportFormat.jpg, quality: 95),
    );
    final lowJpg = await CanvasExporter.encodeImage(
      image,
      const ExportOptions(format: ExportFormat.jpg, quality: 20),
    );
    expect(highJpg.take(2).toList(), [0xFF, 0xD8]);
    expect(lowJpg.length, lessThan(highJpg.length));
  });

  testWidgets('encodeBoundary keeps the requested export resolution', (
    tester,
  ) async {
    final key = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: RepaintBoundary(
            key: key,
            child: const SizedBox(
              width: 100,
              height: 100,
              child: ColoredBox(color: Colors.red),
            ),
          ),
        ),
      ),
    );
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;

    // toImage and image decoding need real async work, which the fake clock
    // in widget tests never completes unless it runs through runAsync.
    final width = await tester.runAsync(() async {
      final png = await CanvasExporter.encodeBoundary(
        boundary: boundary,
        designWidth: 1080,
        options: const ExportOptions(),
      );
      final codec = await ui.instantiateImageCodec(png);
      final frame = await codec.getNextFrame();
      final w = frame.image.width;
      frame.image.dispose();
      return w;
    });

    // A 1080 px design shown in a 100 px box needs a 10.8× ratio; capping it
    // would silently export 600 px wide instead.
    expect(width, 1080);
  });
}
