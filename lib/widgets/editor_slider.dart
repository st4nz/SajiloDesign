import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Shared slider row used across the editor: the label sits top-left with the
/// current value in a rounded box at the top-right, and the track runs
/// underneath (optional [leading]/[trailing] steppers fit beside the track).
///
/// One design everywhere keeps the value readable while dragging and matches
/// the Transparency sheet layout.
class EditorSlider extends StatelessWidget {
  const EditorSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueText,
    required this.onChanged,
    this.divisions,
    this.caption,
    this.leading,
    this.trailing,
    this.sliderKey,
    this.onChangeStart,
    this.onChangeEnd,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String valueText;

  /// Called while dragging. Null disables the track (e.g. while exporting).
  final ValueChanged<double>? onChanged;
  final int? divisions;

  /// Optional muted hint shown before the value box (e.g. "Heptagon").
  final String? caption;
  final Widget? leading;
  final Widget? trailing;
  final Key? sliderKey;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (caption != null) ...[
              Text(
                caption!,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Container(
              constraints: const BoxConstraints(minWidth: 56),
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Text(valueText, style: theme.textTheme.titleSmall),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: GlassSlider(
                  key: sliderKey,
                  value: value.clamp(min, max).toDouble(),
                  min: min,
                  max: max,
                  divisions: divisions,
                  label: label,
                  activeColor: Colors.black,
                  inactiveColor: const Color(0xFFE5E7EB),
                  thumbColor: Colors.white,
                  trackHeight: 5.0,
                  thumbRadius: 13.0,
                  onChangeStart: onChangeStart,
                  onChanged: onChanged,
                  onChangeEnd: onChangeEnd,
                ),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ],
    );
  }
}
