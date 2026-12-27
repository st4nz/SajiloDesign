import 'dart:ui';

/// One offline mockup scene. [assetPath] is a PNG overlay whose screen area
/// is transparent, so the design is composited behind it.
class MockupScene {
  const MockupScene({
    required this.id,
    required this.name,
    required this.assetPath,
    required this.quad,
  });

  final String id;
  final String name;
  final String assetPath;

  /// Screen cut-out corners in normalized image coordinates, ordered
  /// top-left, top-right, bottom-right, bottom-left.
  final List<Offset> quad;
}

const mockupScenes = <MockupScene>[
  MockupScene(
    id: 'iphone18_pro_max',
    name: 'iPhone 18 Pro Max',
    assetPath: 'assets/mockups/iphone18_pro_max.png',
    quad: [
      Offset(0.3423, 0.1519),
      Offset(0.6572, 0.1519),
      Offset(0.6572, 0.8477),
      Offset(0.3423, 0.8477),
    ],
  ),
];
