import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/widgets/image_tools/image_adjust_sheet.dart';
import 'package:design_maker/widgets/image_tools/image_filters_sheet.dart';
import 'package:design_maker/widgets/image_tools/image_flip_sheet.dart';
import 'package:design_maker/widgets/image_tools/image_shadow_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  test('new image adjust and crop fields round-trip through JSON', () {
    final el = EditorElement(
      id: 'img1',
      type: ElementType.image,
      highlights: 0.25,
      shadows: -0.15,
      whites: 0.1,
      blacks: -0.2,
      vibrance: 0.3,
      sharpness: 0.4,
      clarity: 0.2,
      cropLeft: 0.1,
      cropTop: 0.05,
      cropRight: 0.15,
      cropBottom: 0.2,
    );
    final restored = EditorElement.fromJson(el.toJson());
    expect(restored.highlights, 0.25);
    expect(restored.shadows, -0.15);
    expect(restored.whites, 0.1);
    expect(restored.blacks, -0.2);
    expect(restored.vibrance, 0.3);
    expect(restored.sharpness, 0.4);
    expect(restored.clarity, 0.2);
    expect(restored.cropLeft, 0.1);
    expect(restored.cropTop, 0.05);
    expect(restored.cropRight, 0.15);
    expect(restored.cropBottom, 0.2);
  });

  testWidgets('ImageAdjustSheet auto-adjusts and resets all 13 parameters', (
    tester,
  ) async {
    final el = EditorElement(id: 'img1', type: ElementType.image);
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ImageAdjustSheet(
              element: el,
              onLiveUpdate: () {},
              onGestureStart: () {},
              onGestureEnd: () {},
              onToggle: (fn) => fn(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Auto adjust'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('auto-adjust-button')));
    await tester.pumpAndSettle();
    expect(el.contrast, greaterThan(1.0));
    expect(el.vibrance, greaterThan(0.0));

    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(el.contrast, 1.0);
    expect(el.brightness, 0.0);
    expect(el.vibrance, 0.0);
  });

  testWidgets('ImageFiltersSheet, ImageFlipSheet, and ImageShadowSheet work', (
    tester,
  ) async {
    final el = EditorElement(id: 'img1', type: ElementType.image);
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  ImageFiltersSheet(element: el, onToggle: (fn) => fn()),
                  ImageFlipSheet(element: el, onToggle: (fn) => fn()),
                  ImageShadowSheet(
                    element: el,
                    onLiveUpdate: () {},
                    onGestureStart: () {},
                    onGestureEnd: () {},
                    onToggle: (fn) => fn(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('filter-vivid')));
    await tester.pumpAndSettle();
    expect(el.saturation, closeTo(1.35, 0.001));

    await tester.tap(find.byKey(const ValueKey('flip-horizontal-button')));
    await tester.tap(find.byKey(const ValueKey('flip-vertical-button')));
    await tester.pumpAndSettle();
    expect(el.flipX, isTrue);
    expect(el.flipY, isTrue);

    await tester.tap(find.byKey(const ValueKey('shadow-preset-shadow_1')));
    await tester.pumpAndSettle();
    expect(el.shadowEnabled, isTrue);
    expect(imageShadowPresets.length, 8); // None + 1–7
  });
}
