import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/library_screen.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:design_maker/services/user_templates_store.dart';
import 'package:design_maker/widgets/draft_options_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  setUp(() {
    JsonFileStore.memoryOverride = {};
  });

  tearDown(() {
    JsonFileStore.memoryOverride = null;
  });

  test('UserTemplatesStore saves, orders, instantiates independently, and deletes', () async {
    final source = Draft(
      id: 'draft_1',
      title: 'Dashain Greeting',
      category: 'Festivals',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 29),
      backgroundColor: const Color(0xFFF8F9FA),
      backgroundGradientEnd: const Color(0xFFE0E7FF),
      elements: [
        EditorElement(
          id: 'el_1',
          type: ElementType.text,
          x: 100,
          y: 200,
          width: 800,
          height: 120,
          text: 'Original',
        ),
      ],
    );

    final tpl1 = await UserTemplatesStore.saveFromDraft(
      source,
      id: 'ut_1',
      now: DateTime(2026, 12, 29, 10),
    );
    final tpl2 = await UserTemplatesStore.saveFromDraft(
      source,
      title: 'Tihar Poster',
      id: 'ut_2',
      now: DateTime(2026, 12, 29, 12),
    );

    final loaded = await UserTemplatesStore.loadAll();
    expect(loaded.map((t) => t.id).toList(), [tpl2.id, tpl1.id]);

    // Mutating the instantiated draft must not mutate the stored template.
    final copy = UserTemplatesStore.instantiateDraft(tpl1, id: 'new_draft');
    expect(copy.id, 'new_draft');
    expect(copy.backgroundGradientEnd, const Color(0xFFE0E7FF));
    copy.elements.first.text = 'Edited copy';

    final reloaded = await UserTemplatesStore.loadAll();
    final stored = reloaded.firstWhere((t) => t.id == tpl1.id);
    expect(stored.elements.first.text, 'Original');

    await UserTemplatesStore.delete(tpl1.id);
    final afterDelete = await UserTemplatesStore.loadAll();
    expect(afterDelete.map((t) => t.id).toList(), [tpl2.id]);
  });

  testWidgets('LibraryScreen shows My templates shelf and handles tap', (
    tester,
  ) async {
    Draft? usedTemplate;
    final tpl = Draft(
      id: 'ut_card',
      title: 'My Custom Card',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 29),
    );

    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: LibraryScreen(
              drafts: const [],
              userTemplates: [tpl],
              onUseUserTemplate: (t) => usedTemplate = t,
              onCreate: () {},
              onOpen: (_) {},
              onDelete: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My templates'), findsOneWidget);
    expect(find.text('My Custom Card'), findsOneWidget);

    await tester.tap(find.text('My Custom Card'));
    await tester.pumpAndSettle();
    expect(usedTemplate?.id, 'ut_card');
  });

  testWidgets('DraftOptionsSheet exposes Save as template action', (
    tester,
  ) async {
    var saved = false;
    final draft = Draft(
      id: 'd_save',
      title: 'Poster Draft',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 29),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDraftOptionsSheet(
                  context,
                  draft: draft,
                  onSaveAsTemplate: () => saved = true,
                ),
                child: const Text('Open Menu'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Save as template'), findsOneWidget);

    await tester.tap(find.text('Save as template'));
    await tester.pumpAndSettle();
    expect(saved, isTrue);
  });
}
