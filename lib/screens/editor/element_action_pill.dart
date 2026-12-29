import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

/// Small floating pill shown on a selected canvas element with the basic
/// actions (duplicate, delete, more), matching `_SelectionBar`.
class ElementActionPill extends StatelessWidget {
  const ElementActionPill({
    super.key,
    required this.onDuplicate,
    required this.onDelete,
    required this.onMore,
  });

  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = scheme.onSurface;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1C1E24) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: isDark ? Border.all(color: const Color(0xFF2C2F38)) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onDuplicate,
              icon: const Icon(TablerIcons.copy),
              color: ink,
              tooltip: 'Duplicate',
              iconSize: 19,
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(TablerIcons.trash),
              color: ink,
              tooltip: 'Delete',
              iconSize: 19,
            ),
            IconButton(
              onPressed: onMore,
              icon: const Icon(TablerIcons.dots),
              color: ink,
              tooltip: 'More actions',
              iconSize: 19,
            ),
          ],
        ),
      ),
    );
  }
}
