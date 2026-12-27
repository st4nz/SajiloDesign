part of 'color_picker_sheet.dart';

class _GradientThumbPainter extends CustomPainter {
  const _GradientThumbPainter(this.start, this.end, this.style);

  final Color start;
  final Color end;
  final GradientStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..shader = buildElementGradient(start, end, style, rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(11)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _GradientThumbPainter old) =>
      old.start != start || old.end != end || old.style != style;
}

extension on _ColorPickerSheetState {
  Widget _svField(HSVColor active) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        const height = 170.0;
        void update(Offset local) {
          final saturation = (local.dx / width).clamp(0.0, 1.0);
          final value = 1 - (local.dy / height).clamp(0.0, 1.0);
          _setActive(active.withSaturation(saturation).withValue(value));
        }

        return GestureDetector(
          onPanDown: (d) {
            widget.onGestureStart?.call();
            update(d.localPosition);
          },
          onPanUpdate: (d) => update(d.localPosition),
          onPanEnd: (_) => widget.onGestureEnd?.call(),
          onPanCancel: () => widget.onGestureEnd?.call(),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ColoredBox(
                      color: HSVColor.fromAHSV(1, active.hue, 1, 1).toColor(),
                    ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.white, Colors.transparent],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                    ),
                  ),
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Colors.black],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left:
                        (active.saturation * width).clamp(13.0, width - 13) -
                        13,
                    top:
                        ((1 - active.value) * height).clamp(13.0, height - 13) -
                        13,
                    child: const _RingKnob(size: 26),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _hueBar(double hue) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void update(Offset local) {
          final h = (local.dx / width).clamp(0.0, 1.0) * 360;
          _setActive(_active.withHue(h));
        }

        return GestureDetector(
          onPanDown: (d) {
            widget.onGestureStart?.call();
            update(d.localPosition);
          },
          onPanUpdate: (d) => update(d.localPosition),
          onPanEnd: (_) => widget.onGestureEnd?.call(),
          onPanCancel: () => widget.onGestureEnd?.call(),
          child: SizedBox(
            width: width,
            height: 26,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFF0000),
                          Color(0xFFFFFF00),
                          Color(0xFF00FF00),
                          Color(0xFF00FFFF),
                          Color(0xFF0000FF),
                          Color(0xFFFF00FF),
                          Color(0xFFFF0000),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: ((hue / 360) * width).clamp(11.0, width - 11) - 11,
                  top: 2,
                  child: const _DotKnob(size: 22),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _alphaBar() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        void update(Offset local) {
          _setAlpha(local.dx / width);
        }

        final hueColor = HSVColor.fromAHSV(1, _active.hue, 1, 1).toColor();
        return GestureDetector(
          onPanDown: (d) {
            widget.onGestureStart?.call();
            update(d.localPosition);
          },
          onPanUpdate: (d) => update(d.localPosition),
          onPanEnd: (_) => widget.onGestureEnd?.call(),
          onPanCancel: () => widget.onGestureEnd?.call(),
          child: SizedBox(
            width: width,
            height: 26,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Checkerboard under the gradient: it shows through the
                // transparent end and is covered by opaque color at the other.
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: CustomPaint(painter: _CheckerPainter()),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: LinearGradient(
                        colors: [hueColor.withValues(alpha: 0), hueColor],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: (_activeAlpha * width).clamp(11.0, width - 11) - 11,
                  top: 2,
                  child: const _DotKnob(size: 22),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Transparent-center ring knob for the SV field.
class _RingKnob extends StatelessWidget {
  const _RingKnob({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
      ),
    );
  }
}

/// Solid white dot knob for the hue and alpha bars.
class _DotKnob extends StatelessWidget {
  const _DotKnob({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.black.withValues(alpha: .3)),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
        ),
      ),
    );
  }
}

/// Light checkerboard used under the alpha slider.
class _CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => paintCheckerboard(canvas, size);

  @override
  bool shouldRepaint(covariant _CheckerPainter oldDelegate) => false;
}
