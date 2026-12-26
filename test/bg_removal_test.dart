import 'package:design_maker/services/bg_removal_service.dart';
import 'package:design_maker/widgets/image_tools/bg_removal_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('preprocessImage outputs 320x320 RGB normalized float tensor', () {
    final src = img.Image(width: 40, height: 20);
    for (final p in src) {
      p
        ..r = 255
        ..g = 0
        ..b = 0;
    }

    final tensor = BgRemovalService.preprocessImage(src, size: 8);
    expect(tensor.length, 8 * 8 * 3);
    // Pure red divided by maxChannel (255) = [1, 0, 0] -> ImageNet normalized.
    expect(tensor[0], closeTo((1.0 - 0.485) / 0.229, 1e-4));
    expect(tensor[1], closeTo((0.0 - 0.456) / 0.224, 1e-4));
    expect(tensor[2], closeTo((0.0 - 0.406) / 0.225, 1e-4));
  });

  test('normalizeMask stretches values to [0, 1] and handles flat masks', () {
    final norm = BgRemovalService.normalizeMask([2.0, 6.0, 10.0]);
    expect(norm[0], closeTo(0.0, 1e-5));
    expect(norm[1], closeTo(0.5, 1e-5));
    expect(norm[2], closeTo(1.0, 1e-5));

    final flat = BgRemovalService.normalizeMask([3.0, 3.0, 3.0]);
    expect(flat.every((v) => v == 0.0), isTrue);
  });

  test('applyAlphaMask preserves foreground and clears background pixels', () {
    final src = img.Image(width: 4, height: 4, numChannels: 4);
    for (final p in src) {
      p
        ..r = 200
        ..g = 100
        ..b = 50
        ..a = 255;
    }
    // Left half opaque (1), right half transparent (0).
    final mask = <double>[1, 0, 1, 0];
    final out = BgRemovalService.applyAlphaMask(
      src,
      mask,
      maskWidth: 2,
      maskHeight: 2,
    );

    expect(out.numChannels, 4);
    expect(out.getPixel(0, 0).a, greaterThan(220));
    expect(out.getPixel(3, 0).a, lessThan(35));
    expect(out.getPixel(0, 0).r, 200);
  });

  testWidgets('BgRemovalOverlay transitions cleanly from scan to Done reveal', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 240,
            height: 240,
            child: BgRemovalOverlay(revealing: false),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Removing background'), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 240,
            height: 240,
            child: BgRemovalOverlay(revealing: true),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Done'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 600));
  });
}
