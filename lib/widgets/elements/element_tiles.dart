import 'package:flutter/material.dart';

import '../../data/element_catalog.dart';
import '../../icons/phosphor_icons.dart';
import '../../models/editor_element.dart';
import '../../services/recent_elements_store.dart';
import '../element_image.dart';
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
    if (asset != null) {
      return InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.06),
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13.5),
                    child: Image.asset(
                      asset,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      );
    }
    return Material(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28, color: accent),
              const SizedBox(height: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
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
                color: const Color(0xFFF3F4F6),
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
    final preview = Container(
      width: expanded ? double.infinity : width,
      height: expanded ? null : height,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: CustomPaint(painter: GridPreviewPainter(grid.cells)),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: expanded ? null : width,
        child: Column(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (expanded) Expanded(child: preview) else preview,
            const SizedBox(height: 5),
            Text(
              grid.label,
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
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Icon(PhosphorIconsRegular.textT, size: 26),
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
                color: const Color(0xFFF3F4F6),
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
        visual = ShapeIconPreview(shape: shape, size: 32);
      case RecentElementKind.grid:
        final grid = findGridDefinition(entry.value);
        visual = grid == null
            ? const Icon(PhosphorIconsRegular.squaresFour, size: 24)
            : Padding(
                padding: const EdgeInsets.all(6),
                child: SizedBox.expand(
                  child: CustomPaint(painter: GridPreviewPainter(grid.cells)),
                ),
              );
      case RecentElementKind.emoji:
        visual = Text(entry.value, style: const TextStyle(fontSize: 26));
      case RecentElementKind.text:
        visual = const Icon(PhosphorIconsRegular.textT, size: 26);
      case RecentElementKind.photo:
        visual = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ElementImage(path: entry.value, width: 58, height: 58),
        );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: visual,
            ),
            const SizedBox(height: 4),
            Text(
              entry.label,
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

class GridPreviewPainter extends CustomPainter {
  const GridPreviewPainter(this.cells);

  final List<Rect> cells;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF6366F1).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final border = Paint()
      ..color = const Color(0xFF4338CA).withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const gap = 3.0;
    for (final c in cells) {
      final left = c.left * size.width + (c.left > 0.001 ? gap / 2 : 0);
      final top = c.top * size.height + (c.top > 0.001 ? gap / 2 : 0);
      final right = c.right * size.width - (c.right < 0.999 ? gap / 2 : 0);
      final bottom = c.bottom * size.height - (c.bottom < 0.999 ? gap / 2 : 0);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(3),
      );
      canvas.drawRRect(rrect, paint);
      canvas.drawRRect(rrect, border);
    }
  }

  @override
  bool shouldRepaint(covariant GridPreviewPainter oldDelegate) =>
      oldDelegate.cells != cells;
}
