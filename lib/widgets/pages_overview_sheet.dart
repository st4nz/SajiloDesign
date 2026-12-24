import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import 'template_preview.dart';

/// Canva-style multi-page window switcher opened by pinching down on the
/// canvas or tapping the page count pill below the artboard.
class PagesOverviewScreen extends StatelessWidget {
  const PagesOverviewScreen({
    super.key,
    required this.pages,
    required this.currentIndex,
    required this.designWidth,
    required this.designHeight,
    required this.onSelect,
    required this.onAdd,
    required this.onDuplicate,
    required this.onDelete,
    required this.onClose,
  });

  final List<CanvasPage> pages;
  final int currentIndex;
  final int designWidth;
  final int designHeight;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final ValueChanged<int> onDuplicate;
  final ValueChanged<int> onDelete;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final aspect = designWidth / designHeight;
    return Material(
      color: const Color(0xFFF1F2F4),
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 8),
              child: Row(
                children: [
                  Text(
                    'Pages',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF111214),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${pages.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF111214),
                      ),
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(PhosphorIconsBold.plus, size: 16),
                    label: const Text('Add'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFF111214),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close pages',
                    onPressed: onClose,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Color(0xFF111214),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 14,
                  childAspectRatio: aspect.clamp(0.65, 1.35) * 0.88,
                ),
                itemCount: pages.length + 1,
                itemBuilder: (context, index) {
                  if (index == pages.length) {
                    return _AddPageCard(onTap: onAdd);
                  }
                  final page = pages[index];
                  final selected = index == currentIndex;
                  return _PageCard(
                    number: index + 1,
                    page: page,
                    width: designWidth.toDouble(),
                    height: designHeight.toDouble(),
                    selected: selected,
                    canDelete: pages.length > 1,
                    onTap: () => onSelect(index),
                    onDuplicate: () => onDuplicate(index),
                    onDelete: () => onDelete(index),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageCard extends StatelessWidget {
  const _PageCard({
    required this.number,
    required this.page,
    required this.width,
    required this.height,
    required this.selected,
    required this.canDelete,
    required this.onTap,
    required this.onDuplicate,
    required this.onDelete,
  });

  final int number;
  final CanvasPage page;
  final double width;
  final double height;
  final bool selected;
  final bool canDelete;
  final VoidCallback onTap;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: ValueKey('overview-page-$number'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: page.backgroundColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: selected
                      ? const Color(0xFF2563EB)
                      : Colors.black.withValues(alpha: 0.08),
                  width: selected ? 2.5 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.07),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DesignPreview(
                      width: width,
                      height: height,
                      backgroundColor: page.backgroundColor,
                      elements: page.elements,
                    ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(8),
                        child: PopupMenuButton<String>(
                          tooltip: 'Page $number options',
                          padding: EdgeInsets.zero,
                          iconSize: 18,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            size: 18,
                            color: Color(0xFF111214),
                          ),
                          onSelected: (value) {
                            if (value == 'duplicate') onDuplicate();
                            if (value == 'delete') onDelete();
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'duplicate',
                              child: Text('Duplicate page'),
                            ),
                            if (canDelete)
                              const PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete page'),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? const Color(0xFF2563EB)
                      : Colors.black.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '$number',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : const Color(0xFF111214),
                  ),
                ),
              ),
              if (selected) ...[
                const SizedBox(width: 6),
                const Text(
                  'Current',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2563EB),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _AddPageCard extends StatelessWidget {
  const _AddPageCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const ValueKey('overview-add-page'),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.16),
                  width: 1.5,
                ),
              ),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    PhosphorIconsRegular.plus,
                    size: 28,
                    color: Color(0xFF111214),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Add page',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111214),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
