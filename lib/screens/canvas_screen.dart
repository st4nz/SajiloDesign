import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';

import '../models/draft.dart';

/// Placeholder for the editor: shows the draft's canvas at its real
/// aspect ratio. Text/photo/shape editing is the next step.
class CanvasScreen extends StatelessWidget {
  const CanvasScreen({super.key, required this.draft});

  final Draft draft;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(draft.title)),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth - 32;
          final maxHeight = constraints.maxHeight - 170;
          final aspect = draft.width / draft.height;
          final canvasWidth = math.min(maxWidth, maxHeight * aspect);
          final canvasHeight = canvasWidth / aspect;
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: canvasWidth,
                  height: canvasHeight,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        PhosphorIconsRegular.image,
                        size: 40,
                        color: theme.colorScheme.onPrimaryContainer,
                      ),
                      const SizedBox(height: 8),
                      Text(draft.title),
                      Text(draft.sizeLabel),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    'Blank canvas — the editor (text, photos, shapes) '
                    'is the next step. This draft is already saved '
                    'on this phone.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
