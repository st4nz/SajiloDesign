import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, required this.onShowTemplates});

  final VoidCallback onShowTemplates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Text('Library', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Everything you save and bundle.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            _LibraryCard(
              icon: PhosphorIconsRegular.cloudArrowUp,
              title: 'My uploads',
              subtitle: 'Images added from the editor',
              color: theme.colorScheme.primary,
              onTap: () {},
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: PhosphorIconsRegular.layout,
              title: 'Templates',
              subtitle: '${templates.length} included templates',
              color: theme.colorScheme.tertiary,
              onTap: onShowTemplates,
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: PhosphorIconsRegular.wall,
              title: 'Backgrounds',
              subtitle: 'Arrives with the editor',
              color: const Color(0xFF43AA8B),
              onTap: () {},
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: PhosphorIconsRegular.smiley,
              title: 'Stickers & shapes',
              subtitle: 'Arrives with the editor',
              color: const Color(0xFFEF476F),
              onTap: () {},
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: PhosphorIconsRegular.textAa,
              title: 'Fonts',
              subtitle: 'Open-licensed fonts only',
              color: const Color(0xFF8A5A2B),
              onTap: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _LibraryCard extends StatelessWidget {
  const _LibraryCard({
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                ],
              ),
            ),
            Icon(PhosphorIconsRegular.caretRight, size: 16, color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
