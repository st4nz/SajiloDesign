import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/editor_element.dart';
import '../../widgets/color_picker_sheet.dart';

const _highlightSwatches = <Color?>[
  null,
  Color(0xFFFFFFFF),
  Color(0xFF111214),
  Color(0xFFE50914),
  Color(0xFFF59E0B),
  Color(0xFFFEF08A),
  Color(0xFF1D4ED8),
  Color(0xFF0F766E),
];

/// Compact sheet for text spacing, casing, shadow, and highlight pill color.
class TextStyleSheet extends StatefulWidget {
  const TextStyleSheet({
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
      builder: (_) => TextStyleSheet(
        element: element,
        onLiveUpdate: onLiveUpdate,
        onGestureStart: onGestureStart,
        onGestureEnd: onGestureEnd,
        onToggle: onToggle,
      ),
    );
  }

  @override
  State<TextStyleSheet> createState() => _TextStyleSheetState();
}

class _TextStyleSheetState extends State<TextStyleSheet> {
  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Text style', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              _sliderRow(
                label: 'Line height',
                valueText: e.lineHeight.toStringAsFixed(2),
                value: e.lineHeight.clamp(0.8, 2.2),
                min: 0.8,
                max: 2.2,
                onStart: widget.onGestureStart,
                onChanged: (v) {
                  setState(() => e.lineHeight = v);
                  widget.onLiveUpdate();
                },
                onEnd: widget.onGestureEnd,
              ),
              _sliderRow(
                label: 'Letter spacing',
                valueText: e.letterSpacing.toStringAsFixed(1),
                value: e.letterSpacing.clamp(-2.0, 12.0),
                min: -2.0,
                max: 12.0,
                onStart: widget.onGestureStart,
                onChanged: (v) {
                  setState(() => e.letterSpacing = v);
                  widget.onLiveUpdate();
                },
                onEnd: widget.onGestureEnd,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('UPPERCASE'),
                    selected: e.uppercase,
                    onSelected: (v) {
                      widget.onToggle(() => e.uppercase = v);
                      setState(() {});
                    },
                  ),
                  FilterChip(
                    label: const Text('Shadow'),
                    selected: e.textShadow,
                    onSelected: (v) {
                      widget.onToggle(() => e.textShadow = v);
                      setState(() {});
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Highlight color', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final color in _highlightSwatches)
                    GestureDetector(
                      onTap: () {
                        widget.onToggle(() => e.textBgColor = color);
                        setState(() {});
                      },
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color ?? Colors.grey.shade100,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                e.textBgColor?.toARGB32() == color?.toARGB32()
                                ? theme.colorScheme.primary
                                : Colors.black26,
                            width:
                                e.textBgColor?.toARGB32() == color?.toARGB32()
                                ? 2.5
                                : 1,
                          ),
                        ),
                        child: color == null
                            ? const Icon(Icons.block, size: 16)
                            : null,
                      ),
                    ),
                  GestureDetector(
                    onTap: () async {
                      final picked = await ColorPickerSheet.show(
                        context,
                        initial: e.textBgColor ?? const Color(0xFFFEF08A),
                        allowGradient: false,
                        title: 'Highlight color',
                      );
                      if (picked == null) return;
                      widget.onToggle(() => e.textBgColor = picked.color);
                      setState(() {});
                    },
                    child: Container(
                      width: 34,
                      height: 34,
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
    required VoidCallback onStart,
    required ValueChanged<double> onChanged,
    required VoidCallback onEnd,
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
          onChangeStart: (_) => onStart(),
          onChanged: onChanged,
          onChangeEnd: (_) => onEnd(),
        ),
      ],
    );
  }
}
