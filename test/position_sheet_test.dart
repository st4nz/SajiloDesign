import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/position_sheet.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:design_maker/widgets/canvas_popup.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Widget tests run in a fake-async zone where real file IO never
    // completes; keep the stores in memory.
    JsonFileStore.memoryOverride = {};
  });

  Future<(EditorElement, EditorElement)> pumpCanvas(WidgetTester tester) async {
    final back = EditorElement(
      id: 'back',
      type: ElementType.shape,
      x: 0,
      y: 0,
      width: 200,
      height: 200,
      zIndex: 0,
      color: const Color(0xFF9CA3AF),
    );
    final front = EditorElement(
      id: 'front',
      type: ElementType.shape,
      x: 300,
      y: 300,
      width: 300,
      height: 200,
      zIndex: 1,
      color: const Color(0xFFD62828),
    );
    final draft = Draft(
      id: 'position',
      title: 'Position',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
      elements: [back, front],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('element-back')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    return (back, front);
  }

  Future<void> openPosition(WidgetTester tester) async {
    final action = find.byTooltip('Position');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
  }

  testWidgets('Position panel switches Arrange, Align, and Advanced tabs', (
    tester,
  ) async {
    final (back, front) = await pumpCanvas(tester);
    await openPosition(tester);

    // Reference header + the three tabs, no Done tick, fitted to content.
    expect(find.text('Position'), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(PositionSheet),
        matching: find.byTooltip('Done'),
      ),
      findsNothing,
    );
    final sheetHeight = tester.getSize(find.byType(PositionSheet)).height;
    final viewHeight =
        tester.view.physicalSize.height / tester.view.devicePixelRatio;
    expect(sheetHeight, lessThan(viewHeight * kCanvasPopupExtent));
    for (final tab in ['Arrange', 'Align', 'Advanced']) {
      expect(find.text(tab), findsOneWidget);
    }

    // Arrange is the opening tab.
    for (final label in ['Forward', 'Backward', 'To front', 'To back']) {
      expect(find.text(label), findsOneWidget);
    }

    // One step forward swaps the layer order with the element above.
    await tester.tap(find.text('Forward'));
    await tester.pumpAndSettle();
    expect(back.zIndex, greaterThan(front.zIndex));

    // To back drops the selection under everything again.
    await tester.tap(find.text('To back'));
    await tester.pumpAndSettle();
    expect(back.zIndex, lessThan(front.zIndex));

    // Align tab aligns against the canvas edges.
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-1')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-1')));
    await tester.pumpAndSettle();
    for (final label in [
      'Top',
      'Left',
      'Middle',
      'Center',
      'Bottom',
      'Right',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Right'));
    await tester.pumpAndSettle();
    expect(back.x, 1080 - back.width);
    await tester.tap(find.text('Bottom'));
    await tester.pumpAndSettle();
    expect(back.y, 1080 - back.height);
    await tester.tap(find.text('Top'));
    await tester.tap(find.text('Left'));
    await tester.pumpAndSettle();
    expect(back.x, 0);
    expect(back.y, 0);

    // Advanced tab shows the field grid and applies on Done.
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-2')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-2')));
    await tester.pumpAndSettle();
    for (final label in ['Width', 'Height', 'Ratio', 'X', 'Y', 'Rotate']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, '240');
    Navigator.of(tester.element(find.byKey(const ValueKey('pos-tab-2')))).pop();
    await tester.pumpAndSettle();
    expect(back.width, 240);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Advanced ratio lock keeps the element aspect ratio', (
    tester,
  ) async {
    final (back, _) = await pumpCanvas(tester);
    await openPosition(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-2')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-2')));
    await tester.pumpAndSettle();
    expect(back.width, isPositive);

    // Lock the ratio, then change the width only.
    await tester.ensureVisible(find.byTooltip('Lock ratio'));
    await tester.tap(find.byTooltip('Lock ratio'));
    await tester.pumpAndSettle();
    expect(back.lockAspect, isTrue);

    final fields = find.byType(TextField);
    await tester.ensureVisible(fields.at(0));
    await tester.enterText(fields.at(0), '400');
    Navigator.of(tester.element(find.byKey(const ValueKey('pos-tab-2')))).pop();
    await tester.pumpAndSettle();

    expect(back.width, 400);
    expect(back.height, 400);
  });

  testWidgets('Dismissing the Advanced tab applies typed values', (
    tester,
  ) async {
    final (back, _) = await pumpCanvas(tester);
    await openPosition(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-2')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-2')));
    await tester.pumpAndSettle();
    expect(back.width, 200);

    // Type a new width, then dismiss the sheet instead of pressing Done.
    await tester.ensureVisible(find.byType(TextField).first);
    await tester.enterText(find.byType(TextField).first, '260');
    Navigator.of(tester.element(find.byKey(const ValueKey('pos-tab-2')))).pop();
    await tester.pumpAndSettle();

    expect(back.width, 260);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Position edits persist to the draft', (tester) async {
    final (back, _) = await pumpCanvas(tester);
    expect(back.id, 'back');
    await openPosition(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-2')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-2')));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    // Text fields read Width, Height, X, Y, Rotate in that order.
    await tester.ensureVisible(fields.at(2));
    await tester.enterText(fields.at(2), '250');
    await tester.ensureVisible(fields.at(3));
    await tester.enterText(fields.at(3), '150');
    Navigator.of(tester.element(find.byKey(const ValueKey('pos-tab-2')))).pop();
    await tester.pumpAndSettle();

    final saved = (await DraftStore.load()).single;
    final savedBack = saved.elements.firstWhere((e) => e.id == 'back');
    expect(savedBack.x, 250);
    expect(savedBack.y, 150);
  });
}
