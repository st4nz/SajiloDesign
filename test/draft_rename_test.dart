import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/library_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Library draft options sheet renames inline on keyboard submit', (
    tester,
  ) async {
    final draft = Draft(
      id: 'd1',
      title: 'News Template 1',
      width: 1080,
      height: 1350,
      createdAt: DateTime.now(),
    );
    String? renamed;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LibraryScreen(
            drafts: [draft],
            onCreate: () {},
            onOpen: (_) {},
            onDelete: (_) {},
            onRename: (_, title) => renamed = title,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Draft options'));
    await tester.pumpAndSettle();
    // Separate Rename list row is removed; pen icon sits inline next to title.
    expect(find.text('Rename'), findsNothing);
    expect(find.byTooltip('Rename'), findsOneWidget);

    await tester.tap(find.byTooltip('Rename'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    final field = find.byType(TextField).last;
    await tester.enterText(field, 'Election Banner');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(renamed, 'Election Banner');
    expect(find.text('Election Banner'), findsOneWidget);
  });

  testWidgets('Editor header title renames inline on keyboard submit', (
    tester,
  ) async {
    final draft = Draft(
      id: 'd2',
      title: 'News Template 1',
      width: 1080,
      height: 1350,
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(MaterialApp(home: CanvasScreen(draft: draft)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Rename design'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    await tester.enterText(find.byType(TextField), 'Breaking Update');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Breaking Update'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('Editor View options menu renames inline without version history', (
    tester,
  ) async {
    final draft = Draft(
      id: 'd3',
      title: 'Draft One',
      width: 1080,
      height: 1350,
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(MaterialApp(home: CanvasScreen(draft: draft)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('View options'));
    await tester.pumpAndSettle();
    expect(find.text('Version history'), findsNothing);

    await tester.tap(find.byTooltip('Rename design').last);
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);

    await tester.enterText(find.byType(TextField).last, 'Final Poster');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Final Poster'), findsNWidgets(2));
  });
}
