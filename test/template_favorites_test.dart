import 'package:design_maker/data/catalog.dart';
import 'package:design_maker/screens/library_screen.dart';
import 'package:design_maker/screens/search_screen.dart';
import 'package:design_maker/services/template_favorites_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('TemplateFavoritesStore persists toggles across reloads', () async {
    final first = templates.first;
    expect(await TemplateFavoritesStore.load(), isEmpty);

    final added = await TemplateFavoritesStore.toggle({}, first.key);
    expect(added, {first.key});
    expect(await TemplateFavoritesStore.load(), {first.key});

    final removed = await TemplateFavoritesStore.toggle(added, first.key);
    expect(removed, isEmpty);
    expect(await TemplateFavoritesStore.load(), isEmpty);
  });

  testWidgets('SearchScreen heart toggles template favorite', (tester) async {
    TemplateItem? toggled;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchScreen(
            onUseTemplate: (_) {},
            onToggleFavoriteTemplate: (t) => toggled = t,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Save to favorites').first);
    await tester.pumpAndSettle();

    expect(toggled, isNotNull);
  });

  testWidgets(
    'LibraryScreen shows Saved templates even with no drafts and toggles off',
    (tester) async {
      final saved = templates.first;
      TemplateItem? toggled;
      TemplateItem? opened;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: LibraryScreen(
              drafts: const [],
              favoriteTemplateKeys: {saved.key},
              onCreate: () {},
              onOpen: (_) {},
              onDelete: (_) {},
              onUseTemplate: (t) => opened = t,
              onToggleFavoriteTemplate: (t) => toggled = t,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Saved templates'), findsOneWidget);
      expect(find.text(saved.name), findsOneWidget);

      await tester.tap(find.text(saved.name));
      expect(opened?.key, saved.key);

      await tester.tap(find.byTooltip('Remove from favorites'));
      expect(toggled?.key, saved.key);
    },
  );
}
