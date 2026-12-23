import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:design_maker/icons/phosphor_icons.dart';
import 'package:design_maker/screens/editor/color_swatch_strip.dart';
import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/widgets/color_picker_sheet.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Widget tests run in a fake-async zone where real file IO never
    // completes; keep the stores in memory.
    JsonFileStore.memoryOverride = {};
  });

  Future<Draft> pumpdDraft(WidgetTester tester) async {
    final draft = Draft(
      id: 'cancel_test',
      title: 'Cancel test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
      elements: [
        EditorElement(
          id: 'shp1',
          type: ElementType.shape,
          x: 200,
          y: 200,
          width: 300,
          height: 200,
          color: const Color(0xFF111111),
        ),
      ],
    );
    await DraftStore.upsert(draft);
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: CanvasScreen(key: const ValueKey('cancel_test'), draft: draft),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return draft;
  }

  Future<void> openPicker(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('element-shp1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Color'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More colors'));
    await tester.pumpAndSettle();
  }

  testWidgets('dismissing the color picker reverts the live preview', (
    tester,
  ) async {
    await pumpdDraft(tester);
    await openPicker(tester);

    // Type a hex color: this applies live while the sheet is open.
    await tester.enterText(find.byType(TextField), 'FF0000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(
      (await DraftStore.load()).single.elements.single.color.toARGB32(),
      const Color(0xFFFF0000).toARGB32(),
      reason: 'live preview should apply while the sheet is open',
    );

    // Dismiss without pressing Done: tap the transparent barrier.
    await tester.tapAt(const Offset(50, 80));
    await tester.pumpAndSettle();

    expect(find.byType(ColorPickerSheet), findsNothing);
    expect(
      (await DraftStore.load()).single.elements.single.color.toARGB32(),
      const Color(0xFF111111).toARGB32(),
      reason: 'cancel must revert the live preview',
    );
  });

  testWidgets('color strip does not reappear after Done', (tester) async {
    await pumpdDraft(tester);
    await tester.tap(find.byKey(const ValueKey('element-shp1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Color'));
    await tester.pumpAndSettle();
    expect(find.byType(ColorSwatchStrip), findsOneWidget);

    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(ColorSwatchStrip), findsNothing);

    // Selecting again must NOT resurrect the strip from a stale flag.
    await tester.tap(find.byKey(const ValueKey('element-shp1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    expect(find.byType(ColorSwatchStrip), findsNothing);
  });

  testWidgets('Done after live preview is one undo step', (tester) async {
    await pumpdDraft(tester);
    await openPicker(tester);

    await tester.enterText(find.byType(TextField), 'FF0000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(ColorPickerSheet),
        matching: find.byTooltip('Done'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      (await DraftStore.load()).single.elements.single.color.toARGB32(),
      const Color(0xFFFF0000).toARGB32(),
    );

    // A single undo should go straight back to the original color.
    await tester.tap(find.byIcon(PhosphorIconsRegular.arrowCounterClockwise));
    await tester.pumpAndSettle();
    expect(
      (await DraftStore.load()).single.elements.single.color.toARGB32(),
      const Color(0xFF111111).toARGB32(),
      reason: 'undo after Done must restore the original color in one press',
    );
  });
}
