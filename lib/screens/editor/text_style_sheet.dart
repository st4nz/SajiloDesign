import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/editor_element.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/editor_slider.dart';
import '../../widgets/glass_surface.dart';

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

/// Text depth sheet: spacing, decoration, vertical align, shadow, outline,
/// casing, and highlight pill color.
class TextStyleSheet extends StatefulWidget {
  const TextStyleSheet({
    super.key,
    required this.element,
    required this.onLiveUpdate,
    required this.onGestureStart,
    required this.onGestureEnd,
    required this.onToggle,
    this.documentColors = const [],
    this.onPickFromCanvas,
  });

  final EditorElement element;
  final VoidCallback onLiveUpdate;
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;
  final ValueChanged<VoidCallback> onToggle;
  final List<Color> documentColors;
  final Future<Color?> Function()? onPickFromCanvas;

  static Future<void> show(
    BuildContext context, {
    required EditorElement element,
    required VoidCallback onLiveUpdate,
    required VoidCallback onGestureStart,
    required VoidCallback onGestureEnd,
    required ValueChanged<VoidCallback> onToggle,
    List<Color> documentColors = const [],
    Future<Color?> Function()? onPickFromCanvas,
  }) {
    return showAppSheet<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => TextStyleSheet(
        element: element,
        onLiveUpdate: onLiveUpdate,
        onGestureStart: onGestureStart,
        onGestureEnd: onGestureEnd,
        onToggle: onToggle,
        documentColors: documentColors,
        onPickFromCanvas: onPickFromCanvas,
      ),
    );
  }

  @override
  State<TextStyleSheet> createState() => _TextStyleSheetState();
}

class _TextStyleSheetState extends State<TextStyleSheet> {
  void _toggle(void Function() fn) {
    if (!mounted) return;
    widget.onToggle(fn);
    setState(() {});
  }

  Future<Color?> _pickColor(Color initial, String title) async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: initial,
      allowGradient: false,
      title: title,
      documentColors: widget.documentColors,
      onPickFromCanvas: widget.onPickFromCanvas,
    );
    return picked?.color;
  }

  void _applyEffectPreset(String preset) {
    final e = widget.element;
    _toggle(() {
      switch (preset) {
        case 'none':
          e.textShadow = false;
          e.textStrokeWidth = 0;
          e.textBgColor = null;
        case 'lift':
          e.textShadow = true;
          e.shadowOffsetX = 0;
          e.shadowOffsetY = 4;
          e.shadowBlur = 16;
          e.shadowColor = const Color(0x66000000);
          e.textStrokeWidth = 0;
        case 'shadow':
          e.textShadow = true;
          e.shadowOffsetX = 4;
          e.shadowOffsetY = 4;
          e.shadowBlur = 4;
          e.shadowColor = const Color(0x80000000);
          e.textStrokeWidth = 0;
        case 'outline':
          e.textShadow = false;
          e.textStrokeWidth = 2.5;
          e.textStrokeColor = e.color.computeLuminance() > 0.5
              ? const Color(0xFF111214)
              : Colors.white;
        case 'neon':
          e.textShadow = true;
          e.shadowOffsetX = 0;
          e.shadowOffsetY = 0;
          e.shadowBlur = 18;
          e.shadowColor = e.color.withValues(alpha: 0.9);
          e.textStrokeWidth = 0;
        case 'echo':
          e.textShadow = true;
          e.shadowOffsetX = 5;
          e.shadowOffsetY = 5;
          e.shadowBlur = 0;
          e.shadowColor = e.color.withValues(alpha: 0.35);
          e.textStrokeWidth = 0;
        case 'splice':
          e.textShadow = true;
          e.shadowOffsetX = 4;
          e.shadowOffsetY = 4;
          e.shadowBlur = 0;
          e.shadowColor = const Color(0x66000000);
          e.textStrokeWidth = 1.5;
          e.textStrokeColor = Colors.white;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final theme = Theme.of(context);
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
              Text('Text style', style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              Text('Effects', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const [
                      ('none', 'None'),
                      ('lift', 'Lift'),
                      ('shadow', 'Shadow'),
                      ('outline', 'Outline'),
                      ('neon', 'Neon'),
                      ('echo', 'Echo'),
                      ('splice', 'Splice'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(entry.$2),
                          onPressed: () => _applyEffectPreset(entry.$1),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text('List', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'none', label: Text('None')),
                  ButtonSegment(value: 'bullet', label: Text('• Bullet')),
                  ButtonSegment(value: 'numbered', label: Text('1. List')),
                ],
                selected: {e.textListMode},
                onSelectionChanged: (s) =>
                    _toggle(() => e.textListMode = s.first),
              ),
              const SizedBox(height: 12),
              _sliderRow(
                label: 'Line height',
                valueText: e.lineHeight.toStringAsFixed(2),
                value: e.lineHeight.clamp(0.8, 2.2),
                min: 0.8,
                max: 2.2,
                onChanged: (v) {
                  setState(() => e.lineHeight = v);
                  widget.onLiveUpdate();
                },
              ),
              _sliderRow(
                label: 'Letter spacing',
                valueText: e.letterSpacing.toStringAsFixed(1),
                value: e.letterSpacing.clamp(-2.0, 12.0),
                min: -2.0,
                max: 12.0,
                onChanged: (v) {
                  setState(() => e.letterSpacing = v);
                  widget.onLiveUpdate();
                },
              ),
              _sliderRow(
                label: 'Word spacing',
                valueText: e.wordSpacing.toStringAsFixed(1),
                value: e.wordSpacing.clamp(-2.0, 16.0),
                min: -2.0,
                max: 16.0,
                onChanged: (v) {
                  setState(() => e.wordSpacing = v);
                  widget.onLiveUpdate();
                },
              ),
              EditorSlider(
                label: 'Curve',
                valueText: e.textCurve.round().toString(),
                value: e.textCurve.clamp(-100.0, 100.0),
                min: -100.0,
                max: 100.0,
                defaultValue: 0.0,
                onChangeStart: (_) => widget.onGestureStart(),
                onChanged: (v) {
                  setState(() => e.textCurve = v);
                  widget.onLiveUpdate();
                },
                onChangeEnd: (_) => widget.onGestureEnd(),
              ),
              const SizedBox(height: 6),
              Text('Vertical align', style: theme.textTheme.labelLarge),
              const SizedBox(height: 6),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'top', label: Text('Top')),
                  ButtonSegment(value: 'middle', label: Text('Middle')),
                  ButtonSegment(value: 'bottom', label: Text('Bottom')),
                ],
                selected: {e.textVerticalAlign},
                onSelectionChanged: (s) =>
                    _toggle(() => e.textVerticalAlign = s.first),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('UPPERCASE'),
                    selected: e.uppercase,
                    onSelected: (v) => _toggle(() => e.uppercase = v),
                  ),
                  FilterChip(
                    label: const Text('Underline'),
                    selected: e.textUnderline,
                    onSelected: (v) => _toggle(() => e.textUnderline = v),
                  ),
                  FilterChip(
                    label: const Text('Strikethrough'),
                    selected: e.textStrikethrough,
                    onSelected: (v) => _toggle(() => e.textStrikethrough = v),
                  ),
                  FilterChip(
                    label: const Text('Shadow'),
                    selected: e.textShadow,
                    onSelected: (v) => _toggle(() => e.textShadow = v),
                  ),
                ],
              ),
              if (e.textShadow) ...[
                _sliderRow(
                  label: 'Shadow X',
                  valueText: e.shadowOffsetX.toStringAsFixed(0),
                  value: e.shadowOffsetX.clamp(-24.0, 24.0),
                  min: -24,
                  max: 24,
                  onChanged: (v) {
                    setState(() => e.shadowOffsetX = v);
                    widget.onLiveUpdate();
                  },
                ),
                _sliderRow(
                  label: 'Shadow Y',
                  valueText: e.shadowOffsetY.toStringAsFixed(0),
                  value: e.shadowOffsetY.clamp(-24.0, 24.0),
                  min: -24,
                  max: 24,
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
                    final picked = await _pickColor(
                      e.shadowColor,
                      'Shadow color',
                    );
                    if (picked == null) return;
                    _toggle(() => e.shadowColor = picked);
                  },
                ),
              ],
              const SizedBox(height: 6),
              _sliderRow(
                label: 'Outline width',
                valueText: e.textStrokeWidth.toStringAsFixed(1),
                value: e.textStrokeWidth.clamp(0.0, 8.0),
                min: 0,
                max: 8,
                onChanged: (v) {
                  setState(() {
                    e.textStrokeWidth = v;
                    e.textStrokeColor ??= Colors.white;
                  });
                  widget.onLiveUpdate();
                },
              ),
              _colorRow(
                label: 'Outline color',
                color: e.textStrokeColor ?? Colors.white,
                onTap: () async {
                  final picked = await _pickColor(
                    e.textStrokeColor ?? Colors.white,
                    'Outline color',
                  );
                  if (picked == null) return;
                  _toggle(() {
                    e.textStrokeColor = picked;
                    if (e.textStrokeWidth == 0) e.textStrokeWidth = 2;
                  });
                },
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
                      onTap: () => _toggle(() => e.textBgColor = color),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color ?? theme.colorScheme.surfaceContainerHighest,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                e.textBgColor?.toARGB32() == color?.toARGB32()
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurface.withValues(
                                    alpha: 0.25,
                                  ),
                            width:
                                e.textBgColor?.toARGB32() == color?.toARGB32()
                                ? 2.5
                                : 1,
                          ),
                        ),
                        child: color == null
                            ? const Icon(TablerIcons.ban, size: 16)
                            : null,
                      ),
                    ),
                  GestureDetector(
                    onTap: () async {
                      final picked = await _pickColor(
                        e.textBgColor ?? const Color(0xFFFEF08A),
                        'Highlight color',
                      );
                      if (picked == null) return;
                      _toggle(() => e.textBgColor = picked);
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: const BoxDecoration(
                        gradient: kRainbowSwatchGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        TablerIcons.plus,
                        size: 16,
                        color: Colors.white,
                      ),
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

  Widget _colorRow({
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          const Spacer(),
          GestureDetector(
            onTap: onTap,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: Theme.of(context).colorScheme.onSurface.withValues(
                    alpha: 0.25,
                  ),
                ),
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
    return EditorSlider(
      label: label,
      valueText: valueText,
      value: value,
      min: min,
      max: max,
      onChangeStart: (_) => widget.onGestureStart(),
      onChanged: onChanged,
      onChangeEnd: (_) => widget.onGestureEnd(),
    );
  }
}
