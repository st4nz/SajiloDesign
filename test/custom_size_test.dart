import 'package:design_maker/data/catalog.dart';
import 'package:design_maker/main.dart';
import 'package:design_maker/screens/home_screen.dart';
import 'package:design_maker/screens/search_screen.dart';
import 'package:design_maker/widgets/empty_state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('CanvasUnit converts physical sizes at 150 DPI matching A4 preset', () {
    expect(CanvasUnit.px.toPx(1080).round(), 1080);
    expect(CanvasUnit.inch.toPx(7.2).round(), 1080);
    expect(CanvasUnit.cm.toPx(18.29).round(), 1080);
    expect(CanvasUnit.mm.toPx(210).round(), 1240);
    expect(CanvasUnit.mm.toPx(297).round(), 1754);

    expect(CanvasUnit.px.format(1080), '1080');
    expect(CanvasUnit.inch.format(CanvasUnit.inch.fromPx(1080)), '7.2');
    expect(CanvasUnit.cm.format(CanvasUnit.cm.fromPx(1080)), '18.29');
    expect(CanvasUnit.mm.format(CanvasUnit.mm.fromPx(1080)), '182.9');
  });

  testWidgets(
    'HomeScreen shows updated Start designing presets and Custom card',
    (tester) async {
      var customTapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HomeScreen(
              drafts: const [],
              onUseTemplate: (_) {},
              onOpenDraft: (_) {},
              onOpenDrafts: () {},
              onCreate: () {},
              onCreatePreset: (_) {},
              onCreateCustom: () => customTapped = true,
              onOpenTemplates: () {},
              onOpenCategory: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Instagram Post'), findsOneWidget);
      expect(find.text('1080 × 1350 px'), findsOneWidget);
      expect(find.text('Poster'), findsOneWidget);
      expect(find.text('42 × 59.4 cm'), findsOneWidget);

      final listView = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byWidgetPredicate(
          (w) => w is ListView && w.scrollDirection == Axis.horizontal,
        ),
      );
      await tester.drag(listView.first, const Offset(-500, 0));
      await tester.pumpAndSettle();

      expect(find.text('Presentation'), findsOneWidget);
      expect(find.text('1920 × 1080 px'), findsOneWidget);
      expect(find.text('YouTube Thumbnail'), findsOneWidget);
      expect(find.text('1280 × 720 px'), findsOneWidget);

      expect(find.text('Custom'), findsOneWidget);
    expect(find.text('px · in · cm · mm'), findsOneWidget);

    await tester.tap(find.text('Custom'));
    expect(customTapped, isTrue);
  });

  testWidgets('Custom size dialog converts units and updates pixel readout', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    final quickSizes = find.ancestor(
      of: find.text('Instagram Post'),
      matching: find.byType(ListView),
    );
    await tester.drag(quickSizes, const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom'));
    await tester.pumpAndSettle();

    expect(find.text('1080 × 1080 px'), findsOneWidget);

    await tester.tap(find.text('in'));
    await tester.pumpAndSettle();
    expect(find.text('Width (in)'), findsOneWidget);
    expect(find.text('1080 × 1080 px · 150 DPI'), findsOneWidget);

    await tester.tap(find.text('mm'));
    await tester.pumpAndSettle();
    expect(find.text('Width (mm)'), findsOneWidget);
    expect(find.text('Height (mm)'), findsOneWidget);

    final wField = find.byKey(const Key('custom_size_width'));
    final hField = find.byKey(const Key('custom_size_height'));
    await tester.enterText(wField, '210');
    await tester.enterText(hField, '297');
    await tester.pumpAndSettle();

    expect(find.text('1240 × 1754 px · 150 DPI'), findsOneWidget);

    await tester.tap(find.text('cm'));
    await tester.pumpAndSettle();
    expect(find.text('Width (cm)'), findsOneWidget);
    expect(find.text('1240 × 1754 px · 150 DPI'), findsOneWidget);
  });

  testWidgets(
    'Start designing preset opens Start from sheet and routes Templates with size filter',
    (tester) async {
      CanvasPreset? createdPreset;
      CanvasPreset? browsedPreset;

      await tester.pumpWidget(
        LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            home: Scaffold(
              body: HomeScreen(
                drafts: const [],
                onUseTemplate: (_) {},
                onOpenDraft: (_) {},
                onOpenDrafts: () {},
                onCreate: () {},
                onCreatePreset: (p) => createdPreset = p,
                onBrowseTemplatesForPreset: (p) => browsedPreset = p,
                onOpenTemplates: () {},
                onOpenCategory: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Instagram Post'));
      await tester.pumpAndSettle();
      expect(find.text('Start from'), findsOneWidget);
      expect(find.text('Blank design'), findsOneWidget);
      expect(find.text('Templates'), findsOneWidget);

      await tester.tap(find.text('Templates'));
      await tester.pumpAndSettle();
      expect(browsedPreset?.name, 'Instagram Post');
      expect(browsedPreset?.width, 1080);
      expect(browsedPreset?.height, 1350);

      await tester.tap(find.text('Story'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Blank design'));
      await tester.pumpAndSettle();
      expect(createdPreset?.name, 'Story / Reel');

      // Size search queries match exact size AND same aspect ratio, and show
      // EmptyStateView when nothing matches.
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchScreen(
              searchQuery: '1080×1350',
              onUseTemplate: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptyStateView), findsNothing);
      expect(searchTemplates(templates, '1080×1350').length, 19);
      expect(find.text('1080×1350'), findsOneWidget);
      final grid1080 = tester.widget<SliverGrid>(find.byType(SliverGrid));
      expect(grid1080.delegate.estimatedChildCount, 19);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchScreen(
              searchQuery: '2480×3508',
              onUseTemplate: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptyStateView), findsNothing);
      expect(searchTemplates(templates, '2480×3508').length, 2);
      expect(find.text('2480×3508'), findsOneWidget);
      final gridPoster = tester.widget<SliverGrid>(find.byType(SliverGrid));
      expect(gridPoster.delegate.estimatedChildCount, 2);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchScreen(
              searchQuery: '1080×1920',
              onUseTemplate: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptyStateView), findsNothing);
      expect(searchTemplates(templates, '1080×1920').length, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SearchScreen(
              searchQuery: '1920×1080',
              onUseTemplate: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EmptyStateView), findsOneWidget);
      expect(find.text('No templates match "1920×1080".'), findsOneWidget);
    },
  );
}
