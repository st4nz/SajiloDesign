import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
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

  testWidgets('shape color change applies and keeps size', (tester) async {
    final draft = Draft(
      id: 'shape_color',
      title: 'Shape color',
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
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: CanvasScreen(key: const ValueKey('sc'), draft: draft),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Select the shape.
    await tester.tap(find.byKey(const ValueKey('element-shp1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();

    // Open the quick swatch strip from the contextual bar, then the full
    // picker from the strip's expand arrow (Canva flow).
    await tester.tap(find.byTooltip('Color'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More colors'));
    await tester.pumpAndSettle();

    // Type a hex color and confirm.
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

    final saved = (await DraftStore.load())
        .firstWhere((d) => d.id == 'shape_color')
        .elements
        .single;
    debugPrint(
      'color: ${saved.color} width: ${saved.width} '
      'height: ${saved.height} filled: ${saved.filled}',
    );
    expect(saved.color, const Color(0xFFFF0000));
    expect(saved.width, 300);
    expect(saved.height, 200);
  });
}
