import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/editor_element.dart';
import '../canvas_popup.dart';
import '../editor_slider.dart';
import '../glass_surface.dart';

class ImageShadowPreset {
  const ImageShadowPreset({
    required this.id,
    required this.label,
    required this.enabled,
    this.offsetX = 0,
    this.offsetY = 0,
    this.blur = 0,
    this.color = const Color(0x73000000),
  });

  final String id;
  final String label;
  final bool enabled;
  final double offsetX;
  final double offsetY;
  final double blur;
  final Color color;

  void applyTo(EditorElement e) {
    e.shadowEnabled = enabled;
    if (enabled) {
      e.shadowOffsetX = offsetX;
      e.shadowOffsetY = offsetY;
      e.shadowBlur = blur;
      e.shadowColor = color;
    }
  }
}

/// None + 7 curated shadow styles (1–7) usable on any image or shape.
const imageShadowPresets = <ImageShadowPreset>[
  ImageShadowPreset(id: 'none', label: 'None', enabled: false),
  ImageShadowPreset(
    id: 'shadow_1',
    label: '1 Soft',
    enabled: true,
    offsetX: 0,
    offsetY: 6,
    blur: 14,
    color: Color(0x40000000),
  ),
  ImageShadowPreset(
    id: 'shadow_2',
    label: '2 Drop',
    enabled: true,
    offsetX: 6,
    offsetY: 8,
    blur: 12,
    color: Color(0x66000000),
  ),
  ImageShadowPreset(
    id: 'shadow_3',
    label: '3 Glow',
    enabled: true,
    offsetX: 0,
    offsetY: 0,
    blur: 22,
    color: Color(0x80000000),
  ),
  ImageShadowPreset(
    id: 'shadow_4',
    label: '4 Deep',
    enabled: true,
    offsetX: 0,
    offsetY: 14,
    blur: 28,
    color: Color(0x7A000000),
  ),
  ImageShadowPreset(
    id: 'shadow_5',
    label: '5 Angle',
    enabled: true,
    offsetX: -8,
    offsetY: 10,
    blur: 10,
    color: Color(0x66000000),
  ),
  ImageShadowPreset(
    id: 'shadow_6',
    label: '6 Crisp',
    enabled: true,
    offsetX: 8,
    offsetY: 8,
    blur: 0,
    color: Color(0xCC000000),
  ),
  ImageShadowPreset(
    id: 'shadow_7',
    label: '7 Warm',
    enabled: true,
    offsetX: 0,
    offsetY: 8,
    blur: 20,
    color: Color(0x66D62828),
  ),
];

/// Reusable Shadow sheet with None + 7 shadow styles and live Blur/X/Y tuning.
class ImageShadowSheet extends StatefulWidget {
  const ImageShadowSheet({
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
    return showAppSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      dismissible: true,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => SingleChildScrollView(
        child: ImageShadowSheet(
          element: element,
          onLiveUpdate: onLiveUpdate,
          onGestureStart: onGestureStart,
          onGestureEnd: onGestureEnd,
          onToggle: onToggle,
        ),
      ),
    );
  }

  @override
  State<ImageShadowSheet> createState() => _ImageShadowSheetState();
}

class _ImageShadowSheetState extends State<ImageShadowSheet> {
  bool _matches(ImageShadowPreset p, EditorElement e) {
    if (!p.enabled) return !e.shadowEnabled;
    return e.shadowEnabled &&
        (e.shadowOffsetX - p.offsetX).abs() < 0.5 &&
        (e.shadowOffsetY - p.offsetY).abs() < 0.5 &&
        (e.shadowBlur - p.blur).abs() < 0.5 &&
        e.shadowColor == p.color;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text('Shadow', style: theme.textTheme.titleLarge),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 88,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: imageShadowPresets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final preset = imageShadowPresets[i];
                    final selected = _matches(preset, e);
                    return InkWell(
                      key: ValueKey('shadow-preset-${preset.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        widget.onToggle(() => preset.applyTo(e));
                        setState(() {});
                      },
                      child: SizedBox(
                        width: 66,
                        child: Column(
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                            .colorScheme
                                            .outlineVariant,
                                  width: selected ? 2 : 1,
                                ),
                              ),
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainer,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                                  ),
                                  boxShadow: preset.enabled
                                      ? [
                                          BoxShadow(
                                            color: preset.color,
                                            offset: Offset(
                                              preset.offsetX * 0.4,
                                              preset.offsetY * 0.4,
                                            ),
                                            blurRadius: preset.blur * 0.4,
                                          ),
                                        ]
                                      : null,
                                ),
                                child: !preset.enabled
                                    ? Icon(
                                        TablerIcons.ban,
                                        size: 16,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      )
                                    : null,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              preset.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              SmoothTabView(
                child: e.shadowEnabled
                    ? Padding(
                        key: const ValueKey('shadow-blur-on'),
                        padding: const EdgeInsets.only(top: 10),
                        child: EditorSlider(
                          label: 'Blur',
                          valueText: '${e.shadowBlur.round()}',
                          value: e.shadowBlur.clamp(0.0, 40.0),
                          min: 0,
                          max: 40,
                          onChangeStart: (_) => widget.onGestureStart(),
                          onChanged: (v) {
                            setState(() => e.shadowBlur = v);
                            widget.onLiveUpdate();
                          },
                          onChangeEnd: (_) => widget.onGestureEnd(),
                        ),
                      )
                    : const SizedBox(
                        key: ValueKey('shadow-blur-off'),
                        width: double.infinity,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
