import 'package:flutter/material.dart';

import '../../data/element_catalog.dart';
import '../../widgets/editor_slider.dart';

/// Options for inserting [grid]: spacing and corner radius.
/// Returns (gap ratio, corner radius), or null when dismissed.
Future<(double, double)?> showGridOptionsSheet(
  BuildContext context,
  GridDefinition grid,
) async {
  var gapRatio = 0.012;
  var radius = 0.0;
  final insert = await showModalBottomSheet<bool>(
    barrierColor: Colors.transparent,
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setModal) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${grid.label} grid',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              _gridSlider(
                label: 'Spacing',
                value: gapRatio,
                min: 0,
                max: 0.06,
                valueText: '${(gapRatio * 100).round()}%',
                onChanged: (v) => setModal(() => gapRatio = v),
              ),
              _gridSlider(
                label: 'Corner radius',
                value: radius,
                min: 0,
                max: 60,
                valueText: '${radius.round()} px',
                onChanged: (v) => setModal(() => radius = v),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('Add grid'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
  if (insert != true) return null;
  return (gapRatio, radius);
}

Widget _gridSlider({
  required String label,
  required double value,
  required double min,
  required double max,
  required String valueText,
  required ValueChanged<double> onChanged,
}) {
  return EditorSlider(
    label: label,
    valueText: valueText,
    value: value,
    min: min,
    max: max,
    onChanged: onChanged,
  );
}
