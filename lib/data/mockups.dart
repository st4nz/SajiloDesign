import 'dart:ui';

/// One offline mockup scene. [assetPath] is a PNG overlay whose screen area
/// is transparent, so the page underneath shows through.
class MockupScene {
  const MockupScene({
    required this.id,
    required this.name,
    required this.assetPath,
    required this.screen,
  });

  final String id;
  final String name;
  final String assetPath;

  /// Screen cut-out in normalized (0..1) scene coordinates.
  final Rect screen;
}

const mockupScenes = <MockupScene>[
  MockupScene(
    id: 'iphone18_pro_max',
    name: 'iPhone 18 Pro Max',
    assetPath: 'assets/mockups/iphone18_pro_max.png',
    screen: Rect.fromLTRB(0.3423, 0.1519, 0.6572, 0.8477),
  ),
];
