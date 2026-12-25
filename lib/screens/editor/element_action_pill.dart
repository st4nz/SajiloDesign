import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../widgets/glass_surface.dart';

/// Small floating pill shown on a selected canvas element with the basic
/// actions (duplicate, delete, more), Canva-style.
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
    return AdaptiveGlass(
      shape: const LiquidRoundedSuperellipse(borderRadius: 22),
      settings: appGlassSettings.copyWith(
        glassColor: const Color(0xAAFFFFFF),
      ),
      useOwnLayer: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onDuplicate,
              icon: const Icon(LucideIcons.copy),
              tooltip: 'Duplicate',
              iconSize: 20,
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(LucideIcons.trash2),
              tooltip: 'Delete',
              iconSize: 20,
            ),
            IconButton(
              onPressed: onMore,
              icon: const Icon(LucideIcons.ellipsis),
              tooltip: 'More actions',
              iconSize: 20,
            ),
          ],
        ),
      ),
    );
  }
}
