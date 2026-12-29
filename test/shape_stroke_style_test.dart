import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/bar_action_icons.dart';
import 'package:design_maker/screens/editor/color_swatch_strip.dart';
import 'package:design_maker/screens/editor/effects_sheet.dart';
import 'package:design_maker/widgets/editor_slider.dart';
import 'package:design_maker/widgets/shape_painter.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

EditorElement _shape({double strokeWidth = 0}) => EditorElement(
  id: 's1',
  type: ElementType.shape,
  shape: ShapeType.rectangle,
  x: 100,
  y: 100,
  width: 200,
  height: 200,
  color: const Color(0xFF9CA3AF),
  strokeColor: const Color(0xFF111214),
  strokeWidth: strokeWidth,
);

Future<Uint8List> _renderShape(StrokeStyle style) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paintEditorShape(
    canvas,
    const Size(100, 100),
    shape: ShapeType.rectangle,
    color: Colors.transparent,
    strokeColor: const Color(0xFF000000),
    strokeWidth: 6,
    strokeStyle: style,
  );
  final image = await recorder.endRecording().toImage(100, 100);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

int _darkPixelCount(Uint8List rgba) {
  var count = 0;
  for (var i = 0; i < rgba.length; i += 4) {
    if (rgba[i + 3] > 20 && rgba[i] < 100) count++;
  }
  return count;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('stroke style round-trips and defaults to solid for legacy JSON', () {
    final element = _shape(strokeWidth: 8)..strokeStyle = StrokeStyle.shortDash;
    final restored = EditorElement.fromJson(element.toJson());
    expect(restored.strokeStyle, StrokeStyle.shortDash);
    expect(restored.strokeWidth, 8);

    final legacy = element.toJson()..remove('strokeStyle');
    expect(EditorElement.fromJson(legacy).strokeStyle, StrokeStyle.solid);
  });

  testWidgets('Style sheet picks a stroke pattern and weight', (tester) async {
    final element = _shape();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EffectsSheet(
            element: element,
            onLiveUpdate: () {},
            onGestureStart: () {},
            onGestureEnd: () {},
            onToggle: (fn) => fn(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Style'), findsOneWidget);
    for (final label in [
      'No stroke',
      'Solid',
      'Long dashes',
      'Short dashes',
      'Dotted',
    ]) {
      expect(find.byTooltip(label), findsOneWidget);
    }
    expect(find.text('Stroke weight'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    // Only stroke pattern and weight belong in the shape Style panel.
    for (final absent in [
      'Border color',
      'Corner radius',
      'Border width',
      'Fill',
      'Shadow',
      'Flip H',
      'Flip V',
    ]) {
      expect(
        find.text(absent),
        findsNothing,
        reason: '$absent should not show',
      );
    }
    expect(find.byType(SajiloSlider), findsOneWidget);

    // Choosing a pattern turns the border on with a default weight.
    await tester.tap(find.byTooltip('Long dashes'));
    await tester.pumpAndSettle();
    expect(element.strokeStyle, StrokeStyle.longDash);
    expect(element.strokeWidth, 6);
    expect(element.strokeColor, isNotNull);

    // Every reference pattern is selectable.
    for (final (label, style) in [
      ('Solid', StrokeStyle.solid),
      ('Short dashes', StrokeStyle.shortDash),
      ('Dotted', StrokeStyle.dotted),
    ]) {
      await tester.tap(find.byTooltip(label));
      await tester.pumpAndSettle();
      expect(element.strokeStyle, style);
    }

    // No stroke switches the border off and zeroes the weight.
    await tester.tap(find.byTooltip('No stroke'));
    await tester.pumpAndSettle();
    expect(element.strokeStyle, StrokeStyle.none);
    expect(element.strokeWidth, 0);

    // Dragging the weight back up restores a visible solid border.
    final slider = tester.widget<SajiloSlider>(
      find.byKey(const ValueKey('stroke-weight-slider')),
    );
    slider.onChanged!(10);
    await tester.pumpAndSettle();
    expect(element.strokeWidth, 10);
    expect(element.strokeStyle, StrokeStyle.solid);
  });

  testWidgets('dashed and dotted strokes paint fewer pixels than solid', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final solid = _darkPixelCount(await _renderShape(StrokeStyle.solid));
      final longDash = _darkPixelCount(
        await _renderShape(StrokeStyle.longDash),
      );
      final dotted = _darkPixelCount(await _renderShape(StrokeStyle.dotted));
      final none = _darkPixelCount(await _renderShape(StrokeStyle.none));

      expect(solid, greaterThan(0));
      expect(longDash, greaterThan(0));
      expect(dotted, greaterThan(0));
      expect(longDash, lessThan(solid));
      expect(dotted, lessThan(solid));
      expect(none, 0);
    });
  });

  testWidgets('shapes expose Style with its own icon in the selection bar', (
    tester,
  ) async {
    final draft = Draft(
      id: 'shape_style',
      title: 'Shape style',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
      elements: [
        EditorElement(
          id: 'shp1',
          type: ElementType.shape,
          x: 300,
          y: 600,
          width: 480,
          height: 420,
          color: const Color(0xFF9CA3AF),
        ),
      ],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('element-shp1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();

    final styleAction = find.byTooltip('Style');
    expect(styleAction, findsOneWidget);
    expect(find.byIcon(TablerIcons.squareDashed), findsOneWidget);
    expect(find.byTooltip('Effects'), findsNothing);

    // Canvas geometry before any panel opens.
    final viewerFinder = find.byType(InteractiveViewer);
    final artboardFinder = find.byKey(const ValueKey('artboard-frame'));
    final canvasRectBefore = tester.getRect(artboardFinder);

    await tester.ensureVisible(styleAction);
    await tester.tap(styleAction);
    await tester.pumpAndSettle();

    // Canva-style: opening a panel keeps the viewer unpanned and the artboard
    // a full square, while scaling and centering it cleanly above the sheet.
    final viewer = tester.widget<InteractiveViewer>(viewerFinder);
    expect(viewer.transformationController?.value.isIdentity(), isTrue);
    final canvasRectAfter = tester.getRect(artboardFinder);
    expect(canvasRectAfter.height, lessThan(canvasRectBefore.height));
    expect(canvasRectAfter.bottom, lessThan(canvasRectBefore.bottom));
    expect(canvasRectAfter.width, closeTo(canvasRectAfter.height, 0.01));

    expect(find.text('Stroke weight'), findsOneWidget);
    expect(find.byTooltip('Dotted'), findsOneWidget);
    // The canvas stays fully visible: no dimming scrim over the design.
    // A transparent barrier renders as a plain ModalBarrier with no color.
    final barriers = tester.widgetList<ModalBarrier>(find.byType(ModalBarrier));
    expect(barriers, isNotEmpty);
    expect(barriers.any((b) => b.color != null && b.color!.a > 0), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Stroke color opens the same swatch strip flow as Color', (
    tester,
  ) async {
    final element = EditorElement(
      id: 'shp1',
      type: ElementType.shape,
      x: 300,
      y: 600,
      width: 480,
      height: 420,
      color: const Color(0xFF9CA3AF),
      strokeColor: const Color(0xFF111214),
      strokeWidth: 0,
      strokeStyle: StrokeStyle.none,
    );
    final draft = Draft(
      id: 'stroke_color',
      title: 'Stroke color',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
      elements: [element],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('element-shp1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();

    // The contextual bar shows Stroke color next to Color.
    expect(find.byTooltip('Color'), findsOneWidget);
    final strokeAction = find.byTooltip('Stroke color');
    expect(strokeAction, findsOneWidget);
    expect(find.byType(StrokeColorGlyph), findsOneWidget);

    await tester.ensureVisible(strokeAction);
    await tester.tap(strokeAction);
    await tester.pumpAndSettle();

    // Same swatch strip layout as the Color flow.
    expect(find.byType(ColorSwatchStrip), findsOneWidget);
    for (final label in ['New color', 'Transparent', 'Black', 'More colors']) {
      expect(find.byTooltip(label), findsOneWidget);
    }

    // Picking a swatch colors the stroke and turns it back on.
    await tester.tap(find.byTooltip('Black'));
    await tester.pumpAndSettle();
    expect(element.strokeColor, Colors.black);
    expect(element.strokeWidth, 6);
    expect(element.strokeStyle, StrokeStyle.solid);

    // Transparent clears the stroke.
    await tester.tap(find.byTooltip('Transparent'));
    await tester.pumpAndSettle();
    expect(element.strokeStyle, StrokeStyle.none);
    expect(element.strokeWidth, 0);

    // The expand arrow opens the full picker titled Stroke color.
    await tester.tap(find.byTooltip('More colors'));
    await tester.pumpAndSettle();
    expect(find.text('Stroke color'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
