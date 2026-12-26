import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/text_sheet.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    JsonFileStore.memoryOverride = {};
  });

  Future<void> pumpCanvas(WidgetTester tester, String id) async {
    final draft = Draft(
      id: id,
      title: 'Text sheet test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 26),
      updatedAt: DateTime(2026, 12, 26),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('tapping Text opens popup with search, button, and styles', (
    tester,
  ) async {
    await pumpCanvas(tester, 'ts_open');

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();

    expect(find.byType(TextSheet), findsOneWidget);
    expect(find.text('Search fonts'), findsOneWidget);
    expect(find.text('Add a text box'), findsOneWidget);
    expect(find.text('Add a heading'), findsOneWidget);
    expect(find.text('Add a subheading'), findsOneWidget);
    expect(find.text('Add a little bit of body text'), findsOneWidget);
    expect(find.text('Double-tap to edit'), findsNothing);
  });

  testWidgets('Add a text box inserts default editable text', (tester) async {
    await pumpCanvas(tester, 'ts_box');

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();

    expect(find.byType(TextSheet), findsNothing);
    expect(find.text('Double-tap to edit'), findsOneWidget);
    final saved = (await DraftStore.load()).firstWhere((d) => d.id == 'ts_box');
    expect(saved.elements.single.text, 'Double-tap to edit');
  });

  testWidgets('default heading styles add descending text sizes', (
    tester,
  ) async {
    await pumpCanvas(tester, 'ts_styles');

    for (final label in [
      'Add a heading',
      'Add a subheading',
      'Add a little bit of body text',
    ]) {
      await tester.tap(find.text('Text'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Done'));
      await tester.pumpAndSettle();
    }

    final saved = (await DraftStore.load()).firstWhere(
      (d) => d.id == 'ts_styles',
    );
    expect(saved.elements, hasLength(3));
    final heading = saved.elements[0];
    final sub = saved.elements[1];
    final body = saved.elements[2];
    expect(heading.text, 'Add a heading');
    expect(sub.text, 'Add a subheading');
    expect(body.text, 'Add a little bit of body text');
    expect(heading.bold, isTrue);
    expect(sub.bold, isTrue);
    expect(body.bold, isFalse);
    expect(heading.fontSize, greaterThan(sub.fontSize));
    expect(sub.fontSize, greaterThan(body.fontSize));
  });

  testWidgets('searching fonts filters list and adds text in picked font', (
    tester,
  ) async {
    await pumpCanvas(tester, 'ts_font');

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(TextSheet),
        matching: find.byType(TextField),
      ),
      'lora',
    );
    await tester.pumpAndSettle();

    expect(find.text('Lora'), findsOneWidget);
    expect(find.text('Mukta'), findsNothing);
    expect(find.text('Add a heading'), findsNothing);

    await tester.tap(find.text('Lora'));
    await tester.pumpAndSettle();

    expect(find.byType(TextSheet), findsNothing);
    final saved = (await DraftStore.load()).firstWhere(
      (d) => d.id == 'ts_font',
    );
    expect(saved.elements.single.fontFamily, 'Lora');
    expect(saved.elements.single.text, 'Double-tap to edit');
  });
}
