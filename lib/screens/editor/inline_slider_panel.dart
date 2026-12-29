import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../widgets/editor_slider.dart';

/// Descriptor for one slider row inside [InlineSliderPanel].
class InlineSliderSpec {
  const InlineSliderSpec({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueText,
    required this.onChanged,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    this.onStep,
    this.sliderKey,
    this.divisions,
    this.defaultValue,
    this.caption,
    this.onChangeStart,
    this.onChangeEnd,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final String valueText;
  final ValueChanged<double> onChanged;
  final String decreaseTooltip;
  final String increaseTooltip;
  final ValueChanged<int>? onStep;
  final Key? sliderKey;
  final int? divisions;
  final double? defaultValue;
  final String? caption;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
}

/// Compact floating card shown directly above the contextual bottom bar for
/// tools that expose only one or two sliders (Font size, Corners, Grid spacing).
///
/// Each row places the label above a [SajiloSlider] paired with a single
/// bordered `[ −  value  + ]` stepper pill on the right.
class InlineSliderPanel extends StatelessWidget {
  const InlineSliderPanel({required this.sliders, super.key});

  final List<InlineSliderSpec> sliders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF20222A) : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: theme.colorScheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? .32 : .08),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < sliders.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _InlineSliderRow(spec: sliders[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _InlineSliderRow extends StatelessWidget {
  const _InlineSliderRow({required this.spec});

  final InlineSliderSpec spec;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clamped = spec.value.clamp(spec.min, spec.max).toDouble();
    final canDecrease = spec.onStep != null && clamped > spec.min;
    final canIncrease = spec.onStep != null && clamped < spec.max;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                spec.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            if (spec.caption != null)
              Text(
                spec.caption!,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Expanded(
              child: SajiloSlider(
                key: spec.sliderKey,
                value: clamped,
                min: spec.min,
                max: spec.max,
                divisions: spec.divisions,
                defaultValue: spec.defaultValue,
                label: spec.label,
                valueText: spec.valueText,
                onChangeStart: spec.onChangeStart,
                onChanged: spec.onChanged,
                onChangeEnd: spec.onChangeEnd,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              height: 44,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _StepperButton(
                    icon: TablerIcons.minus,
                    tooltip: spec.decreaseTooltip,
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(13),
                    ),
                    onTap: canDecrease ? () => spec.onStep!(-1) : null,
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 28),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        spec.valueText,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: theme.colorScheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  _StepperButton(
                    icon: TablerIcons.plus,
                    tooltip: spec.increaseTooltip,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(13),
                    ),
                    onTap: canIncrease ? () => spec.onStep!(1) : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.tooltip,
    required this.borderRadius,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final BorderRadius borderRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          borderRadius: borderRadius,
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 44,
            child: Icon(
              icon,
              size: 17,
              color: enabled
                  ? Theme.of(context).colorScheme.onSurface
                  : Theme.of(context).colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.4,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
