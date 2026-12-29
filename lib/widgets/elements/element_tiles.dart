import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/element_catalog.dart';
import '../../data/frames.dart';
import '../../data/mockups.dart';
import '../../models/editor_element.dart';
import '../../services/recent_elements_store.dart';
import '../element_image.dart';
import '../grid_placeholder_painter.dart';
import '../shape_painter.dart';

class ElementCategoryCard extends StatelessWidget {
  const ElementCategoryCard({
    super.key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
    this.imageAsset,
  });

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final asset = imageAsset;
    final labelWidget = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurface,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
    if (asset != null) {
      return InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                width: 82,
                height: 82,
                child: Image.asset(
                  asset,
                  cacheWidth:
                      (96 * MediaQuery.devicePixelRatioOf(context))
                          .round()
                          .clamp(120, 384),
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                ),
              ),
              const SizedBox(height: 6),
              labelWidget,
            ],
          ),
        ),
      );
    }
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: accent.withValues(alpha: 0.16)),
                ),
                child: Center(child: Icon(icon, size: 32, color: accent)),
              ),
            ),
            const SizedBox(height: 6),
            labelWidget,
          ],
        ),
      ),
    );
  }
}

class ShapeElementTile extends StatelessWidget {
  const ShapeElementTile({
    super.key,
    required this.definition,
    required this.onTap,
  });

  final ShapeDefinition definition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: ShapeIconPreview(shape: definition.shape, size: 34),
            ),
            const SizedBox(height: 4),
            Text(
              definition.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class GridElementTile extends StatelessWidget {
  const GridElementTile({
    super.key,
    required this.grid,
    required this.onTap,
    this.width = 120,
    this.height = 100,
    this.expanded = false,
  });

  final GridDefinition grid;
  final VoidCallback onTap;
  final double width;
  final double height;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final preview = expanded
        ? CustomPaint(painter: GridPreviewPainter(grid.cells))
        : Container(
            width: width,
            height: height,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
            ),
            child: CustomPaint(painter: GridPreviewPainter(grid.cells)),
          );

    return InkWell(
      borderRadius: BorderRadius.circular(expanded ? 4 : 10),
      onTap: onTap,
      child: expanded
          ? SizedBox.expand(child: preview)
          : SizedBox(width: width, child: preview),
    );
  }
}

class TextQuickTile extends StatelessWidget {
  const TextQuickTile({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Icon(TablerIcons.typography, size: 26),
            ),
            const SizedBox(height: 4),
            const Text(
              'Text',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

class EmojiElementTile extends StatelessWidget {
  const EmojiElementTile({
    super.key,
    required this.definition,
    required this.onTap,
  });

  final EmojiDefinition definition;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(
                definition.emoji,
                style: const TextStyle(fontSize: 26),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              definition.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class RecentElementTile extends StatelessWidget {
  const RecentElementTile({
    super.key,
    required this.entry,
    required this.onTap,
  });

  final RecentElementEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Widget visual;
    switch (entry.kind) {
      case RecentElementKind.shape:
        final shape = ShapeType.values.firstWhere(
          (s) => s.name == entry.value,
          orElse: () => ShapeType.rectangle,
        );
        visual = ShapeIconPreview(shape: shape, size: 44);
      case RecentElementKind.grid:
        final grid = findGridDefinition(entry.value);
        visual = grid == null
            ? const Icon(TablerIcons.layoutGrid, size: 32)
            : Padding(
                padding: const EdgeInsets.all(8),
                child: SizedBox.expand(
                  child: CustomPaint(painter: GridPreviewPainter(grid.cells)),
                ),
              );
      case RecentElementKind.emoji:
        visual = Text(entry.value, style: const TextStyle(fontSize: 34));
      case RecentElementKind.text:
        visual = const Icon(TablerIcons.typography, size: 32);
      case RecentElementKind.photo:
        final isContainAsset =
            entry.value.startsWith('asset:assets/npl_logos/') ||
            entry.value.startsWith('asset:assets/premier_league/') ||
            entry.value.startsWith('asset:assets/laliga/') ||
            entry.value.startsWith('asset:assets/social/') ||
            entry.value.startsWith('asset:assets/flags/');
        visual = isContainAsset
            ? Padding(
                padding: const EdgeInsets.all(8),
                child: ElementImage(
                  path: entry.value,
                  fit: BoxFit.contain,
                  width: 64,
                  height: 64,
                ),
              )
            : ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ElementImage(path: entry.value, width: 80, height: 80),
              );
      case RecentElementKind.mockup:
        final scene = mockupScenes
            .where((s) => s.id == entry.value)
            .firstOrNull;
        visual = scene == null
            ? const Icon(TablerIcons.deviceMobile, size: 32)
            : ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: MockupPreview(scene: scene, fit: BoxFit.cover),
                ),
              );
      case RecentElementKind.frame:
        final frame = findFrameDefinition(entry.value);
        visual = frame == null
            ? const Icon(TablerIcons.frame, size: 32)
            : Padding(
                padding: const EdgeInsets.all(10),
                child: Center(
                  child: AspectRatio(
                    aspectRatio: frame.aspectRatio,
                    child: FrameGraphic(
                      frame: frame,
                      child: const SizedBox.expand(
                        child: CustomPaint(
                          painter: CanvaPlaceholderPainter(),
                        ),
                      ),
                    ),
                  ),
                ),
              );
      case RecentElementKind.gradient:
        final preset = findGradientPreset(entry.value);
        visual = preset == null
            ? const Icon(TablerIcons.palette, size: 32)
            : ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 80,
                  height: 80,
                  child: CustomPaint(painter: _GradientTilePainter(preset)),
                ),
              );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: SizedBox(
        width: 88,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: visual,
            ),
            const SizedBox(height: 5),
            Text(
              entry.label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class GridPreviewPainter extends CustomPainter {
  const GridPreviewPainter(this.cells);

  final List<Rect> cells;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 3.0;
    for (final c in cells) {
      final left = c.left * size.width + (c.left > 0.001 ? gap / 2 : 0);
      final top = c.top * size.height + (c.top > 0.001 ? gap / 2 : 0);
      final right = c.right * size.width - (c.right < 0.999 ? gap / 2 : 0);
      final bottom = c.bottom * size.height - (c.bottom < 0.999 ? gap / 2 : 0);
      final rect = Rect.fromLTRB(left, top, right, bottom);
      paintCanvaPlaceholder(canvas, rect);
    }
  }

  @override
  bool shouldRepaint(covariant GridPreviewPainter oldDelegate) =>
      oldDelegate.cells != cells;
}

/// Renders a [MockupScene] with Canva's sky/cloud/hills placeholder warped
/// cleanly behind its transparent screen cut-out.
class MockupPreview extends StatelessWidget {
  const MockupPreview({
    super.key,
    required this.scene,
    this.fit = BoxFit.contain,
  });

  final MockupScene scene;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final quad = scene.screenQuad;
    final hasQuad = quad != null && quad.length == 4;
    final cacheWidth = (200 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(180, 512);

    return FittedBox(
      fit: fit,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
        width: 200 * scene.aspectRatio,
        height: 200,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final qSize = hasQuad ? mockupQuadSize(quad, w, h) : null;
            final matrix = hasQuad
                ? mockupQuadMatrix(quad, w, h, qSize!.width, qSize.height)
                : null;
            return Stack(
              fit: StackFit.expand,
              children: [
                if (matrix != null)
                  Positioned(
                    left: 0,
                    top: 0,
                    width: qSize!.width,
                    height: qSize.height,
                    child: Transform(
                      alignment: Alignment.topLeft,
                      transform: matrix,
                      child: const CustomPaint(
                        painter: CanvaPlaceholderPainter(),
                      ),
                    ),
                  )
                else
                  Positioned(
                    left: scene.screen.left * w,
                    top: scene.screen.top * h,
                    width: scene.screen.width * w,
                    height: scene.screen.height * h,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(
                        scene.screen.width * w * 0.1,
                      ),
                      child: const CustomPaint(
                        painter: CanvaPlaceholderPainter(),
                      ),
                    ),
                  ),
                Positioned.fill(
                  child: Image.asset(
                    scene.assetPath,
                    fit: BoxFit.fill,
                    cacheWidth: cacheWidth,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Live gradient swatch tile used in Graphics → Gradients.
class GradientPresetTile extends StatelessWidget {
  const GradientPresetTile({
    super.key,
    required this.preset,
    required this.onTap,
  });

  final GradientPreset preset;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: preset.startColor.a < 1.0 || preset.endColor.a < 1.0
                      ? const Color(0xFFE5E7EB)
                      : null,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: SizedBox.expand(
                  child: CustomPaint(painter: _GradientTilePainter(preset)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            preset.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _GradientTilePainter extends CustomPainter {
  const _GradientTilePainter(this.preset);

  final GradientPreset preset;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    if (preset.startColor.a < 1.0 || preset.endColor.a < 1.0) {
      // Subtle checkerboard backdrop for transparent fade overlays.
      const step = 10.0;
      final light = Paint()..color = const Color(0xFFF3F4F6);
      final dark = Paint()..color = const Color(0xFFD1D5DB);
      for (var y = 0.0; y < size.height; y += step) {
        for (var x = 0.0; x < size.width; x += step) {
          final even = ((x ~/ step) + (y ~/ step)).isEven;
          canvas.drawRect(
            Rect.fromLTWH(x, y, step, step),
            even ? light : dark,
          );
        }
      }
    }
    canvas.drawRect(
      rect,
      Paint()
        ..shader = buildElementGradient(
          preset.startColor,
          preset.endColor,
          preset.style,
          rect,
        ),
    );
  }

  @override
  bool shouldRepaint(covariant _GradientTilePainter oldDelegate) =>
      oldDelegate.preset != preset;
}

class MockupCard extends StatelessWidget {
  const MockupCard({super.key, required this.scene, required this.onTap});

  final MockupScene scene;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: MockupPreview(scene: scene, fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            scene.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurface,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
