import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Crisp Canva-inspired slider: flat 4px rounded track, white circle thumb
/// with a dark border that scales slightly on drag, optional default-value
/// snap notch, and instant tap/drag response with haptic feedback.
class SajiloSlider extends StatefulWidget {
  const SajiloSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
    this.defaultValue,
    this.label,
    this.valueText,
    this.onChangeStart,
    this.onChangeEnd,
  });

  final double value;
  final double min;
  final double max;
  final int? divisions;

  /// Optional resting/default value marked on the track with a subtle tick.
  /// Dragging gently snaps to it with a light haptic click.
  final double? defaultValue;
  final String? label;
  final String? valueText;

  /// Called while dragging or tapping. Null disables the slider.
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;

  @override
  State<SajiloSlider> createState() => _SajiloSliderState();
}

class _SajiloSliderState extends State<SajiloSlider> {
  static const double _trackHeight = 8.0;
  static const double _thumbRadius = 13.5;
  static const double _activeThumbRadius = 15.0;
  static const double _barHeight = 42.0;

  bool _dragging = false;
  double? _lastSnapped;

  double get _range => (widget.max - widget.min).abs();

  double _clamp(double v) => v.clamp(widget.min, widget.max).toDouble();

  double _fraction(double v) =>
      _range <= 0 ? 0.0 : ((_clamp(v) - widget.min) / _range).clamp(0.0, 1.0);

  double _valueFromDx(double dx, double width) {
    final usable = (width - _thumbRadius * 2).clamp(1.0, double.infinity);
    final t = ((dx - _thumbRadius) / usable).clamp(0.0, 1.0);
    var next = widget.min + t * _range;
    if (widget.divisions != null && widget.divisions! > 0) {
      final step = _range / widget.divisions!;
      next = widget.min + ((next - widget.min) / step).round() * step;
      return _clamp(next);
    }
    final def = widget.defaultValue;
    if (def != null && _range > 0) {
      final snapWindow = _range * 0.018;
      if ((next - def).abs() <= snapWindow) {
        return _clamp(def);
      }
    }
    return _clamp(next);
  }

  void _emit(double next) {
    final cb = widget.onChanged;
    if (cb == null) return;
    final prev = _lastSnapped;
    if (prev == null || (next - prev).abs() > 1e-6) {
      if (widget.divisions != null && widget.divisions! > 0) {
        if (prev != null) HapticFeedback.selectionClick();
      } else if (widget.defaultValue != null &&
          next == _clamp(widget.defaultValue!) &&
          prev != next) {
        HapticFeedback.selectionClick();
      }
      _lastSnapped = next;
    }
    cb(next);
  }

  void _handleStart(double localX, double width) {
    if (widget.onChanged == null) return;
    final start = _clamp(widget.value);
    _lastSnapped = start;
    setState(() => _dragging = true);
    widget.onChangeStart?.call(start);
    _emit(_valueFromDx(localX, width));
  }

  void _handleUpdate(double localX, double width) {
    if (widget.onChanged == null) return;
    _emit(_valueFromDx(localX, width));
  }

  void _handleEnd() {
    if (!_dragging) return;
    final end = _clamp(widget.value);
    setState(() => _dragging = false);
    _lastSnapped = null;
    widget.onChangeEnd?.call(end);
  }

  void _stepBy(int direction) {
    final cb = widget.onChanged;
    if (cb == null || _range <= 0) return;
    final step = widget.divisions != null && widget.divisions! > 0
        ? _range / widget.divisions!
        : _range * 0.05;
    cb(_clamp(widget.value + step * direction));
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;
    final clamped = _clamp(widget.value);
    final fraction = _fraction(clamped);
    final defaultFraction = widget.defaultValue == null
        ? null
        : _fraction(widget.defaultValue!);
    final bipolar =
        defaultFraction != null && widget.min < 0 && widget.max > 0;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = enabled ? scheme.primary : const Color(0xFF9CA3AF);
    final inactiveColor = isDark
        ? (enabled ? const Color(0xFF343844) : const Color(0xFF282B34))
        : (enabled ? const Color(0xFFE6E8EC) : const Color(0xFFF1F2F4));
    final thumbBorder = isDark
        ? (enabled ? const Color(0xFF525866) : const Color(0xFF3F4450))
        : (enabled ? const Color(0xFFD1D5DB) : const Color(0xFFE5E7EB));

    final step = widget.divisions != null && widget.divisions! > 0
        ? _range / widget.divisions!
        : _range * 0.05;
    final currentText = widget.valueText ?? '${(fraction * 100).round()}%';
    final nextText = '${(_fraction(clamped + step) * 100).round()}%';
    final prevText = '${(_fraction(clamped - step) * 100).round()}%';

    return Semantics(
      slider: true,
      enabled: enabled,
      label: widget.label,
      value: currentText,
      increasedValue: enabled ? nextText : null,
      decreasedValue: enabled ? prevText : null,
      onIncrease: enabled ? () => _stepBy(1) : null,
      onDecrease: enabled ? () => _stepBy(-1) : null,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return MediaQuery(
            data: MediaQuery.of(context).copyWith(
              gestureSettings: const DeviceGestureSettings(touchSlop: 4),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onTapDown: enabled
                  ? (d) {
                      _handleStart(d.localPosition.dx, width);
                      _handleEnd();
                    }
                  : null,
              onHorizontalDragStart: enabled
                  ? (d) => _handleStart(d.localPosition.dx, width)
                  : null,
              onHorizontalDragUpdate: enabled
                  ? (d) => _handleUpdate(d.localPosition.dx, width)
                  : null,
              onHorizontalDragEnd: enabled ? (_) => _handleEnd() : null,
              onHorizontalDragCancel: enabled ? _handleEnd : null,
              child: SizedBox(
                height: _barHeight,
                width: width,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(
                    end: _dragging ? _activeThumbRadius : _thumbRadius,
                  ),
                  duration: const Duration(milliseconds: 110),
                  curve: Curves.easeOut,
                  builder: (context, radius, _) => CustomPaint(
                    painter: _SajiloSliderPainter(
                      fraction: fraction,
                      defaultFraction: defaultFraction,
                      bipolar: bipolar,
                      divisions: widget.divisions,
                      trackHeight: _trackHeight,
                      thumbPad: _thumbRadius,
                      thumbRadius: radius,
                      activeColor: activeColor,
                      inactiveColor: inactiveColor,
                      thumbBorderColor: thumbBorder,
                      dragging: _dragging,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SajiloSliderPainter extends CustomPainter {
  const _SajiloSliderPainter({
    required this.fraction,
    required this.defaultFraction,
    required this.bipolar,
    required this.divisions,
    required this.trackHeight,
    required this.thumbPad,
    required this.thumbRadius,
    required this.activeColor,
    required this.inactiveColor,
    required this.thumbBorderColor,
    required this.dragging,
  });

  final double fraction;
  final double? defaultFraction;
  final bool bipolar;
  final int? divisions;
  final double trackHeight;
  final double thumbPad;
  final double thumbRadius;
  final Color activeColor;
  final Color inactiveColor;
  final Color thumbBorderColor;
  final bool dragging;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final startX = thumbPad;
    final endX = (size.width - thumbPad).clamp(startX, size.width);
    final usable = endX - startX;
    final thumbX = startX + usable * fraction;

    // Inactive full track.
    final trackRect = RRect.fromLTRBR(
      startX,
      cy - trackHeight / 2,
      endX,
      cy + trackHeight / 2,
      Radius.circular(trackHeight / 2),
    );
    canvas.drawRRect(trackRect, Paint()..color = inactiveColor);

    // Active filled segment (from default center when bipolar, else from start).
    final anchorX = bipolar && defaultFraction != null
        ? startX + usable * defaultFraction!
        : startX;
    final fillLeft = anchorX < thumbX ? anchorX : thumbX;
    final fillRight = anchorX < thumbX ? thumbX : anchorX;
    if (fillRight - fillLeft > 0.5) {
      final fillRect = RRect.fromLTRBR(
        fillLeft,
        cy - trackHeight / 2,
        fillRight,
        cy + trackHeight / 2,
        Radius.circular(trackHeight / 2),
      );
      canvas.drawRRect(fillRect, Paint()..color = activeColor);
    }

    // Subtle end-cap dot inside the right rounded tip of the inactive track.
    if (fraction < 0.96) {
      canvas.drawCircle(
        Offset(endX - trackHeight / 2, cy),
        2.1,
        Paint()..color = const Color(0xFF757A82),
      );
    }

    // Subtle default-value tick notch (Canva-style anchor).
    if (defaultFraction != null) {
      final tickX = startX + usable * defaultFraction!;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(tickX, cy), width: 2, height: 10),
          const Radius.circular(1),
        ),
        Paint()..color = const Color(0xFF9CA3AF),
      );
    }

    // Clean white thumb with hairline gray border and soft shadow.
    final center = Offset(thumbX, cy);
    if (dragging) {
      canvas.drawCircle(
        center,
        thumbRadius + 6,
        Paint()..color = activeColor.withValues(alpha: 0.08),
      );
    }
    canvas.drawShadow(
      Path()..addOval(Rect.fromCircle(center: center, radius: thumbRadius)),
      Colors.black.withValues(alpha: 0.20),
      dragging ? 5 : 3.5,
      true,
    );
    canvas.drawCircle(center, thumbRadius, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      thumbRadius - 0.6,
      Paint()
        ..color = thumbBorderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  @override
  bool shouldRepaint(covariant _SajiloSliderPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.defaultFraction != defaultFraction ||
      oldDelegate.bipolar != bipolar ||
      oldDelegate.thumbRadius != thumbRadius ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.inactiveColor != inactiveColor ||
      oldDelegate.dragging != dragging;
}

/// Shared slider row used across the editor: the label sits top-left with the
/// current value in a rounded box at the top-right, and the track runs
/// underneath (optional [leading]/[trailing] steppers fit beside the track).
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
    this.defaultValue,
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
  final double? defaultValue;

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
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.colorScheme.outlineVariant),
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
              child: SajiloSlider(
                key: sliderKey,
                value: value.clamp(min, max).toDouble(),
                min: min,
                max: max,
                divisions: divisions,
                defaultValue: defaultValue,
                label: label,
                valueText: valueText,
                onChangeStart: onChangeStart,
                onChanged: onChanged,
                onChangeEnd: onChangeEnd,
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ],
    );
  }
}
