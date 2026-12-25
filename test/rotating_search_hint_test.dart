import 'package:design_maker/data/catalog.dart';
import 'package:design_maker/widgets/rotating_search_hint.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('RotatingSearchHint cycles through hints and wraps around', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    const hints = ['Hint one', 'Hint two', 'Hint three'];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RotatingSearchHint(
            controller: controller,
            hints: hints,
            interval: const Duration(seconds: 3),
          ),
        ),
      ),
    );

    expect(find.text('Hint one'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Hint two'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Hint three'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Hint one'), findsOneWidget);
  });

  testWidgets('RotatingSearchHint hides while typing and resumes on clear', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    const hints = ['First tip', 'Second tip'];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RotatingSearchHint(
            controller: controller,
            hints: hints,
            interval: const Duration(seconds: 3),
          ),
        ),
      ),
    );

    expect(find.text('First tip'), findsOneWidget);

    controller.text = 'news';
    await tester.pumpAndSettle();
    expect(find.text('First tip'), findsNothing);
    expect(find.text('Second tip'), findsNothing);

    // Timer stays paused while text is present.
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('First tip'), findsNothing);
    expect(find.text('Second tip'), findsNothing);

    controller.clear();
    await tester.pumpAndSettle();
    expect(find.text('First tip'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Second tip'), findsOneWidget);
  });

  test('all template search hint examples match at least one template', () {
    const sampleQueries = [
      'red news',
      'maroon wedding',
      'samachar',
      'bihe',
      'portrait',
      'landscape',
      'A4',
      '1080x1350',
      'resume',
      'crimson news',
      'dark quote',
      'vivah',
      'wedding',
      'cricket',
      'fact check',
    ];
    for (final q in sampleQueries) {
      expect(
        searchTemplates(templates, q),
        isNotEmpty,
        reason: 'Expected hint query "$q" to match at least one template',
      );
    }
  });
}
