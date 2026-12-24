import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/widgets/editor_slider.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('contextual sheets hug their content instead of filling', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2412);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final draft = Draft(
      id: 'compact',
      title: 'Compact',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
      elements: [
        EditorElement(
          id: 'shp1',
          type: ElementType.shape,
          x: 300,
          y: 300,
          width: 300,
          height: 300,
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

    Future<void> open(String tooltip) async {
      final action = find.byTooltip(tooltip);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
    }

    const screenHeight = 804.0;
    const maxSheetHeight = screenHeight * 0.35;

    // Transparency: one row, so the sheet should sit well below mid-screen.
    await open('Transparency');
    final transparencyTop = tester.getRect(find.byType(EditorSlider)).top;
    expect(transparencyTop, greaterThan(screenHeight - maxSheetHeight));
    await tester.tapAt(const Offset(50, 80));
    await tester.pumpAndSettle();

    final panelDone = find.descendant(
      of: find.byKey(const ValueKey('docked-contextual-panel')),
      matching: find.byTooltip('Done'),
    );

    // Style: pattern row + weight slider.
    await open('Style');
    final styleTop = tester.getRect(find.text('Stroke weight')).top;
    expect(styleTop, greaterThan(screenHeight - maxSheetHeight));
    await tester.tap(panelDone);
    await tester.pumpAndSettle();

    // Corners: two sliders.
    await open('Corners');
    final cornersTop = tester.getRect(find.text('Corner rounding')).top;
    expect(cornersTop, greaterThan(screenHeight - screenHeight * 0.42));
    await tester.tap(panelDone);
    await tester.pumpAndSettle();

    // Nudge: a single compact row of arrows.
    await open('Nudge');
    final nudgeTop = tester.getRect(find.byTooltip('Up')).top;
    expect(nudgeTop, greaterThan(screenHeight - maxSheetHeight));
    await tester.tap(panelDone);
    await tester.pumpAndSettle();

    // Layers with one element should hug too, not take 60% of the screen.
    await open('Layers');
    final layersTop = tester.getRect(find.text('Layers').first).top;
    expect(layersTop, greaterThan(screenHeight - screenHeight * 0.4));
  });
}
