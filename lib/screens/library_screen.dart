import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../widgets/glass_surface.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, required this.onShowTemplates});

  final VoidCallback onShowTemplates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = <_LibraryItem>[
      _LibraryItem(
        icon: PhosphorIconsRegular.cloudArrowUp,
        title: 'My uploads',
        subtitle: 'Images saved from the editor',
        color: theme.colorScheme.primary,
        onTap: () {},
      ),
      _LibraryItem(
        icon: PhosphorIconsRegular.layout,
        title: 'Templates',
        subtitle: '${templates.length} included templates',
        color: const Color(0xFF1D4ED8),
        onTap: onShowTemplates,
      ),
      _LibraryItem(
        icon: PhosphorIconsRegular.wall,
        title: 'Backgrounds',
        subtitle: 'Solid colors & gradients',
        color: const Color(0xFF0F766E),
        onTap: () {},
      ),
      _LibraryItem(
        icon: PhosphorIconsRegular.smiley,
        title: 'Stickers & shapes',
        subtitle: 'Shapes, badges & emoji',
        color: const Color(0xFFBE185D),
        onTap: () {},
      ),
      _LibraryItem(
        icon: PhosphorIconsRegular.textAa,
        title: 'Fonts',
        subtitle: '${editorFonts.length - 1} Devanagari fonts + .ttf import',
        color: const Color(0xFFB45309),
        onTap: () {},
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
            children: [
              Text('Library', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 2),
              Text(
                'Assets stored locally on this phone.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              GlassSurface(
                borderRadius: 22,
                child: Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      _LibraryRow(item: items[i]),
                      if (i < items.length - 1)
                        Divider(
                          height: 1,
                          indent: 72,
                          endIndent: 16,
                          color: Colors.black.withValues(alpha: .06),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryItem {
  const _LibraryItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;
}

class _LibraryRow extends StatelessWidget {
  const _LibraryRow({required this.item});
  final _LibraryItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: item.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, color: item.color, size: 21),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 1),
                  Text(item.subtitle, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            Icon(
              PhosphorIconsRegular.caretRight,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
