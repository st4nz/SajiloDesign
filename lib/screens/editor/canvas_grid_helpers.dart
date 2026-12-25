import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/editor_element.dart';
import '../../widgets/editor_slider.dart';

const double defaultGridSpacingRatio = 0.014;
const double maxGridSpacingRatio = 0.14;

List<EditorElement> gridMembersFor(
  Iterable<EditorElement> elements,
  String gridId,
) => elements.where((e) => e.gridId == gridId && e.gridCell != null).toList();

Rect? gridFrameRectFor(Iterable<EditorElement> elements, String gridId) {
  final members = gridMembersFor(elements, gridId);
  if (members.isEmpty) return null;
  var left = members.first.x;
  var top = members.first.y;
  var right = members.first.x + members.first.width;
  var bottom = members.first.y + members.first.height;
  for (final m in members.skip(1)) {
    if (m.x < left) left = m.x;
    if (m.y < top) top = m.y;
    if (m.x + m.width > right) right = m.x + m.width;
    if (m.y + m.height > bottom) bottom = m.y + m.height;
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

void layoutGridInBounds(
  Iterable<EditorElement> elements,
  String gridId,
  Rect bounds,
  double gapRatio,
) {
  final members = gridMembersFor(elements, gridId);
  if (members.isEmpty) return;
  final clampedW = math.max(60.0, bounds.width);
  final clampedH = math.max(60.0, bounds.height);
  final gap = math.min(clampedW, clampedH) * gapRatio;
  for (final cell in members) {
    final c = cell.gridCell!;
    final left =
        bounds.left + c.left * clampedW + (c.left > 0.001 ? gap / 2 : 0);
    final top = bounds.top + c.top * clampedH + (c.top > 0.001 ? gap / 2 : 0);
    final right =
        bounds.left + c.right * clampedW - (c.right < 0.999 ? gap / 2 : 0);
    final bottom =
        bounds.top + c.bottom * clampedH - (c.bottom < 0.999 ? gap / 2 : 0);
    cell.x = left;
    cell.y = top;
    cell.width = (right - left).clamp(16.0, clampedW);
    cell.height = (bottom - top).clamp(16.0, clampedH);
    cell.gridSpacingRatio = gapRatio;
  }
}

/// Fitted bottom sheet controlling the gap spacing of a multi-cell grid.
Future<void> showGridSpacingSheet(
  BuildContext context, {
  required double initialRatio,
  required ValueChanged<double> onChangedRatio,
  required VoidCallback onGestureStart,
  required VoidCallback onGestureEnd,
}) async {
  var spacing =
      (initialRatio.clamp(0.0, maxGridSpacingRatio) / maxGridSpacingRatio) *
      100.0;
  onGestureStart();
  try {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Grid spacing',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111214),
                    ),
                  ),
                  const SizedBox(height: 8),
                  EditorSlider(
                    label: 'Spacing',
                    valueText: '${spacing.round()}',
                    value: spacing,
                    min: 0,
                    max: 100,
                    defaultValue: 10,
                    onChanged: (v) {
                      setSheetState(() => spacing = v);
                      onChangedRatio((v / 100.0) * maxGridSpacingRatio);
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  } finally {
    onGestureEnd();
  }
}
