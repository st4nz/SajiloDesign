import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../services/brand_kit_store.dart';
import '../../widgets/checkerboard.dart';
import '../../widgets/color_picker_sheet.dart';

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
    return ValueListenableBuilder<BrandKit>(
      valueListenable: BrandKitStore.notifier,
      builder: (context, kit, _) {
        final seen = <int>{};
        List<Color> unique(Iterable<Color> source) {
          final out = <Color>[];
          for (final c in source) {
            final rgb = c.toARGB32() & 0xFFFFFF;
            if (seen.add(rgb)) out.add(c);
          }
          return out;
        }

        final brand = unique(kit.colors);
        final doc = unique(documentColors);
        final photo = unique(suggestedColors);
        final presets = unique(const [
          Colors.white,
          Colors.black,
          Color(0xFF0F172A),
          Color(0xFF6B7280),
        ]);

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
                      background: kRainbowSwatchGradient,
                      child: const Icon(
                        LucideIcons.plus,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    _Swatch(
                      tooltip: 'Transparent',
                      selected: current.a <= 0.01,
                      onTap: onTransparent,
                      child: CustomPaint(painter: _TransparentPainter()),
                    ),
                    _Swatch(
                      tooltip: 'Current color',
                      color: current,
                      selected: current.a > 0.01,
                      onTap: onExpand,
                    ),
                    for (final c in brand)
                      _Swatch(
                        tooltip: 'Brand color',
                        color: c,
                        onTap: () => onPick(c),
                      ),
                    for (final c in doc)
                      _Swatch(
                        tooltip: 'Document color',
                        color: c,
                        onTap: () => onPick(c),
                      ),
                    for (final c in photo)
                      _Swatch(
                        tooltip: 'Photo color',
                        color: c,
                        onTap: () => onPick(c),
                      ),
                    for (final c in presets)
                      _Swatch(
                        tooltip: _presetName(c),
                        color: c,
                        onTap: () => onPick(c),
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
      },
    );
  }

  static String _presetName(Color c) {
    return switch (c.toARGB32()) {
      0xFFFFFFFF => 'White',
      0xFF000000 => 'Black',
      0xFF0F172A => 'Navy',
      0xFF6B7280 => 'Gray',
      _ => 'Color',
    };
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
