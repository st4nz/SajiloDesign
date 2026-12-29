import 'package:design_maker/data/mockups.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('mockupQuadMatrix maps rectangle corners onto tilted desk quad', () {
    final scene = mockupScenes.firstWhere((s) => s.id == 'iphone16_pro_desk');
    final quad = scene.screenQuad!;
    const w = 1080.0;
    const h = 1440.0;
    final size = mockupQuadSize(quad, w, h);
    final matrix = mockupQuadMatrix(quad, w, h, size.width, size.height);
    expect(matrix, isNotNull);

    final src = [
      Offset.zero,
      Offset(size.width, 0),
      Offset(size.width, size.height),
      Offset(0, size.height),
    ];
    for (var i = 0; i < 4; i++) {
      final mapped = MatrixUtils.transformPoint(matrix!, src[i]);
      final expected = Offset(quad[i].dx * w, quad[i].dy * h);
      expect((mapped - expected).distance, lessThan(0.01));
    }
    expect(size.height / size.width, inInclusiveRange(2.1, 2.5));
  });

  test('EditorElement serializes and copies mockupQuad', () {
    final scene = mockupScenes.firstWhere((s) => s.id == 'iphone16_pro_desk');
    final original = EditorElement(
      id: 'm1',
      type: ElementType.image,
      x: 0,
      y: 0,
      width: 1080,
      height: 1440,
      mockupAsset: scene.assetPath,
      mockupScreen: scene.screen,
      mockupQuad: scene.screenQuad,
    );
    final restored = original.copy(id: 'm2');
    expect(restored.id, 'm2');
    expect(restored.mockupAsset, scene.assetPath);
    expect(restored.mockupQuad, scene.screenQuad);

    final legacy = EditorElement.fromJson({
      'id': 'legacy',
      'type': 'image',
      'x': 0,
      'y': 0,
      'width': 1080,
      'height': 1080,
      'mockupAsset': 'assets/mockups/iphone18_pro_max.png',
    });
    expect(legacy.mockupAsset, 'assets/mockups/iphone18_pro_max.webp');
  });
}
