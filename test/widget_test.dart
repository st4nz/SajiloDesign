import 'dart:typed_data';

import 'package:design_maker/data/catalog.dart';
import 'package:design_maker/main.dart';
import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/element_action_pill.dart';
import 'package:design_maker/screens/editor/element_view.dart';
import 'package:design_maker/screens/editor/bar_action_icons.dart';
import 'package:design_maker/screens/editor/editor_bottom_bar.dart';
import 'package:design_maker/services/canvas_exporter.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:design_maker/services/template_suggestions.dart';
import 'package:design_maker/widgets/download_complete_sheet.dart';
import 'package:design_maker/widgets/editor_slider.dart';
import 'package:design_maker/widgets/elements_sheet.dart';
import 'package:design_maker/widgets/template_preview.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Widget tests run in a fake-async zone where real file IO never
    // completes; keep the stores in memory.
    JsonFileStore.memoryOverride = {};
  });

  testWidgets('splash shows the wordmark before the app shell', (tester) async {
    await tester.pumpWidget(const DesignMakerApp());

    expect(find.text('सजिलो'), findsOneWidget);
    expect(find.text('Design.'), findsOneWidget);
    expect(find.text('Home'), findsNothing);

    await tester.pumpAndSettle();

    expect(find.text('सजिलो'), findsNothing);
    expect(find.text('Home'), findsAtLeastNWidgets(1));
  });

  testWidgets('bottom bar shows all five items with Create in the middle', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    for (final label in ['Home', 'Templates', 'Library', 'More']) {
      expect(
        find.descendant(
          of: find.byType(GlassTabBar),
          matching: find.text(label),
        ),
        findsAtLeastNWidgets(1),
        reason: label,
      );
    }
    expect(
      find.descendant(
        of: find.byType(GlassTabBar),
        matching: find.byIcon(TablerIcons.plus),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a tab switches the visible screen', (tester) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    await tester.tap(
      find
          .descendant(
            of: find.byType(GlassTabBar),
            matching: find.text('Library'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('No drafts yet'), findsOneWidget);

    await tester.tap(
      find
          .descendant(of: find.byType(GlassTabBar), matching: find.text('More'))
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Brand kit'), findsOneWidget);
    expect(find.text('My fonts'), findsOneWidget);
    expect(find.text('My uploads'), findsOneWidget);
    expect(find.text('Trash'), findsOneWidget);
    expect(find.text('Help & feedback'), findsOneWidget);
    expect(find.text('Privacy policy'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('About'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('About'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();
    expect(find.text('Check for updates'), findsOneWidget);
    Navigator.of(tester.element(find.text('Check for updates'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Start designing'), findsOneWidget);
  });

  testWidgets('Create (+) opens the Camera roll sheet', (tester) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(GlassTabBar),
        matching: find.byIcon(TablerIcons.plus),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Camera roll'), findsOneWidget);
    expect(find.text('Recents'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Camera roll'), findsNothing);
  });

  testWidgets('Start designing opens a blank draft and saves it to Library', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Instagram Post'));
    await tester.pumpAndSettle();
    expect(find.text('Blank design'), findsOneWidget);

    await tester.tap(find.text('Blank design'));
    await tester.pumpAndSettle();
    // Canvas editor header for the new draft: Undo/Redo stay hidden until edited.
    expect(find.byTooltip('Download'), findsOneWidget);
    expect(find.byTooltip('Export'), findsOneWidget);
    expect(find.byTooltip('View options'), findsOneWidget);
    expect(find.byTooltip('Undo'), findsNothing);
    expect(find.byTooltip('Redo'), findsNothing);

    await tester.tap(find.byIcon(TablerIcons.chevronLeft));
    await tester.pumpAndSettle();
    // Back lands on Library, where the saved draft is listed as Untitled Design.
    expect(find.text('Untitled Design'), findsOneWidget);
    expect(find.text('Edited just now'), findsOneWidget);
    expect(find.textContaining('1080 × 1080'), findsNothing);
  });

  testWidgets('Home and Templates show News templates and empty Sports state', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    expect(find.text('Start designing'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Templates you might like'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Templates you might like'), findsOneWidget);
    expect(find.text('News Template 1'), findsNothing);
    expect(find.byTooltip('Template options'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Browse template categories'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Browse template categories'), findsOneWidget);
    expect(find.text('News'), findsOneWidget);
    expect(find.text('Sports'), findsOneWidget);
    expect(find.text('Marriage Invitation'), findsOneWidget);
    final wedding1 = templates.firstWhere(
      (t) => t.key == 'Marriage Invitation::Marriage Invitation 1',
    );
    expect(wedding1.name, 'Cream & Maroon Wedding Card');
    expect(wedding1.category, 'Marriage Invitation');
    var w1Id = 0;
    final w1Elements = wedding1.buildElements!(
      wedding1.width.toDouble(),
      wedding1.height.toDouble(),
      () => 'w1_${w1Id++}',
    );
    expect(w1Elements.any((e) => e.text == 'लक्ष्मी'), isTrue);
    expect(w1Elements.any((e) => e.text == 'नबिन'), isTrue);
    expect(w1Elements.any((e) => e.text.contains('आकृति')), isFalse);
    expect(w1Elements.any((e) => e.text.contains('सौरभ')), isFalse);
    expect(w1Elements.any((e) => e.text.contains('अधिकारी')), isFalse);
    expect(w1Elements.any((e) => e.text.contains('दाहाल')), isFalse);
    expect(w1Elements.any((e) => e.text == 'जन्ती आगमन'), isTrue);
    expect(w1Elements.any((e) => e.text == 'जन्ती बिदाई'), isTrue);
    expect(w1Elements.any((e) => e.text == 'प्रीतिभोज'), isTrue);
    final wedding2 = templates.firstWhere(
      (t) => t.key == 'Marriage Invitation::Marriage Invitation 2',
    );
    expect(wedding2.name, 'Royal Maroon & Gold Wedding Card');
    expect(wedding2.category, 'Marriage Invitation');
    var w2Id = 0;
    final w2Elements = wedding2.buildElements!(
      wedding2.width.toDouble(),
      wedding2.height.toDouble(),
      () => 'w2_${w2Id++}',
    );
    expect(w2Elements.any((e) => e.text == 'नबिन'), isTrue);
    expect(w2Elements.any((e) => e.text == 'लक्ष्मी'), isTrue);
    expect(w2Elements.any((e) => e.text.contains('आकाश')), isFalse);
    expect(w2Elements.any((e) => e.text.contains('आयुशा')), isFalse);
    final wedding3 = templates.firstWhere(
      (t) => t.key == 'Marriage Invitation::Marriage Invitation 3',
    );
    expect(wedding3.name, 'Landscape Maroon Wedding Invite');
    expect(wedding3.category, 'Marriage Invitation');
    var w3Id = 0;
    final w3Elements = wedding3.buildElements!(
      wedding3.width.toDouble(),
      wedding3.height.toDouble(),
      () => 'w3_${w3Id++}',
    );
    expect(w3Elements.any((e) => e.text == 'नबिन'), isTrue);
    expect(w3Elements.any((e) => e.text == 'लक्ष्मी'), isTrue);
    expect(w3Elements.any((e) => e.text.contains('रमिता बिस्ट')), isFalse);
    await tester.scrollUntilVisible(
      find.text('Templates you might like'),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Templates you might like'), findsOneWidget);
    expect(find.text('News Template 1'), findsNothing);
    expect(find.byTooltip('Template options'), findsWidgets);

    await tester.tap(
      find
          .descendant(
            of: find.byType(GlassTabBar),
            matching: find.text('Templates'),
          )
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Browse categories'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('templates_search_bar')),
        matching: find.byIcon(TablerIcons.search),
      ),
      findsOneWidget,
    );
    final titleRect = tester.getRect(find.text('Templates').first);
    final searchRect = tester.getRect(
      find.byKey(const ValueKey('templates_search_bar')),
    );
    expect(titleRect.bottom, lessThan(searchRect.top));
    expect(find.text('News Template 1'), findsNothing);
    expect(find.text('News Template 2'), findsNothing);
    expect(find.byTooltip('Template options'), findsWidgets);
    expect(
      templates.any((t) => t.name == 'Dark Red Quote Card'),
      isTrue,
    );
    expect(
      templates.any((t) => t.name == 'Fake News Fact-Check Card'),
      isTrue,
    );
    final news6 = templates.firstWhere(
      (t) => t.key == 'News::News Template 6',
    );
    var news6Id = 0;
    final news6Elements = news6.buildElements!(
      news6.width.toDouble(),
      news6.height.toDouble(),
      () => 'n6_${news6Id++}',
    );
    expect(news6Elements.any((e) => e.text.contains('नेपाली')), isFalse);
    expect(news6Elements.any((e) => e.text.trim() == '>'), isFalse);
    expect(
      news6Elements.any(
        (e) => e.imagePath == 'asset:assets/templates/images/news/news_4_bg.webp',
      ),
      isTrue,
    );
    expect(news6Elements.any((e) => e.text.contains('रस्मिता')), isFalse);
    final news7 = templates.firstWhere(
      (t) => t.key == 'News::News Template 7',
    );
    var news7Id = 0;
    final news7Elements = news7.buildElements!(
      news7.width.toDouble(),
      news7.height.toDouble(),
      () => 'n7_${news7Id++}',
    );
    expect(
      news7Elements.any(
        (e) => e.imagePath == 'asset:assets/templates/images/news/news_1_bg.webp',
      ),
      isTrue,
    );
    expect(
      news7Elements.any((e) => e.text.toUpperCase().contains('NNQ')),
      isFalse,
    );
    expect(news7Elements.any((e) => e.text.trim() == '>'), isFalse);
    final news8 = templates.firstWhere(
      (t) => t.key == 'News::News Template 8',
    );
    expect(news8.category, 'News');
    var news8Id = 0;
    final news8Elements = news8.buildElements!(
      news8.width.toDouble(),
      news8.height.toDouble(),
      () => 'n8_${news8Id++}',
    );
    expect(news8Elements.any((e) => e.text == 'Brand Name'), isTrue);
    expect(news8Elements.any((e) => e.text.contains('RONB')), isFalse);
    expect(
      news8Elements.any(
        (e) => e.imagePath == 'asset:assets/templates/images/news/news_8_bg.webp',
      ),
      isTrue,
    );
    await tester.tap(find.text('Sports').last);
    await tester.pumpAndSettle();
    expect(find.text('No Sports templates yet.'), findsOneWidget);

    await tester.tap(find.text('News').last);
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Template options').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Customize this template'));
    await tester.pumpAndSettle();
    expect(find.textContaining('तपाईंको मुख्य समाचार'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CanvasScreen),
        matching: find.byType(Image),
      ),
      findsNWidgets(2),
    );

    final drafts = await DraftStore.load();
    expect(drafts, hasLength(1));
    expect(drafts.single.elements, hasLength(7));
    expect(drafts.single.elements.first.imagePath, startsWith('asset:'));
    expect(drafts.single.elements.map((e) => e.id).toSet(), hasLength(7));
  });

  testWidgets('editor elements assign unique IDs and persist across reopen', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Instagram Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blank design'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(CanvasScreen),
        matching: find.text('Text'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();
    // Leave selection mode so the tool row comes back.
    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CanvasScreen),
        matching: find.text('Text'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();
    expect(find.text('Double-tap to edit'), findsNWidgets(2));

    final drafts = await DraftStore.load();
    expect(drafts, hasLength(1));
    final ids = drafts.single.elements.map((e) => e.id).toList();
    expect(ids, hasLength(2));
    expect(ids.toSet(), hasLength(2));

    await tester.tap(find.byIcon(TablerIcons.chevronLeft));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DraftPreview).first);
    await tester.pumpAndSettle();
    expect(find.text('Double-tap to edit'), findsNWidgets(2));
  });

  testWidgets('one drag is one undo step', (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Instagram Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blank design'));
    await tester.pumpAndSettle();

    // Add one text element.
    await tester.tap(
      find.descendant(
        of: find.byType(CanvasScreen),
        matching: find.text('Text'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();

    final canvasText = find.descendant(
      of: find.byType(InteractiveViewer),
      matching: find.text('Double-tap to edit'),
    );
    expect(canvasText, findsOneWidget);
    final startX = (await DraftStore.load()).single.elements.single.x;

    // Close the inline bar if present and drag directly on the element center.
    await tester.drag(canvasText, const Offset(60, 40));
    await tester.pumpAndSettle();
    expect((await DraftStore.load()).single.elements.single.x, isNot(startX));

    // One drag must be exactly one history entry: first undo restores the
    // position, second undo removes the element entirely.
    await tester.tap(find.byIcon(TablerIcons.arrowBackUp));
    await tester.pumpAndSettle();
    expect((await DraftStore.load()).single.elements.single.x, startX);

    await tester.tap(find.byIcon(TablerIcons.arrowBackUp));
    await tester.pumpAndSettle();
    expect((await DraftStore.load()).single.elements, isEmpty);
  });

  testWidgets('double-tap edits text inline and undo restores it', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(412, 915));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Instagram Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blank design'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(CanvasScreen),
        matching: find.text('Text'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();

    final canvasText = find.descendant(
      of: find.byType(InteractiveViewer),
      matching: find.text('Double-tap to edit'),
    );
    await tester.tap(canvasText, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(canvasText, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Hello Nepal');
    await tester.pumpAndSettle();

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(
      (await DraftStore.load()).single.elements.single.text,
      'Hello Nepal',
    );

    // The whole inline session is one undo step.
    await tester.tap(find.byIcon(TablerIcons.arrowBackUp));
    await tester.pumpAndSettle();
    expect(
      (await DraftStore.load()).single.elements.single.text,
      'Double-tap to edit',
    );
  });

  testWidgets(
    'text font picker lists Devanagari fonts and persists selection',
    (tester) async {
      await tester.pumpWidget(const DesignMakerApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Instagram Post'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blank design'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(CanvasScreen),
          matching: find.text('Text'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a text box'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(EditorBottomBar),
          matching: find.byTooltip('Font'),
        ),
      );
      await tester.pumpAndSettle();
      // Tap the up arrow in the quick font strip to open the full picker.
      await tester.ensureVisible(find.byTooltip('More fonts'));
      await tester.tap(find.byTooltip('More fonts'));
      await tester.pumpAndSettle();
      final fontList = find.descendant(
        of: find.byType(ListView).last,
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.text('Noto Serif Devanagari'),
        60,
        scrollable: fontList,
      );
      expect(find.text('Noto Serif Devanagari'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Mukta'),
        -60,
        scrollable: fontList,
      );
      await tester.ensureVisible(find.text('Mukta'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mukta'));
      await tester.pumpAndSettle();

      final drafts = await DraftStore.load();
      expect(drafts.single.elements.single.fontFamily, 'Mukta');
    },
  );

  testWidgets(
    'editor export sheet shows format, size, and JPG quality controls',
    (tester) async {
      await tester.pumpWidget(const DesignMakerApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Instagram Post'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blank design'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Export'));
      await tester.pumpAndSettle();

      // Share sheet shows searchable social targets and bottom Download button.
      expect(find.text('Share'), findsOneWidget);
      expect(find.text('Facebook'), findsOneWidget);
      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('TikTok'), findsOneWidget);
      await tester.tap(find.text('Download'));
      await tester.pumpAndSettle();

      expect(find.text('Download'), findsNWidgets(2));
      expect(find.text('File type'), findsOneWidget);
      expect(find.text('Suggested'), findsOneWidget);
      expect(find.textContaining('1,080 × 1,350 px'), findsOneWidget);
      expect(find.text('Transparent background'), findsOneWidget);
      expect(find.text('Save download settings'), findsOneWidget);

      // Open File type picker and switch to JPG.
      await tester.tap(find.byKey(const ValueKey('export-file-type-dropdown')));
      await tester.pumpAndSettle();
      expect(find.text('Best for sharing'), findsOneWidget);
      await tester.tap(find.text('JPG'));
      await tester.pumpAndSettle();
      expect(find.text('Quality'), findsOneWidget);
      expect(find.text('Low'), findsOneWidget);
      expect(find.text('Medium'), findsOneWidget);
      expect(find.text('High'), findsOneWidget);

      // Switch to PDF and verify Digital/Print presets + Compress PDF.
      await tester.tap(find.byKey(const ValueKey('export-file-type-dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('PDF'));
      await tester.pumpAndSettle();
      expect(find.text('Presets'), findsOneWidget);
      expect(find.text('Digital'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);
      expect(find.text('Crop marks & bleed'), findsOneWidget);
      expect(find.text('Compress PDF'), findsOneWidget);
      expect(
        find.byIcon(TablerIcons.fileText),
        findsAtLeastNWidgets(1),
      );
      expect(find.text('Download PDF'), findsOneWidget);

      // Enabling Compress PDF switches to stronger compression (45%, max 1×).
      await tester.tap(find.text('Print'));
      await tester.pumpAndSettle();
      expect(find.text('2× · 95%'), findsOneWidget);
      await tester.ensureVisible(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).at(1));
      await tester.pumpAndSettle();
      expect(find.text('1× · 45%'), findsOneWidget);
    },
  );

  testWidgets('deleting a draft asks for confirmation before removing', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Instagram Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blank design'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(TablerIcons.chevronLeft));
    await tester.pumpAndSettle();
    expect(find.text('Untitled Design'), findsOneWidget);

    await tester.tap(find.byTooltip('Draft options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Delete draft?'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Untitled Design'), findsOneWidget);

    await tester.tap(find.byTooltip('Draft options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(find.text('No drafts yet'), findsOneWidget);
  });

  testWidgets('Home shows Continue designing and deep-links categories', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pumpAndSettle();

    // Create a draft so Home shows the Continue Designing strip.
    await tester.tap(find.text('Instagram Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Blank design'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerIcons.chevronLeft));
    await tester.pumpAndSettle();

    // Switch back to Home and confirm dynamic sections update.
    await tester.tap(
      find
          .descendant(of: find.byType(GlassTabBar), matching: find.text('Home'))
          .first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Continue Designing'), findsOneWidget);
    expect(find.textContaining('Edited '), findsNothing);
    expect(find.byTooltip('Draft options'), findsOneWidget);
    final previewSize = tester.getSize(find.byType(DraftPreview).first);
    expect(previewSize.height, closeTo(196, 2));
    expect(previewSize.width, closeTo(196 * (1080 / 1350), 2));
    await tester.tap(find.byTooltip('Draft options'));
    await tester.pumpAndSettle();
    expect(find.text('Download'), findsOneWidget);
    expect(find.text('Make a copy'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    Navigator.of(tester.element(find.text('Download'))).pop();
    await tester.pumpAndSettle();
    expect(
      find.textContaining('What are you designing today?', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Start designing'), findsOneWidget);
    final expectedReason = TemplateSuggestions.activeFestivals(
      DateTime.now(),
    ).isNotEmpty
        ? TemplateSuggestions.reason(const [])
        : 'Matched to your 1080 × 1350 canvas';
    await tester.scrollUntilVisible(
      find.text(expectedReason),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text(expectedReason), findsOneWidget);

    // Tapping Sports under Browse template categories opens Templates pre-filtered.
    await tester.scrollUntilVisible(
      find.text('Sports'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Sports'));
    await tester.pumpAndSettle();
    expect(find.text('No Sports templates yet.'), findsOneWidget);
  });

  testWidgets(
    'deleting an element shows Undo snackbar without Scaffold error',
    (tester) async {
      final draft = Draft(
        id: 'snack_test',
        title: 'Snack test',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a text box'));
      await tester.pumpAndSettle();
      expect(find.text('Double-tap to edit'), findsOneWidget);

      await tester.tap(find.byIcon(TablerIcons.trash).first);
      await tester.pumpAndSettle();
      expect(find.text('Element deleted'), findsNothing);
      expect(find.text('Double-tap to edit'), findsNothing);

      // Undo still works from the toolbar.
      await tester.tap(find.byIcon(TablerIcons.arrowBackUp));
      await tester.pumpAndSettle();
      expect(find.text('Double-tap to edit'), findsOneWidget);
    },
  );

  testWidgets('DesignPreview applies element rotation and opacity', (
    tester,
  ) async {
    final el = EditorElement(
      id: 'rot_op',
      type: ElementType.shape,
      shape: ShapeType.rectangle,
      x: 100,
      y: 100,
      width: 200,
      height: 200,
      rotation: 0.5,
      opacity: 0.4,
      color: const Color(0xFFD62828),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 200,
          height: 200,
          child: DesignPreview(
            width: 1000,
            height: 1000,
            backgroundColor: Colors.white,
            elements: [el],
          ),
        ),
      ),
    );

    final opacity = tester.widget<Opacity>(find.byType(Opacity));
    expect(opacity.opacity, closeTo(0.4, 1e-4));
    final transform = tester.widget<Transform>(find.byType(Transform));
    expect(transform.transform.storage[1], isNot(0));
  });

  testWidgets('DraftPreview paints gradient and photo backgrounds', (
    tester,
  ) async {
    Draft draftWith({Color? gradient, String? imagePath}) => Draft(
      id: 'preview_bg',
      title: 'Preview bg',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
      backgroundColor: const Color(0xFFFFFFFF),
      backgroundGradientEnd: gradient,
      backgroundImagePath: imagePath,
    );

    BoxDecoration previewDecoration() {
      final container = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(DraftPreview),
              matching: find.byType(Container),
            )
            .first,
      );
      return container.decoration! as BoxDecoration;
    }

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 200,
          height: 200,
          child: DraftPreview(
            draft: draftWith(gradient: const Color(0xFF000000)),
          ),
        ),
      ),
    );
    final gradientDecoration = previewDecoration();
    expect(gradientDecoration.gradient, isA<LinearGradient>());
    expect(
      (gradientDecoration.gradient! as LinearGradient).colors,
      [const Color(0xFFFFFFFF), const Color(0xFF000000)],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 200,
          height: 200,
          child: DraftPreview(
            draft: draftWith(imagePath: '/tmp/preview_bg.png'),
          ),
        ),
      ),
    );
    final imageDecoration = previewDecoration();
    expect(imageDecoration.image, isNotNull);
    final rawProvider = imageDecoration.image!.image;
    final fileProvider = rawProvider is ResizeImage
        ? rawProvider.imageProvider as FileImage
        : rawProvider as FileImage;
    expect(fileProvider.file.path, '/tmp/preview_bg.png');
  });

  testWidgets('deleting a text layer while inline editing does not crash', (
    tester,
  ) async {
    final draft = Draft(
      id: 'edit_del',
      title: 'Edit delete test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();

    // Added text box starts selected; one tap opens inline editing immediately.
    await tester.tap(find.text('Double-tap to edit'));
    await tester.pumpAndSettle();

    // While editing inline: contextual bar, floating pill (Delete), and
    // resize/rotate handles are hidden, and existing text is selected all.
    expect(find.byType(EditorBottomBar), findsNothing);
    expect(find.byType(ElementActionPill), findsNothing);
    expect(find.byKey(const ValueKey('page-indicator-slot')), findsNothing);
    expect(find.byIcon(TablerIcons.trash), findsNothing);
    expect(find.byKey(const ValueKey('element-resize-topLeft')), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(
      field.controller?.selection,
      const TextSelection(baseOffset: 0, extentOffset: 18),
    );

    // Unfocusing ends inline editing and brings the controls back cleanly.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byType(EditorBottomBar), findsOneWidget);
    expect(find.byType(ElementActionPill), findsOneWidget);
    await tester.tap(find.byIcon(TablerIcons.trash).first);
    await tester.pumpAndSettle();
    expect(find.text('Element deleted'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  Future<void> pumpEditor(WidgetTester tester, String draftId) async {
    final draft = Draft(
      id: draftId,
      title: 'Gesture test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: CanvasScreen(key: ValueKey(draftId), draft: draft),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();
  }

  testWidgets('all four corner handles resize and show the size readout', (
    tester,
  ) async {
    Future<Draft> storedDraft(String id) async {
      for (var i = 0; i < 20; i++) {
        final match = (await DraftStore.load()).where((d) => d.id == id);
        if (match.isNotEmpty) return match.first;
        await tester.pump(const Duration(milliseconds: 10));
      }
      throw StateError('draft $id was never stored');
    }

    const corners = {
      'topLeft': Offset(-8, -8),
      'topRight': Offset(8, -8),
      'bottomLeft': Offset(-8, 8),
      'bottomRight': Offset(8, 8),
    };

    for (final corner in corners.entries) {
      final draftId = 'corner_${corner.key}';
      await pumpEditor(tester, draftId);
      final start = (await storedDraft(draftId)).elements.single;

      final center =
          tester.getCenter(
            find.byKey(ValueKey('element-resize-${corner.key}')),
          ) +
          corner.value;
      if (corner.key == 'bottomRight') {
        final rotateHandle = find.byKey(const ValueKey('element-rotate-handle'));
        final topCenter = tester.getCenter(
          find.byKey(const ValueKey('element-resize-topCenter')),
        );
        expect(tester.getCenter(rotateHandle).dy, greaterThan(topCenter.dy));
        final rotateIcon = tester.widget<Icon>(
          find.descendant(
            of: find.byKey(const ValueKey('element-rotate-dot')),
            matching: find.byType(Icon),
          ),
        );
        expect(rotateIcon.color, Colors.black);
        final rotateBorder =
            tester
                    .widget<Container>(
                      find.byKey(const ValueKey('element-rotate-dot')),
                    )
                    .decoration
                as BoxDecoration;
        expect(rotateBorder.border?.top.color, Colors.black);
      }
      final gesture = await tester.startGesture(center);
      // Flutter resets the drag baseline when the recognizer wins the arena,
      // so cross the pan slop first, then apply the real resize.
      await gesture.moveBy(const Offset(40, 40));
      await gesture.moveBy(const Offset(12, 12));
      await tester.pump();
      expect(find.textContaining('h: '), findsOneWidget);
      expect(find.textContaining('w: '), findsOneWidget);
      expect(
        find.byKey(const ValueKey('element-resize-dot-topLeft')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('element-resize-dot-topCenter')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('element-rotate-dot')),
        findsNothing,
      );
      expect(find.byType(ElementActionPill), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('element-resize-dot-topLeft')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('element-rotate-dot')),
        findsOneWidget,
      );
      expect(find.byType(ElementActionPill), findsOneWidget);

      final end = (await storedDraft(draftId)).elements.single;
      final growsW = corner.key.endsWith('Right');
      final growsH = corner.key.startsWith('bottom');
      expect(
        end.width,
        growsW ? greaterThan(start.width) : lessThan(start.width),
        reason: corner.key,
      );
      expect(
        end.height,
        growsH ? greaterThan(start.height) : lessThan(start.height),
        reason: corner.key,
      );
      expect(
        end.x,
        corner.key.endsWith('Left') ? greaterThan(start.x) : start.x,
        reason: corner.key,
      );
      expect(
        end.y,
        corner.key.startsWith('top') ? greaterThan(start.y) : start.y,
        reason: corner.key,
      );
      if (corner.key == 'bottomRight') {
        expect(end.fontSize, greaterThan(start.fontSize));
      } else if (corner.key == 'topLeft') {
        expect(end.fontSize, lessThan(start.fontSize));
      }
    }
  });

  testWidgets('edge handles resize one dimension and fields apply exactly', (
    tester,
  ) async {
    const draftId = 'edge_resize';
    await pumpEditor(tester, draftId);
    final start = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .single;

    final center =
        tester.getCenter(
          find.byKey(const ValueKey('element-resize-topCenter')),
        ) +
        const Offset(0, 8);
    final gesture = await tester.startGesture(center);
    await gesture.moveBy(const Offset(40, 40));
    await gesture.moveBy(const Offset(12, 12));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final resized = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .single;
    expect(resized.width, start.width);
    expect(resized.height, lessThan(start.height));
    expect(resized.y, greaterThan(start.y));
    expect(resized.fontSize, start.fontSize);

    final posBtn = find.descendant(
      of: find.byType(EditorBottomBar),
      matching: find.byTooltip('Position'),
    );
    await tester.ensureVisible(posBtn);
    await tester.tap(posBtn);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-2')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-2')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pos-width')));
    await tester.enterText(find.byKey(const ValueKey('pos-width')), '321');
    await tester.ensureVisible(find.byKey(const ValueKey('pos-height')));
    await tester.enterText(find.byKey(const ValueKey('pos-height')), '123');
    Navigator.of(tester.element(find.byKey(const ValueKey('pos-tab-2')))).pop();
    await tester.pumpAndSettle();

    final applied = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .single;
    expect(applied.width, 321);
    expect(applied.height, 123);

    // Rotate is an Advanced field now; 90° sets a quarter turn.
    await tester.ensureVisible(posBtn);
    await tester.tap(posBtn);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-2')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-2')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pos-rotate')));
    await tester.enterText(find.byKey(const ValueKey('pos-rotate')), '90');
    Navigator.of(tester.element(find.byKey(const ValueKey('pos-tab-2')))).pop();
    await tester.pumpAndSettle();
    final rotated = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .single;
    expect(rotated.rotation, closeTo(3.141592653589793 / 2, 0.01));

    // Resize the 90°-rotated right handle downward (along its local +X axis).
    await tester.ensureVisible(posBtn);
    await tester.tap(posBtn);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pos-tab-2')));
    await tester.tap(find.byKey(const ValueKey('pos-tab-2')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('pos-height')));
    await tester.enterText(find.byKey(const ValueKey('pos-height')), '240');
    Navigator.of(tester.element(find.byKey(const ValueKey('pos-tab-2')))).pop();
    await tester.pumpAndSettle();
    final beforeRotStretch = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .single;

    final rightHandle = find.byKey(const ValueKey('element-resize-centerRight'));
    final rotGesture = await tester.startGesture(tester.getCenter(rightHandle));
    await rotGesture.moveBy(const Offset(0, 40));
    await rotGesture.moveBy(const Offset(0, 40));
    await tester.pump();
    await rotGesture.up();
    await tester.pumpAndSettle();
    final stretchedRotated = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .single;
    expect(stretchedRotated.width, greaterThan(beforeRotStretch.width));
    expect(stretchedRotated.height, closeTo(beforeRotStretch.height, 0.5));
  });

  testWidgets('min-size clamp pins opposite edge without drifting', (
    tester,
  ) async {
    final draft = Draft(
      id: 'clamp_pin',
      title: 'Clamp test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 28),
      updatedAt: DateTime(2026, 12, 28),
      elements: [
        EditorElement(
          id: 'box1',
          type: ElementType.shape,
          shape: ShapeType.rectangle,
          x: 300,
          y: 300,
          width: 240,
          height: 240,
        ),
      ],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('element-boundary-box1')));
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    final leftHandle = find.byKey(const ValueKey('element-resize-centerLeft'));
    final gesture = await tester.startGesture(tester.getCenter(leftHandle));
    await gesture.moveBy(const Offset(40, 0));
    await gesture.moveBy(const Offset(300, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final box = draft.elements.single;
    expect(box.width, 20.0);
    expect(box.x + box.width, closeTo(540.0, 0.5));
  });

  testWidgets('long-press multi-selects, groups, and moves together', (
    tester,
  ) async {
    const draftId = 'multi_select';
    await pumpEditor(tester, draftId);
    // Leave selection mode so the tool row comes back.
    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();

    final texts = find.text('Double-tap to edit');
    expect(texts, findsNWidgets(2));
    // Separate the two overlapping elements (far enough that the floating
    // pill above the selected one clears the other).
    await tester.drag(texts.last, const Offset(140, 100), warnIfMissed: false);
    await tester.pumpAndSettle();

    final ids = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .map((e) => e.id)
        .toList();
    expect(ids, hasLength(2));

    await tester.tap(find.byKey(ValueKey('element-${ids[0]}')));
    await tester.pump();
    await tester.longPress(find.byKey(ValueKey('element-${ids[1]}')));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Group'), findsOneWidget);

    await tester.tap(find.byTooltip('Group'));
    await tester.pumpAndSettle();
    final grouped = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements;
    expect(grouped.first.groupId, isNotNull);
    expect(grouped.first.groupId, grouped.last.groupId);

    final before = {for (final e in grouped) e.id: (e.x, e.y)};
    await tester.drag(
      find.byKey(ValueKey('element-${ids[0]}')),
      const Offset(40, 30),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    final after = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements;
    final dx = after.first.x - before[after.first.id]!.$1;
    final dy = after.first.y - before[after.first.id]!.$2;
    expect(dx, isNot(0));
    for (final e in after) {
      expect(e.x - before[e.id]!.$1, closeTo(dx, 0.01));
      expect(e.y - before[e.id]!.$2, closeTo(dy, 0.01));
    }

    await tester.tap(find.byTooltip('Ungroup'));
    await tester.pumpAndSettle();
    expect(
      (await DraftStore.load())
          .firstWhere((d) => d.id == draftId)
          .elements
          .every((e) => e.groupId == null),
      isTrue,
    );
  });

  testWidgets('crop mode pans and zooms an image inside its frame', (
    tester,
  ) async {
    const draftId = 'crop_test';
    final draft = Draft(
      id: draftId,
      title: 'Crop test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
      elements: [
        EditorElement(
          id: 'img1',
          type: ElementType.image,
          x: 100,
          y: 100,
          width: 500,
          height: 400,
          imageZoom: 2,
        ),
      ],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: CanvasScreen(key: const ValueKey(draftId), draft: draft),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final element = find.byKey(const ValueKey('element-img1'));
    await tester.tap(element);
    // A tap is only resolved once the double-tap window closes.
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(EditorBottomBar),
        matching: find.byTooltip('Crop'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Crop · drag to move'), findsOneWidget);

    final gesture = await tester.startGesture(tester.getCenter(element));
    await gesture.moveBy(const Offset(40, 30));
    await gesture.moveBy(const Offset(40, 30));
    await gesture.up();
    await tester.pumpAndSettle();

    final saved = (await DraftStore.load())
        .firstWhere((d) => d.id == draftId)
        .elements
        .single;
    expect(saved.imageOffsetX, lessThan(0));
    expect(saved.imageOffsetY, lessThan(0));
    expect(saved.imageZoom, 2);
  });

  testWidgets('pinch zooms and rotates the selected element', (tester) async {
    await pumpEditor(tester, 'pinch_zoom');
    final before = (await DraftStore.load()).single.elements.single;

    final rect = tester.getRect(find.text('Double-tap to edit'));
    final g1 = await tester.startGesture(rect.center - const Offset(15, 0));
    final g2 = await tester.startGesture(rect.center + const Offset(15, 0));
    // Cross the slop so the scale recognizer wins, then pinch out.
    await g1.moveBy(const Offset(-5, 0));
    await g2.moveBy(const Offset(5, 0));
    await g1.moveBy(const Offset(-30, -10));
    await g2.moveBy(const Offset(30, 10));
    await tester.pump();
    expect(find.textContaining('h: '), findsOneWidget);
    await g1.up();
    await g2.up();
    await tester.pumpAndSettle();

    final after = (await DraftStore.load()).single.elements.single;
    expect(after.width, greaterThan(before.width));
    expect(after.height, greaterThan(before.height));
    expect(after.rotation, isNot(closeTo(before.rotation, 0.01)));
  });

  testWidgets('color picker sets a custom background and gradient', (
    tester,
  ) async {
    const draftId = 'bg_pick';
    final draft = Draft(
      id: draftId,
      title: 'BG pick',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: CanvasScreen(key: const ValueKey(draftId), draft: draft),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final artboardRect = tester.getRect(
      find.byKey(const ValueKey('artboard-frame')),
    );
    await tester.tapAt(artboardRect.center);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Color'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More colors'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '#112233');
    await tester.pump();
    await tester.ensureVisible(find.text('Gradient'));
    await tester.tap(find.text('Gradient'));
    await tester.pump();
    await tester.ensureVisible(find.byTooltip('End'));
    await tester.tap(find.byTooltip('End'));
    await tester.pump();
    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), '#445566');
    await tester.pump();
    // The selection bar's Done circle sits behind the modal sheet, so target
    // the sheet's own Done button (the last match).
    await tester.ensureVisible(find.byTooltip('Done').last);
    await tester.tap(find.byTooltip('Done').last);
    await tester.pumpAndSettle();

    final saved = (await DraftStore.load()).firstWhere((d) => d.id == draftId);
    expect(
      saved.backgroundColor.toARGB32(),
      const Color(0xFF112233).toARGB32(),
    );
    expect(
      saved.backgroundGradientEnd?.toARGB32(),
      const Color(0xFF445566).toARGB32(),
    );
  });

  testWidgets('selection more sheet and transparency sheet render sliders', (
    tester,
  ) async {
    final draft = Draft(
      id: 'more_sheet',
      title: 'More sheet',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();

    // The pill's more button opens the full contextual controls.
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    expect(find.byIcon(TablerIcons.trash), findsAtLeastNWidgets(1));
    expect(find.text('Delete'), findsOneWidget);
    expect(find.text('Duplicate'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Dismiss by tapping the scrim above the fitted sheet.
    await tester.tapAt(const Offset(50, 80));
    await tester.pumpAndSettle();

    // Transparency opens its own slider sheet.
    await tester.ensureVisible(find.byTooltip('Transparency'));
    await tester.tap(find.byTooltip('Transparency'));
    await tester.pumpAndSettle();
    expect(find.text('Transparency'), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('transparency sheet has a 0-100 scale with steppers', (
    tester,
  ) async {
    final draft = Draft(
      id: 'transparency_scale',
      title: 'Transparency scale',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a text box'));
    await tester.pumpAndSettle();
    expect(find.byType(TransparencyGlyph), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Transparency'));
    await tester.tap(find.byTooltip('Transparency'));
    await tester.pumpAndSettle();

    // Opaque element starts at 0% transparency.
    expect(find.text('0%'), findsOneWidget);
    final sliderFinder = find.byKey(const ValueKey('transparency-slider'));
    final slider = tester.widget<SajiloSlider>(sliderFinder);
    expect(slider.min, 0);
    expect(slider.max, 100);

    // Plus steps toward transparent one percent at a time, minus back.
    await tester.tap(find.byTooltip('More transparent'));
    await tester.pumpAndSettle();
    expect(find.text('1%'), findsOneWidget);
    await tester.tap(find.byTooltip('More transparent'));
    await tester.pumpAndSettle();
    expect(find.text('2%'), findsOneWidget);
    await tester.tap(find.byTooltip('Less transparent'));
    await tester.pumpAndSettle();
    expect(find.text('1%'), findsOneWidget);

    // Dragging to the far right makes the element fully transparent.
    await tester.drag(sliderFinder, const Offset(400, 0));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsOneWidget);
    expect(find.byIcon(TablerIcons.plus), findsOneWidget);
    expect(tester.takeException(), isNull);

    final saved = (await DraftStore.load()).single;
    expect(saved.elements.single.opacity, 0);
  });

  testWidgets('Elements opens inline while the bottom toolbar stays visible', (
    tester,
  ) async {
    final draft = Draft(
      id: 'elements_inline',
      title: 'Elements inline',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    final closedRect = tester.getRect(
      find.byKey(const ValueKey('artboard-frame')),
    );

    await tester.tap(find.text('Elements'));
    await tester.pumpAndSettle();

    expect(find.byType(ElementsSheet), findsOneWidget);
    expect(find.byType(EditorBottomBar), findsOneWidget);
    expect(find.text('Browse categories'), findsOneWidget);

    // Canva-style: the full artboard fits above the open sheet.
    final openRect = tester.getRect(
      find.byKey(const ValueKey('artboard-frame')),
    );
    final sheetTop = tester.getRect(find.byKey(const Key('elements_drag_handle'))).top;
    expect(openRect.height, lessThan(closedRect.height));
    expect(openRect.bottom, lessThanOrEqualTo(sheetTop));

    // Tapping the Elements tool again closes the panel and restores the canvas.
    await tester.tap(find.text('Elements'));
    await tester.pumpAndSettle();
    expect(find.byType(ElementsSheet), findsNothing);
    expect(find.byType(EditorBottomBar), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const ValueKey('artboard-frame'))),
      closedRect,
    );
  });

  testWidgets(
    'Elements sheet fits portrait canvas above sheet and restores on tool switch',
    (tester) async {
      final draft = Draft(
        id: 'elements_portrait_fit',
        title: 'Portrait fit',
        width: 1080,
        height: 1920,
        createdAt: DateTime(2026, 12, 25),
        updatedAt: DateTime(2026, 12, 25),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      final closedRect = tester.getRect(
        find.byKey(const ValueKey('artboard-frame')),
      );

      await tester.tap(find.text('Elements'));
      await tester.pumpAndSettle();

      final openRect = tester.getRect(
        find.byKey(const ValueKey('artboard-frame')),
      );
      final sheetTop = tester
          .getRect(find.byKey(const Key('elements_drag_handle')))
          .top;
      expect(openRect.height, lessThan(closedRect.height));
      expect(openRect.bottom, lessThanOrEqualTo(sheetTop));

      // Dragging the sheet upward slides over the canvas without shrinking it.
      await tester.drag(
        find.byKey(const Key('elements_drag_handle')),
        const Offset(0, -180),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const ValueKey('artboard-frame'))).height,
        closeTo(openRect.height, 0.5),
      );

      // Switching directly to another tool restores the full canvas size
      // after the Text popup completes its insert.
      await tester.tap(find.text('Text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add a text box'));
      await tester.pumpAndSettle();
      // Text selects the new element (which slightly changes bottom bar height),
      // so compare artboard height to confirm the sheet inset fully cleared.
      expect(
        tester.getRect(find.byKey(const ValueKey('artboard-frame'))).height,
        closeTo(closedRect.height, 0.5),
      );
    },
  );

  testWidgets(
    'modal editor sheets shrink canvas above sheet and restore on dismiss',
    (tester) async {
      final draft = Draft(
        id: 'modal_canvas_fit',
        title: 'Modal fit',
        width: 1080,
        height: 1920,
        createdAt: DateTime(2026, 12, 25),
        updatedAt: DateTime(2026, 12, 25),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      final closedRect = tester.getRect(
        find.byKey(const ValueKey('artboard-frame')),
      );

      // Open Layers (modal bottom sheet with transparent barrier).
      await tester.tap(find.text('Layers'));
      await tester.pumpAndSettle();
      final openRect = tester.getRect(
        find.byKey(const ValueKey('artboard-frame')),
      );
      expect(openRect.height, lessThan(closedRect.height));
      expect(openRect.bottom, lessThan(closedRect.bottom));

      // Dismiss modal sheet via barrier tap and confirm canvas restores.
      await tester.tapAt(const Offset(20, 120));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byKey(const ValueKey('artboard-frame'))),
        closedRect,
      );
    },
  );

  testWidgets(
    'adding from the inline Elements panel closes the sheet and shows the selection bar',
    (tester) async {
      final draft = Draft(
        id: 'elements_add',
        title: 'Elements add',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Elements'));
      await tester.pumpAndSettle();

      // Adding a shape selects it: the Elements panel must close so the
      // canvas and its contextual selection bar are visible.
      await tester.enterText(find.byType(EditableText), 'star');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Shapes').first);
      await tester.pumpAndSettle();
      final star = find.text('Star').first;
      await tester.ensureVisible(star);
      await tester.pumpAndSettle();
      await tester.tap(star);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ElementsSheet), findsNothing);
      expect(find.byType(ElementActionPill), findsOneWidget);
      expect(find.text('Color'), findsWidgets);
      expect(find.text('Elements'), findsNothing);
    },
  );

  testWidgets('undo restores a layer visibility toggle', (tester) async {
    const draftId = 'undo_visibility';
    await pumpEditor(tester, draftId);

    final layersBtn = find.byTooltip('Layers');
    await tester.ensureVisible(layersBtn);
    await tester.tap(layersBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerIcons.eye));
    await tester.pumpAndSettle();
    // Close the layers sheet, then undo the toggle.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(TablerIcons.arrowBackUp));
    await tester.pumpAndSettle();

    for (var i = 0; i < 20; i++) {
      final match = (await DraftStore.load()).where((d) => d.id == draftId);
      if (match.isNotEmpty && match.first.elements.single.visible) return;
      await tester.pump(const Duration(milliseconds: 10));
    }
    final stored = (await DraftStore.load()).firstWhere((d) => d.id == draftId);
    expect(
      stored.elements.single.visible,
      isTrue,
      reason: 'undo must restore the layer visibility',
    );
  });

  testWidgets('uploads sheet offers search, upload, and the uploads list', (
    tester,
  ) async {
    final draft = Draft(
      id: 'uploads_sheet',
      title: 'Uploads draft',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
      updatedAt: DateTime(2026, 12, 20),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Uploads'));
    await tester.pumpAndSettle();

    expect(find.text('Search uploads…'), findsOneWidget);
    expect(find.text('Upload files'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('No uploads yet'),
      60,
      scrollable: find
          .descendant(
            of: find.byType(ListView).last,
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('No uploads yet'), findsOneWidget);
  });

  testWidgets(
    'element drags smoothly past guides and outside the artboard frame',
    (tester) async {
      final el = EditorElement(
        id: 'el_bleed',
        type: ElementType.shape,
        x: 0,
        y: 400,
        width: 240,
        height: 240,
        color: const Color(0xFFD62828),
      );
      final draft = Draft(
        id: 'bleed_draft',
        title: 'Bleed draft',
        width: 1080,
        height: 1080,
        elements: [el],
        createdAt: DateTime(2026, 12, 24),
        updatedAt: DateTime(2026, 12, 24),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      final artboardRect = tester.getRect(
        find.byKey(const ValueKey('artboard-frame')),
      );
      final elFinder = find.byKey(const ValueKey('element-el_bleed'));
      final startCenter = tester.getCenter(elFinder);

      // Move left in small 3px steps: must NOT stay glued at x = 0 edge guide.
      final gesture = await tester.startGesture(startCenter);
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(-3, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(
        el.x,
        lessThan(-20),
        reason: 'small drags must break away from snap guides and cross frame',
      );
      expect(
        tester.getRect(elFinder).left,
        lessThan(artboardRect.left),
        reason: 'element must visually sit outside the artboard frame',
      );

      // Element remains grabbable and movable after leaving the frame.
      final movedCenter = tester.getCenter(elFinder);
      expect(el.x, isNegative);
      await tester.dragFrom(movedCenter, const Offset(-30, 0));
      await tester.pumpAndSettle();
      expect(el.x, lessThan(-50));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'whole-canvas selection, swipe to add page, and Pages overview work',
    (tester) async {
      final draft = Draft(
        id: 'pages_test',
        title: 'Pages test',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2026, 12, 24),
        updatedAt: DateTime(2026, 12, 24),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      // Page indicator starts at 1/1.
      expect(find.text('1/1'), findsOneWidget);

      // Tapping empty artboard selects the whole canvas page.
      final artboardRect = tester.getRect(
        find.byKey(const ValueKey('artboard-frame')),
      );
      await tester.tapAt(artboardRect.center);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('artboard-selected-border')),
        findsOneWidget,
      );
      expect(find.byTooltip('Color'), findsOneWidget);
      expect(find.byTooltip('Add page'), findsOneWidget);

      // Tapping outside the artboard clears whole-canvas selection.
      await tester.tapAt(
        Offset(artboardRect.left - 30, artboardRect.center.dy),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('artboard-selected-border')),
        findsNothing,
      );

      // Short swipe left snaps back magnetically without adding a page.
      await tester.dragFrom(artboardRect.center, const Offset(-120, 0));
      await tester.pumpAndSettle();
      expect(find.text('1/1'), findsOneWidget);

      // Pulling past the full threshold left adds page 2 and advances to it.
      await tester.dragFrom(
        artboardRect.centerRight - const Offset(10, 0),
        Offset(-(artboardRect.width * 0.75 + 40), 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('2/2'), findsOneWidget);

      // Tapping the page indicator opens the numbered Pages overview grid.
      await tester.tap(find.byKey(const ValueKey('page-indicator-pill')));
      await tester.pumpAndSettle();
      expect(find.text('Pages'), findsOneWidget);
      expect(find.byKey(const ValueKey('overview-page-1')), findsOneWidget);
      expect(find.byKey(const ValueKey('overview-page-2')), findsOneWidget);
      expect(find.byKey(const ValueKey('overview-add-page')), findsOneWidget);

      // Add a third page from the overview grid and jump back to page 1.
      final addCard = find.byKey(const ValueKey('overview-add-page'));
      await tester.ensureVisible(addCard);
      await tester.pumpAndSettle();
      await tester.tap(addCard);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('overview-page-3')), findsOneWidget);

      final page1 = find.byKey(const ValueKey('overview-page-1'));
      await tester.scrollUntilVisible(
        page1,
        -200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(page1);
      await tester.pumpAndSettle();
      await tester.tap(page1);
      await tester.pumpAndSettle();
      expect(find.text('1/3'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Download complete sheet shows preview, Share, and Done', (
    tester,
  ) async {
    var shared = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => showDownloadCompleteSheet(
                  context,
                  title: 'News Post',
                  bytes: Uint8List(0),
                  options: const ExportOptions(format: ExportFormat.png),
                  previewFallback: const Text('PREVIEW'),
                  onShare: () async {
                    shared = true;
                  },
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Download complete'), findsOneWidget);
    expect(find.text('News Post'), findsOneWidget);
    expect(find.text('Saved to your gallery'), findsOneWidget);
    expect(find.text('PREVIEW'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(shared, isTrue);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('Download complete'), findsNothing);
  });

  testWidgets('editor View options sheet toggles guides and lists actions', (
    tester,
  ) async {
    final draft = Draft(
      id: 'view_opts_test',
      title: 'My Poster',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 24),
      updatedAt: DateTime(2026, 12, 24),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('View options'));
    await tester.pumpAndSettle();

    expect(find.text('My Poster'), findsOneWidget);
    expect(find.text('Your drafts • 1080px × 1350px'), findsOneWidget);
    expect(find.text('Mode'), findsOneWidget);
    expect(find.text('Editing'), findsOneWidget);
    expect(find.text('Create new design'), findsOneWidget);
    expect(find.text('Upload files'), findsOneWidget);
    expect(find.text('Make a copy'), findsOneWidget);
    expect(find.text('Resize'), findsOneWidget);
    expect(find.text('View all pages'), findsOneWidget);
    expect(find.text('Rulers and guides'), findsOneWidget);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Save to favorites'), findsOneWidget);
    expect(find.text('Version history'), findsOneWidget);
    expect(find.text('Move to trash'), findsOneWidget);
    expect(find.text('Find and replace text'), findsOneWidget);
    expect(find.text('Help'), findsOneWidget);

    await tester.ensureVisible(find.text('Save to favorites'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save to favorites'));
    await tester.pumpAndSettle();
    expect(find.text('Saved to favorites'), findsOneWidget);

    await tester.ensureVisible(find.text('Rulers and guides'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rulers and guides'));
    await tester.pumpAndSettle();
    expect(find.text('Rulers'), findsOneWidget);
    expect(find.text('Grid'), findsOneWidget);
    expect(find.text('Margins'), findsOneWidget);

    await tester.tap(find.text('Rulers'));
    await tester.pumpAndSettle();
    expect(find.byType(CustomPaint), findsAtLeastNWidgets(1));
    expect(tester.takeException(), isNull);

    // Switch into Viewing mode and verify bottom Edit pill returns to Editing.
    await tester.tap(find.byTooltip('Back').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mode'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Viewing'));
    await tester.pumpAndSettle();
    expect(find.text('Viewing'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    expect(find.text('Elements'), findsOneWidget);
  });

  testWidgets('Find and replace text navigates and replaces matches', (
    tester,
  ) async {
    final draft = Draft(
      id: 'find_replace_test',
      title: 'Copy Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 29),
      updatedAt: DateTime(2026, 12, 29),
      elements: [
        EditorElement(
          id: 't1',
          type: ElementType.text,
          x: 80,
          y: 80,
          width: 400,
          height: 100,
          text: 'Hello world',
        ),
        EditorElement(
          id: 't2',
          type: ElementType.text,
          x: 80,
          y: 260,
          width: 400,
          height: 100,
          text: 'Hello again',
        ),
      ],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('View options'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Find and replace text'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Find and replace text'));
    await tester.pumpAndSettle();

    expect(find.text('Find and replace text'), findsOneWidget);
    expect(find.text('Find'), findsOneWidget);
    expect(find.text('Replace with'), findsOneWidget);
    expect(find.text('Replace all'), findsOneWidget);
    expect(find.text('Replace'), findsOneWidget);
    expect(find.byTooltip('Previous match'), findsOneWidget);
    expect(find.byTooltip('Next match'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byTooltip('Back'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Close'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Hello');
    await tester.enterText(fields.at(1), 'Hi');
    await tester.pumpAndSettle();

    // Advance to the second match and replace only it.
    await tester.tap(find.byTooltip('Next match'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();

    expect(find.text('Hello world'), findsOneWidget);
    expect(find.text('Hi again'), findsOneWidget);

    // Replace remaining match with Replace all, then close via X.
    await tester.tap(find.text('Replace all'));
    await tester.pumpAndSettle();

    expect(find.text('Hi world'), findsOneWidget);
    expect(find.text('Hi again'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Find and replace text'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Elements opens the Mockup picker', (tester) async {
    final draft = Draft(
      id: 'mockup_picker_test',
      title: 'Mockup Poster',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 27),
      updatedAt: DateTime(2026, 12, 27),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Elements'));
    await tester.pumpAndSettle();
    final mockupsCategory = find.text('Mockups');
    await tester.scrollUntilVisible(
      mockupsCategory,
      120,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('elements_home')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(mockupsCategory);
    await tester.pumpAndSettle();

    expect(find.text('iPhone 18 Pro Max'), findsOneWidget);
    final mockupCard = find.text('iPhone 18 Pro Max');
    await tester.ensureVisible(mockupCard);
    await tester.pumpAndSettle();
    await tester.tap(mockupCard);
    await tester.pumpAndSettle();

    expect(find.byType(ElementsSheet), findsNothing);
    expect(find.byType(ElementActionPill), findsOneWidget);

    // Adding the mockup opens the photo picker immediately.
    expect(find.text('Camera roll'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    // Tapping the empty phone screen opens the photo picker again.
    final addPhoto = find.descendant(
      of: find.byType(ElementView),
      matching: find.text('Add photo'),
    );
    expect(addPhoto, findsOneWidget);
    await tester.tap(addPhoto);
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    expect(find.text('Camera roll'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('Elements search finds mockups and locked/exporting mockups behave', (
    tester,
  ) async {
    final lockedMockup = EditorElement(
      id: 'locked_mockup',
      type: ElementType.image,
      x: 0,
      y: 0,
      width: 1080,
      height: 1080,
      imagePath: '',
      locked: true,
      mockupAsset: 'assets/mockups/iphone18_pro_max.webp',
      mockupScreen: const Rect.fromLTRB(0.3423, 0.1519, 0.6572, 0.8477),
    );
    final draft = Draft(
      id: 'mockup_regressions',
      title: 'Mockup Regressions',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 27),
      updatedAt: DateTime(2026, 12, 27),
      elements: [lockedMockup],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    // Tapping a locked empty mockup must not open the photo picker.
    await tester.tap(
      find.descendant(
        of: find.byType(ElementView),
        matching: find.text('Add photo'),
      ),
    );
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    expect(find.text('Camera roll'), findsNothing);

    // Dismiss selection so the main toolbar (Elements) is visible again.
    await tester.tapAt(const Offset(10, 200));
    await tester.pumpAndSettle();

    // Global Elements search includes mockup scenes under the Mockups tab.
    await tester.tap(find.text('Elements'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(EditableText), 'iphone');
    await tester.pumpAndSettle();
    final mockupsTab = find.text('Mockups').first;
    await tester.ensureVisible(mockupsTab);
    await tester.tap(mockupsTab);
    await tester.pumpAndSettle();
    expect(find.text('iPhone 18 Pro Max'), findsOneWidget);
    expect(find.text('iPhone 16 Pro Desk'), findsOneWidget);
    expect(find.text('iPhone 16 Pro Office'), findsOneWidget);

    // Export rendering omits the "Add photo" prompt on an empty mockup.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              ElementView(
                element: lockedMockup,
                scale: 0.3,
                selected: false,
                showHandles: false,
                cropping: false,
                exporting: true,
                selectionCount: 0,
                canvasSize: const Size(324, 324),
                onSelect: () {},
                onLongPress: () {},
                onMoveSelection: (_) {},
                onChanged: (_) {},
                onGestureStart: () {},
                onGestureEnd: () {},
                onEdit: () {},
                designSize: const Size(1080, 1080),
                snapTargets: const [],
                snapExclude: Rect.zero,
                onGuides: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Add photo'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'grids insert directly with locked single slots and contextual Spacing',
    (tester) async {
      final draft = Draft(
        id: 'grid_flow',
        title: 'Grid flow',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2026, 12, 24),
        updatedAt: DateTime(2026, 12, 24),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Elements'));
      await tester.pumpAndSettle();
      final gridsTile = find.text('Grids');
      await tester.scrollUntilVisible(
        gridsTile,
        120,
        scrollable: find.descendant(
          of: find.byKey(const ValueKey('elements_home')),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(gridsTile.first);
      await tester.pumpAndSettle();

      // Expand the sheet on the short 800×600 test viewport so the full
      // 3-column grid tile center is visible above the bottom bar.
      await tester.drag(
        find.byKey(const Key('elements_drag_handle')),
        const Offset(0, -240),
      );
      await tester.pumpAndSettle();

      // Tap first grid tile -> inserts immediately with no popup dialog.
      final firstGrid = find
          .descendant(
            of: find.byKey(const ValueKey('elements_grids')),
            matching: find.byType(InkWell),
          )
          .first;
      await tester.ensureVisible(firstGrid);
      await tester.pumpAndSettle();
      await tester.tap(firstGrid);
      await tester.pumpAndSettle();
      expect(find.text('Add grid'), findsNothing);

      // Insert selects the whole grid immediately with resize handles & pill.
      expect(find.byType(ElementActionPill), findsOneWidget);
      final brHandle = find.byKey(const ValueKey('grid-resize-bottomRight'));
      expect(brHandle, findsOneWidget);
      final beforeBounds = tester.getRect(brHandle);
      await tester.drag(brHandle, const Offset(-80, -80));
      await tester.pumpAndSettle();
      final afterBounds = tester.getRect(brHandle);
      expect(afterBounds.center.dx, lessThan(beforeBounds.center.dx - 40));
      expect(afterBounds.center.dy, lessThan(beforeBounds.center.dy - 40));

      // Second tap on a cell drills down into that locked single photo slot.
      await tester.tap(find.byType(ElementView).first);
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Corners'), findsOneWidget);
      expect(find.byTooltip('Spacing'), findsOneWidget);
      expect(find.byType(ElementActionPill), findsNothing);
      expect(
        find.byKey(const ValueKey('element-resize-topLeft')),
        findsNothing,
      );

      // Spacing sheet uses 0-100 scale and has no Delete grid button inside.
      final spacingBtn = find.byTooltip('Spacing');
      await tester.ensureVisible(spacingBtn);
      await tester.pumpAndSettle();
      await tester.tap(spacingBtn);
      await tester.pumpAndSettle();
      expect(find.text('Grid spacing'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('Delete grid'), findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Tapping Grid selects the whole grid again so Delete removes every slot.
      final gridBtn = find.byTooltip('Grid');
      await tester.ensureVisible(gridBtn);
      await tester.pumpAndSettle();
      await tester.tap(gridBtn);
      await tester.pumpAndSettle();
      expect(find.byType(ElementActionPill), findsOneWidget);
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Spacing'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'bottom-edge text stays above toolbar and keyboard when editing inline',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final draft = Draft(
        id: 'kb_test',
        title: 'Keyboard test',
        width: 1080,
        height: 1350,
        createdAt: DateTime(2027, 1, 1),
        updatedAt: DateTime(2027, 1, 1),
        elements: [
          EditorElement(
            id: 'bottom_text',
            type: ElementType.text,
            x: 140,
            y: 1180,
            width: 800,
            height: 120,
            text: 'Your paragraph text',
            fontSize: 48,
          ),
        ],
      );
      final viewInsets = ValueNotifier<double>(0);
      addTearDown(viewInsets.dispose);
      await tester.pumpWidget(
        ValueListenableBuilder<double>(
          valueListenable: viewInsets,
          builder: (_, inset, _) => MediaQuery(
            data: MediaQueryData(
              size: const Size(412, 915),
              padding: const EdgeInsets.only(top: 36, bottom: 24),
              viewInsets: EdgeInsets.only(bottom: inset),
            ),
            child: MaterialApp(
              home: CanvasScreen(draft: draft),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Simulate keyboard opening (320px tall).
      viewInsets.value = 320;
      await tester.pumpAndSettle();

      final barRect = tester.getRect(find.byType(EditorBottomBar));
      final textRect = tester.getRect(find.text('Your paragraph text'));
      // Toolbar sits flush above keyboard (no bottom gap).
      expect(barRect.bottom, closeTo(915 - 320, 1.0));
      // Bottom-edge text stays completely visible above the toolbar.
      expect(textRect.bottom, lessThanOrEqualTo(barRect.top));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'InlineTextEditBar toggles styles without losing focus and closes on Done',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final draft = Draft(
        id: 'inline_dock_test',
        title: 'Inline dock',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2027, 1, 1),
        updatedAt: DateTime(2027, 1, 1),
        elements: [
          EditorElement(
            id: 't1',
            type: ElementType.text,
            x: 140,
            y: 440,
            width: 800,
            height: 140,
            text: 'Hello',
            fontSize: 36,
          ),
        ],
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(home: CanvasScreen(draft: draft)),
        ),
      );
      await tester.pumpAndSettle();

      // Single tap selects, second single tap enters inline edit mode.
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();

      expect(find.byType(InlineTextEditBar), findsOneWidget);
      expect(find.text('Font'), findsOneWidget);
      expect(find.text('36 px'), findsOneWidget);

      // Tapping B / I / U / S toggles styles while keeping inline edit open.
      for (final tip in const ['Bold', 'Italic', 'Underline', 'Strikethrough']) {
        await tester.tap(find.byTooltip(tip));
        await tester.pumpAndSettle();
        expect(find.byType(InlineTextEditBar), findsOneWidget);
      }

      // Pinned Done checkmark closes inline editing and restores main chrome.
      await tester.tap(find.byTooltip('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(InlineTextEditBar), findsNothing);
      expect(find.byType(EditorBottomBar), findsOneWidget);
      final saved = (await DraftStore.load()).single.elements.single;
      expect(saved.bold, isTrue);
      expect(saved.italic, isTrue);
      expect(saved.textUnderline, isTrue);
      expect(saved.textStrikethrough, isTrue);

      // Tapping Text color from the inline dock opens the quick color strip
      // cleanly after finishing the text-edit session.
      await tester.tap(find.text('Hello'));
      await tester.pumpAndSettle();
      expect(find.byType(InlineTextEditBar), findsOneWidget);
      await tester.tap(find.byTooltip('Text color'));
      await tester.pumpAndSettle();
      expect(find.byType(InlineTextEditBar), findsNothing);
      expect(find.byType(EditorBottomBar), findsOneWidget);
      expect(find.text('Color'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
