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

    // Main canvas stage and bottom nav bar both use #F3F4F7.
    final canvasScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(canvasScaffold.backgroundColor, const Color(0xFFF3F4F7));
    final barContainer = tester.widget<Container>(
      find.descendant(
        of: find.byType(EditorBottomBar),
        matching: find.byType(Container),
      ).first,
    );
    expect(barContainer.color, const Color(0xFFF3F4F7));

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

    double popupHeight() =>
        tester.getSize(find.byType(CanvasPopupFrame).last).height;

    double popupBottom() =>
        tester.getRect(find.byType(CanvasPopupFrame).last).bottom;

    // Main menu popups (Templates, Text, Uploads, Layers) dock directly above
    // the pure-white main bottom bar and swap cleanly when tapped.
    await tester.tap(find.text('Templates'));
    await tester.pumpAndSettle();
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    expect(popupBottom(), closeTo(bottomBarTop, 1.0));

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    expect(find.byType(CanvasPopupFrame), findsOneWidget);
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    expect(popupBottom(), closeTo(bottomBarTop, 1.0));

    final mainLayers = find.descendant(
      of: find.byType(EditorBottomBar),
      matching: find.text('Layers'),
    );
    await tester.ensureVisible(mainLayers);
    await tester.tap(mainLayers);
    await tester.pumpAndSettle();
    expect(find.byType(CanvasPopupFrame), findsOneWidget);
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    expect(popupBottom(), closeTo(bottomBarTop, 1.0));

    // Dismiss main menu popup by tapping Layers again.
    await tester.tap(mainLayers);
    await tester.pumpAndSettle();
    expect(find.byType(CanvasPopupFrame), findsNothing);

    await tester.tap(find.byKey(const ValueKey('element-shp1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();

    Future<void> open(String tooltip) async {
      final action = find.byTooltip(tooltip);
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
    }

    // Contextual menu popups stay modal (covering the contextual bar) while
    // matching the exact Elements panel height.
    final screenBottom = tester.view.physicalSize.height / tester.view.devicePixelRatio;
    final selectionBarTop = tester.getRect(find.byType(EditorBottomBar)).top;

    // Transparency has only one slider (no blend mode), so it opens inline.
    await open('Transparency');
    final transparencyPanel = find.byKey(const ValueKey('inline-slider-panel'));
    expect(transparencyPanel, findsOneWidget);
    expect(
      tester.getRect(transparencyPanel).bottom,
      lessThanOrEqualTo(selectionBarTop),
    );
    expect(find.text('Blend mode'), findsNothing);
    await open('Transparency');
    expect(transparencyPanel, findsNothing);

    await open('Style');
    expect(popupHeight(), closeTo(expectedHeight, 1.0));
    expect(popupBottom(), greaterThan(selectionBarTop));
    await tester.tap(find.byTooltip('Done').last);
    await tester.pumpAndSettle();

    // Corners has only two sliders, so it opens inline above the selection bar.
    await open('Corners');
    final cornersPanel = find.byKey(const ValueKey('inline-slider-panel'));
    expect(cornersPanel, findsOneWidget);
    expect(tester.getRect(cornersPanel).bottom, lessThanOrEqualTo(selectionBarTop));
    await open('Corners');
    expect(cornersPanel, findsNothing);

    // Nudge fits all 4 direction buttons in one line above the selection bar.
    await open('Nudge');
    final nudgePanel = find.byKey(const ValueKey('inline-nudge-panel'));
    expect(nudgePanel, findsOneWidget);
    expect(
      tester.getRect(nudgePanel).bottom,
      lessThanOrEqualTo(selectionBarTop),
    );
    await open('Nudge');
    expect(nudgePanel, findsNothing);

    // Contextual Layers opens as a modal at the same exact Elements height.
    await open('Layers');
    final layersHeight = tester
        .getRect(find.byType(LayersSheet).last)
        .height;
    expect(layersHeight + kCanvasPopupHandleHeight, closeTo(expectedHeight, 1.0));
    expect(
      tester.getRect(find.byType(LayersSheet).last).bottom,
      closeTo(screenBottom, 1.0),
    );
  });
}
