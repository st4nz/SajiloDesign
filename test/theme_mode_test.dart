import 'dart:io';
import 'dart:ui' as ui;

import 'package:design_maker/main.dart';
import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/services/theme_store.dart';
import 'package:design_maker/widgets/camera_roll_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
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

    final dock = tester.widget<GlassTabBar>(find.byType(GlassTabBar));
    expect(dock.settings?.glassColor, const Color(0xD918191E));
    expect(dock.indicatorColor, const Color(0x2EFFFFFF));
    expect(dock.unselectedIconColor, const Color(0xFF9CA3AF));
    expect(dock.unselectedLabelColor, const Color(0xFF9CA3AF));

    final dockTheme = tester.widget<GlassTheme>(
      find.ancestor(
        of: find.byType(GlassTabBar),
        matching: find.byType(GlassTheme),
      ).first,
    );
    expect(
      dockTheme.data.dark.settings?.glassColor,
      const Color(0xD918191E),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Canvas stage matches near-black bottom bar in dark mode', (
    tester,
  ) async {
    final tmpDir = Directory.systemTemp.createTempSync('dark_stage_test');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/path_provider'),
          (_) async => tmpDir.path,
        );
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            null,
          ),
    );
    final key = GlobalKey();
    final draft = Draft(
      id: 'dark_stage_verify',
      title: 'Dark Stage',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 29),
      updatedAt: DateTime(2026, 12, 29),
    );
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          brightnessResolver: Theme.maybeBrightnessOf,
          child: MaterialApp(
            themeMode: ThemeMode.dark,
            darkTheme: ThemeData(
              useMaterial3: true,
              brightness: Brightness.dark,
            ),
            home: CanvasScreen(draft: draft),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final bytes = await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      image.dispose();
      return (data!, 800);
    });
    final data = bytes!.$1;
    final width = bytes.$2;
    Color px(int x, int y) {
      final i = (y * width + x) * 4;
      return Color.fromARGB(
        data.getUint8(i + 3),
        data.getUint8(i),
        data.getUint8(i + 1),
        data.getUint8(i + 2),
      );
    }

    expect(px(10, 90), const Color(0xFF0D0E12));
    expect(px(10, 500), const Color(0xFF0D0E12));
    expect(px(10, 580), const Color(0xFF0D0E12));
  });

  testWidgets('CameraRollSheet action tiles use dark surface in dark mode', (
    tester,
  ) async {
    const softDark = Color(0xFF23252C);
    const inkDark = Color(0xFFF3F4F6);
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          themeMode: ThemeMode.dark,
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,
            colorScheme: const ColorScheme.dark(
              surface: Color(0xFF141518),
              surfaceContainer: Color(0xFF1C1D22),
              surfaceContainerHighest: softDark,
              onSurface: inkDark,
            ),
          ),
          home: const Scaffold(body: CameraRollSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final cameraMaterial = tester.widget<Material>(
      find.ancestor(
        of: find.text('Camera'),
        matching: find.byType(Material),
      ).first,
    );
    expect(cameraMaterial.color, softDark);
    expect(cameraMaterial.color, isNot(inkDark));
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
