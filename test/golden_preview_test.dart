import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/widgets/template_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
}
