import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../widgets/checkerboard.dart';

/// Canva-style quick swatch strip shown above the contextual bar when Color
/// is tapped: rainbow + (full picker), transparent, current color, presets,
/// and an expand arrow that opens the full color picker sheet.
class ColorSwatchStrip extends StatelessWidget {
  const ColorSwatchStrip({
    required this.current,
    required this.onPick,
    required this.onTransparent,
    required this.onExpand,
    this.documentColors = const [],
    this.suggestedColors = const [],
    super.key,
  });

  final Color current;
  final void Function(Color color) onPick;
  final VoidCallback onTransparent;
  final VoidCallback onExpand;
  final List<Color> documentColors;
  final List<Color> suggestedColors;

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
                  child: const Icon(LucideIcons.plus, color: Colors.white, size: 22),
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
                for (final c in documentColors)
                  _Swatch(
                    tooltip: 'Document color',
                    color: c,
                    onTap: () => onPick(c),
                  ),
                for (final c in suggestedColors)
                  if (!documentColors.any((d) => d.toARGB32() == c.toARGB32()))
                    _Swatch(
                      tooltip: 'Photo color',
                      color: c,
                      onTap: () => onPick(c),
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
                    LucideIcons.arrowUp,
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
    paintCheckerboard(canvas, size, cell: 6);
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
