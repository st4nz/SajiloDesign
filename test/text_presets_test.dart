import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/editor/text_style_sheet.dart';
import 'package:design_maker/widgets/element_style_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('displayElementText formats bullet and numbered lists and skips blanks', () {
    final el = EditorElement(
      id: 't1',
      type: ElementType.text,
      text: 'One\n\nTwo\nThree',
      textListMode: 'bullet',
    );
    expect(displayElementText(el), '• One\n\n• Two\n• Three');

    el.textListMode = 'numbered';
    expect(displayElementText(el), '1. One\n\n2. Two\n3. Three');

    final copy = el.copy();
    expect(copy.textListMode, 'numbered');
  });

  testWidgets('TextStyleSheet applies effect presets and list toggle', (
    tester,
  ) async {
    final el = EditorElement(
      id: 't2',
      type: ElementType.text,
      text: 'Title\nSub',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextStyleSheet(
            element: el,
            onLiveUpdate: () {},
            onGestureStart: () {},
            onGestureEnd: () {},
            onToggle: (fn) => fn(),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Lift'));
    await tester.pumpAndSettle();
    expect(el.textShadow, isTrue);
    expect(el.shadowBlur, 16);

    await tester.tap(find.text('Outline'));
    await tester.pumpAndSettle();
    expect(el.textShadow, isFalse);
    expect(el.textStrokeWidth, 2.5);

    await tester.tap(find.text('• Bullet'));
    await tester.pumpAndSettle();
    expect(el.textListMode, 'bullet');

    await tester.tap(find.text('None').first);
    await tester.pumpAndSettle();
    expect(el.textShadow, isFalse);
    expect(el.textStrokeWidth, 0);
  });

  test('textCurve round-trips through JSON and clamps to -100..100', () {
    final el = EditorElement(
      id: 'curve1',
      type: ElementType.text,
      text: 'Curved',
      textCurve: 45,
    );
    expect(el.copy().textCurve, 45);
    final clamped = EditorElement.fromJson({...el.toJson(), 'textCurve': 250});
    expect(clamped.textCurve, 100);
  });
}
