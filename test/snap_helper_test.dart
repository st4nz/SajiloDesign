import 'dart:ui';

import 'package:design_maker/widgets/snap_helper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('snaps to canvas edges and centre', () {
    final r = computeSnap(
      const Rect.fromLTWH(2, 2, 100, 100),
      targets: const [],
      canvas: const Size(400, 400),
      threshold: 8,
    );
    expect(r.dx, -2);
    expect(r.dy, -2);
    expect(r.guideX, 0);
    expect(r.guideY, 0);
  });

  test('snaps to a sibling edge and reports the guide line', () {
    final sibling = const Rect.fromLTWH(200, 100, 100, 100);
    final r = computeSnap(
      const Rect.fromLTWH(194, 250, 54, 50),
      targets: [sibling],
      canvas: const Size(1000, 1000),
      threshold: 8,
    );
    // The moving right edge (248) is 2 px from the sibling centre (250).
    expect(r.dx, 2);
    expect(r.guideX, 250);
    expect(r.dy, 0);
    expect(r.guideY, isNull);
  });

  test('does not snap beyond the threshold', () {
    final r = computeSnap(
      const Rect.fromLTWH(50, 50, 10, 10),
      targets: const [],
      canvas: const Size(1000, 1000),
      threshold: 8,
    );
    expect(r.dx, 0);
    expect(r.dy, 0);
    expect(r.guideX, isNull);
    expect(r.guideY, isNull);
  });

  test('ignores the excluded rect (the moving element itself)', () {
    final own = const Rect.fromLTWH(100, 100, 50, 50);
    final r = computeSnap(
      const Rect.fromLTWH(103, 103, 50, 50),
      targets: [own],
      exclude: own,
      canvas: const Size(1000, 1000),
      threshold: 8,
    );
    expect(r.dx, 0);
    expect(r.dy, 0);
    expect(r.guideX, isNull);
    expect(r.guideY, isNull);
  });
}
