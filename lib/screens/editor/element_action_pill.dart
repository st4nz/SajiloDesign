import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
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
              icon: const Icon(LucideIcons.copy),
              color: const Color(0xFF111214),
              tooltip: 'Duplicate',
              iconSize: 19,
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(LucideIcons.trash2),
              color: const Color(0xFF111214),
              tooltip: 'Delete',
              iconSize: 19,
            ),
            IconButton(
              onPressed: onMore,
              icon: const Icon(LucideIcons.ellipsis),
              color: const Color(0xFF111214),
              tooltip: 'More actions',
              iconSize: 19,
            ),
          ],
        ),
      ),
    );
  }
}
