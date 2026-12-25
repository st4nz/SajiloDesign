import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/corners_sheet.dart';
import 'package:design_maker/widgets/editor_slider.dart';
import 'package:design_maker/widgets/shape_painter.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

Future<Uint8List> _renderPolygon({
  required int sides,
  double borderRadius = 0,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  paintEditorShape(
    canvas,
    const Size(100, 100),
    shape: ShapeType.polygon,
    color: const Color(0xFF000000),
    sides: sides,
    borderRadius: borderRadius,
  );
  final image = await recorder.endRecording().toImage(100, 100);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}

int _darkPixels(Uint8List rgba) {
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

  test('polygon sides round-trip and default to 4 for legacy JSON', () {
    final element = EditorElement(
      id: 'p1',
      type: ElementType.shape,
      shape: ShapeType.polygon,
      sides: 9,
    );
    final restored = EditorElement.fromJson(element.toJson());
    expect(restored.shape, ShapeType.polygon);
    expect(restored.sides, 9);

    final legacy = element.toJson()..remove('sides');
    expect(EditorElement.fromJson(legacy).sides, 4);
    // Out-of-range values clamp to the 3..17 slider range.
    final clamped = EditorElement.fromJson(element.toJson()..['sides'] = 40);
    expect(clamped.sides, 17);
  });

  test('corners sheet sides map to triangle, rectangle, and n-gons', () {
    final e = EditorElement(id: 's', type: ElementType.shape);
    expect(CornersSheet.sidesOf(e), 4);
    e.shape = ShapeType.triangle;
    expect(CornersSheet.sidesOf(e), 3);
    e.shape = ShapeType.polygon;
    e.sides = 11;
    expect(CornersSheet.sidesOf(e), 11);
    expect(CornersSheet.sidesName(3), 'Triangle');
    expect(CornersSheet.sidesName(4), 'Rectangle');
  });

  testWidgets('Corners in the contextual bar drives rounding and sides', (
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
    );
    final draft = Draft(
      id: 'corners',
      title: 'Corners',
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

    final cornersAction = find.byTooltip('Corners');
    expect(cornersAction, findsOneWidget);
    expect(find.byIcon(LucideIcons.squareRoundCorner), findsOneWidget);
    await tester.ensureVisible(cornersAction);
    await tester.tap(cornersAction);
    await tester.pumpAndSettle();

    expect(find.text('Corners'), findsWidgets);
    expect(find.text('Corner rounding'), findsOneWidget);
    expect(find.text('Sides'), findsOneWidget);

    final roundingSlider = tester.widget<SajiloSlider>(
      find.byKey(const ValueKey('corner-rounding-slider')),
    );
    expect(roundingSlider.min, 0);
    expect(roundingSlider.max, 100);
    expect(roundingSlider.divisions, 100);

    final sidesSlider = tester.widget<SajiloSlider>(
      find.byKey(const ValueKey('sides-slider')),
    );
    expect(sidesSlider.min, 3);
    expect(sidesSlider.max, 17);
    expect(sidesSlider.value, 4);

    // 7 sides becomes a heptagon polygon.
    sidesSlider.onChanged!(7);
    await tester.pumpAndSettle();
    expect(element.shape, ShapeType.polygon);
    expect(element.sides, 7);
    expect(find.text('Heptagon'), findsOneWidget);

    // 3 sides is a triangle, 4 goes back to a rectangle.
    sidesSlider.onChanged!(3);
    await tester.pumpAndSettle();
    expect(element.shape, ShapeType.polygon);
    expect(element.sides, 3);
    expect(find.text('Triangle'), findsOneWidget);
    sidesSlider.onChanged!(4);
    await tester.pumpAndSettle();
    expect(element.shape, ShapeType.rectangle);
    expect(find.text('Rectangle'), findsOneWidget);

    // Corner rounding runs 0..100 straight to the shape radius.
    roundingSlider.onChanged!(42);
    await tester.pumpAndSettle();
    expect(element.borderRadius, 42);
    expect(find.text('42'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('n-gon sides and rounding change the painted shape', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final tri = _darkPixels(await _renderPolygon(sides: 3));
      final oct = _darkPixels(await _renderPolygon(sides: 8));
      final sharp = await _renderPolygon(sides: 6);
      final rounded = await _renderPolygon(sides: 6, borderRadius: 20);

      expect(tri, greaterThan(0));
      expect(oct, greaterThan(0));
      expect(oct, isNot(tri));
      expect(rounded, isNot(sharp));
    });
  });
}
