import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/editor_element.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/editor_slider.dart';
import '../../widgets/element_style_helpers.dart';

/// Canva-style transparency sheet for [element]. The scale runs 0 (opaque) to
/// 100 (invisible) with minus/plus steppers either side.
///
/// [mutate] applies a discrete step as one undoable change, [liveUpdate]
/// coalesces slider drags into the active gesture opened by [startGesture]
/// and closed by [endGesture].
Future<void> showTransparencySheet(
  BuildContext context, {
  required EditorElement element,
  required void Function(void Function()) mutate,
  required void Function(EditorElement) liveUpdate,
  required void Function() startGesture,
  required void Function() endGesture,
}) {
  double opacityFor(int transparency) =>
      (1 - transparency.clamp(0, 100) / 100).clamp(0.0, 1.0);
  int transparencyOf(double opacity) =>
      ((1 - opacity.clamp(0.0, 1.0)) * 100).round();

  return showCanvasGlassPopup<void>(
    context: context,
    scrollable: true,
    builder: (sheetContext) => Material(
      type: MaterialType.transparency,
      child: StatefulBuilder(
        builder: (context, setSheet) {
          final pct = transparencyOf(element.opacity);
          void step(int delta) {
            mutate(() {
              element.opacity = opacityFor(pct + delta);
            });
            setSheet(() {});
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EditorSlider(
                  label: 'Transparency',
                  valueText: '$pct%',
                  sliderKey: const ValueKey('transparency-slider'),
                  value: pct.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 100,
                  leading: _StepButton(
                    icon: TablerIcons.minus,
                    tooltip: 'Less transparent',
                    onTap: pct <= 0 ? null : () => step(-1),
                  ),
                  trailing: _StepButton(
                    icon: TablerIcons.plus,
                    tooltip: 'More transparent',
                    onTap: pct >= 100 ? null : () => step(1),
                  ),
                  onChangeStart: (_) => startGesture(),
                  onChanged: (v) {
                    element.opacity = opacityFor(v.round());
                    liveUpdate(element);
                    setSheet(() {});
                  },
                  onChangeEnd: (_) => endGesture(),
                ),
                const SizedBox(height: 14),
                Text(
                  'Blend mode',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final mode in elementBlendModes)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(mode.$2),
                            selected: element.blendMode == mode.$1,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              mutate(() => element.blendMode = mode.$1);
                              setSheet(() {});
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

/// Circular minus/plus stepper used beside sliders in editor sheets.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerHighest,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled
                ? scheme.onSurface.withValues(alpha: 0.24)
                : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: enabled
                  ? scheme.onSurface
                  : scheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}
