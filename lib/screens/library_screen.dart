import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, required this.onShowTemplates});

  final VoidCallback onShowTemplates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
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
          GlassGroupedSection(
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              _tile(
                PhosphorIconsRegular.cloudArrowUp,
                'My uploads',
                'Images saved from the editor',
                theme.colorScheme.primary,
                () {},
              ),
              _tile(
                PhosphorIconsRegular.layout,
                'Templates',
                '${templates.length} included templates',
                const Color(0xFF1D4ED8),
                onShowTemplates,
              ),
              _tile(
                PhosphorIconsRegular.wall,
                'Backgrounds',
                'Solid colors & gradients',
                const Color(0xFF0F766E),
                () {},
              ),
              _tile(
                PhosphorIconsRegular.smiley,
                'Stickers & shapes',
                'Shapes, badges & emoji',
                const Color(0xFFBE185D),
                () {},
              ),
              _tile(
                PhosphorIconsRegular.textAa,
                'Fonts',
                '${editorFonts.length - 1} Devanagari fonts + .ttf import',
                const Color(0xFFB45309),
                () {},
              ),
            ],
          ),
        ],
      ),
    );
  }

  GlassListTile _tile(
    IconData icon,
    String title,
    String subtitle,
    Color color,
    VoidCallback onTap,
  ) {
    return GlassListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: GlassListTile.chevron,
      onTap: onTap,
    );
  }
}
