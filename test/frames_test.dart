import 'package:design_maker/data/frames.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/recent_elements_store.dart';
import 'package:design_maker/widgets/elements_sheet.dart';
import 'package:design_maker/widgets/grid_placeholder_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('frame catalog covers all 4 groups with searchable keywords', () {
    expect(frameGroups, const [
      'Basic shapes',
      'Film and photo',
      'Devices',
      'Paper',
    ]);
    for (final group in frameGroups) {
      expect(
        elementFrames.where((f) => f.group == group).length,
        greaterThanOrEqualTo(4),
        reason: 'Expected at least 4 frames in $group',
      );
    }
    expect(elementFrames.any((f) => f.matches('polaroid')), isTrue);
    expect(elementFrames.any((f) => f.matches('phone')), isTrue);
    expect(elementFrames.any((f) => f.matches('torn')), isTrue);
  });

  test('EditorElement serializes and copies frameId', () {
    final original = EditorElement(
      id: 'f1',
      type: ElementType.image,
      shape: ShapeType.circle,
      frameId: 'polaroid',
      width: 300,
      height: 360,
    );
    final copy = original.copy(id: 'f2');
    expect(copy.id, 'f2');
    expect(copy.frameId, 'polaroid');
    expect(findFrameDefinition('polaroid')?.style, FrameStyle.polaroid);
  });

  testWidgets('ElementsSheet Frames view renders categories, searches, and adds frame', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await RecentElementsStore.record(
      const RecentElementEntry(
        kind: RecentElementKind.frame,
        value: 'polaroid',
        label: 'Polaroid',
      ),
    );
    FrameDefinition? added;
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: ElementsSheet(
              closeOnSelect: false,
              nplLogoAssets: const [],
              flagAssets: const [],
              premierLeagueAssets: const [],
              laligaAssets: const [],
              onAddShape: (_) {},
              onAddGrid: (_) {},
              onAddFrame: (f) => added = f,
              onAddText: () {},
              onAddEmoji: (_) {},
              onAddPhotoPath: (_) {},
              onPickGallery: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Frames'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('elements_frames')), findsOneWidget);
    expect(find.text('Recently used'), findsOneWidget);
    expect(find.text('Polaroid'), findsOneWidget);
    expect(find.text('Basic shapes'), findsOneWidget);
    expect(find.text('Film and photo'), findsOneWidget);
    expect(find.text('Devices'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Paper'),
      160,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('elements_frames')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Paper'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('elements_frames')),
        matching: find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is CanvaPlaceholderPainter,
        ),
      ),
      findsWidgets,
    );

    await tester.enterText(find.byType(EditableText), 'polaroid');
    await tester.pumpAndSettle();
    expect(find.text('Film and photo'), findsOneWidget);
    expect(find.text('Devices'), findsNothing);

    await tester.tap(find.byType(FrameGraphic).first);
    await tester.pumpAndSettle();
    expect(added?.id, 'polaroid');
  });

  testWidgets('every frame renders non-zero placeholder bounds', (tester) async {
    for (final frame in elementFrames) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 120 * frame.aspectRatio,
                height: 120,
                child: FrameGraphic(
                  frame: frame,
                  child: const CustomPaint(
                    painter: CanvaPlaceholderPainter(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final painters = tester.widgetList<CustomPaint>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is CanvaPlaceholderPainter,
        ),
      );
      expect(painters, isNotEmpty, reason: '${frame.id} missing painter');
      for (final box in tester.renderObjectList<RenderBox>(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is CanvaPlaceholderPainter,
        ),
      )) {
        expect(
          box.size.width,
          greaterThan(15),
          reason: '${frame.id} width collapsed: ${box.size}',
        );
        expect(
          box.size.height,
          greaterThan(15),
          reason: '${frame.id} height collapsed: ${box.size}',
        );
      }
    }
  });
}
