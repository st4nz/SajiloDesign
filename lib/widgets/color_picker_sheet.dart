import 'package:flutter/material.dart';

/// Result of [ColorPickerSheet]: a solid color or a two-stop gradient.
class ColorSelection {
  const ColorSelection(this.color, {this.gradientEnd});

  final Color color;
  final Color? gradientEnd;

  bool get isGradient => gradientEnd != null;
}

/// Canva-style color picker: saturation/value field, hue bar, hex input,
/// presets, and an optional start/end gradient mode.
class ColorPickerSheet extends StatefulWidget {
  const ColorPickerSheet({
    super.key,
    required this.initial,
    this.initialGradientEnd,
    this.allowGradient = true,
    this.title = 'Color',
  });

  final Color initial;
  final Color? initialGradientEnd;
  final bool allowGradient;
  final String title;

  static Future<ColorSelection?> show(
    BuildContext context, {
    required Color initial,
    Color? initialGradientEnd,
    bool allowGradient = true,
    String title = 'Color',
  }) {
    return showModalBottomSheet<ColorSelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => ColorPickerSheet(
        initial: initial,
        initialGradientEnd: initialGradientEnd,
        allowGradient: allowGradient,
        title: title,
      ),
    );
  }

  @override
  State<ColorPickerSheet> createState() => _ColorPickerSheetState();
}

const _presetColors = <Color>[
  Color(0xFF000000),
  Color(0xFFFFFFFF),
  Color(0xFF6C3CE9),
  Color(0xFFD62828),
  Color(0xFFF59E0B),
  Color(0xFFFEF08A),
  Color(0xFF16A34A),
  Color(0xFF0EA5E9),
  Color(0xFF1D4ED8),
  Color(0xFFDB2777),
  Color(0xFF7C2D12),
  Color(0xFF64748B),
];

class _ColorPickerSheetState extends State<ColorPickerSheet> {
  late HSVColor _start = HSVColor.fromColor(widget.initial);
  late HSVColor _end = HSVColor.fromColor(
    widget.initialGradientEnd ?? widget.initial,
  );
  late bool _gradient = widget.initialGradientEnd != null;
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

  void _setActive(HSVColor hsv) {
    setState(() {
      if (_editingEnd && _gradient) {
        _end = hsv;
      } else {
        _start = hsv;
      }
      _hex.text = _hexOf(hsv.toColor());
    });
  }

  void _commitHex(String raw) {
    final parsed = _parseHex(raw);
    if (parsed == null) return;
    _setActive(HSVColor.fromColor(parsed));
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
    final start = _start.toColor();
    final end = _end.toColor();
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(widget.title, style: theme.textTheme.titleLarge),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: _gradient ? null : start,
                gradient: _gradient
                    ? LinearGradient(
                        colors: [start, end],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : null,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
            ),
            if (widget.allowGradient) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  _targetSwatch(
                    'Start',
                    start,
                    selected: !_editingEnd,
                    onTap: () => setState(() => _editingEnd = false),
                  ),
                  const SizedBox(width: 8),
                  _targetSwatch(
                    'End',
                    end,
                    selected: _editingEnd,
                    onTap: () => setState(() {
                      _gradient = true;
                      _editingEnd = true;
                    }),
                  ),
                  const Spacer(),
                  FilterChip(
                    label: const Text('Gradient'),
                    selected: _gradient,
                    onSelected: (v) => setState(() {
                      _gradient = v;
                      if (!v) _editingEnd = false;
                    }),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            _svField(active),
            const SizedBox(height: 12),
            _hueBar(active.hue),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _hex,
                    textCapitalization: TextCapitalization.characters,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      labelText: 'Hex',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onChanged: (v) {
                      final parsed = _parseHex(v);
                      if (parsed != null) {
                        final hsv = HSVColor.fromColor(parsed);
                        setState(() {
                          if (_editingEnd && _gradient) {
                            _end = hsv;
                          } else {
                            _start = hsv;
                          }
                        });
                      }
                    },
                    onSubmitted: _commitHex,
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(
                    ColorSelection(
                      _start.toColor(),
                      gradientEnd: _gradient ? _end.toColor() : null,
                    ),
                  ),
                  child: const Text('Done'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final color in _presetColors)
                  GestureDetector(
                    onTap: () => _setActive(HSVColor.fromColor(color)),
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              _active.toColor().toARGB32() == color.toARGB32()
                              ? theme.colorScheme.primary
                              : Colors.black26,
                          width:
                              _active.toColor().toARGB32() == color.toARGB32()
                              ? 2.5
                              : 1,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _targetSwatch(
    String label,
    Color color, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? Theme.of(context).colorScheme.primary.withValues(alpha: .10)
              : null,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.black26),
              ),
            ),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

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
          onPanDown: (d) => update(d.localPosition),
          onPanUpdate: (d) => update(d.localPosition),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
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
                    left: active.saturation * width - 9,
                    top: (1 - active.value) * height - 9,
                    child: _knob(),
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
          onPanDown: (d) => update(d.localPosition),
          onPanUpdate: (d) => update(d.localPosition),
          child: SizedBox(
            width: width,
            height: 22,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(11),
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
                  left: (hue / 360) * width - 9,
                  top: 2,
                  child: _knob(height: 18),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _knob({double height = 18}) {
    return IgnorePointer(
      child: Container(
        width: 18,
        height: height,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .95),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.black.withValues(alpha: .35)),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 3)],
        ),
      ),
    );
  }
}
