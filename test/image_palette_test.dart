import 'dart:typed_data';

import 'package:design_maker/services/image_palette_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('extractFromBytes finds distinct dominant colors and skips alpha', () {
    final canvas = img.Image(width: 60, height: 60, numChannels: 4);
    for (var y = 0; y < 60; y++) {
      for (var x = 0; x < 60; x++) {
        if (y < 20) {
          canvas.setPixelRgba(x, y, 220, 40, 40, 255); // Red
        } else if (y < 40) {
          canvas.setPixelRgba(x, y, 30, 120, 230, 255); // Blue
        } else if (x < 30) {
          canvas.setPixelRgba(x, y, 240, 200, 30, 255); // Yellow
        } else {
          canvas.setPixelRgba(x, y, 0, 0, 0, 0); // Transparent (ignored)
        }
      }
    }
    final pngBytes = Uint8List.fromList(img.encodePng(canvas));
    final colors = ImagePaletteService.extractFromBytes(pngBytes, maxColors: 5);
    expect(colors.length, 3);
    expect(colors.any((c) => c.r > 0.7 && c.g < 0.3 && c.b < 0.3), isTrue);
    expect(colors.any((c) => c.b > 0.7 && c.r < 0.3), isTrue);
    expect(colors.any((c) => c.r > 0.8 && c.g > 0.6 && c.b < 0.3), isTrue);
  });
}
