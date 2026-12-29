import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// One offline mockup scene. [assetPath] is a transparent-screen WebP overlay
/// so the page/photo underneath shows through.
class MockupScene {
  const MockupScene({
    required this.id,
    required this.name,
    required this.category,
    required this.assetPath,
    required this.screen,
    this.screenQuad,
    this.aspectRatio = 1.0,
    this.keywords = const <String>[],
  });

  final String id;
  final String name;
  final String category;
  final String assetPath;

  /// Screen cut-out in normalized (0..1) scene coordinates.
  final Rect screen;

  /// Optional 4-corner perspective quad `[TL, TR, BR, BL]` in normalized
  /// (0..1) scene coordinates for tilted screens.
  final List<Offset>? screenQuad;

  /// Natural `width / height` ratio of [assetPath].
  final double aspectRatio;

  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return name.toLowerCase().contains(q) ||
        id.toLowerCase().contains(q) ||
        category.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// Ordered mockup categories shown inside Elements → Mockups.
const mockupGroups = <String>['Smartphone', 'Laptop'];

const mockupScenes = <MockupScene>[
  MockupScene(
    id: 'iphone18_pro_max',
    name: 'iPhone 18 Pro Max',
    category: 'Smartphone',
    assetPath: 'assets/mockups/iphone18_pro_max.webp',
    screen: Rect.fromLTRB(0.3423, 0.1519, 0.6572, 0.8477),
    keywords: ['phone', 'mobile', 'hand', 'ios'],
  ),
  MockupScene(
    id: 'iphone16_pro_desk',
    name: 'iPhone 16 Pro Desk',
    category: 'Smartphone',
    assetPath: 'assets/mockups/iphone16_pro_desk.webp',
    screen: Rect.fromLTRB(0.3923, 0.3529, 0.5421, 0.5376),
    screenQuad: [
      Offset(0.3923, 0.3617), // TL
      Offset(0.4929, 0.3529), // TR
      Offset(0.5421, 0.5252), // BR
      Offset(0.4407, 0.5376), // BL
    ],
    aspectRatio: 1728 / 2304,
    keywords: ['phone', 'mobile', 'woman', 'table', 'cafe'],
  ),
  MockupScene(
    id: 'iphone16_pro_office',
    name: 'iPhone 16 Pro Office',
    category: 'Smartphone',
    assetPath: 'assets/mockups/iphone16_pro_office.webp',
    screen: Rect.fromLTRB(0.4233, 0.2177, 0.6411, 0.6259),
    screenQuad: [
      Offset(0.5177, 0.2177), // TL
      Offset(0.6411, 0.2629), // TR
      Offset(0.5454, 0.6259), // BR
      Offset(0.4233, 0.5704), // BL
    ],
    aspectRatio: 2304 / 1728,
    keywords: ['phone', 'mobile', 'man', 'desk', 'office', 'keyboard'],
  ),
  MockupScene(
    id: 'macbook_pro_desk',
    name: 'MacBook Pro Desk',
    category: 'Laptop',
    assetPath: 'assets/mockups/macbook_pro_desk.webp',
    screen: Rect.fromLTRB(0.2982, 0.2239, 0.8039, 0.6925),
    screenQuad: [
      Offset(0.3078, 0.2239), // TL
      Offset(0.8039, 0.2271), // TR
      Offset(0.7943, 0.6925), // BR
      Offset(0.2982, 0.6635), // BL
    ],
    aspectRatio: 2304 / 1728,
    keywords: ['mac', 'computer', 'notebook', 'desk', 'screen'],
  ),
];

/// Returns the natural `(width, height)` in pixels for a normalized 4-corner
/// mockup [quad] mapped onto an element of size `w × h`.
Size mockupQuadSize(List<Offset> quad, double w, double h) {
  Offset px(Offset p) => Offset(p.dx * w, p.dy * h);
  final tl = px(quad[0]);
  final tr = px(quad[1]);
  final br = px(quad[2]);
  final bl = px(quad[3]);
  final sw = ((tr - tl).distance + (br - bl).distance) / 2;
  final sh = ((bl - tl).distance + (br - tr).distance) / 2;
  return Size(math.max(1.0, sw), math.max(1.0, sh));
}

/// Solves the 2D projective homography mapping `(0,0) → TL`, `(sw,0) → TR`,
/// `(sw,sh) → BR`, `(0,sh) → BL` where corners are normalized in `0..1` of
/// an element sized `w × h`.
Matrix4? mockupQuadMatrix(
  List<Offset> quad,
  double w,
  double h,
  double sw,
  double sh,
) {
  if (quad.length != 4 || sw <= 0 || sh <= 0 || w <= 0 || h <= 0) return null;
  final src = <Offset>[
    Offset.zero,
    Offset(sw, 0),
    Offset(sw, sh),
    Offset(0, sh),
  ];
  final dst = <Offset>[for (final p in quad) Offset(p.dx * w, p.dy * h)];

  // Augmented 8x9 linear system for [h00, h01, h02, h10, h11, h12, h20, h21].
  final a = List.generate(8, (_) => List<double>.filled(9, 0.0));
  for (var i = 0; i < 4; i++) {
    final u = src[i].dx;
    final v = src[i].dy;
    final x = dst[i].dx;
    final y = dst[i].dy;

    final r0 = a[i * 2];
    r0[0] = u;
    r0[1] = v;
    r0[2] = 1;
    r0[6] = -u * x;
    r0[7] = -v * x;
    r0[8] = x;

    final r1 = a[i * 2 + 1];
    r1[3] = u;
    r1[4] = v;
    r1[5] = 1;
    r1[6] = -u * y;
    r1[7] = -v * y;
    r1[8] = y;
  }

  // Gaussian elimination with partial pivoting.
  for (var col = 0; col < 8; col++) {
    var pivot = col;
    for (var row = col + 1; row < 8; row++) {
      if (a[row][col].abs() > a[pivot][col].abs()) pivot = row;
    }
    if (a[pivot][col].abs() < 1e-12) return null;
    if (pivot != col) {
      final tmp = a[col];
      a[col] = a[pivot];
      a[pivot] = tmp;
    }
    final div = a[col][col];
    for (var j = col; j <= 8; j++) {
      a[col][j] /= div;
    }
    for (var row = 0; row < 8; row++) {
      if (row == col) continue;
      final factor = a[row][col];
      if (factor == 0) continue;
      for (var j = col; j <= 8; j++) {
        a[row][j] -= factor * a[col][j];
      }
    }
  }

  return Matrix4.identity()
    ..setEntry(0, 0, a[0][8])
    ..setEntry(0, 1, a[1][8])
    ..setEntry(0, 3, a[2][8])
    ..setEntry(1, 0, a[3][8])
    ..setEntry(1, 1, a[4][8])
    ..setEntry(1, 3, a[5][8])
    ..setEntry(3, 0, a[6][8])
    ..setEntry(3, 1, a[7][8]);
}
