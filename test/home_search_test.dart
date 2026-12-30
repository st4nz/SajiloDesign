import 'package:design_maker/data/catalog.dart';
import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/home_screen.dart';
import 'package:design_maker/screens/search_screen.dart';
import 'package:design_maker/services/recent_searches_store.dart';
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
    expect(find.text('Drafts'), findsWidgets);
    expect(find.text('Cricket Match Poster'), findsOneWidget);
    expect(find.text('Templates'), findsWidgets);
    expect(find.text('Favorites'), findsOneWidget);
    expect(find.text('Elements'), findsOneWidget);
    expect(find.text('Start designing'), findsNothing);

    // Filter pill narrows to Favorites only.
    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.text('Cricket Match Poster'), findsNothing);

    // Back to All, then non-matching query shows clean empty state.
    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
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

  test('RecentSearchesStore deduplicates, caps at 5, and clears', () async {
    for (final q in ['one', 'two', 'three', 'four', 'five', 'two', 'six']) {
      await RecentSearchesStore.record(q);
    }
    final items = await RecentSearchesStore.load();
    expect(items, ['six', 'two', 'five', 'four', 'three']);

    await RecentSearchesStore.clear();
    expect(await RecentSearchesStore.load(), isEmpty);
  });

  testWidgets('Home shows favorite results when Favorites pill is tapped', (
    tester,
  ) async {
    final fav = templates.firstWhere((t) => t.key == 'News::News Template 8');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HomeScreen(
            drafts: const [],
            favoriteTemplateKeys: {fav.key},
            onUseTemplate: (_) {},
            onOpenDraft: (_) {},
            onOpenDrafts: () {},
            onCreate: () {},
            onCreatePreset: (_) {},
            onOpenTemplates: () {},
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

    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Template options'), findsOneWidget);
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

    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.byTooltip('Template options'), findsOneWidget);
  });

  testWidgets('SearchScreen separates New Year and Tamu Lhosar under Festivals', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchScreen(
            selectedCategory: 'Festivals',
            onUseTemplate: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('New Year'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.text('Tamu Lhosar'), findsOneWidget);
  });
}
