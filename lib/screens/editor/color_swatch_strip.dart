import 'package:flutter/material.dart';

/// Canva-style quick swatch strip shown above the contextual bar when Color
/// is tapped: rainbow + (full picker), transparent, current color, presets,
/// and an expand arrow that opens the full color picker sheet.
class ColorSwatchStrip extends StatelessWidget {
  const ColorSwatchStrip({
    required this.current,
    required this.onPick,
    required this.onTransparent,
    required this.onExpand,
    super.key,
  });

  final Color current;
  final void Function(Color color) onPick;
  final VoidCallback onTransparent;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 2),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _Swatch(
                  tooltip: 'New color',
                  onTap: onExpand,
                  background: const SweepGradient(
                    colors: [
                      Color(0xFFE5484D),
                      Color(0xFFF5A524),
                      Color(0xFF46A758),
                      Color(0xFF0090FF),
                      Color(0xFF8E4EC6),
                      Color(0xFFE5484D),
                    ],
                  ),
                  child: const Icon(Icons.add, color: Colors.white, size: 22),
                ),
                _Swatch(
                  tooltip: 'Transparent',
                  onTap: onTransparent,
                  child: CustomPaint(painter: _TransparentPainter()),
                ),
                _Swatch(
                  tooltip: 'Current color',
                  color: current,
                  selected: true,
                  onTap: onExpand,
                ),
                _Swatch(
                  tooltip: 'White',
                  color: Colors.white,
                  onTap: () => onPick(Colors.white),
                ),
                _Swatch(
                  tooltip: 'Black',
                  color: Colors.black,
                  onTap: () => onPick(Colors.black),
                ),
                _Swatch(
                  tooltip: 'Navy',
                  color: const Color(0xFF0F172A),
                  onTap: () => onPick(const Color(0xFF0F172A)),
                ),
                _Swatch(
                  tooltip: 'Gray',
                  color: const Color(0xFF6B7280),
                  onTap: () => onPick(const Color(0xFF6B7280)),
                ),
                const SizedBox(width: 6),
                _Swatch(
                  tooltip: 'More colors',
                  onTap: onExpand,
                  border: true,
                  child: const Icon(
                    Icons.arrow_upward,
                    color: Colors.black,
                    size: 20,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.tooltip,
    required this.onTap,
    this.color,
    this.background,
    this.child,
    this.selected = false,
    this.border = false,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Color? color;
  final Gradient? background;
  final Widget? child;
  final bool selected;
  final bool border;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 46,
            height: 46,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color,
              gradient: background,
              border: Border.all(
                color: selected
                    ? Colors.black
                    : border
                    ? Colors.black26
                    : Colors.black.withValues(alpha: .15),
                width: selected ? 3 : 1,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Checkerboard with a diagonal slash marking "no color".
class _TransparentPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 6.0;
    final light = Paint()..color = const Color(0xFFE5E7EB);
    final dark = Paint()..color = const Color(0xFFCBD5E1);
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        final even = ((x / cell).floor() + (y / cell).floor()).isEven;
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), even ? light : dark);
      }
    }
    canvas.drawLine(
      Offset.zero,
      Offset(size.width, size.height),
      Paint()
        ..color = Colors.black87
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant _TransparentPainter oldDelegate) => false;
}
