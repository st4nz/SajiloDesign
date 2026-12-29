import 'dart:ui' as ui;

import 'package:design_maker/data/element_catalog.dart';
import 'package:design_maker/data/flag_names.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/photo_search_service.dart';
import 'package:design_maker/services/recent_elements_store.dart';
import 'package:design_maker/widgets/elements_sheet.dart';
import 'package:design_maker/widgets/grid_placeholder_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('every ShapeType has a matching catalog definition', () {
    for (final shape in ShapeType.values) {
      expect(
        findShapeDefinition(shape),
        isNotNull,
        reason: 'Missing catalog entry for $shape',
      );
    }
    expect(shapeGroups, const [
      'Lines',
      'Basic shapes',
      'Polygons',
      'Stars',
      'Arrows',
      'Flowchart shapes',
      'Speech bubbles',
      'Clouds',
      'Hearts',
      'Banners',
      'Teardrops',
      'Cogs',
      'Square stars',
      'Organic shapes',
      'Abstract shapes',
    ]);
    for (final group in shapeGroups) {
      expect(
        elementShapes.where((s) => s.group == group).length,
        greaterThanOrEqualTo(4),
        reason: 'Expected at least 4 shapes in $group',
      );
    }
    for (final term in const [
      'line',
      'polygon',
      'star',
      'arrow',
      'flowchart',
      'speech',
      'cloud',
      'heart',
      'banner',
      'teardrop',
      'cog',
      'square star',
      'organic',
      'abstract',
    ]) {
      expect(
        elementShapes.any((s) => s.matches(term)),
        isTrue,
        reason: 'No shape matched search term "$term"',
      );
    }
    expect(
      elementGrids.where((g) => g.matches('collage')).length,
      greaterThanOrEqualTo(3),
    );
  });

  testWidgets(
    'ElementsSheet moves all shapes under Shapes category with horizontal rows',
    (tester) async {
      await RecentElementsStore.record(
        const RecentElementEntry(
          kind: RecentElementKind.shape,
          value: 'heart',
          label: 'Heart',
        ),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            home: Scaffold(
              body: ElementsSheet(
                closeOnSelect: false,
                nplLogoAssets: const [],
                flagAssets: const [],
                premierLeagueAssets: const [],
                laligaAssets: const [],
                onAddShape: (_) {},
                onAddGrid: (_) {},
                onAddText: () {},
                onAddEmoji: (_) {},
                onAddPhotoPath: (_) {},
                onPickGallery: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Home only shows the Browse categories tiles (no inline Strips).
      expect(find.text('Shapes'), findsOneWidget);
      expect(find.text('Graphics'), findsOneWidget);
      expect(find.text('Grids'), findsOneWidget);
      expect(find.text('Mockups'), findsOneWidget);
      expect(find.text('Frames'), findsOneWidget);
      expect(find.text('Charts'), findsOneWidget);

      await tester.tap(find.text('Shapes'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('elements_shapes')), findsOneWidget);
      expect(find.text('Search shapes…'), findsOneWidget);
      expect(find.text('Recently used'), findsOneWidget);
      expect(find.text('Lines'), findsOneWidget);
      expect(find.text('Basic shapes'), findsOneWidget);

      // Search filters across all categories.
      await tester.enterText(find.byType(EditableText), 'flowchart');
      await tester.pumpAndSettle();
      expect(find.text('Flowchart shapes'), findsOneWidget);
      expect(find.text('Decision'), findsOneWidget);
      expect(find.text('Basic shapes'), findsNothing);
    },
  );

  test('GridDefinition builds bounded image slot elements', () {
    var counter = 0;
    final grid = findGridDefinition('grid_2x2')!;
    final cells = grid.buildElements(1080, 1350, () => 'cell_${counter++}');
    expect(cells.length, 4);
    for (final cell in cells) {
      expect(cell.type, ElementType.image);
      expect(cell.x, greaterThanOrEqualTo(0));
      expect(cell.y, greaterThanOrEqualTo(0));
      expect(cell.x + cell.width, lessThanOrEqualTo(1080.01));
      expect(cell.y + cell.height, lessThanOrEqualTo(1350.01));
      expect(cell.width, greaterThan(400));
      expect(cell.height, greaterThan(500));
    }
  });

  test(
    'RecentElementsStore deduplicates, orders MRU, and caps length',
    () async {
      await RecentElementsStore.record(
        const RecentElementEntry(
          kind: RecentElementKind.shape,
          value: 'star',
          label: 'Star',
        ),
      );
      await RecentElementsStore.record(
        const RecentElementEntry(
          kind: RecentElementKind.grid,
          value: '2_cols',
          label: '2 Columns',
        ),
      );
      await RecentElementsStore.record(
        const RecentElementEntry(
          kind: RecentElementKind.shape,
          value: 'star',
          label: 'Star',
        ),
      );

      final recents = await RecentElementsStore.load();
      expect(recents.length, 2);
      expect(recents.first.value, 'star');
      expect(recents.last.value, '2_cols');

      for (var i = 0; i < 15; i++) {
        await RecentElementsStore.record(
          RecentElementEntry(
            kind: RecentElementKind.emoji,
            value: '$i',
            label: 'E$i',
          ),
        );
      }
      final capped = await RecentElementsStore.load();
      expect(capped.length, RecentElementsStore.maxItems);
      expect(capped.first.value, '14');
    },
  );

  test(
    'PhotoSearchService parses Wikimedia and Openverse payloads cleanly',
    () {
      const wikimediaJson = '''
    {
      "query": {
        "pages": {
          "101": {
            "pageid": 101,
            "title": "File:Kathmandu_Durbar_Square.jpg",
            "imageinfo": [{
              "url": "https://upload.wikimedia.org/full.jpg",
              "thumburl": "https://upload.wikimedia.org/thumb.jpg",
              "mime": "image/jpeg",
              "width": 1200,
              "height": 800
            }]
          },
          "102": {
            "pageid": 102,
            "title": "File:Icon.svg",
            "imageinfo": [{
              "url": "https://upload.wikimedia.org/icon.svg",
              "mime": "image/svg+xml"
            }]
          }
        }
      }
    }
    ''';
      final wiki = PhotoSearchService.parseWikimediaResponse(wikimediaJson);
      expect(wiki.length, 1);
      expect(wiki.first.title, 'Kathmandu Durbar Square');
      expect(wiki.first.thumbnailUrl, 'https://upload.wikimedia.org/thumb.jpg');
      expect(wiki.first.source, 'Wikimedia Commons');

      const openverseJson = '''
    {
      "results": [
        {
          "id": "abc",
          "title": "Mountain sunrise",
          "url": "https://example.com/full.jpg",
          "thumbnail": "https://example.com/thumb.jpg",
          "width": 1600,
          "height": 1000
        },
        {
          "id": "def",
          "title": "Proxy fallback",
          "url": "https://upload.wikimedia.org/direct.jpg",
          "thumbnail": "https://api.openverse.org/v1/images/def/thumb/?format=json",
          "width": 1000,
          "height": 800
        }
      ]
    }
    ''';
      final ov = PhotoSearchService.parseOpenverseResponse(openverseJson);
      expect(ov.length, 2);
      expect(ov.first.title, 'Mountain sunrise');
      expect(ov.first.source, 'Openverse');
      expect(ov.last.thumbnailUrl, 'https://upload.wikimedia.org/direct.jpg');

      const wikipediaJson = '''
    {
      "query": {
        "pages": {
          "2": {
            "pageid": 2,
            "index": 2,
            "title": "Nepal Communist Party",
            "thumbnail": {"source": "https://upload.wikimedia.org/flag.png"},
            "original": {"source": "https://upload.wikimedia.org/flag.svg?utm=1"}
          },
          "3": {
            "pageid": 3,
            "index": 3,
            "title": "Narendra Modi",
            "thumbnail": {"source": "https://upload.wikimedia.org/modi_thumb.jpg"},
            "original": {"source": "https://upload.wikimedia.org/modi.jpg", "width": 1200, "height": 1500}
          },
          "1": {
            "pageid": 1,
            "index": 1,
            "title": "K. P. Sharma Oli",
            "thumbnail": {"source": "https://upload.wikimedia.org/oli_thumb.jpg"},
            "original": {"source": "https://upload.wikimedia.org/oli.jpg", "width": 1000, "height": 1300}
          }
        }
      }
    }
    ''';
      final wp = PhotoSearchService.parseWikipediaResponse(wikipediaJson);
      expect(wp.map((p) => p.title).toList(), [
        'K. P. Sharma Oli',
        'Narendra Modi',
      ]);
      expect(wp.first.source, 'Wikipedia');
      expect(wp.first.thumbnailUrl, 'https://upload.wikimedia.org/oli_thumb.jpg');
      expect(
        PhotoSearchService.wikipediaHostFor('KP Sharma Oli'),
        'en.wikipedia.org',
      );
      expect(
        PhotoSearchService.wikipediaHostFor('केपी शर्मा ओली'),
        'ne.wikipedia.org',
      );
    },
  );

  testWidgets('ElementsSheet shows search, recents, and browse categories', (
    tester,
  ) async {
    await RecentElementsStore.record(
      const RecentElementEntry(
        kind: RecentElementKind.shape,
        value: 'heart',
        label: 'Heart',
      ),
    );

    ShapeType? addedShape;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ElementsSheet.show(
                  context,
                  onAddShape: (s) => addedShape = s,
                  onAddGrid: (_) {},
                  onAddText: () {},
                  onAddEmoji: (_) {},
                  onAddPhotoPath: (_) {},
                  onPickGallery: () {},
                ),
                child: const Text('Open Elements'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Elements'));
    await tester.pumpAndSettle();

    expect(find.text('Recently used'), findsOneWidget);
    expect(find.text('Heart'), findsOneWidget);
    expect(find.text('Browse categories'), findsOneWidget);
    expect(find.text('Shapes'), findsAtLeastNWidgets(1));
    expect(find.text('Photos'), findsOneWidget);
    expect(find.text('Grids'), findsAtLeastNWidgets(1));

    // Searching filters shapes live and surfaces online photo search callout.
    await tester.enterText(find.byType(EditableText), 'star');
    await tester.pumpAndSettle();
    expect(find.text('Search online photos for "star"'), findsOneWidget);
    expect(find.text('Star'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Star').first);
    await tester.pumpAndSettle();
    expect(addedShape, ShapeType.star);
  });

  test('grid metadata round-trips through JSON cleanly', () {
    final grid = elementGrids.first;
    var i = 0;
    final cells = grid.buildElements(
      1080,
      1080,
      () => 'g_${i++}',
      gapRatio: 0.02,
      gridId: 'grid_abc',
    );
    expect(cells.length, grid.cells.length);
    for (var j = 0; j < cells.length; j++) {
      final restored = EditorElement.fromJson(cells[j].toJson());
      expect(restored.gridId, 'grid_abc');
      expect(restored.gridCell, grid.cells[j]);
      expect(restored.gridSpacingRatio, 0.02);
      expect(restored.text, isEmpty);
    }
  });

  test('paintCanvaPlaceholder handles narrow and tiny rects without throwing', () {
    const rects = [
      Rect.fromLTWH(0, 0, 12.33, 46),
      Rect.fromLTWH(0, 0, 46, 12.33),
      Rect.fromLTWH(0, 0, 1, 1),
      Rect.fromLTWH(0, 0, 0, 10),
    ];
    for (final rect in rects) {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      expect(() => paintCanvaPlaceholder(canvas, rect), returnsNormally);
      recorder.endRecording().dispose();
    }
  });

  test('formatNplLogoLabel turns filenames into readable titles', () {
    expect(
      formatNplLogoLabel('assets/npl_logos/biratnagar_kings.png'),
      'Biratnagar Kings',
    );
    expect(
      formatNplLogoLabel('assets/npl_logos/lumbini-lions.webp'),
      'Lumbini Lions',
    );
  });

  testWidgets('ElementsSheet NPL Logos supports empty state, search, and tap', (
    tester,
  ) async {
    String? addedLogo;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ElementsSheet(
              closeOnSelect: false,
              nplLogoAssets: const [
                'assets/npl_logos/biratnagar_kings.png',
                'assets/npl_logos/janakpur_bolts.png',
                'assets/npl_logos/lumbini_lions.png',
                'assets/npl_logos/pokhara_avengers.png',
              ],
              flagAssets: const [],
              premierLeagueAssets: const [],
              laligaAssets: const [],
              onAddShape: (_) {},
              onAddGrid: (_) {},
              onAddText: () {},
              onAddEmoji: (_) {},
              onAddPhotoPath: (_) {},
              onAddLogoPath: (p) => addedLogo = p,
              onPickGallery: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Graphics'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('elements_graphics')), findsOneWidget);
    expect(find.text('Search graphics…'), findsOneWidget);
    expect(find.text('NPL Logos'), findsOneWidget);
    // Tap "See all" next to NPL Logos.
    final seeAll = find.text('See all');
    await tester.tap(seeAll.last);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('elements_npl_logos')), findsOneWidget);
    expect(find.text('Biratnagar Kings'), findsOneWidget);
    expect(find.text('Pokhara Avengers'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'janakpur');
    await tester.pumpAndSettle();
    expect(find.text('Janakpur Bolts'), findsOneWidget);
    expect(find.text('Biratnagar Kings'), findsNothing);

    await tester.tap(find.text('Janakpur Bolts'));
    await tester.pumpAndSettle();
    expect(addedLogo, 'asset:assets/npl_logos/janakpur_bolts.png');
  });

  test('sortFlagAssets puts popular countries before alphabetical rest', () {
    final sorted = sortFlagAssets([
      'assets/flags/zw.svg',
      'assets/flags/ad.svg',
      'assets/flags/us.svg',
      'assets/flags/np.svg',
      'assets/flags/in.svg',
    ]);
    expect(sorted, [
      'assets/flags/np.svg',
      'assets/flags/in.svg',
      'assets/flags/us.svg',
      'assets/flags/ad.svg',
      'assets/flags/zw.svg',
    ]);
    expect(flagDisplayName('assets/flags/np.svg'), 'Nepal');
    expect(flagDisplayName('assets/flags/jp.svg'), 'Japan');
    expect(flagDisplayName('assets/flags/zz.svg'), 'ZZ');
  });

  testWidgets('ElementsSheet Flags section opens vertical grid and searches', (
    tester,
  ) async {
    String? addedFlag;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ElementsSheet(
              closeOnSelect: false,
              nplLogoAssets: const [],
              premierLeagueAssets: const [],
              laligaAssets: const [],
              flagAssets: const [
                'assets/flags/zw.svg',
                'assets/flags/np.svg',
                'assets/flags/in.svg',
                'assets/flags/au.svg',
              ],
              onAddShape: (_) {},
              onAddGrid: (_) {},
              onAddText: () {},
              onAddEmoji: (_) {},
              onAddPhotoPath: (_) {},
              onAddLogoPath: (p) => addedFlag = p,
              onPickGallery: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Graphics'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('elements_graphics')), findsOneWidget);
    expect(find.text('Flags'), findsOneWidget);

    await tester.tap(find.text('See all').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('elements_flags')), findsOneWidget);
    expect(find.text('Nepal'), findsOneWidget);
    expect(find.text('India'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'nep');
    await tester.pumpAndSettle();
    expect(find.text('Nepal'), findsOneWidget);
    expect(find.text('India'), findsNothing);

    await tester.tap(find.text('Nepal'));
    await tester.pumpAndSettle();
    expect(addedFlag, 'asset:assets/flags/np.svg');
  });

  testWidgets(
    'ElementsSheet Premier League section opens vertical grid and searches',
    (tester) async {
      String? addedLogo;
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            home: Scaffold(
              body: ElementsSheet(
                closeOnSelect: false,
                nplLogoAssets: const [],
                flagAssets: const [],
                laligaAssets: const [],
                premierLeagueAssets: const [
                  'assets/premier_league/arsenal.png',
                  'assets/premier_league/chelsea.png',
                  'assets/premier_league/liverpool.png',
                  'assets/premier_league/manchester_united.png',
                ],
                onAddShape: (_) {},
                onAddGrid: (_) {},
                onAddText: () {},
                onAddEmoji: (_) {},
                onAddPhotoPath: (_) {},
                onAddLogoPath: (p) => addedLogo = p,
                onPickGallery: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Graphics'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('elements_graphics')), findsOneWidget);
      expect(find.text('Premier League'), findsOneWidget);

      await tester.tap(find.text('See all').last);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('elements_premier_league')),
        findsOneWidget,
      );
      expect(find.text('Arsenal'), findsOneWidget);
      expect(find.text('Manchester United'), findsOneWidget);

      await tester.enterText(find.byType(EditableText), 'liv');
      await tester.pumpAndSettle();
      expect(find.text('Liverpool'), findsOneWidget);
      expect(find.text('Arsenal'), findsNothing);

      await tester.tap(find.text('Liverpool'));
      await tester.pumpAndSettle();
      expect(addedLogo, 'asset:assets/premier_league/liverpool.png');
    },
  );

  testWidgets('ElementsSheet LaLiga section opens vertical grid and searches', (
    tester,
  ) async {
    String? addedLogo;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ElementsSheet(
              closeOnSelect: false,
              nplLogoAssets: const [],
              flagAssets: const [],
              premierLeagueAssets: const [],
              laligaAssets: const [
                'assets/laliga/barcelona.svg',
                'assets/laliga/real_madrid.svg',
                'assets/laliga/atletico_madrid.svg',
                'assets/laliga/sevilla.svg',
              ],
              onAddShape: (_) {},
              onAddGrid: (_) {},
              onAddText: () {},
              onAddEmoji: (_) {},
              onAddPhotoPath: (_) {},
              onAddLogoPath: (p) => addedLogo = p,
              onPickGallery: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Graphics'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('elements_graphics')), findsOneWidget);
    expect(find.text('LaLiga'), findsOneWidget);

    await tester.tap(find.text('See all').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('elements_laliga')), findsOneWidget);
    expect(find.text('Barcelona'), findsOneWidget);
    expect(find.text('Real Madrid'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'barc');
    await tester.pumpAndSettle();
    expect(find.text('Barcelona'), findsOneWidget);
    expect(find.text('Real Madrid'), findsNothing);

    await tester.tap(find.text('Barcelona'));
    await tester.pumpAndSettle();
    expect(addedLogo, 'asset:assets/laliga/barcelona.svg');
  });

  testWidgets(
    'ElementsSheet Photos view shows recents, recommended, and trending feeds',
    (tester) async {
      await RecentElementsStore.record(
        const RecentElementEntry(
          kind: RecentElementKind.photo,
          value: 'asset:assets/elements/photos.webp',
          label: 'Mountain',
        ),
      );
      await RecentElementsStore.record(
        const RecentElementEntry(
          kind: RecentElementKind.photo,
          value: 'asset:assets/flags/np.svg',
          label: 'Nepal Flag',
        ),
      );
      final fakeService = _FakePhotosFeedService();
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            home: Scaffold(
              body: ElementsSheet(
                closeOnSelect: false,
                photoService: fakeService,
                nplLogoAssets: const [],
                flagAssets: const [],
                premierLeagueAssets: const [],
                laligaAssets: const [],
                onAddShape: (_) {},
                onAddGrid: (_) {},
                onAddText: () {},
                onAddEmoji: (_) {},
                onAddPhotoPath: (_) {},
                onPickGallery: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Photos'));
      await tester.pumpAndSettle();

      expect(find.text('Recently used'), findsOneWidget);
      expect(find.text('Mountain'), findsOneWidget);
      expect(find.text('Nepal Flag'), findsNothing);
      expect(find.text('Recommended for you'), findsOneWidget);
      expect(find.text('Trending photos'), findsOneWidget);
      expect(find.textContaining('Search photos'), findsOneWidget);
    },
  );

  testWidgets('ElementsSheet Graphics shows Social Media icons and searches', (
    tester,
  ) async {
    String? addedIcon;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ElementsSheet(
              closeOnSelect: false,
              nplLogoAssets: const [],
              flagAssets: const [],
              premierLeagueAssets: const [],
              laligaAssets: const [],
              socialAssets: const [
                'assets/social/instagram.svg',
                'assets/social/youtube.svg',
                'assets/social/youtubeshorts.svg',
                'assets/social/tiktok.svg',
              ],
              onAddShape: (_) {},
              onAddGrid: (_) {},
              onAddText: () {},
              onAddEmoji: (_) {},
              onAddPhotoPath: (_) {},
              onAddLogoPath: (p) => addedIcon = p,
              onPickGallery: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Graphics'));
    await tester.pumpAndSettle();
    expect(find.text('Social Media'), findsOneWidget);
    expect(find.text('YouTube Shorts'), findsOneWidget);
    expect(find.text('TikTok'), findsOneWidget);

    await tester.tap(find.text('See all').last);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('elements_social')), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'insta');
    await tester.pumpAndSettle();
    expect(find.text('Instagram'), findsOneWidget);
    expect(find.text('TikTok'), findsNothing);

    await tester.tap(find.text('Instagram'));
    await tester.pumpAndSettle();
    expect(addedIcon, 'asset:assets/social/instagram.svg');
  });

  testWidgets('ElementsSheet Graphics shows Gradients row, searches, and adds', (
    tester,
  ) async {
    GradientPreset? added;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ElementsSheet(
              closeOnSelect: false,
              nplLogoAssets: const [],
              flagAssets: const [],
              premierLeagueAssets: const [],
              laligaAssets: const [],
              socialAssets: const [],
              onAddShape: (_) {},
              onAddGrid: (_) {},
              onAddGradient: (g) => added = g,
              onAddText: () {},
              onAddEmoji: (_) {},
              onAddPhotoPath: (_) {},
              onPickGallery: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Graphics'));
    await tester.pumpAndSettle();
    expect(find.text('Gradients'), findsOneWidget);
    expect(find.text('Dark Fade'), findsOneWidget);
    expect(find.text('Red Fade'), findsOneWidget);

    await tester.tap(find.text('See all').first);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('elements_gradients')), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'red fade');
    await tester.pumpAndSettle();
    expect(find.text('Red Fade'), findsOneWidget);
    expect(find.text('Dark Fade'), findsNothing);

    await tester.tap(find.text('Red Fade'));
    await tester.pumpAndSettle();
    expect(added?.id, 'red_fade');
  });

  testWidgets(
    'ElementsSheet Mockups view shows recents, Smartphone, Laptop, and searches',
    (tester) async {
      await RecentElementsStore.record(
        const RecentElementEntry(
          kind: RecentElementKind.mockup,
          value: 'macbook_pro_desk',
          label: 'MacBook Pro Desk',
        ),
      );
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            home: Scaffold(
              body: ElementsSheet(
                closeOnSelect: false,
                nplLogoAssets: const [],
                flagAssets: const [],
                premierLeagueAssets: const [],
                laligaAssets: const [],
                onAddShape: (_) {},
                onAddGrid: (_) {},
                onAddText: () {},
                onAddEmoji: (_) {},
                onAddPhotoPath: (_) {},
                onPickGallery: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Mockups'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('elements_mockups')), findsOneWidget);
      expect(find.text('Search mockups…'), findsOneWidget);
      expect(find.text('Recently used'), findsOneWidget);
      expect(find.text('Smartphone'), findsOneWidget);
      expect(find.text('Laptop'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('elements_mockups')),
          matching: find.byWidgetPredicate(
            (w) => w is CustomPaint && w.painter is CanvaPlaceholderPainter,
          ),
        ),
        findsNWidgets(5),
      );

      await tester.enterText(find.byType(EditableText), 'laptop');
      await tester.pumpAndSettle();
      expect(find.text('Laptop'), findsOneWidget);
      expect(find.text('MacBook Pro Desk'), findsOneWidget);
      expect(find.text('Smartphone'), findsNothing);
    },
  );

  testWidgets(
    'ElementsSheet main search shows underline category tabs and filters results',
    (tester) async {
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            home: Scaffold(
              body: ElementsSheet(
                closeOnSelect: false,
                photoService: _FakePhotosFeedService(),
                nplLogoAssets: const ['assets/npl_logos/biratnagar_kings.png'],
                flagAssets: const ['assets/flags/np.svg'],
                premierLeagueAssets: const [],
                laligaAssets: const [],
                socialAssets: const ['assets/social/tiktok.svg'],
                onAddShape: (_) {},
                onAddGrid: (_) {},
                onAddText: () {},
                onAddEmoji: (_) {},
                onAddPhotoPath: (_) {},
                onAddFrame: (_) {},
                onAddGradient: (_) {},
                onAddChart: (_) {},
                onPickGallery: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tabs stay hidden until a search query is entered.
      expect(find.text('All'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'nepal');
      await tester.pump();
      expect(find.text('All'), findsOneWidget);
      expect(find.text('Graphics'), findsNWidgets(2));
      expect(find.text('Photos'), findsNWidgets(2));
      expect(find.text('Shapes'), findsOneWidget);
      expect(find.text('See all'), findsAtLeastNWidgets(2));

      // Debounced photo search runs automatically and swaps in results.
      await tester.pump(const Duration(milliseconds: 750));
      await tester.pump();
      expect(find.text('Search online photos for "nepal"'), findsNothing);

      // Switching to Graphics isolates matching graphics.
      await tester.tap(find.text('Graphics').first);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('elements_search_Graphics')),
        findsOneWidget,
      );
      expect(find.text('Nepal'), findsOneWidget);

      // Switching to Shapes shows empty state for "nepal".
      await tester.tap(find.text('Shapes').first);
      await tester.pumpAndSettle();
      expect(find.text('No shapes match "nepal"'), findsOneWidget);

      // Clear button empties query and hides the tab bar.
      await tester.tap(find.byTooltip('Clear'));
      await tester.pumpAndSettle();
      expect(find.text('All'), findsNothing);
      expect(find.text('Browse categories'), findsOneWidget);
    },
  );

  testWidgets(
    'ElementsSheet main search matches NPL logos for npl and related terms',
    (tester) async {
      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            home: Scaffold(
              body: ElementsSheet(
                closeOnSelect: false,
                photoService: _FakePhotosFeedService(),
                nplLogoAssets: const [
                  'assets/npl_logos/biratnagar-kings.webp',
                  'assets/npl_logos/pokhara-avengers.webp',
                ],
                flagAssets: const [],
                premierLeagueAssets: const [],
                laligaAssets: const [],
                socialAssets: const [],
                onAddShape: (_) {},
                onAddGrid: (_) {},
                onAddText: () {},
                onAddEmoji: (_) {},
                onAddPhotoPath: (_) {},
                onPickGallery: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final query in const ['npl', 'Nepal Premier League', 'cricket']) {
        await tester.enterText(find.byType(EditableText), query);
        await tester.pump(const Duration(milliseconds: 750));
        await tester.pumpAndSettle();
        expect(
          find.text('Biratnagar Kings'),
          findsOneWidget,
          reason: 'Expected NPL logos for query "$query"',
        );
        expect(
          find.text('Pokhara Avengers'),
          findsOneWidget,
          reason: 'Expected NPL logos for query "$query"',
        );
      }
    },
  );
}

class _FakePhotosFeedService extends PhotoSearchService {
  @override
  Future<List<RemotePhoto>> search(String query, {int limit = 20}) async {
    return [
      RemotePhoto(
        id: 'photo_$query',
        title: 'Result for $query',
        thumbnailUrl: '',
        imageUrl: '',
        source: 'Test',
      ),
    ];
  }
}
