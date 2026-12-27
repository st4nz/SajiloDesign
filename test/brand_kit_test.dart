import 'dart:convert';

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/more/brand_kit_page.dart';
import 'package:design_maker/services/brand_kit_store.dart';
import 'package:design_maker/services/brand_style_applier.dart';
import 'package:design_maker/widgets/color_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await BrandKitStore.reset();
  });

  test('BrandKitStore persists name, colors, fonts, and logos locally', () async {
    await BrandKitStore.save(
      const BrandKit(
        name: 'Sajilo Studio',
        headingFont: 'Poppins',
        bodyFont: 'Mukta',
      ),
    );
    await BrandKitStore.addColor(const Color(0xFFD62828));
    await BrandKitStore.addColor(const Color(0xFFD62828)); // dedupe
    await BrandKitStore.addLogo('/tmp/logo.png');

    final reloaded = await BrandKitStore.load();
    expect(reloaded.name, 'Sajilo Studio');
    expect(reloaded.headingFont, 'Poppins');
    expect(reloaded.bodyFont, 'Mukta');
    expect(reloaded.colors.length, 1);
    expect(reloaded.colors.first.toARGB32(), 0xFFD62828);
    expect(reloaded.logoPaths, ['/tmp/logo.png']);

    await BrandKitStore.removeColor(const Color(0xFFD62828));
    await BrandKitStore.removeLogo('/tmp/logo.png');
    expect(BrandKitStore.current.colors, isEmpty);
    expect(BrandKitStore.current.logoPaths, isEmpty);
  });

  test('BrandKitStore migrates legacy brand_kit_v1 to multi-kit v2', () async {
    SharedPreferences.setMockInitialValues({
      'brand_kit_v1': jsonEncode({
        'name': 'Legacy Brand',
        'colors': [0xFF0F766E, 0xFFF59E0B],
        'headingFont': 'Lora',
        'bodyFont': 'Inter',
        'logoPaths': ['/tmp/old_logo.png'],
      }),
    });

    final migrated = await BrandKitStore.load();
    expect(migrated.name, 'Legacy Brand');
    expect(migrated.colors.length, 2);
    expect(migrated.headingFont, 'Lora');
    expect(migrated.bodyFont, 'Inter');
    expect(migrated.logos.single.label, 'Primary');
    expect(migrated.logoPaths, ['/tmp/old_logo.png']);
  });

  test('Multi-kit CRUD, palettes, 6-tier fonts, graphics, and JSON export/import', () async {
    final second = await BrandKitStore.createKit(
      name: 'Client A',
      starterPalette: starterBrandPalettes.first,
    );
    expect(BrandKitStore.kits.length, 2);
    expect(BrandKitStore.activeId, second.id);

    final accent = await BrandKitStore.addPalette('Accents');
    await BrandKitStore.addColor(
      const Color(0xFF2563EB),
      paletteId: accent.id,
    );
    await BrandKitStore.updateColorInPalette(
      accent.id,
      const Color(0xFF2563EB),
      const Color(0xFF1D4ED8),
    );
    await BrandKitStore.renamePalette(accent.id, 'Highlights');
    expect(
      BrandKitStore.current.palettes.last.name,
      'Highlights',
    );
    expect(
      BrandKitStore.current.palettes.last.colors.single.toARGB32(),
      0xFF1D4ED8,
    );

    await BrandKitStore.setTextStyle(
      BrandTextRole.title,
      const BrandTextStyleSpec(
        family: 'PlayfairDisplay',
        fontSize: 72,
        fontWeight: 700,
      ),
    );
    await BrandKitStore.addLogo('/tmp/dark_logo.png', label: 'Dark');
    await BrandKitStore.addGraphic('/tmp/watermark.png');

    final jsonText = BrandKitStore.exportKitJson(BrandKitStore.current);
    expect(jsonText, contains('Client A'));
    expect(jsonText, isNot(contains('/tmp/watermark.png'))); // portable

    final dup = await BrandKitStore.duplicateKit(second.id);
    expect(dup.name, 'Client A copy');
    expect(BrandKitStore.kits.length, 3);

    final imported = await BrandKitStore.importKitJson(jsonText);
    expect(imported, isNotNull);
    expect(imported!.styleFor(BrandTextRole.title).family, 'PlayfairDisplay');
    expect(await BrandKitStore.importKitJson('{bad json'), isNull);

    await BrandKitStore.deleteKit(imported.id);
    expect(BrandKitStore.kits.length, 3);
  });

  test('BrandStyleApplier shuffles colors with contrast and applies font hierarchy', () {
    const palette = [
      Color(0xFF111214),
      Color(0xFFFAF7F2),
      Color(0xFFD62828),
    ];
    final heading = EditorElement(
      id: 't1',
      type: ElementType.text,
      fontSize: 64,
      bold: true,
      color: Colors.black,
    );
    final body = EditorElement(
      id: 't2',
      type: ElementType.text,
      fontSize: 32,
      color: Colors.black,
    );
    final caption = EditorElement(
      id: 't3',
      type: ElementType.text,
      fontSize: 16,
      color: Colors.black,
    );
    final locked = EditorElement(
      id: 't4',
      type: ElementType.text,
      fontSize: 28,
      locked: true,
      color: const Color(0xFF00FF00),
    );
    final shape = EditorElement(
      id: 's1',
      type: ElementType.shape,
      color: Colors.blue,
    );
    final chart = EditorElement(
      id: 'c1',
      type: ElementType.chart,
      chartData: defaultChartData,
    );
    final elements = [heading, body, caption, locked, shape, chart];

    final bg0 = BrandStyleApplier.shuffleColors(
      palette: palette,
      step: 0,
      elements: elements,
    );
    expect(bg0.toARGB32(), 0xFF111214);
    expect(
      BrandStyleApplier.contrastRatio(bg0, heading.color),
      greaterThanOrEqualTo(4.5),
    );
    expect(locked.color.toARGB32(), 0xFF00FF00); // untouched
    expect(shape.color.toARGB32(), 0xFFFAF7F2);
    expect(chart.chartData!.first.color.toARGB32(), 0xFFFAF7F2);

    final bg1 = BrandStyleApplier.shuffleColors(
      palette: palette,
      step: 1,
      elements: elements,
    );
    expect(bg1.toARGB32(), 0xFFFAF7F2);
    expect(bg1.toARGB32(), isNot(bg0.toARGB32()));

    final kit = BrandKit(
      textStyles: {
        BrandTextRole.heading: const BrandTextStyleSpec(
          family: 'Poppins',
          fontSize: 48,
          fontWeight: 700,
        ),
        BrandTextRole.body: const BrandTextStyleSpec(
          family: 'Mukta',
          fontSize: 24,
          fontWeight: 400,
        ),
        BrandTextRole.caption: const BrandTextStyleSpec(
          family: 'Inter',
          fontSize: 16,
          fontWeight: 500,
        ),
      },
    );
    final updated = BrandStyleApplier.applyFonts(kit: kit, elements: elements);
    expect(updated, 3);
    expect(heading.fontFamily, 'Poppins');
    expect(body.fontFamily, 'Mukta');
    expect(caption.fontFamily, 'Inter');
    expect(locked.fontFamily, isNull); // locked stays untouched
  });

  testWidgets('ColorPickerSheet surfaces Brand colors when saved', (
    tester,
  ) async {
    await BrandKitStore.addColor(const Color(0xFF0F766E));
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: ColorPickerSheet(initial: Color(0xFFD62828)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Brand colors'), findsOneWidget);
  });

  testWidgets('BrandKitPage shows overview, starter palettes, and 6 font roles', (
    tester,
  ) async {
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: const MaterialApp(home: BrandKitPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Brand'), findsWidgets);
    expect(find.text('Starter palettes'), findsOneWidget);
    await tester.tap(find.text('Editorial Crimson'));
    await tester.pumpAndSettle();
    expect(BrandKitStore.current.colors.length, 5);

    await tester.scrollUntilVisible(
      find.text('Caption'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Title'), findsOneWidget);
    expect(find.text('Heading'), findsOneWidget);
    expect(find.text('Caption'), findsOneWidget);
  });

  testWidgets('Canvas editor toolbar opens upgraded docked Brand sheet', (
    tester,
  ) async {
    await BrandKitStore.save(
      const BrandKit(
        name: 'Studio Kit',
        colors: [Color(0xFFD62828), Color(0xFF0F172A)],
      ),
    );
    final draft = Draft(
      id: 'brand_editor_test',
      title: 'Brand Poster',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 27),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Brand'));
    await tester.pumpAndSettle();
    expect(find.text('Studio Kit'), findsOneWidget);
    expect(find.text('Brand colors'), findsOneWidget);
    expect(find.text('Shuffle'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Colors'), findsOneWidget);
    expect(find.text('Fonts'), findsOneWidget);
    expect(find.text('Logos'), findsOneWidget);
    expect(find.text('Graphics'), findsOneWidget);

    await tester.tap(find.text('Fonts'));
    await tester.pumpAndSettle();
    expect(find.text('Add title'), findsOneWidget);
    final brandList = find.descendant(
      of: find.byKey(const ValueKey('brand-sheet-list')),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Add caption'),
      120,
      scrollable: brandList.first,
    );
    expect(find.text('Add caption'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
