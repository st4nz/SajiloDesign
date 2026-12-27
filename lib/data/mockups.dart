/// One offline mockup scene. [assetPath] is a PNG overlay whose screen area
/// is transparent, so the page underneath shows through.
class MockupScene {
  const MockupScene({
    required this.id,
    required this.name,
    required this.assetPath,
  });

  final String id;
  final String name;
  final String assetPath;
}

const mockupScenes = <MockupScene>[
  MockupScene(
    id: 'iphone18_pro_max',
    name: 'iPhone 18 Pro Max',
    assetPath: 'assets/mockups/iphone18_pro_max.png',
  ),
];
