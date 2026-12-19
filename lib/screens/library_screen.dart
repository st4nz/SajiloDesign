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
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 120),
          children: [
            Text('Library', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Everything you save and bundle.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            _LibraryCard(
              icon: Icons.cloud_upload_outlined,
              title: 'My uploads',
              subtitle: 'Images added from the editor',
              color: theme.colorScheme.primary,
              onTap: () {},
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: Icons.dashboard_customize_outlined,
              title: 'Templates',
              subtitle: '${templates.length} included templates',
              color: theme.colorScheme.tertiary,
              onTap: onShowTemplates,
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: Icons.wallpaper_outlined,
              title: 'Backgrounds',
              subtitle: 'Arrives with the editor',
              color: const Color(0xFF43AA8B),
              onTap: () {},
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: Icons.emoji_emotions_outlined,
              title: 'Stickers & shapes',
              subtitle: 'Arrives with the editor',
              color: const Color(0xFFEF476F),
              onTap: () {},
            ),
            const SizedBox(height: 10),
            _LibraryCard(
              icon: Icons.font_download_outlined,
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? .3 : .04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 24),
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
