import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/editor_element.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/element_style_helpers.dart';

const _strokeSwatches = <Color?>[
  null,
  Color(0xFFFFFFFF),
  Color(0xFF111214),
  Color(0xFFD51335),
  Color(0xFFF59E0B),
  Color(0xFF1D4ED8),
  Color(0xFF0F766E),
  Color(0xFF6E0A0A),
];

/// Compact sheet for shape borders/radius and image filters/flip/radius.
class EffectsSheet extends StatefulWidget {
  const EffectsSheet({
    super.key,
    required this.element,
    required this.onLiveUpdate,
    required this.onGestureStart,
    required this.onGestureEnd,
    required this.onToggle,
  });

  final EditorElement element;
  final VoidCallback onLiveUpdate;
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;
  final ValueChanged<VoidCallback> onToggle;

  static Future<void> show(
    BuildContext context, {
    required EditorElement element,
    required VoidCallback onLiveUpdate,
    required VoidCallback onGestureStart,
    required VoidCallback onGestureEnd,
    required ValueChanged<VoidCallback> onToggle,
  }) {
    return GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => EffectsSheet(
        element: element,
        onLiveUpdate: onLiveUpdate,
        onGestureStart: onGestureStart,
        onGestureEnd: onGestureEnd,
        onToggle: onToggle,
      ),
    );
  }

  @override
  State<EffectsSheet> createState() => _EffectsSheetState();
}

class _EffectsSheetState extends State<EffectsSheet> {
  void _resetFilters() {
    final e = widget.element;
    widget.onToggle(() {
      e.brightness = 0;
      e.contrast = 1;
      e.blur = 0;
      e.saturation = 1;
      e.temperature = 0;
      e.tint = 0;
      e.vignette = 0;
      e.duotoneColor = null;
      e.flipX = false;
      e.flipY = false;
      e.borderRadius = 0;
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final theme = Theme.of(context);
    final isImage = e.type == ElementType.image;
    final isShape = e.type == ElementType.shape;
    final canRound = isImage
        ? e.shape != ShapeType.circle
        : e.shape == ShapeType.rectangle;

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isImage)
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Effects & border',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    TextButton(
                      onPressed: _resetFilters,
                      child: const Text('Reset'),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    const SizedBox(width: 44),
                    Expanded(
                      child: Center(
                        child: Text('Style', style: theme.textTheme.titleLarge),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Done',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.check),
                    ),
                  ],
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('Flip H'),
                    selected: e.flipX,
                    onSelected: (v) {
                      widget.onToggle(() => e.flipX = v);
                      setState(() {});
                    },
                  ),
                  FilterChip(
                    label: const Text('Flip V'),
                    selected: e.flipY,
                    onSelected: (v) {
                      widget.onToggle(() => e.flipY = v);
                      setState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  if (e.type == ElementType.shape)
                    FilterChip(
                      label: const Text('Fill'),
                      selected: e.filled,
                      onSelected: (v) {
                        widget.onToggle(() => e.filled = v);
                        setState(() {});
                      },
                    ),
                  FilterChip(
                    label: const Text('Shadow'),
                    selected: e.shadowEnabled,
                    onSelected: (v) {
                      widget.onToggle(() => e.shadowEnabled = v);
                      setState(() {});
                    },
                  ),
                ],
              ),
              if (e.shadowEnabled) ...[
                _sliderRow(
                  label: 'Shadow X',
                  valueText: e.shadowOffsetX.toStringAsFixed(0),
                  value: e.shadowOffsetX.clamp(-40.0, 40.0),
                  min: -40,
                  max: 40,
                  onChanged: (v) {
                    setState(() => e.shadowOffsetX = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Shadow Y',
                  valueText: e.shadowOffsetY.toStringAsFixed(0),
                  value: e.shadowOffsetY.clamp(-40.0, 40.0),
                  min: -40,
                  max: 40,
                  onChanged: (v) {
                    setState(() => e.shadowOffsetY = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Shadow blur',
                  valueText: e.shadowBlur.toStringAsFixed(0),
                  value: e.shadowBlur.clamp(0.0, 40.0),
                  min: 0,
                  max: 40,
                  onChanged: (v) {
                    setState(() => e.shadowBlur = v);
                    widget.onLiveUpdate();
                  },
                ),
                _colorRow(
                  label: 'Shadow color',
                  color: e.shadowColor,
                  onTap: () async {
                    final picked = await ColorPickerSheet.show(
                      context,
                      initial: e.shadowColor,
                      allowGradient: false,
                      title: 'Shadow color',
                    );
                    if (picked == null || !mounted) return;
                    widget.onToggle(() => e.shadowColor = picked.color);
                    setState(() {});
                  },
                ),
              ],
              const SizedBox(height: 8),
              if (isImage) ...[
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: imageFilterPresets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) {
                      final preset = imageFilterPresets[i];
                      return ActionChip(
                        label: Text(preset.label),
                        onPressed: () {
                          widget.onToggle(() => preset.applyTo(e));
                          setState(() {});
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 8),
                _sliderRow(
                  label: 'Brightness',
                  valueText: '${(e.brightness * 100).round()}%',
                  value: e.brightness.clamp(-0.5, 0.5),
                  min: -0.5,
                  max: 0.5,
                  onChanged: (v) {
                    setState(() => e.brightness = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Contrast',
                  valueText: '${(e.contrast * 100).round()}%',
                  value: e.contrast.clamp(0.5, 1.8),
                  min: 0.5,
                  max: 1.8,
                  onChanged: (v) {
                    setState(() => e.contrast = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Saturation',
                  valueText: '${(e.saturation * 100).round()}%',
                  value: e.saturation.clamp(0.0, 2.0),
                  min: 0.0,
                  max: 2.0,
                  onChanged: (v) {
                    setState(() => e.saturation = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Temperature',
                  valueText: e.temperature.toStringAsFixed(2),
                  value: e.temperature.clamp(-1.0, 1.0),
                  min: -1.0,
                  max: 1.0,
                  onChanged: (v) {
                    setState(() => e.temperature = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Tint',
                  valueText: e.tint.toStringAsFixed(2),
                  value: e.tint.clamp(-1.0, 1.0),
                  min: -1.0,
                  max: 1.0,
                  onChanged: (v) {
                    setState(() => e.tint = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Vignette',
                  valueText: '${(e.vignette * 100).round()}%',
                  value: e.vignette.clamp(0.0, 0.85),
                  min: 0.0,
                  max: 0.85,
                  onChanged: (v) {
                    setState(() => e.vignette = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Blur',
                  valueText: e.blur.toStringAsFixed(1),
                  value: e.blur.clamp(0.0, 16.0),
                  min: 0.0,
                  max: 16.0,
                  onChanged: (v) {
                    setState(() => e.blur = v);
                    widget.onLiveUpdate();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      const Text(
                        'Duotone',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () async {
                          final picked = await ColorPickerSheet.show(
                            context,
                            initial: e.duotoneColor ?? const Color(0xFFFFB36B),
                            allowGradient: false,
                            title: 'Duotone',
                          );
                          if (picked == null || !mounted) return;
                          widget.onToggle(() => e.duotoneColor = picked.color);
                          setState(() {});
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: e.duotoneColor ?? Colors.grey.shade200,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.black26),
                          ),
                          child: e.duotoneColor == null
                              ? const Icon(Icons.block, size: 16)
                              : null,
                        ),
                      ),
                      if (e.duotoneColor != null)
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          tooltip: 'Clear duotone',
                          onPressed: () {
                            widget.onToggle(() => e.duotoneColor = null);
                            setState(() {});
                          },
                        ),
                    ],
                  ),
                ),
              ],
              if (isShape) ...[
                _strokeStyleRow(e, theme),
                const SizedBox(height: 14),
                _strokeWeightRow(e, theme),
                const SizedBox(height: 6),
              ] else
                _sliderRow(
                  label: 'Border width',
                  valueText: '${e.strokeWidth.round()} px',
                  value: e.strokeWidth.clamp(0.0, 24.0),
                  min: 0.0,
                  max: 24.0,
                  onChanged: (v) {
                    setState(() {
                      e.strokeWidth = v;
                      if (v > 0 && e.strokeColor == null) {
                        e.strokeColor = const Color(0xFF111214);
                      }
                    });
                    widget.onLiveUpdate();
                  },
                ),
              if (canRound)
                _sliderRow(
                  label: 'Corner radius',
                  valueText: '${e.borderRadius.round()} px',
                  value: e.borderRadius.clamp(0.0, 120.0),
                  min: 0.0,
                  max: 120.0,
                  onChanged: (v) {
                    setState(() => e.borderRadius = v);
                    widget.onLiveUpdate();
                  },
                ),
              const SizedBox(height: 6),
              Text('Border color', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final color in _strokeSwatches)
                    GestureDetector(
                      onTap: () {
                        widget.onToggle(() {
                          e.strokeColor = color;
                          if (color != null) {
                            if (e.strokeWidth == 0) e.strokeWidth = 6;
                            if (e.strokeStyle == StrokeStyle.none) {
                              e.strokeStyle = StrokeStyle.solid;
                            }
                          } else {
                            e.strokeWidth = 0;
                            if (isShape) e.strokeStyle = StrokeStyle.none;
                          }
                        });
                        setState(() {});
                      },
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color ?? Colors.grey.shade100,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                e.strokeColor?.toARGB32() == color?.toARGB32()
                                ? theme.colorScheme.primary
                                : Colors.black26,
                            width:
                                e.strokeColor?.toARGB32() == color?.toARGB32()
                                ? 2.5
                                : 1,
                          ),
                        ),
                        child: color == null
                            ? const Icon(Icons.block, size: 15)
                            : null,
                      ),
                    ),
                  GestureDetector(
                    onTap: () async {
                      final picked = await ColorPickerSheet.show(
                        context,
                        initial: e.strokeColor ?? const Color(0xFF111214),
                        allowGradient: false,
                        title: 'Border color',
                      );
                      if (picked == null || !mounted) return;
                      widget.onToggle(() {
                        e.strokeColor = picked.color;
                        if (e.strokeWidth == 0) e.strokeWidth = 6;
                        if (e.strokeStyle == StrokeStyle.none) {
                          e.strokeStyle = StrokeStyle.solid;
                        }
                      });
                      setState(() {});
                    },
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.black26),
                      ),
                      child: const Icon(Icons.add, size: 16),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _strokeStyleRow(EditorElement e, ThemeData theme) {
    const options = <(StrokeStyle, String)>[
      (StrokeStyle.none, 'No stroke'),
      (StrokeStyle.solid, 'Solid'),
      (StrokeStyle.longDash, 'Long dashes'),
      (StrokeStyle.shortDash, 'Short dashes'),
      (StrokeStyle.dotted, 'Dotted'),
    ];
    return Row(
      children: [
        for (final (i, option) in options.indexed) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: Tooltip(
              message: option.$2,
              child: GestureDetector(
                onTap: () {
                  widget.onToggle(() {
                    e.strokeStyle = option.$1;
                    if (option.$1 == StrokeStyle.none) {
                      e.strokeWidth = 0;
                    } else if (e.strokeWidth == 0) {
                      e.strokeWidth = 6;
                      e.strokeColor ??= const Color(0xFF111214);
                    }
                  });
                  setState(() {});
                },
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: e.strokeStyle == option.$1
                          ? theme.colorScheme.primary
                          : const Color(0xFFE5E7EB),
                      width: e.strokeStyle == option.$1 ? 2.5 : 1,
                    ),
                  ),
                  child: Center(
                    child: CustomPaint(
                      size: const Size(26, 18),
                      painter: _StrokeStyleGlyphPainter(
                        style: option.$1,
                        color: Colors.black,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _strokeWeightRow(EditorElement e, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Stroke weight',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        Row(
          children: [
            Expanded(
              child: Slider(
                key: const ValueKey('stroke-weight-slider'),
                value: e.strokeWidth.clamp(0.0, 24.0),
                min: 0.0,
                max: 24.0,
                onChangeStart: (_) => widget.onGestureStart(),
                onChanged: (v) {
                  setState(() {
                    e.strokeWidth = v;
                    if (v > 0) {
                      if (e.strokeStyle == StrokeStyle.none) {
                        e.strokeStyle = StrokeStyle.solid;
                      }
                      e.strokeColor ??= const Color(0xFF111214);
                    }
                  });
                  widget.onLiveUpdate();
                },
                onChangeEnd: (_) => widget.onGestureEnd(),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 56,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Text(
                '${e.strokeWidth.round()}',
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _colorRow({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black26),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sliderRow({
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(valueText, style: const TextStyle(fontSize: 12)),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          onChangeStart: (_) => widget.onGestureStart(),
          onChanged: onChanged,
          onChangeEnd: (_) => widget.onGestureEnd(),
        ),
      ],
    );
  }
}


/// Small preview of a [StrokeStyle] shown in the Style sheet's option row.
class _StrokeStyleGlyphPainter extends CustomPainter {
  const _StrokeStyleGlyphPainter({required this.style, required this.color});

  final StrokeStyle style;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round;
    final cy = size.height / 2;
    if (style == StrokeStyle.none) {
      final r = size.height / 2 - 1;
      canvas.drawCircle(Offset(size.width / 2, cy), r, paint);
      canvas.drawLine(
        Offset(size.width / 2 - r * 0.7, cy + r * 0.7),
        Offset(size.width / 2 + r * 0.7, cy - r * 0.7),
        paint,
      );
      return;
    }
    final double dash;
    final double gap;
    switch (style) {
      case StrokeStyle.longDash:
        dash = 9;
        gap = 5;
      case StrokeStyle.shortDash:
        dash = 4.5;
        gap = 3.5;
      case StrokeStyle.dotted:
        dash = 0.1;
        gap = 4.5;
      case StrokeStyle.solid:
      case StrokeStyle.none:
        canvas.drawLine(Offset(0, cy), Offset(size.width, cy), paint);
        return;
    }
    var x = 0.0;
    while (x < size.width) {
      final end = math.min(x + dash, size.width);
      canvas.drawLine(Offset(x, cy), Offset(end, cy), paint);
      x = end + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _StrokeStyleGlyphPainter oldDelegate) =>
      oldDelegate.style != style || oldDelegate.color != color;
}
