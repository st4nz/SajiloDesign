import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/editor_element.dart';
import '../../widgets/color_picker_sheet.dart';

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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isImage ? 'Effects & border' : 'Border & corners',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  if (isImage)
                    TextButton(
                      onPressed: _resetFilters,
                      child: const Text('Reset'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (isImage) ...[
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
              ],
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
                          if (color != null && e.strokeWidth == 0) {
                            e.strokeWidth = 6;
                          } else if (color == null) {
                            e.strokeWidth = 0;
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
                      if (picked == null) return;
                      widget.onToggle(() {
                        e.strokeColor = picked.color;
                        if (e.strokeWidth == 0) e.strokeWidth = 6;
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
