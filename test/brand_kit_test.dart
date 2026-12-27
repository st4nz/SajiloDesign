import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/services/brand_kit_store.dart';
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

  testWidgets('Canvas editor toolbar opens docked Brand sheet', (tester) async {
    await BrandKitStore.save(
      const BrandKit(
        name: 'Studio Kit',
        colors: [Color(0xFFD62828)],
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
    expect(find.text('Edit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
