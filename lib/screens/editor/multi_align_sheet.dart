import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/editor_element.dart';

/// Align and evenly-space panel for a multi-selection. [mutate] applies a
/// change as one undoable step on the canvas.
Future<void> showMultiAlignSheet(
  BuildContext context, {
  required List<EditorElement> elements,
  required void Function(void Function()) mutate,
}) async {
  final list = elements;
  if (list.length < 2) return;

  Rect bounds() => list
      .map((e) => Rect.fromLTWH(e.x, e.y, e.width, e.height))
      .reduce((a, b) => a.expandToInclude(b));

  void apply(void Function(Rect bounds) fn) {
    final r = bounds();
    mutate(() => fn(r));
  }

  Widget option(String label, void Function(Rect bounds) fn) =>
      OutlinedButton(onPressed: () => apply(fn), child: Text(label));

  await GlassModalSheet.show<void>(
    barrierColor: Colors.transparent,
    context: context,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (context) => Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Align ${list.length} elements',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  option('Left', (r) {
                    for (final e in list) {
                      e.x = r.left;
                    }
                  }),
                  option('Center', (r) {
                    for (final e in list) {
                      e.x = r.center.dx - e.width / 2;
                    }
                  }),
                  option('Right', (r) {
                    for (final e in list) {
                      e.x = r.right - e.width;
                    }
                  }),
                  option('Top', (r) {
                    for (final e in list) {
                      e.y = r.top;
                    }
                  }),
                  option('Middle', (r) {
                    for (final e in list) {
                      e.y = r.center.dy - e.height / 2;
                    }
                  }),
                  option('Bottom', (r) {
                    for (final e in list) {
                      e.y = r.bottom - e.height;
                    }
                  }),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Space evenly',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    label: const Text('Horizontal'),
                    onPressed: list.length < 3
                        ? null
                        : () {
                            final sorted = [...list]
                              ..sort((a, b) => a.x.compareTo(b.x));
                            final r = bounds();
                            final total = sorted.fold(
                              0.0,
                              (sum, e) => sum + e.width,
                            );
                            final gap = (r.width - total) / (sorted.length - 1);
                            mutate(() {
                              var x = r.left;
                              for (final e in sorted) {
                                e.x = x;
                                x += e.width + gap;
                              }
                            });
                          },
                  ),
                  ActionChip(
                    label: const Text('Vertical'),
                    onPressed: list.length < 3
                        ? null
                        : () {
                            final sorted = [...list]
                              ..sort((a, b) => a.y.compareTo(b.y));
                            final r = bounds();
                            final total = sorted.fold(
                              0.0,
                              (sum, e) => sum + e.height,
                            );
                            final gap =
                                (r.height - total) / (sorted.length - 1);
                            mutate(() {
                              var y = r.top;
                              for (final e in sorted) {
                                e.y = y;
                                y += e.height + gap;
                              }
                            });
                          },
                  ),
                  ActionChip(
                    label: const Text('Tidy up'),
                    onPressed: list.length < 3
                        ? null
                        : () {
                            final r = bounds();
                            final horizontal = r.width >= r.height;
                            mutate(() {
                              if (horizontal) {
                                final sorted = [...list]
                                  ..sort((a, b) => a.x.compareTo(b.x));
                                final totalW = sorted.fold(
                                  0.0,
                                  (sum, e) => sum + e.width,
                                );
                                final gap =
                                    (r.width - totalW) / (sorted.length - 1);
                                final midY = r.center.dy;
                                var x = r.left;
                                for (final e in sorted) {
                                  e.x = x;
                                  e.y = midY - e.height / 2;
                                  x += e.width + gap;
                                }
                              } else {
                                final sorted = [...list]
                                  ..sort((a, b) => a.y.compareTo(b.y));
                                final totalH = sorted.fold(
                                  0.0,
                                  (sum, e) => sum + e.height,
                                );
                                final gap =
                                    (r.height - totalH) / (sorted.length - 1);
                                final midX = r.center.dx;
                                var y = r.top;
                                for (final e in sorted) {
                                  e.x = midX - e.width / 2;
                                  e.y = y;
                                  y += e.height + gap;
                                }
                              }
                            });
                          },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
