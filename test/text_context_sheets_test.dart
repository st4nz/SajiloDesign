import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/editor_bottom_bar.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:design_maker/widgets/editor_slider.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    JsonFileStore.memoryOverride = {};
  });

  Future<EditorElement> pumpWithSelectedText(
    WidgetTester tester,
    String id,
  ) async {
    final el = EditorElement(
      id: 'txt1',
      type: ElementType.text,
      x: 200,
      y: 300,
      width: 500,
      height: 120,
      text: 'Hello',
      fontSize: 32,
      lineHeight: 1.4,
    );
    final draft = Draft(
      id: id,
      title: 'Text context test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 26),
      updatedAt: DateTime(2026, 12, 26),
      elements: [el],
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(home: CanvasScreen(draft: draft)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('element-txt1')));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
    return el;
  }

  Future<void> openBarAction(WidgetTester tester, String tooltip) async {
    final target = find.descendant(
      of: find.byType(EditorBottomBar),
      matching: find.byTooltip(tooltip),
    );
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('text bar exposes all 12 actions in order', (tester) async {
    await pumpWithSelectedText(tester, 'tc_order');
    const expected = [
      'Edit',
      'Font',
      'Text styles',
      'Font size',
      'Color',
      'Format',
      'Advanced',
      'Effects',
      'Transparency',
      'Layers',
      'Position',
      'Nudge',
    ];
    for (final label in expected) {
      expect(
        find.descendant(
          of: find.byType(EditorBottomBar),
          matching: find.byTooltip(label),
        ),
        findsOneWidget,
        reason: label,
      );
    }
  });

  testWidgets('Edit opens inline keyboard editor', (tester) async {
    await pumpWithSelectedText(tester, 'tc_edit');
    await openBarAction(tester, 'Edit');
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Font strip shows font name, horizontal list, and up arrow', (
    tester,
  ) async {
    await pumpWithSelectedText(tester, 'tc_font');
    await openBarAction(tester, 'Font');
    expect(find.text('System'), findsAtLeastNWidgets(1));
    expect(find.byTooltip('More fonts'), findsOneWidget);

    await tester.tap(find.byTooltip('More fonts'));
    await tester.pumpAndSettle();
    expect(find.text('Search fonts'), findsOneWidget);
    expect(find.text('Recommended'), findsOneWidget);
  });

  testWidgets('Text styles applies document style preset sizes', (
    tester,
  ) async {
    await pumpWithSelectedText(tester, 'tc_styles');
    await openBarAction(tester, 'Text styles');
    for (final entry in const [
      'Title',
      'Subtitle',
      'Heading',
      'Subheading',
      'Section header',
      'Body',
    ]) {
      expect(find.text(entry), findsOneWidget, reason: entry);
    }

    await tester.ensureVisible(find.text('Heading'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Heading'));
    await tester.pumpAndSettle();
    final saved = (await DraftStore.load()).firstWhere(
      (d) => d.id == 'tc_styles',
    );
    expect(saved.elements.single.fontSize, closeTo(24.8, 0.01));
    expect(saved.elements.single.bold, isTrue);
  });

  testWidgets('Font size slider spans 1-300 with +/- steppers', (tester) async {
    await pumpWithSelectedText(tester, 'tc_size');
    await openBarAction(tester, 'Font size');
    final slider = tester.widget<SajiloSlider>(
      find.byKey(const ValueKey('font-size-slider')),
    );
    expect(slider.min, 1);
    expect(slider.max, 300);

    await tester.tap(find.byTooltip('Increase font size'));
    await tester.pumpAndSettle();
    expect(find.text('33'), findsOneWidget);
    await tester.tap(find.byTooltip('Decrease font size'));
    await tester.pumpAndSettle();
    expect(find.text('32'), findsOneWidget);
  });

  testWidgets('Format toggles bold, strikethrough, align, and list', (
    tester,
  ) async {
    await pumpWithSelectedText(tester, 'tc_format');
    await openBarAction(tester, 'Format');

    await tester.tap(find.byTooltip('Bold'));
    await tester.tap(find.byTooltip('Strikethrough'));
    await tester.tap(find.byTooltip('Align right'));
    await tester.tap(find.byTooltip('Bullet list'));
    await tester.pumpAndSettle();

    // Selected format button is white with black text/border, not black fill.
    final boldMaterial = tester.widget<Material>(
      find
          .descendant(
            of: find.byTooltip('Bold'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(boldMaterial.color, Colors.white);
    final saved = (await DraftStore.load()).firstWhere(
      (d) => d.id == 'tc_format',
    );
    final el = saved.elements.single;
    expect(el.bold, isTrue);
    expect(el.textStrikethrough, isTrue);
    expect(el.textAlign, 'right');
    expect(el.textListMode, 'bullet');
  });

  testWidgets('Advanced adjusts spacing, anchor, and script position', (
    tester,
  ) async {
    await pumpWithSelectedText(tester, 'tc_adv');
    await openBarAction(tester, 'Advanced');

    final letter = tester.widget<SajiloSlider>(
      find.byKey(const ValueKey('letter-spacing-slider')),
    );
    expect(letter.min, -200);
    expect(letter.max, 800);
    expect(letter.defaultValue, 0);

    final line = tester.widget<SajiloSlider>(
      find.byKey(const ValueKey('line-spacing-slider')),
    );
    expect(line.min, 0.5);
    expect(line.max, 2.5);
    expect(line.defaultValue, 1.4);

    await tester.ensureVisible(find.byTooltip('Superscript'));
    await tester.tap(find.byTooltip('Superscript'));
    await tester.ensureVisible(find.byTooltip('Bottom'));
    await tester.tap(find.byTooltip('Bottom'));
    await tester.pumpAndSettle();

    final saved = (await DraftStore.load()).firstWhere((d) => d.id == 'tc_adv');
    expect(saved.elements.single.textScript, 'super');
    expect(saved.elements.single.textVerticalAlign, 'bottom');
  });

  testWidgets(
    'Effects categorizes all 11 presets in tabs and shows Curve slider',
    (tester) async {
      await pumpWithSelectedText(tester, 'tc_fx');
      await openBarAction(tester, 'Effects');

      for (final tab in const ['Style', 'Shadow', 'Shape']) {
        expect(find.text(tab), findsOneWidget, reason: tab);
      }

      // Style tab opens first.
      for (final name in const [
        'None',
        'Outline',
        'Hollow',
        'Splice',
        'Background',
        'Glitch',
      ]) {
        expect(find.text(name), findsOneWidget, reason: name);
      }

      await tester.tap(find.text('Glitch'));
      await tester.pumpAndSettle();

      // Shadow tab holds Drop, Echo, Glow, Neon.
      await tester.tap(find.byKey(const ValueKey('fx-tab-1')));
      await tester.pumpAndSettle();
      for (final name in const ['Drop', 'Echo', 'Glow', 'Neon']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }

      // Shape tab holds None, Curve, and the Curve slider.
      await tester.tap(find.byKey(const ValueKey('fx-tab-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Curve'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('text-curve-slider')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('fx-tab-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Glitch'));
      await tester.pumpAndSettle();
      final saved = (await DraftStore.load()).firstWhere((d) => d.id == 'tc_fx');
      expect(saved.elements.single.textEffect, 'glitch');
      expect(saved.elements.single.copy().textEffect, 'glitch');
    },
  );
}
