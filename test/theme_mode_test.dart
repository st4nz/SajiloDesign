import 'package:design_maker/main.dart';
import 'package:design_maker/services/theme_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeStore.mode.value = ThemeMode.light;
  });

  test('ThemeStore persists light, dark, and system modes', () async {
    expect(await ThemeStore.load(), ThemeMode.light);

    await ThemeStore.setMode(ThemeMode.dark);
    expect(ThemeStore.mode.value, ThemeMode.dark);
    expect(await ThemeStore.load(), ThemeMode.dark);

    await ThemeStore.setMode(ThemeMode.system);
    expect(ThemeStore.mode.value, ThemeMode.system);
    expect(await ThemeStore.load(), ThemeMode.system);

    await ThemeStore.setMode(ThemeMode.light);
    expect(await ThemeStore.load(), ThemeMode.light);
  });

  testWidgets('More Appearance picker switches the app into dark mode', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    // Let the splash transition complete.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(
      Theme.of(tester.element(find.text('More'))).brightness,
      Brightness.light,
    );

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Appearance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Appearance'));
    await tester.pumpAndSettle();

    expect(find.text('Light'), findsWidgets);
    expect(find.text('Dark'), findsOneWidget);
    expect(find.text('System'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    expect(ThemeStore.mode.value, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.text('Appearance'))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
  });
}
