import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../icons/phosphor_icons.dart';
import 'glass_surface.dart';

/// Floating Liquid Glass bottom bar: Home · Templates · Create (+) · Library · Drafts.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    required this.onCreate,
  });

  /// Index among the four tabs (0=Home, 1=Templates, 2=Library, 3=Drafts).
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottomInset > 0 ? bottomInset : 14),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .10),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: AdaptiveGlass(
          shape: const LiquidRoundedSuperellipse(borderRadius: 32),
          settings: appGlassSettings.copyWith(
            glassColor: const Color(0x99FFFFFF),
            blur: 16,
          ),
          useOwnLayer: true,
          child: SizedBox(
            height: 68,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  _tab(context, 0, PhosphorIconsRegular.house, PhosphorIconsBold.house, 'Home'),
                  _tab(context, 1, PhosphorIconsRegular.squaresFour, PhosphorIconsBold.squaresFour, 'Templates'),
                  _createButton(context),
                  _tab(context, 2, PhosphorIconsRegular.images, PhosphorIconsBold.images, 'Library'),
                  _tab(context, 3, PhosphorIconsRegular.folder, PhosphorIconsBold.folder, 'Drafts'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(
    BuildContext context,
    int index,
    IconData icon,
    IconData selectedIcon,
    String label,
  ) {
    final theme = Theme.of(context);
    final selected = selectedIndex == index;
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurface.withValues(alpha: .62);
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: () => onSelect(index),
          radius: 30,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                decoration: BoxDecoration(
                  color: selected
                      ? theme.colorScheme.primary.withValues(alpha: .12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Icon(selected ? selectedIcon : icon, size: 22, color: color),
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  height: 1.1,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _createButton(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Semantics(
        button: true,
        label: 'Create a design',
        child: InkResponse(
          onTap: onCreate,
          radius: 30,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: .94),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: .32),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  PhosphorIconsBold.plus,
                  size: 21,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Create',
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 10,
                  height: 1.1,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
