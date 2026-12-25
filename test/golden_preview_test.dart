import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/editor/canvas_widgets.dart';
import 'package:design_maker/widgets/pages_overview_sheet.dart';
import 'package:design_maker/widgets/template_preview.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Allows minor sub-pixel anti-aliasing differences between macOS and Linux CI.
class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile);

  static const double _tolerance = 0.02;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= _tolerance) {
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    throw FlutterError(error);
  }
}

void main() {
  setUpAll(() {
    if (goldenFileComparator is LocalFileComparator) {
      final current = goldenFileComparator as LocalFileComparator;
      goldenFileComparator = _TolerantGoldenComparator(
        current.basedir.resolve('golden_preview_test.dart'),
      );
    }
  });

  testWidgets('DesignPreview renders shapes deterministically', (tester) async {
    final elements = [
      EditorElement(
        id: 'bg_rect',
        type: ElementType.shape,
        shape: ShapeType.roundedRect,
        x: 60,
        y: 60,
        width: 300,
        height: 220,
        borderRadius: 32,
        color: const Color(0xFFD62828),
        zIndex: 0,
      ),
      EditorElement(
        id: 'accent_circle',
        type: ElementType.shape,
        shape: ShapeType.circle,
        x: 200,
        y: 120,
        width: 140,
        height: 140,
        color: const Color(0xFF0F766E),
        strokeColor: Colors.white,
        strokeWidth: 8,
        opacity: 0.9,
        zIndex: 1,
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: RepaintBoundary(
              key: const ValueKey('golden-design-preview'),
              child: DesignPreview(
                width: 400,
                height: 400,
                backgroundColor: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(16),
                elements: elements,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('golden-design-preview')),
      matchesGoldenFile('goldens/design_preview_shapes.png'),
    );
  });

  testWidgets('PageIndicatorBar matches golden layout', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: const Color(0xFFF1F2F4),
          body: Center(
            child: RepaintBoundary(
              key: const ValueKey('golden-page-indicator'),
              child: PageIndicatorBar(
                pageCount: 5,
                currentIndex: 1,
                onTap: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('golden-page-indicator')),
      matchesGoldenFile('goldens/page_indicator_bar.png'),
    );
  });

  testWidgets('PagesOverviewScreen matches golden layout', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: RepaintBoundary(
          key: const ValueKey('golden-pages-overview'),
          child: PagesOverviewScreen(
            pages: [
              CanvasPage(
                backgroundColor: Colors.white,
                elements: [
                  EditorElement(
                    id: 's1',
                    type: ElementType.shape,
                    shape: ShapeType.roundedRect,
                    x: 80,
                    y: 80,
                    width: 240,
                    height: 240,
                    borderRadius: 24,
                    color: const Color(0xFFD62828),
                  ),
                ],
              ),
              CanvasPage(backgroundColor: const Color(0xFFF8FAFC)),
            ],
            currentIndex: 1,
            designWidth: 400,
            designHeight: 500,
            onSelect: (_) {},
            onAdd: () {},
            onDuplicate: (_) {},
            onDelete: (_) {},
            onClose: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const ValueKey('golden-pages-overview')),
      matchesGoldenFile('goldens/pages_overview.png'),
    );
  });
}
