import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/color_swatch_strip.dart';
import 'package:design_maker/services/brand_kit_store.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:design_maker/widgets/chart_editor_sheet.dart';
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

  testWidgets('picking a swatch restores opacity from transparent start', (
    tester,
  ) async {
    ColorSelection? latest;
    const brandRed = Color(0xFFD62828);
    await BrandKitStore.addColor(brandRed);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColorPickerSheet(
            initial: const Color(0x00000000),
            allowGradient: false,
            onColorChanged: (sel) => latest = sel,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Dead Gradient toggle must be hidden when allowGradient is false.
    expect(find.text('Gradient'), findsNothing);

    // Tap the brand color swatch; opacity must restore to 1.0.
    final swatch = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).color?.toARGB32() ==
              brandRed.toARGB32(),
    );
    await tester.ensureVisible(swatch.first);
    await tester.tap(swatch.first);
    await tester.pumpAndSettle();

    expect(latest?.color.toARGB32(), brandRed.toARGB32());
    expect(latest?.color.a, closeTo(1.0, 0.01));
  });

  testWidgets('gradient stops preserve independent alpha values', (
    tester,
  ) async {
    ColorSelection? latest;
    final start = const Color(0xFF112233).withValues(alpha: 1.0);
    final end = const Color(0xFF445566).withValues(alpha: 0.4);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColorPickerSheet(
            initial: start,
            initialGradientEnd: end,
            onColorChanged: (sel) => latest = sel,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('End'));
    await tester.tap(find.byTooltip('End'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'FF0000');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(latest?.color.a, closeTo(1.0, 0.01));
    expect(latest?.gradientEnd?.a, closeTo(0.4, 0.01));
    expect((latest?.gradientEnd?.toARGB32() ?? 0) & 0xFFFFFF, 0xFF0000);
  });

  testWidgets('ColorSwatchStrip shows Brand colors and deduplicates presets', (
    tester,
  ) async {
    const brandColor = Color(0xFF0F766E);
    await BrandKitStore.addColor(brandColor);
    await BrandKitStore.addColor(Colors.black);

    Color? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ColorSwatchStrip(
            current: const Color(0xFFD62828),
            documentColors: const [brandColor],
            suggestedColors: const [Colors.white],
            onPick: (c) => picked = c,
            onTransparent: () {},
            onExpand: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Brand color'), findsNWidgets(2));
    expect(find.byTooltip('Document color'), findsNothing);
    expect(find.byTooltip('Black'), findsNothing);
    expect(find.byTooltip('White'), findsNothing);

    await tester.tap(find.byTooltip('Brand color').first);
    await tester.pump();
    expect(picked?.toARGB32(), brandColor.toARGB32());
  });

  testWidgets('ChartEditorSheet color dot opens ColorPickerSheet', (
    tester,
  ) async {
    final el = EditorElement(
      id: 'chart_picker_test',
      type: ElementType.chart,
      width: 400,
      height: 300,
      chartType: ChartType.bar,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChartEditorSheet(
            element: el,
            onChanged: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final firstDot = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).shape == BoxShape.circle &&
          (w.decoration as BoxDecoration).color?.toARGB32() ==
              defaultChartData.first.color.toARGB32(),
    );
    await tester.ensureVisible(firstDot.first);
    await tester.tap(firstDot.first);
    await tester.pumpAndSettle();

    expect(find.byType(ColorPickerSheet), findsOneWidget);
    expect(find.text('Series color'), findsOneWidget);
  });

  testWidgets('canvas background Color toggles swatch strip like Font', (
    tester,
  ) async {
    JsonFileStore.memoryOverride = {};
    final draft = Draft(
      id: 'bg_strip_test',
      title: 'BG Strip',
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

    // Tap the empty canvas artboard to select the background page.
    await tester.tapAt(const Offset(400, 260));
    await tester.pumpAndSettle();

    // Tapping Color opens the floating strip (pinned active + ↑).
    await tester.tap(find.byTooltip('Color'));
    await tester.pumpAndSettle();
    expect(find.byType(ColorSwatchStrip), findsOneWidget);

    // Tapping Color again toggles the strip closed, matching Font.
    await tester.tap(find.byTooltip('Color'));
    await tester.pumpAndSettle();
    expect(find.byType(ColorSwatchStrip), findsNothing);

    // Reopen and expand via More colors to open the Background picker.
    await tester.tap(find.byTooltip('Color'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('More colors'));
    await tester.pumpAndSettle();
    expect(find.byType(ColorPickerSheet), findsOneWidget);
    expect(find.text('Background'), findsOneWidget);
  });
}
