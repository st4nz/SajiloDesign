import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/library_screen.dart';
import 'package:design_maker/widgets/draft_options_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Library draft options sheet triggers rename dialog', (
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
            onRename: (d) async {
              renamed = await showRenameDraftDialog(
                tester.element(find.byType(LibraryScreen)),
                currentTitle: d.title,
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Draft options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rename'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(TextField),
      ),
      'Election Banner',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(renamed, 'Election Banner');
  });

  testWidgets('Editor header title opens rename dialog and updates title', (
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
    await tester.enterText(find.byType(TextField), 'Breaking Update');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Breaking Update'), findsOneWidget);
  });
}
