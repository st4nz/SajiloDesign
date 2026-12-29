import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../models/draft.dart';
import 'template_preview.dart';

/// Canva-style multi-page overview grid opened by pinching down on the canvas
/// or tapping the page count pill below the artboard.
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
    final safeCurrent = currentIndex.clamp(
      0,
      pages.isNotEmpty ? pages.length - 1 : 0,
    );
    final canDelete = pages.length > 1;
    final topPad = MediaQuery.paddingOf(context).top;

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = scheme.onSurface;
    return Material(
      color: isDark ? const Color(0xFF111216) : const Color(0xFFF1F2F4),
      child: Stack(
        children: [
          Column(
            children: [
              // Matching SajiloDesign red gradient header bar.
              Container(
                padding: EdgeInsets.fromLTRB(6, topPad + 6, 12, 8),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      Color(0xFF8F1D1D),
                      Color(0xFFD62828),
                      Color(0xFFEF4444),
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Close pages',
                      onPressed: onClose,
                      icon: const Icon(
                        TablerIcons.chevronLeft,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const Text(
                      'Pages',
                      style: TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${pages.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: GridView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 112),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 16,
                    childAspectRatio: aspect.clamp(0.65, 1.3) * 0.86,
                  ),
                  itemCount: pages.length + 1,
                  itemBuilder: (context, index) {
                    if (index == pages.length) {
                      return _AddPageCard(onTap: onAdd);
                    }
                    final page = pages[index];
                    final selected = index == safeCurrent;
                    return _PageCard(
                      number: index + 1,
                      page: page,
                      width: designWidth.toDouble(),
                      height: designHeight.toDouble(),
                      selected: selected,
                      canDelete: canDelete,
                      onTap: () => onSelect(index),
                      onDuplicate: () => onDuplicate(index),
                      onDelete: () => onDelete(index),
                    );
                  },
                ),
              ),
            ],
          ),
          // Floating Canva-style bottom action pill with raised Done circle.
          Positioned(
            left: 12,
            right: 12,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF20222A) : Colors.white,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(
                          color: scheme.outlineVariant,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.35 : 0.09,
                            ),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.fromLTRB(8, 8, 68, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: _BottomBarItem(
                              icon: TablerIcons.squarePlus,
                              label: 'Add page',
                              onTap: onAdd,
                            ),
                          ),
                          Expanded(
                            child: _BottomBarItem(
                              icon: TablerIcons.copyPlus,
                              label: 'Duplicate',
                              onTap: () => onDuplicate(safeCurrent),
                            ),
                          ),
                          Expanded(
                            child: _BottomBarItem(
                              icon: TablerIcons.trash,
                              label: 'Delete',
                              onTap: canDelete
                                  ? () => onDelete(safeCurrent)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      right: 6,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: Tooltip(
                          message: 'Done',
                          child: Material(
                            color: isDark
                                ? const Color(0xFF20222A)
                                : Colors.white,
                            shape: const CircleBorder(),
                            elevation: 3,
                            shadowColor: Colors.black.withValues(alpha: 0.25),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: onClose,
                              child: SizedBox(
                                width: 52,
                                height: 52,
                                child: Center(
                                  child: Icon(
                                    TablerIcons.check,
                                    size: 24,
                                    color: ink,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomBarItem extends StatelessWidget {
  const _BottomBarItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final enabled = onTap != null;
    final color = enabled ? ink : ink.withValues(alpha: 0.32);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: color,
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
            child: Container(
              padding: selected ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: selected
                    ? Border.all(color: const Color(0xFF2563EB), width: 2.2)
                    : null,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: page.backgroundColor,
                  borderRadius: BorderRadius.circular(selected ? 10 : 12),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: 0.08),
                    width: 1,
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
                  borderRadius: BorderRadius.circular(selected ? 9 : 11),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      DesignPreview(
                        width: width,
                        height: height,
                        backgroundColor: page.backgroundColor,
                        backgroundGradientEnd: page.backgroundGradientEnd,
                        backgroundImagePath: page.backgroundImagePath,
                        elements: page.elements,
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Material(
                          color: Colors.white.withValues(alpha: 0.9),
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
                              TablerIcons.dots,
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
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(
                TablerIcons.rectangleVertical,
                size: 15,
                color: selected
                    ? const Color(0xFF2563EB)
                    : Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 5),
              Text(
                '$number',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? const Color(0xFF2563EB)
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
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
                color: Theme.of(context).brightness == Brightness.dark
                    ? const Color(0xFF262830)
                    : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  TablerIcons.plus,
                  size: 32,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
        ],
      ),
    );
  }
}
