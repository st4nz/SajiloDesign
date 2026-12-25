import 'package:design_maker/widgets/edited_time_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('transitions smoothly when crossing minute and hour boundaries', (
    tester,
  ) async {
    final start = DateTime(2026, 12, 25, 10, 0, 0);
    var now = start;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditedTimeText(updatedAt: start, clock: () => now),
        ),
      ),
    );

    expect(find.text('Edited just now'), findsOneWidget);

    // Advance fake clock to 1 minute later; timer fires and starts switcher.
    now = start.add(const Duration(minutes: 1));
    await tester.pump(const Duration(minutes: 1));

    // Mid-transition both old and new labels are present during fade/slide.
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Edited just now'), findsOneWidget);
    expect(find.text('Edited 1m ago'), findsOneWidget);

    // Transition settles cleanly onto the new label.
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Edited just now'), findsNothing);
    expect(find.text('Edited 1m ago'), findsOneWidget);

    // Advance to the next minute boundary.
    now = start.add(const Duration(minutes: 2));
    await tester.pump(const Duration(minutes: 1));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Edited 2m ago'), findsOneWidget);
  });

  testWidgets('refreshes immediately when app resumes from background', (
    tester,
  ) async {
    final start = DateTime(2026, 12, 25, 10, 0, 0);
    var now = start;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditedTimeText(updatedAt: start, clock: () => now),
        ),
      ),
    );

    expect(find.text('Edited just now'), findsOneWidget);

    // Simulate sleeping for 15 minutes without ticking the timer.
    now = start.add(const Duration(minutes: 15));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Edited 15m ago'), findsOneWidget);
  });
}
