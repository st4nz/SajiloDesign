import 'package:design_maker/main.dart';
import 'package:design_maker/screens/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

  testWidgets('HomeScreen shows IG Post and Custom card at end of strip', (
    tester,
  ) async {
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

    expect(find.text('IG Post'), findsOneWidget);

    final listView = find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byWidgetPredicate(
        (w) => w is ListView && w.scrollDirection == Axis.horizontal,
      ),
    );
    await tester.drag(listView.first, const Offset(-500, 0));
    await tester.pumpAndSettle();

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

    await tester.tap(find.text('Start creating'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Custom size'));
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

    final wField = find.widgetWithText(TextField, 'Width (mm)');
    final hField = find.widgetWithText(TextField, 'Height (mm)');
    await tester.enterText(wField, '210');
    await tester.enterText(hField, '297');
    await tester.pumpAndSettle();

    expect(find.text('1240 × 1754 px · 150 DPI'), findsOneWidget);

    await tester.tap(find.text('cm'));
    await tester.pumpAndSettle();
    expect(find.text('Width (cm)'), findsOneWidget);
    expect(find.text('1240 × 1754 px · 150 DPI'), findsOneWidget);
  });
}
