import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/canvas_screen.dart';
import 'package:design_maker/screens/editor/tools_strip.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:design_maker/services/svg_exporter.dart';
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

  tearDown(() {
    JsonFileStore.memoryOverride = null;
  });

  Widget wrapCanvas(Draft draft) => LiquidGlassWidgets.wrap(
    theme: const GlassThemeData.minimal(),
    brightnessResolver: Theme.maybeBrightnessOf,
    child: MaterialApp(home: CanvasScreen(draft: draft)),
  );

  testWidgets('Tools tab opens docked strip and inserts sticky note, shapes, and draw mode', (
    tester,
  ) async {
    final draft = Draft(
      id: 'tools_test',
      title: 'Tools Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    // Scroll bottom bar horizontally if needed and tap Tools.
    await tester.ensureVisible(find.text('Tools'));
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('canvas-tools-strip')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-select')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-draw')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-shapes')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-line')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-sticky')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-text')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-signature')), findsOneWidget);
    expect(find.byKey(const ValueKey('canvas-tool-table')), findsOneWidget);

    // Draw mode shows floating brush pill (Pen, Marker, Highlighter, Eraser)
    // and mounts CanvasDrawOverlay.
    await tester.tap(find.byKey(const ValueKey('canvas-tool-draw')));
    await tester.pumpAndSettle();
    expect(find.byType(CanvasDrawOverlay), findsOneWidget);
    expect(find.byKey(const ValueKey('draw-brush-pen')), findsOneWidget);
    expect(find.byKey(const ValueKey('draw-brush-marker')), findsOneWidget);
    expect(find.byKey(const ValueKey('draw-brush-highlighter')), findsOneWidget);
    expect(find.byKey(const ValueKey('draw-brush-eraser')), findsOneWidget);
    expect(find.byKey(const ValueKey('draw-color-swatch')), findsOneWidget);

    // Selecting Highlighter updates brush cleanly; weight menu reveals Done.
    await tester.tap(find.byKey(const ValueKey('draw-brush-highlighter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('draw-weight-menu')));
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);

    // Exiting Draw with no strokes closes cleanly.
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(CanvasDrawOverlay), findsNothing);

    // Re-open Tools, tap Line to reveal the floating 3-option pill, and insert Curved line.
    await tester.ensureVisible(find.text('Tools'));
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('canvas-tool-line')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('tools-line-line')), findsOneWidget);
    expect(find.byKey(const ValueKey('tools-line-elbowLine')), findsOneWidget);
    expect(find.byKey(const ValueKey('tools-line-curvedLine')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tools-line-curvedLine')));
    await tester.pumpAndSettle();

    // Inserting selects the new line; tap Done to return to the main bar.
    await tester.tap(find.byTooltip('Done'));
    await tester.pumpAndSettle();

    // Re-open Tools, tap Sticky note to reveal 6 color swatches, and insert pink note.
    await tester.ensureVisible(find.text('Tools'));
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('canvas-tool-sticky')));
    await tester.pumpAndSettle();
    for (final c in ['yellow', 'orange', 'pink', 'blue', 'green', 'purple']) {
      expect(find.byKey(ValueKey('tools-sticky-$c')), findsOneWidget);
    }
    await tester.tap(find.byKey(const ValueKey('tools-sticky-pink')));
    await tester.pumpAndSettle();
    expect(find.text('Sticky note'), findsOneWidget);
  });

  testWidgets('Create signature sheet switches Text, Draw, and Upload tabs', (
    tester,
  ) async {
    final draft = Draft(
      id: 'sig_test',
      title: 'Sig Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tools'));
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('canvas-tool-signature')));
    await tester.pumpAndSettle();

    expect(find.text('Create signature'), findsOneWidget);
    expect(find.byKey(const ValueKey('sig-name-field')), findsOneWidget);
    expect(find.byKey(const ValueKey('sig-font-dropdown')), findsOneWidget);
    expect(find.text('Save signature'), findsOneWidget);
    expect(find.text('Add signature'), findsOneWidget);

    // Draw tab shows Undo, Clear Signature, and Weight slider.
    await tester.tap(find.byKey(const ValueKey('sig-tab-draw')));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Clear Signature'), findsOneWidget);
    expect(find.text('Weight'), findsOneWidget);

    // Upload tab shows the upload drop box.
    await tester.tap(find.byKey(const ValueKey('sig-tab-upload')));
    await tester.pumpAndSettle();
    expect(find.text('Upload a signature image'), findsOneWidget);
  });

  testWidgets('Table tool inserts real ElementType.table with table contextual actions', (
    tester,
  ) async {
    final draft = Draft(
      id: 'table_test',
      title: 'Table Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Tools'));
    await tester.tap(find.text('Tools'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('canvas-tool-table')));
    await tester.tap(find.byKey(const ValueKey('canvas-tool-table')));
    await tester.pumpAndSettle();

    expect(find.text('Insert table'), findsOneWidget);
    await tester.tap(find.text('Insert 3 × 3 table'));
    await tester.pumpAndSettle();

    // Table contextual bar shows table actions, never photo actions.
    expect(find.text('Edit table'), findsOneWidget);
    expect(find.text('BG remover'), findsNothing);
    expect(find.text('Adjust'), findsNothing);
    expect(find.text('Eraser'), findsNothing);
    expect(find.text('Filters'), findsNothing);
    expect(find.text('Replace'), findsNothing);

    // SVG export serializes table rects and cell text.
    final svg = SvgExporter.buildSvg(
      width: 400,
      height: 200,
      backgroundColor: Colors.white,
      elements: [
        EditorElement(
          id: 'tbl1',
          type: ElementType.table,
          x: 10,
          y: 10,
          width: 300,
          height: 120,
          tableRows: 2,
          tableCols: 2,
          tableCells: const ['Name', 'Score', 'Ram', '98'],
        ),
      ],
    );
    expect(svg, contains('<rect '));
    expect(svg, contains('Name'));
    expect(svg, contains('98'));

    // Opening Edit table and closing with no changes keeps Undo history clean.
    await tester.tap(find.text('Edit table'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    // One undo removes the table itself (no extra no-op snapshot pushed).
    await tester.tap(find.byTooltip('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Edit table'), findsNothing);
  });

  test('exportDrawStrokesToPng returns null for eraser-only or fully erased ink', () async {
    final eraserOnly = CanvasDrawStroke(
      color: Colors.black,
      widthRatio: 0.08,
      isEraser: true,
      first: const Offset(0.5, 0.5),
    );
    expect(
      await exportDrawStrokesToPng(
        strokes: [eraserOnly],
        designWidth: 400,
        designHeight: 400,
      ),
      isNull,
    );

    final dot = CanvasDrawStroke(
      color: Colors.blue,
      widthRatio: 0.04,
      first: const Offset(0.5, 0.5),
    );
    final bigErase = CanvasDrawStroke(
      color: Colors.black,
      widthRatio: 0.3,
      isEraser: true,
      first: const Offset(0.5, 0.5),
    );
    expect(
      await exportDrawStrokesToPng(
        strokes: [dot, bigErase],
        designWidth: 400,
        designHeight: 400,
      ),
      isNull,
    );
  });

  testWidgets('Drawing and signature layers hide photo-only contextual actions', (
    tester,
  ) async {
    final drawing = EditorElement(
      id: 'draw1',
      type: ElementType.image,
      x: 100,
      y: 100,
      width: 240,
      height: 160,
      imagePath: 'data:image/png;base64,iVBORw0KGgo=',
      imageRole: 'drawing',
      imageFit: 'contain',
    );
    expect(drawing.copy().imageRole, 'drawing');

    final draft = Draft(
      id: 'ink_menu_test',
      title: 'Ink Menu Test',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 30),
      elements: [drawing],
    );
    await tester.pumpWidget(wrapCanvas(draft));
    await tester.pumpAndSettle();

    // Open Layers and select the drawing element.
    await tester.ensureVisible(find.text('Layers'));
    await tester.tap(find.text('Layers'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Image'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.text('Flip'), findsOneWidget);
    expect(find.text('Shadow'), findsOneWidget);
    expect(find.text('Transparency'), findsOneWidget);
    expect(find.text('BG remover'), findsNothing);
    expect(find.text('Adjust'), findsNothing);
    expect(find.text('Eraser'), findsNothing);
    expect(find.text('Filters'), findsNothing);
    expect(find.text('Replace'), findsNothing);
    expect(find.text('Crop'), findsNothing);
  });
}
