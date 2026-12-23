import 'dart:ui';

/// Offset correction and guide lines for one snap step.
class SnapResult {
  const SnapResult({this.dx = 0, this.dy = 0, this.guideX, this.guideY});

  final double dx;
  final double dy;

  /// Design-space positions of the engaged vertical/horizontal guide lines.
  final double? guideX;
  final double? guideY;
}

/// Soft-snaps [moving] to canvas edges/centre and sibling element edges or
/// centres, within [threshold] design units. [exclude] (the moving element's
/// own rect) is skipped so an element never snaps to itself. Returns the
/// correction to apply.
SnapResult computeSnap(
  Rect moving, {
  required List<Rect> targets,
  required Size canvas,
  required double threshold,
  Rect? exclude,
}) {
  final xs = <double>[0, canvas.width / 2, canvas.width];
  final ys = <double>[0, canvas.height / 2, canvas.height];
  for (final r in targets) {
    if (r == exclude) continue;
    xs.addAll([r.left, r.center.dx, r.right]);
    ys.addAll([r.top, r.center.dy, r.bottom]);
  }

  (double, double?)? bestFor(List<double> fixed, List<double> moving) {
    double best = threshold;
    double? guide;
    double? delta;
    for (final target in fixed) {
      for (final line in moving) {
        final d = target - line;
        if (d.abs() < best) {
          best = d.abs();
          guide = target;
          delta = d;
        }
      }
    }
    return delta == null ? null : (delta, guide);
  }

  final bestX = bestFor(xs, [moving.left, moving.center.dx, moving.right]);
  final bestY = bestFor(ys, [moving.top, moving.center.dy, moving.bottom]);
  return SnapResult(
    dx: bestX?.$1 ?? 0,
    dy: bestY?.$1 ?? 0,
    guideX: bestX?.$2,
    guideY: bestY?.$2,
  );
}
