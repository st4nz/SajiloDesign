import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/editor/multi_align_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Tidy up aligns middle and distributes 3 horizontal items', (
    tester,
  ) async {
    final items = [
      EditorElement(
        id: 'a',
        type: ElementType.shape,
        x: 0,
        y: 10,
        width: 40,
        height: 40,
      ),
      EditorElement(
        id: 'b',
        type: ElementType.shape,
        x: 60,
        y: 50,
        width: 40,
        height: 40,
      ),
      EditorElement(
        id: 'c',
        type: ElementType.shape,
        x: 200,
        y: 30,
        width: 40,
        height: 40,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showMultiAlignSheet(
                context,
                elements: items,
                mutate: (fn) => fn(),
              ),
              child: const Text('Align'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Align'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tidy up'));
    await tester.pumpAndSettle();

    // Bounds: x=0..240 (w=240), y=10..90 (center dy=50). Total widths=120, gap=60.
    expect(items[0].x, closeTo(0, 0.01));
    expect(items[1].x, closeTo(100, 0.01));
    expect(items[2].x, closeTo(200, 0.01));
    expect(items[0].y, closeTo(30, 0.01));
    expect(items[1].y, closeTo(30, 0.01));
    expect(items[2].y, closeTo(30, 0.01));
  });
}
