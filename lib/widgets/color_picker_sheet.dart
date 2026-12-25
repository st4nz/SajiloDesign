import 'package:flutter/material.dart';

import '../models/editor_element.dart';
import '../services/image_palette_service.dart';
import 'checkerboard.dart';
import 'shape_painter.dart';

/// Result of [ColorPickerSheet]: a solid color or a two-stop gradient
/// (with an optional gradient style preset).
class ColorSelection {
  const ColorSelection(this.color, {this.gradientEnd, this.style});

  final Color color;
  final Color? gradientEnd;
  final GradientStyle? style;

  bool get isGradient => gradientEnd != null;
}

/// Canva-style color picker: saturation/value field, hue bar, alpha slider,
/// hex pill, and an optional gradient mode with style presets.
class ColorPickerSheet extends StatefulWidget {
  const ColorPickerSheet({
    super.key,
    required this.initial,
    this.initialGradientEnd,
    this.initialStyle,
    this.allowGradient = true,
    this.allowGradientStyle = true,
    this.title,
    this.suggestedColors,
    this.documentColors = const [],
    this.onPickFromCanvas,
    this.onColorChanged,
    this.onGestureStart,
    this.onGestureEnd,
  });

  final Color initial;
  final Color? initialGradientEnd;
  final GradientStyle? initialStyle;
  final bool allowGradient;

  /// Whether the gradient Style thumbnails are offered (drafts only store a
  /// plain fade for backgrounds, so those hide the row).
  final bool allowGradientStyle;

  /// Optional fixed title; when null the current color's name is shown.
  final String? title;

  /// Optional override palette; falls back to [ImagePaletteService.activeCanvasColors].
  final List<Color>? suggestedColors;

  /// Colors already used on the current design (shown as "Document colors").
  final List<Color> documentColors;

  /// Optional canvas eyedropper callback. When set, an eyedropper button
  /// appears next to the hex input.
  final Future<Color?> Function()? onPickFromCanvas;

  /// Called on every change so the canvas can live-preview the color.
  final void Function(ColorSelection selection)? onColorChanged;
  final VoidCallback? onGestureStart;
  final VoidCallback? onGestureEnd;

  static Future<ColorSelection?> show(
    BuildContext context, {
    required Color initial,
    Color? initialGradientEnd,
    GradientStyle? initialStyle,
    bool allowGradient = true,
    bool allowGradientStyle = true,
    String? title,
    List<Color>? suggestedColors,
    List<Color> documentColors = const [],
    Future<Color?> Function()? onPickFromCanvas,
    void Function(ColorSelection selection)? onColorChanged,
    VoidCallback? onGestureStart,
    VoidCallback? onGestureEnd,
  }) {
    return showModalBottomSheet<ColorSelection>(
      context: context,
      isScrollControlled: true,
      // Keep the canvas fully visible while choosing colors (no dimming).
      barrierColor: Colors.transparent,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: ColorPickerSheet(
          initial: initial,
          initialGradientEnd: initialGradientEnd,
          initialStyle: initialStyle,
          allowGradient: allowGradient,
          allowGradientStyle: allowGradientStyle,
          title: title,
          suggestedColors: suggestedColors,
          documentColors: documentColors,
          onPickFromCanvas: onPickFromCanvas,
          onColorChanged: onColorChanged,
          onGestureStart: onGestureStart,
          onGestureEnd: onGestureEnd,
        ),
      ),
    );
  }

  @override
  State<ColorPickerSheet> createState() => _ColorPickerSheetState();
}

class _ColorPickerSheetState extends State<ColorPickerSheet> {
  late HSVColor _start = HSVColor.fromColor(widget.initial);
  late HSVColor _end = HSVColor.fromColor(
    widget.initialGradientEnd ?? widget.initial,
  );
  late double _alpha = widget.initial.a;
  late bool _gradient = widget.initialGradientEnd != null;
  late bool _showDetail = !_gradient;
  late GradientStyle _style = widget.initialStyle ?? GradientStyle.fade;
  bool _editingEnd = false;
  late final TextEditingController _hex = TextEditingController(
    text: _hexOf(widget.initial),
  );

  HSVColor get _active => _editingEnd && _gradient ? _end : _start;

  static String _hexOf(Color c) =>
      '#${c.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  static Color? _parseHex(String raw) {
    var value = raw.trim().replaceFirst('#', '');
    if (value.length == 3) {
      value = value.split('').map((c) => '$c$c').join();
    }
    if (value.length != 6) return null;
    final parsed = int.tryParse(value, radix: 16);
    return parsed == null ? null : Color(0xFF000000 | parsed);
  }

  Color _startColor() => _start.toColor().withValues(alpha: _alpha);
  Color _endColor() => _end.toColor().withValues(alpha: _alpha);

  ColorSelection _selection() => ColorSelection(
    _startColor(),
    gradientEnd: _gradient ? _endColor() : null,
    style: _gradient ? _style : null,
  );

  /// Points the hex field at the stop that is now being edited.
  void _syncHex() {
    _hex.text = _hexOf(_active.toColor());
  }

  void _setActive(HSVColor hsv) {
    setState(() {
      if (_editingEnd && _gradient) {
        _end = hsv;
      } else {
        _start = hsv;
      }
      _hex.text = _hexOf(hsv.toColor());
    });
    widget.onColorChanged?.call(_selection());
  }

  void _setAlpha(double a) {
    setState(() => _alpha = a.clamp(0.0, 1.0));
    widget.onColorChanged?.call(_selection());
  }

  void _setStyle(GradientStyle style) {
    setState(() => _style = style);
    widget.onColorChanged?.call(_selection());
  }

  /// Applies a typed hex value live (guarded so repeated parses of the same
  /// color never push duplicate undo steps).
  void _applyHex(String raw) {
    final parsed = _parseHex(raw);
    if (parsed == null) return;
    final hsv = HSVColor.fromColor(parsed);
    if (hsv.toColor().toARGB32() == _active.toColor().toARGB32()) return;
    widget.onGestureStart?.call();
    _setActive(hsv);
    widget.onGestureEnd?.call();
  }

  /// Rough Canva-like color name for the sheet title.
  static String _colorName(Color c) {
    final hsv = HSVColor.fromColor(c);
    if (hsv.value < 0.12) return 'Black';
    if (hsv.saturation < 0.12) {
      return hsv.value > 0.85 ? 'White' : 'Gray';
    }
    const names = [
      'Red',
      'Orange',
      'Amber',
      'Yellow',
      'Lime',
      'Green',
      'Teal',
      'Cyan',
      'Blue',
      'Indigo',
      'Violet',
      'Purple',
      'Magenta',
      'Pink',
    ];
    // Hue 0..360 mapped over 14 buckets of ~25.7°, starting at -13° so red
    // centers on 0.
    final hue = (hsv.hue + 13) % 360;
    return names[(hue / 360 * names.length).floor() % names.length];
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = _active;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: centered color name, check to apply. The compact
            // gradient view (like Canva) shows only the check button.
            if (_showDetail)
              Stack(
                alignment: Alignment.center,
                children: [
                  Center(
                    child: Text(
                      widget.title ?? _colorName(active.toColor()),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  Positioned(right: 0, child: _checkButton()),
                ],
              )
            else
              Align(alignment: Alignment.centerRight, child: _checkButton()),
            if (_showDetail) ...[
              const SizedBox(height: 10),
              _svField(active),
              const SizedBox(height: 12),
              _hueBar(active.hue),
              const SizedBox(height: 10),
              _alphaBar(),
              const SizedBox(height: 12),
              _hexRow(),
              const SizedBox(height: 12),
            ] else
              const SizedBox(height: 8),
            if (widget.documentColors.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('Document colors', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c in widget.documentColors)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () {
                            widget.onGestureStart?.call();
                            _setActive(HSVColor.fromColor(c));
                            widget.onGestureEnd?.call();
                          },
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black.withValues(alpha: .15),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if ((widget.suggestedColors ??
                    ImagePaletteService.activeCanvasColors)
                .isNotEmpty) ...[
              const SizedBox(height: 2),
              Text('Photo colors', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c
                        in (widget.suggestedColors ??
                            ImagePaletteService.activeCanvasColors))
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () {
                            widget.onGestureStart?.call();
                            _setActive(HSVColor.fromColor(c));
                            widget.onGestureEnd?.call();
                          },
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.16),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            _modeToggle(),
            if (widget.allowGradient && _gradient) ...[
              const SizedBox(height: 16),
              Text('Gradient colors', style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              _gradientStops(),
              const SizedBox(height: 16),
              if (widget.allowGradientStyle) ...[
                Text('Style', style: theme.textTheme.titleSmall),
                const SizedBox(height: 10),
                _gradientStyleRow(),
              ],
            ],
            const SizedBox(height: 6),
          ],
        ),
      ),
    );
  }

  Widget _checkButton() {
    return Tooltip(
      message: 'Done',
      child: InkWell(
        onTap: () => Navigator.of(context).pop(_selection()),
        customBorder: const CircleBorder(),
        child: const Padding(
          padding: EdgeInsets.all(6),
          child: Icon(Icons.check, size: 26, color: Colors.black),
        ),
      ),
    );
  }

  Widget _hexRow() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 14, 6),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest
                  .withValues(alpha: .6),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _editingEnd && _gradient
                        ? _endColor()
                        : _startColor(),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.black26),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _hex,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                    ),
                    onChanged: _applyHex,
                    onSubmitted: _applyHex,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(_alpha * 100).round()} %',
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                    fontSize: 14,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (widget.onPickFromCanvas != null) ...[
          const SizedBox(width: 8),
          Tooltip(
            message: 'Pick color from canvas',
            child: InkWell(
              onTap: () async {
                final picked = await widget.onPickFromCanvas!.call();
                if (picked == null || !mounted) return;
                widget.onGestureStart?.call();
                _setActive(HSVColor.fromColor(picked));
                widget.onGestureEnd?.call();
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest
                      .withValues(alpha: .6),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.colorize_rounded,
                  size: 20,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _modeToggle() {
    Widget pill(String label, bool selected, VoidCallback? onTap) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? Colors.black.withValues(alpha: .07)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: Colors.black,
            ),
          ),
        ),
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        pill(
          'Color',
          !_gradient,
          _gradient
              ? () {
                  setState(() {
                    _gradient = false;
                    _editingEnd = false;
                    _showDetail = true;
                    _syncHex();
                  });
                  widget.onColorChanged?.call(_selection());
                }
              : null,
        ),
        const SizedBox(width: 8),
        pill(
          'Gradient',
          _gradient,
          widget.allowGradient && !_gradient
              ? () {
                  setState(() {
                    _gradient = true;
                    _showDetail = false;
                    _syncHex();
                  });
                  widget.onColorChanged?.call(_selection());
                }
              : null,
        ),
      ],
    );
  }

  Widget _gradientStops() {
    Widget stop(String label, Color color, bool selected, VoidCallback onTap) {
      return Tooltip(
        message: label,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? Colors.black : Colors.black26,
                width: selected ? 3 : 1,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        stop(
          'Start',
          _startColor(),
          !_editingEnd,
          () => setState(() {
            _editingEnd = false;
            _showDetail = true;
            _syncHex();
          }),
        ),
        const SizedBox(width: 12),
        stop(
          'End',
          _endColor(),
          _editingEnd,
          () => setState(() {
            _gradient = true;
            _editingEnd = true;
            _showDetail = true;
            _syncHex();
          }),
        ),
        const SizedBox(width: 12),
        // Canva's rainbow +: reveals the full picker for the end color.
        Tooltip(
          message: 'Pick end color',
          child: InkWell(
            onTap: () => setState(() {
              _gradient = true;
              _editingEnd = true;
              _showDetail = true;
              _syncHex();
            }),
            customBorder: const CircleBorder(),
            child: Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: SweepGradient(
                  colors: [
                    Color(0xFFE5484D),
                    Color(0xFFF5A524),
                    Color(0xFF46A758),
                    Color(0xFF0090FF),
                    Color(0xFF8E4EC6),
                    Color(0xFFE5484D),
                  ],
                ),
              ),
              child: const Icon(Icons.add, color: Colors.white, size: 22),
            ),
          ),
        ),
      ],
    );
  }

  Widget _gradientStyleRow() {
    Widget thumb(GradientStyle style) {
      final selected = _style == style;
      return Tooltip(
        message: style.name,
        child: InkWell(
          onTap: () => _setStyle(style),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 92,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? Colors.black : Colors.black26,
                width: selected ? 2.5 : 1,
              ),
            ),
            child: CustomPaint(
              painter: _GradientThumbPainter(_startColor(), _endColor(), style),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 60,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: GradientStyle.values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, i) => thumb(GradientStyle.values[i]),
      ),
    );
  }
}

/// Miniature gradient preview for the style row.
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
                  left: (_alpha * width).clamp(11.0, width - 11) - 11,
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
