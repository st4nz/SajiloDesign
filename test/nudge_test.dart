import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Widget tests run in a fake-async zone where real file IO never
    // completes; keep the stores in memory.
    JsonFileStore.memoryOverride = {};
  });

  Future<EditorElement> pumpCanvas(WidgetTester tester) async {
    final element = EditorElement(
      id: 'shp1',
      type: ElementType.shape,
      x: 200,
      y: 200,
      width: 300,
      height: 300,
      color: const Color(0xFF9CA3AF),
    );
    final draft = Draft(
      id: 'nudge',
      title: 'Nudge',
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
    return element;
  }

  testWidgets('Nudge moves one step in each direction from the bar', (
    tester,
  ) async {
    final element = await pumpCanvas(tester);

    final nudgeAction = find.byTooltip('Nudge');
    expect(nudgeAction, findsOneWidget);
    expect(
      find.descendant(of: nudgeAction, matching: find.byIcon(TablerIcons.arrowsMove)),
      findsOneWidget,
    );
    await tester.ensureVisible(nudgeAction);
    await tester.tap(nudgeAction);
    await tester.pumpAndSettle();

    // Only four direction options, no 10-step chips.
    for (final dir in ['Up', 'Down', 'Left', 'Right']) {
      expect(find.byTooltip(dir), findsOneWidget);
    }
    expect(find.byIcon(TablerIcons.arrowUp), findsOneWidget);
    expect(find.byIcon(TablerIcons.arrowDown), findsOneWidget);
    expect(find.byIcon(TablerIcons.arrowLeft), findsOneWidget);
    expect(find.byIcon(TablerIcons.arrowRight), findsOneWidget);

    await tester.tap(find.byTooltip('Right'));
    await tester.pumpAndSettle();
    expect(element.x, 201);
    expect(element.y, 200);

    await tester.tap(find.byTooltip('Down'));
    await tester.pumpAndSettle();
    expect(element.y, 201);

    await tester.tap(find.byTooltip('Left'));
    await tester.pumpAndSettle();
    expect(element.x, 200);

    await tester.tap(find.byTooltip('Up'));
    await tester.pumpAndSettle();
    expect(element.y, 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('holding a Nudge arrow keeps moving as one undo step', (
    tester,
  ) async {
    final element = await pumpCanvas(tester);
    final nudgeAction = find.byTooltip('Nudge');
    await tester.ensureVisible(nudgeAction);
    await tester.tap(nudgeAction);
    await tester.pumpAndSettle();

    final gesture = await tester.startGesture(
      tester.getCenter(find.byTooltip('Right')),
    );
    await tester.pump();
    expect(element.x, 201);

    // Still inside the initial hold delay: no repeat yet.
    await tester.pump(const Duration(milliseconds: 300));
    expect(element.x, 201);

    // Past the delay the arrow repeats continuously.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 45 * 5));
    expect(element.x, greaterThan(203));
    final heldX = element.x;

    await gesture.up();
    await tester.pumpAndSettle();
    // Releasing stops the movement.
    await tester.pump(const Duration(milliseconds: 300));
    expect(element.x, heldX);

    // Close the sheet and undo once: the whole hold reverts together.
    await tester.tap(find.byTooltip('Done').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerIcons.arrowBackUp));
    await tester.pumpAndSettle();
    final saved = (await DraftStore.load()).single;
    expect(saved.elements.single.x, 200);
  });

  testWidgets('Position sheet no longer carries nudge controls', (
    tester,
  ) async {
    await pumpCanvas(tester);
    final positionAction = find.byTooltip('Position');
    await tester.ensureVisible(positionAction);
    await tester.tap(positionAction);
    await tester.pumpAndSettle();
    expect(find.text('Position'), findsWidgets);
    // The old nudge chips are gone from the Position sheet.
    expect(find.byType(ActionChip), findsNothing);
    expect(find.textContaining('← 1'), findsNothing);
  });
}
