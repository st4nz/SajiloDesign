import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/editor_element.dart';

/// Shape corner controls: corner rounding (0-100) and a 3-17 side slider
/// that turns the shape into a triangle (3), rectangle (4), or n-gon.
class CornersSheet extends StatefulWidget {
  const CornersSheet({
    super.key,
    required this.element,
    required this.onLiveUpdate,
    required this.onGestureStart,
    required this.onGestureEnd,
  });

  final EditorElement element;
  final VoidCallback onLiveUpdate;
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;

  static const int minSides = 3;
  static const int maxSides = 17;

  static Future<void> show(
    BuildContext context, {
    required EditorElement element,
    required VoidCallback onLiveUpdate,
    required VoidCallback onGestureStart,
    required VoidCallback onGestureEnd,
  }) {
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => CornersSheet(
        element: element,
        onLiveUpdate: onLiveUpdate,
        onGestureStart: onGestureStart,
        onGestureEnd: onGestureEnd,
      ),
    );
  }

  /// Side count the current shape corresponds to, so the slider opens on the
  /// right value for triangles, rectangles, and other named polygons.
  static int sidesOf(EditorElement e) {
    switch (e.shape) {
      case ShapeType.polygon:
        return e.sides.clamp(minSides, maxSides);
      case ShapeType.triangle:
      case ShapeType.rightTriangle:
        return 3;
      case ShapeType.pentagon:
        return 5;
      case ShapeType.hexagon:
        return 6;
      case ShapeType.octagon:
        return 8;
      case ShapeType.rectangle:
      case ShapeType.roundedRect:
      case ShapeType.diamond:
        return 4;
      default:
        return e.sides.clamp(minSides, maxSides);
    }
  }

  static String sidesName(int sides) => switch (sides) {
    3 => 'Triangle',
    4 => 'Rectangle',
    5 => 'Pentagon',
    6 => 'Hexagon',
    7 => 'Heptagon',
    8 => 'Octagon',
    9 => 'Nonagon',
    10 => 'Decagon',
    11 => 'Hendecagon',
    12 => 'Dodecagon',
    _ => '$sides-gon',
  };

  @override
  State<CornersSheet> createState() => _CornersSheetState();
}

class _CornersSheetState extends State<CornersSheet> {
  void _setSides(int sides) {
    final e = widget.element;
    e.sides = sides.clamp(CornersSheet.minSides, CornersSheet.maxSides);
    e.shape = e.sides == 4 ? ShapeType.rectangle : ShapeType.polygon;
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final theme = Theme.of(context);
    final rounding = e.borderRadius.clamp(0.0, 100.0);
    final sides = CornersSheet.sidesOf(e);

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
              Row(
                children: [
                  const SizedBox(width: 44),
                  Expanded(
                    child: Center(
                      child: Text('Corners', style: theme.textTheme.titleLarge),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Done',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.check),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _sliderBlock(
                theme,
                label: 'Corner rounding',
                sliderKey: const ValueKey('corner-rounding-slider'),
                value: rounding,
                min: 0,
                max: 100,
                divisions: 100,
                onChanged: (v) {
                  setState(() => e.borderRadius = v);
                  widget.onLiveUpdate();
                },
              ),
              const SizedBox(height: 14),
              _sliderBlock(
                theme,
                label: 'Sides',
                trailing: CornersSheet.sidesName(sides),
                sliderKey: const ValueKey('sides-slider'),
                value: sides.toDouble(),
                min: CornersSheet.minSides.toDouble(),
                max: CornersSheet.maxSides.toDouble(),
                divisions: CornersSheet.maxSides - CornersSheet.minSides,
                onChanged: (v) {
                  setState(() => _setSides(v.round()));
                  widget.onLiveUpdate();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sliderBlock(
    ThemeData theme, {
    required String label,
    String? trailing,
    required Key sliderKey,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            if (trailing != null) ...[
              Text(
                trailing,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Container(
              width: 56,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Text(
                '${value.round()}',
                style: theme.textTheme.titleSmall,
              ),
            ),
          ],
        ),
        Slider(
          key: sliderKey,
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          onChangeStart: (_) => widget.onGestureStart(),
          onChanged: onChanged,
          onChangeEnd: (_) => widget.onGestureEnd(),
        ),
      ],
    );
  }
}
