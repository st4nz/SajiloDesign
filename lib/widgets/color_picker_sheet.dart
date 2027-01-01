import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../models/editor_element.dart';
import '../services/brand_kit_store.dart';
import '../services/image_palette_service.dart';
import 'canvas_popup.dart';
import 'checkerboard.dart';
import 'shape_painter.dart';

part 'color_picker_painters.dart';

/// Shared rainbow gradient used by every "open full color picker" `+` button.
const kRainbowSwatchGradient = SweepGradient(
  colors: [
    Color(0xFFE5484D),
    Color(0xFFF5A524),
    Color(0xFF46A758),
    Color(0xFF0090FF),
    Color(0xFF8E4EC6),
    Color(0xFFE5484D),
  ],
);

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
    return showCanvasModalPopup<ColorSelection>(
      context: context,
      scrollable: false,
      builder: (context) => ColorPickerSheet(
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
  late double _startAlpha = widget.initial.a;
  late double _endAlpha = (widget.initialGradientEnd ?? widget.initial).a;
  late bool _gradient =
      widget.allowGradient && widget.initialGradientEnd != null;
  late bool _showDetail = !_gradient;
  late GradientStyle _style = widget.initialStyle ?? GradientStyle.fade;
  bool _editingEnd = false;
  late final TextEditingController _hex = TextEditingController(
    text: _hexOf(widget.initial),
  );

  bool get _onEnd => _editingEnd && _gradient;
  HSVColor get _active => _onEnd ? _end : _start;
  double get _activeAlpha => _onEnd ? _endAlpha : _startAlpha;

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

  Color _startColor() => _start.toColor().withValues(alpha: _startAlpha);
  Color _endColor() => _end.toColor().withValues(alpha: _endAlpha);

  ColorSelection _selection() => ColorSelection(
    _startColor(),
    gradientEnd: _gradient ? _endColor() : null,
    style: _gradient ? _style : null,
  );

  /// Points the hex field at the stop that is now being edited.
  void _syncHex() {
    _hex.text = _hexOf(_active.toColor());
  }

  void _setActive(HSVColor hsv, {double? alpha, bool syncHex = true}) {
    setState(() {
      if (_onEnd) {
        _end = hsv;
        if (alpha != null) _endAlpha = alpha.clamp(0.0, 1.0);
      } else {
        _start = hsv;
        if (alpha != null) _startAlpha = alpha.clamp(0.0, 1.0);
      }
      if (syncHex) _hex.text = _hexOf(hsv.toColor());
    });
    widget.onColorChanged?.call(_selection());
  }

  void _setAlpha(double a) {
    final clamped = a.clamp(0.0, 1.0);
    setState(() {
      if (_onEnd) {
        _endAlpha = clamped;
      } else {
        _startAlpha = clamped;
      }
    });
    widget.onColorChanged?.call(_selection());
  }

  void _setStyle(GradientStyle style) {
    setState(() => _style = style);
    widget.onColorChanged?.call(_selection());
  }

  /// Applies a typed hex value live (guarded so repeated parses of the same
  /// color never push duplicate undo steps, and keeps the cursor intact while
  /// typing).
  void _applyHex(String raw, {bool format = false}) {
    final parsed = _parseHex(raw);
    if (parsed == null) {
      if (format) _syncHex();
      return;
    }
    final hsv = HSVColor.fromColor(parsed);
    final nextAlpha = _activeAlpha <= 0.01 ? 1.0 : null;
    if (hsv.toColor().toARGB32() == _active.toColor().toARGB32() &&
        nextAlpha == null) {
      if (format) _syncHex();
      return;
    }
    widget.onGestureStart?.call();
    _setActive(hsv, alpha: nextAlpha, syncHex: format);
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Pinned header so the title and Done checkmark stay reachable
          // while scrolling swatches or editing hex.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: _showDetail
                ? Stack(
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
                : Align(
                    alignment: Alignment.centerRight,
                    child: _checkButton(),
                  ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_showDetail) ...[
                    _svField(active),
                    const SizedBox(height: 12),
                    _hueBar(active.hue),
                    const SizedBox(height: 10),
                    _alphaBar(),
                    const SizedBox(height: 12),
                    _hexRow(),
                    const SizedBox(height: 12),
                  ] else
                    const SizedBox(height: 4),
                  ValueListenableBuilder<BrandKit>(
                    valueListenable: BrandKitStore.notifier,
                    builder: (_, kit, _) => kit.colors.isEmpty
                        ? const SizedBox.shrink()
                        : _swatchSection('Brand colors', kit.colors, theme),
                  ),
                  if (widget.documentColors.isNotEmpty)
                    _swatchSection(
                      'Document colors',
                      widget.documentColors,
                      theme,
                    ),
                  if ((widget.suggestedColors ??
                          ImagePaletteService.activeCanvasColors)
                      .isNotEmpty)
                    _swatchSection(
                      'Photo colors',
                      widget.suggestedColors ??
                          ImagePaletteService.activeCanvasColors,
                      theme,
                    ),
                  if (widget.allowGradient) _modeToggle(),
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
          ),
        ],
      ),
    );
  }

  Widget _swatchSection(String title, List<Color> colors, ThemeData theme) {
    final scheme = theme.colorScheme;
    final activeRgb =
        (_onEnd ? _endColor() : _startColor()).toARGB32() & 0xFFFFFF;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 2),
        Text(title, style: theme.textTheme.titleSmall),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final c in colors)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () {
                      widget.onGestureStart?.call();
                      _setActive(HSVColor.fromColor(c), alpha: c.a);
                      widget.onGestureEnd?.call();
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color:
                              (c.toARGB32() & 0xFFFFFF) == activeRgb &&
                                  _activeAlpha > 0.01
                              ? scheme.onSurface
                              : scheme.onSurface.withValues(alpha: 0.2),
                          width:
                              (c.toARGB32() & 0xFFFFFF) == activeRgb &&
                                  _activeAlpha > 0.01
                              ? 2.5
                              : 1,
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
    );
  }

  Widget _checkButton() {
    return Tooltip(
      message: 'Done',
      child: InkWell(
        onTap: () => Navigator.of(context).pop(_selection()),
        customBorder: const CircleBorder(),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            TablerIcons.check,
            size: 26,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _hexRow() {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 14, 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: .8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _onEnd ? _endColor() : _startColor(),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: scheme.onSurface.withValues(alpha: 0.24),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _hex,
                    textCapitalization: TextCapitalization.characters,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    decoration: const InputDecoration(
                      isDense: true,
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    onChanged: _applyHex,
                    onSubmitted: (v) => _applyHex(v, format: true),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${(_activeAlpha * 100).round()} %',
                  style: TextStyle(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    fontSize: 14,
                    color: scheme.onSurfaceVariant,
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
                _setActive(HSVColor.fromColor(picked), alpha: picked.a);
                widget.onGestureEnd?.call();
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: .8),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  TablerIcons.colorPicker,
                  size: 20,
                  color: scheme.onSurface,
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _modeToggle() {
    final scheme = Theme.of(context).colorScheme;
    Widget pill(String label, bool selected, VoidCallback? onTap) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? scheme.onSurface.withValues(alpha: .1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'InterUI',
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: scheme.onSurface,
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
    final scheme = Theme.of(context).colorScheme;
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
                color: selected
                    ? scheme.onSurface
                    : scheme.onSurface.withValues(alpha: 0.25),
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
                gradient: kRainbowSwatchGradient,
              ),
              child: const Icon(
                TablerIcons.plus,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _gradientStyleRow() {
    final scheme = Theme.of(context).colorScheme;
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
                color: selected
                    ? scheme.onSurface
                    : scheme.onSurface.withValues(alpha: 0.25),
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
