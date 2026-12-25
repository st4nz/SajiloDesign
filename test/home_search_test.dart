import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/home_screen.dart';
import 'package:design_maker/screens/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Home search filters drafts and templates inline without navigating', (
    tester,
  ) async {
    var openedTemplates = false;
    final draft = Draft(
      id: 'd1',
      title: 'Cricket Match Poster',
      width: 1080,
      height: 1350,
      createdAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            drafts: [draft],
            onUseTemplate: (_) {},
            onOpenDraft: (_) {},
            onOpenDrafts: () {},
            onCreate: () {},
            onCreatePreset: (_) {},
            onOpenTemplates: () => openedTemplates = true,
            onOpenCategory: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('home_search_bar')),
        matching: find.byType(TextField),
      ),
      'cricket',
    );
    await tester.pumpAndSettle();

    expect(openedTemplates, isFalse);
    expect(find.text('Drafts'), findsOneWidget);
    expect(find.text('Cricket Match Poster'), findsOneWidget);
    expect(find.text('Templates'), findsOneWidget);
    expect(find.text('Start designing'), findsNothing);

    // Non-matching query shows clean empty state.
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('home_search_bar')),
        matching: find.byType(TextField),
      ),
      'zzzznonexistent',
    );
    await tester.pumpAndSettle();
    expect(find.text('No results for "zzzznonexistent".'), findsOneWidget);
  });

  testWidgets('SearchScreen shows ranked grid when searching', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: SearchScreen(onUseTemplate: (_) {})),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('templates_search_bar')),
        matching: find.byType(TextField),
      ),
      'lavender',
    );
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    expect(find.byTooltip('Template options'), findsOneWidget);
  });
}
