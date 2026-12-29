import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../services/brand_kit_store.dart';
import '../../widgets/checkerboard.dart';
import '../../widgets/color_picker_sheet.dart';

/// Canva-style floating color strip shown directly above the contextual bottom
/// bar when Color is tapped — matching [FontSwatchStrip]: pinned active color
/// swatch with a primary double-ring border, vertical divider, horizontally
/// scrollable swatches fading out to the right, and a floating circular
/// up-arrow button opening the full color picker sheet.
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF20222A) : Colors.white;
    final ink = theme.colorScheme.onSurface;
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
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
          child: Stack(
            children: [
              Container(
                height: 58,
                decoration: BoxDecoration(
                  color: barBg,
                  borderRadius: BorderRadius.circular(29),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? .3 : .08),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 6, 0),
                  child: Row(
                    children: [
                      // Pinned active color swatch with primary double-ring
                      // border matching FontSwatchStrip.
                      Tooltip(
                        message: 'Current color',
                        child: InkWell(
                          onTap: onExpand,
                          customBorder: const CircleBorder(),
                          child: Container(
                            padding: const EdgeInsets.all(2.5),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.colorScheme.primary,
                                width: 2.2,
                              ),
                            ),
                            child: Container(
                              width: 36,
                              height: 36,
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: current.a <= 0.01 ? null : current,
                                border: Border.all(
                                  color: Colors.black.withValues(alpha: .15),
                                ),
                              ),
                              child: current.a <= 0.01
                                  ? CustomPaint(painter: _TransparentPainter())
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 1,
                        height: 24,
                        color: theme.colorScheme.outlineVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ShaderMask(
                          blendMode: BlendMode.dstIn,
                          shaderCallback: (bounds) => const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              Colors.white,
                              Colors.white,
                              Colors.transparent,
                            ],
                            stops: [0.0, 0.72, 1.0],
                          ).createShader(bounds),
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(right: 52),
                            children: [
                              _Swatch(
                                tooltip: 'New color',
                                onTap: onExpand,
                                background: kRainbowSwatchGradient,
                                child: const Icon(
                                  TablerIcons.plus,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              _Swatch(
                                tooltip: 'Transparent',
                                onTap: onTransparent,
                                child: CustomPaint(
                                  painter: _TransparentPainter(),
                                ),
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
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 7,
                top: 0,
                bottom: 0,
                child: Center(
                  child: Tooltip(
                    message: 'More colors',
                    child: Material(
                      color: barBg,
                      shape: const CircleBorder(),
                      elevation: 3,
                      shadowColor: Colors.black.withValues(alpha: .28),
                      child: InkWell(
                        onTap: onExpand,
                        customBorder: const CircleBorder(),
                        child: SizedBox(
                          width: 44,
                          height: 44,
                          child: Center(
                            child: Icon(
                              TablerIcons.arrowUp,
                              size: 20,
                              color: ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
  });

  final String tooltip;
  final VoidCallback onTap;
  final Color? color;
  final Gradient? background;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Center(
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: Container(
              width: 38,
              height: 38,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color,
                gradient: background,
                border: Border.all(
                  color: Colors.black.withValues(alpha: .15),
                ),
              ),
              child: child,
            ),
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
