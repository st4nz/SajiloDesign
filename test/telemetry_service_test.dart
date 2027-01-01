import 'package:design_maker/main.dart';
import 'package:design_maker/services/telemetry_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TelemetryService.enabled.value = true;
  });

  test('TelemetryService defaults to enabled and persists toggle', () async {
    expect(TelemetryService.isConfigured, isFalse);
    expect(await TelemetryService.load(), isTrue);

    await TelemetryService.setEnabled(false);
    expect(TelemetryService.enabled.value, isFalse);
    expect(await TelemetryService.load(), isFalse);

    await TelemetryService.setEnabled(true);
    expect(TelemetryService.enabled.value, isTrue);
    expect(await TelemetryService.load(), isTrue);
  });

  test('runAppGuarded runs appRunner immediately when DSN is unset', () async {
    var ran = false;
    await TelemetryService.runAppGuarded(() => ran = true);
    expect(ran, isTrue);
  });

  testWidgets('More Preferences shows Anonymous telemetry toggle', (
    tester,
  ) async {
    await tester.pumpWidget(const DesignMakerApp());
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Anonymous telemetry'));
    await tester.pumpAndSettle();

    expect(find.text('Anonymous telemetry'), findsOneWidget);
    expect(
      find.text('Crash reports & active user count only'),
      findsOneWidget,
    );

    final toggle = find.byType(Switch);
    expect(tester.widget<Switch>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(TelemetryService.enabled.value, isFalse);
    expect(tester.widget<Switch>(toggle).value, isFalse);
    expect(await TelemetryService.load(), isFalse);
    expect(tester.takeException(), isNull);
  });
}
