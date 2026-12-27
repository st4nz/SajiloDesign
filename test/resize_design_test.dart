import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/design_resizer.dart';
import 'package:design_maker/widgets/resize_design_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('resizeDraft rescales dimensions and reflows all pages cleanly', () {
    final fullBg = EditorElement(
      id: 'bg',
      type: ElementType.shape,
      x: 0,
      y: 0,
      width: 1000,
      height: 1000,
    );
    final centeredTitle = EditorElement(
      id: 'title',
      type: ElementType.text,
      x: 300,
      y: 450,
      width: 400,
      height: 100,
      fontSize: 40,
      strokeWidth: 4,
    );
    final page2 = CanvasPage(
      elements: [
        EditorElement(
          id: 'p2',
          type: ElementType.shape,
          x: 250,
          y: 250,
          width: 500,
          height: 500,
        ),
      ],
    );
    final draft = Draft(
      id: 'r1',
      title: 'Resize Test',
      width: 1000,
      height: 1000,
      createdAt: DateTime(2026, 12, 27),
      elements: [fullBg, centeredTitle],
      extraPages: [page2],
    );

    final out = resizeDraft(draft, newWidth: 1000, newHeight: 2000);
    expect(out.width, 1000);
    expect(out.height, 2000);

    // Full-bleed shape stretches to fill the new canvas.
    final nextBg = out.elements.firstWhere((e) => e.id == 'bg');
    expect(nextBg.width, 1000);
    expect(nextBg.height, 2000);

    // Centered title stays centered vertically at 1000 without distorting size.
    final nextTitle = out.elements.firstWhere((e) => e.id == 'title');
    expect(nextTitle.width, 400);
    expect(nextTitle.height, 100);
    expect(nextTitle.y + nextTitle.height / 2, closeTo(1000, 0.01));
    expect(nextTitle.fontSize, 40);

    // Extra pages reflow too.
    final p2 = out.extraPages.first.elements.single;
    expect(p2.width, 500);
    expect(p2.y + p2.height / 2, closeTo(1000, 0.01));
  });

  testWidgets('ResizeDesignSheet returns selected preset dimensions', (
    tester,
  ) async {
    ({int width, int height})? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await ResizeDesignSheet.show(
                  context,
                  currentWidth: 1080,
                  currentHeight: 1080,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Story / Reel'));
    await tester.pumpAndSettle();
    expect(result, (width: 1080, height: 1920));
  });
}
