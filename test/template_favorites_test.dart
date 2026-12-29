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

  testWidgets(
    'SearchScreen hides template metadata and toggles favorite from more menu',
    (tester) async {
      final first = templates.firstWhere(
        (t) => t.category == templateCategories.first,
      );
      TemplateItem? toggled;
      TemplateItem? opened;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchScreen(
              onUseTemplate: (t) => opened = t,
              onToggleFavoriteTemplate: (t) => toggled = t,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(first.name), findsNothing);
      expect(find.text('${first.category} · ${first.sizeLabel}'), findsNothing);
      expect(find.byTooltip('Save to favorites'), findsNothing);

      final more = find.byTooltip('Template options').first;
      final gesture = await tester.startGesture(tester.getCenter(more));
      await tester.pump(const Duration(milliseconds: 120));
      final scales = tester.widgetList<AnimatedScale>(
        find.byType(AnimatedScale),
      );
      expect(scales.every((s) => s.scale == 1.0), isTrue);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text(first.name), findsOneWidget);
      expect(find.text('Customize this template'), findsOneWidget);
      expect(find.text('Preview template'), findsOneWidget);

      await tester.tap(find.text('Save to favorites'));
      await tester.pumpAndSettle();
      expect(toggled?.key, first.key);
      expect(opened, isNull);
      // Sheet stays open and updates label to "Saved to favorites".
      expect(find.text('Saved to favorites'), findsOneWidget);
      expect(find.text('Customize this template'), findsOneWidget);

      await tester.tap(find.text('Saved to favorites'));
      await tester.pumpAndSettle();
      expect(find.text('Save to favorites'), findsOneWidget);
    },
  );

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
      expect(find.text(saved.name), findsNothing);
      expect(
        find.text('${saved.category} · ${saved.sizeLabel}'),
        findsNothing,
      );

      await tester.tap(find.byTooltip('Template options'));
      await tester.pumpAndSettle();
      expect(find.text(saved.name), findsOneWidget);
      expect(find.text('Saved to favorites'), findsOneWidget);

      await tester.tap(find.text('Saved to favorites'));
      await tester.pumpAndSettle();
      expect(toggled?.key, saved.key);
      expect(find.text('Save to favorites'), findsOneWidget);

      await tester.tap(find.text('Customize this template'));
      await tester.pumpAndSettle();
      expect(opened?.key, saved.key);
    },
  );
}
