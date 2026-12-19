import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';

/// Bottom menu bar: Home · Templates · Create (+) · Library · Drafts.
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
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 76,
          child: Row(
            children: [
              _tab(
                context,
                0,
                PhosphorIconsRegular.house,
                PhosphorIconsBold.house,
                'Home',
              ),
              _tab(
                context,
                1,
                PhosphorIconsRegular.squaresFour,
                PhosphorIconsRegular.squaresFour,
                'Templates',
              ),
              _createButton(context),
              _tab(
                context,
                2,
                PhosphorIconsRegular.images,
                PhosphorIconsBold.images,
                'Library',
              ),
              _tab(
                context,
                3,
                PhosphorIconsRegular.folder,
                PhosphorIconsBold.folder,
                'Drafts',
              ),
            ],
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
        : theme.colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: () => onSelect(index),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? selectedIcon : icon, size: 24, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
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
        child: InkWell(
          onTap: onCreate,
          customBorder: const CircleBorder(),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: theme.colorScheme.primary,
                  boxShadow: [
                    BoxShadow(
                      color: theme.colorScheme.primary.withValues(alpha: .35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  PhosphorIconsBold.plus,
                  size: 30,
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Create',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
