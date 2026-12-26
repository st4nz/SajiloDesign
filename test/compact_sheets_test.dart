import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/layers_sheet.dart';
import 'package:design_maker/widgets/canvas_popup.dart';
import 'package:design_maker/screens/editor/editor_bottom_bar.dart';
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

  testWidgets('every canvas popup matches the Elements panel height exactly', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2412);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final draft = Draft(
      id: 'uniform_popups',
      title: 'Uniform popups',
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

    // Measure the Elements panel's resting pixel height first.
    await tester.tap(find.text('Elements'));
    await tester.pumpAndSettle();
    final elementsHeight = tester
        .getRect(find.byKey(const Key('elements_drag_handle')))
        .height;
    expect(elementsHeight, kCanvasPopupHandleHeight);
    final elementsTop = tester
        .getRect(find.byKey(const Key('elements_drag_handle')))
        .top;
    final bottomBarTop = tester
        .getRect(find.byType(EditorBottomBar))
        .top;
    final expectedHeight = bottomBarTop - elementsTop;
    await tester.tap(find.text('Elements'));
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

    double popupHeight() =>
        tester.getSize(find.byType(CanvasPopupFrame).last).height;

    await open('Transparency');
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    await tester.tapAt(const Offset(50, 80));
    await tester.pumpAndSettle();

    await open('Style');
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    await tester.tap(find.byTooltip('Done').last);
    await tester.pumpAndSettle();

    await open('Corners');
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    await tester.tap(find.byTooltip('Done').last);
    await tester.pumpAndSettle();

    await open('Nudge');
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    await tester.tap(find.byTooltip('Done').last);
    await tester.pumpAndSettle();

    // Layers uses showCanvasModalPopup (same exact height, 18px handle).
    await open('Layers');
    final layersHeight = tester
        .getRect(find.byType(LayersSheet).last)
        .height;
    expect(layersHeight + kCanvasPopupHandleHeight, closeTo(expectedHeight, 1.0));
  });
}
