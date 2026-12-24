import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../icons/phosphor_icons.dart';
import '../../models/editor_element.dart';
import '../editor_slider.dart';

enum ImageAdjustParam {
  temperature,
  tint,
  brightness,
  contrast,
  highlights,
  shadows,
  whites,
  blacks,
  vibrance,
  saturation,
  sharpness,
  clarity,
  vignette,
}

class _AdjustMeta {
  const _AdjustMeta(
    this.label,
    this.icon,
    this.min,
    this.max,
    this.def,
    this.get,
    this.set,
  );

  final String label;
  final IconData icon;
  final double min;
  final double max;
  final double def;
  final double Function(EditorElement) get;
  final void Function(EditorElement, double) set;
}

final _adjustSpecs = <ImageAdjustParam, _AdjustMeta>{
  ImageAdjustParam.temperature: _AdjustMeta(
    'Temperature',
    Icons.thermostat_outlined,
    -1,
    1,
    0,
    (e) => e.temperature,
    (e, v) => e.temperature = v,
  ),
  ImageAdjustParam.tint: _AdjustMeta(
    'Tint',
    Icons.gradient_rounded,
    -1,
    1,
    0,
    (e) => e.tint,
    (e, v) => e.tint = v,
  ),
  ImageAdjustParam.brightness: _AdjustMeta(
    'Brightness',
    Icons.wb_sunny_outlined,
    -0.5,
    0.5,
    0,
    (e) => e.brightness,
    (e, v) => e.brightness = v,
  ),
  ImageAdjustParam.contrast: _AdjustMeta(
    'Contrast',
    Icons.contrast_rounded,
    0.5,
    1.8,
    1,
    (e) => e.contrast,
    (e, v) => e.contrast = v,
  ),
  ImageAdjustParam.highlights: _AdjustMeta(
    'Highlights',
    Icons.highlight_rounded,
    -1,
    1,
    0,
    (e) => e.highlights,
    (e, v) => e.highlights = v,
  ),
  ImageAdjustParam.shadows: _AdjustMeta(
    'Shadows',
    Icons.nights_stay_outlined,
    -1,
    1,
    0,
    (e) => e.shadows,
    (e, v) => e.shadows = v,
  ),
  ImageAdjustParam.whites: _AdjustMeta(
    'Whites',
    Icons.brightness_high_rounded,
    -1,
    1,
    0,
    (e) => e.whites,
    (e, v) => e.whites = v,
  ),
  ImageAdjustParam.blacks: _AdjustMeta(
    'Blacks',
    Icons.brightness_low_rounded,
    -1,
    1,
    0,
    (e) => e.blacks,
    (e, v) => e.blacks = v,
  ),
  ImageAdjustParam.vibrance: _AdjustMeta(
    'Vibrance',
    Icons.auto_awesome_outlined,
    -1,
    1,
    0,
    (e) => e.vibrance,
    (e, v) => e.vibrance = v,
  ),
  ImageAdjustParam.saturation: _AdjustMeta(
    'Saturation',
    Icons.palette_outlined,
    0,
    2,
    1,
    (e) => e.saturation,
    (e, v) => e.saturation = v,
  ),
  ImageAdjustParam.sharpness: _AdjustMeta(
    'Sharpness',
    Icons.change_history_rounded,
    0,
    1,
    0,
    (e) => e.sharpness,
    (e, v) => e.sharpness = v,
  ),
  ImageAdjustParam.clarity: _AdjustMeta(
    'Clarity',
    Icons.blur_off_rounded,
    -1,
    1,
    0,
    (e) => e.clarity,
    (e, v) => e.clarity = v,
  ),
  ImageAdjustParam.vignette: _AdjustMeta(
    'Vignette',
    Icons.vignette_rounded,
    0,
    0.85,
    0,
    (e) => e.vignette,
    (e, v) => e.vignette = v,
  ),
};

/// Reusable Adjust panel for images: Reset top-left, Auto adjust button,
/// active [SajiloSlider] directly above the scrollable 13-parameter strip.
class ImageAdjustSheet extends StatefulWidget {
  const ImageAdjustSheet({
    super.key,
    required this.element,
    required this.onLiveUpdate,
    required this.onGestureStart,
    required this.onGestureEnd,
    required this.onToggle,
    this.onClose,
  });

  final EditorElement element;
  final VoidCallback onLiveUpdate;
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;
  final ValueChanged<VoidCallback> onToggle;
  final VoidCallback? onClose;

  static Future<void> show(
    BuildContext context, {
    required EditorElement element,
    required VoidCallback onLiveUpdate,
    required VoidCallback onGestureStart,
    required VoidCallback onGestureEnd,
    required ValueChanged<VoidCallback> onToggle,
  }) {
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => ImageAdjustSheet(
        element: element,
        onLiveUpdate: onLiveUpdate,
        onGestureStart: onGestureStart,
        onGestureEnd: onGestureEnd,
        onToggle: onToggle,
      ),
    );
  }

  static void resetElement(EditorElement e) {
    e.temperature = 0;
    e.tint = 0;
    e.brightness = 0;
    e.contrast = 1;
    e.highlights = 0;
    e.shadows = 0;
    e.whites = 0;
    e.blacks = 0;
    e.vibrance = 0;
    e.saturation = 1;
    e.sharpness = 0;
    e.clarity = 0;
    e.vignette = 0;
    e.duotoneColor = null;
  }

  static void applyAutoAdjust(EditorElement e) {
    e.temperature = 0.06;
    e.tint = 0.0;
    e.brightness = 0.04;
    e.contrast = 1.12;
    e.highlights = -0.10;
    e.shadows = 0.16;
    e.whites = 0.08;
    e.blacks = -0.06;
    e.vibrance = 0.22;
    e.saturation = 1.06;
    e.sharpness = 0.25;
    e.clarity = 0.18;
    e.vignette = 0.08;
    e.duotoneColor = null;
  }

  @override
  State<ImageAdjustSheet> createState() => _ImageAdjustSheetState();
}

class _ImageAdjustSheetState extends State<ImageAdjustSheet> {
  ImageAdjustParam _active = ImageAdjustParam.brightness;

  int _displayValue(_AdjustMeta spec, double raw) {
    final normalized = (raw - spec.def) / (spec.max - spec.min);
    final span = spec.min < spec.def && spec.max > spec.def ? 200.0 : 100.0;
    return (normalized * span).round();
  }

  bool _isModified(_AdjustMeta spec, EditorElement e) =>
      (spec.get(e) - spec.def).abs() > 0.005;

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final spec = _adjustSpecs[_active]!;
    final raw = spec.get(e).clamp(spec.min, spec.max);
    final display = _displayValue(spec, raw);

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  TextButton(
                    onPressed: () {
                      widget.onToggle(() => ImageAdjustSheet.resetElement(e));
                      setState(() {});
                    },
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        color: Color(0xFFD62828),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Adjust',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111214),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Done',
                    onPressed: () {
                      final close = widget.onClose;
                      if (close != null) {
                        close();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.check),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  key: const ValueKey('auto-adjust-button'),
                  onPressed: () {
                    widget.onToggle(() => ImageAdjustSheet.applyAutoAdjust(e));
                    setState(() {});
                  },
                  icon: const Icon(PhosphorIconsRegular.sparkle, size: 17),
                  label: const Text('Auto adjust'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF111214),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              EditorSlider(
                label: spec.label,
                valueText: display > 0 && spec.min < spec.def
                    ? '+$display'
                    : '$display',
                sliderKey: ValueKey('adjust-slider-${_active.name}'),
                value: raw,
                min: spec.min,
                max: spec.max,
                defaultValue: spec.def,
                onChangeStart: (_) => widget.onGestureStart(),
                onChanged: (v) {
                  setState(() => spec.set(e, v));
                  widget.onLiveUpdate();
                },
                onChangeEnd: (_) => widget.onGestureEnd(),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 66,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: ImageAdjustParam.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 6),
                  itemBuilder: (context, i) {
                    final param = ImageAdjustParam.values[i];
                    final meta = _adjustSpecs[param]!;
                    final active = param == _active;
                    final modified = _isModified(meta, e);
                    final fg = active
                        ? const Color(0xFFD62828)
                        : const Color(0xFF111214);
                    return InkWell(
                      key: ValueKey('adjust-param-${param.name}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _active = param),
                      child: Container(
                        width: 72,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFFD62828).withValues(alpha: 0.10)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(meta.icon, size: 21, color: fg),
                            const SizedBox(height: 4),
                            Text(
                              meta.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: active
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: fg,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: modified
                                    ? const Color(0xFFD62828)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
