import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/editor/font_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('font picker searches, filters by category, and tracks recents', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final element = EditorElement(
      id: 't1',
      type: ElementType.text,
      text: 'Hello',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showFontPicker(
                context,
                element: element,
                updateElement: (e, fn) => fn(),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    // Filter by Serif and search for Lora.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Serif'));
    await tester.pumpAndSettle();
    expect(find.text('Playfair Display'), findsOneWidget);
    expect(find.text('Mukta'), findsNothing);

    await tester.enterText(find.byType(TextField), 'lora');
    await tester.pumpAndSettle();
    expect(find.text('Lora'), findsOneWidget);
    expect(find.text('Playfair Display'), findsNothing);

    await tester.tap(find.text('Lora'));
    await tester.pumpAndSettle();
    expect(element.fontFamily, 'Lora');

    // Reopen and verify Recent tab contains Lora.
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Recent'));
    await tester.pumpAndSettle();
    expect(find.text('Lora'), findsOneWidget);
    expect(find.text('Mukta'), findsNothing);
  });
}
