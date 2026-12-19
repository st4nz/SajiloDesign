import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onUseTemplate,
    required this.onCreate,
    required this.onCreatePreset,
    required this.onOpenTemplates,
  });

  final ValueChanged<TemplateItem> onUseTemplate;
  final VoidCallback onCreate;
  final ValueChanged<CanvasPreset> onCreatePreset;
  final VoidCallback onOpenTemplates;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
          children: [
            // Brand wordmark header.
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('Sajilo', style: theme.textTheme.headlineMedium),
                Text(
                  'Design',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 4),
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(top: 10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Liquid glass search bar jumping straight to Templates.
            GestureDetector(
              onTap: onOpenTemplates,
              child: GlassSurface(
                borderRadius: 18,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 19,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Search News & Sports templates',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Crisp modern Start creating hero banner.
            _HeroCard(
              title: 'Start creating',
              subtitle: 'Blank canvas or ready layout',
              onTap: onCreate,
            ),
            const SizedBox(height: 24),

            // Visual quick-create canvas size cards (one tap opens canvas).
            Text('Quick sizes', style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: canvasPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, i) => _QuickSizeChip(
                  preset: canvasPresets[i],
                  index: i,
                  onTap: () => onCreatePreset(canvasPresets[i]),
                ),
              ),
            ),
            const SizedBox(height: 26),

            // Categories row.
            _SectionHeader(title: 'Categories', action: '${templateCategories.length}'),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var i = 0; i < templateCategories.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(
                    child: _CategoryTile(
                      label: templateCategories[i],
                      icon: templateCategories[i] == 'News'
                          ? PhosphorIconsRegular.article
                          : PhosphorIconsRegular.squaresFour,
                      tint: templateCategories[i] == 'News'
                          ? const Color(0xFFD62828)
                          : const Color(0xFF1D4ED8),
                      onTap: onOpenTemplates,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 26),

            // Templates showcase grid.
            _SectionHeader(title: 'Templates', action: '${templates.length}'),
            const SizedBox(height: 12),
            if (templates.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(
                  'No templates yet.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: templates.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 16,
                  childAspectRatio: .68,
                ),
                itemBuilder: (context, index) => _TemplateCard(
                  template: templates[index],
                  onTap: () => onUseTemplate(templates[index]),
                ),
              ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.action});
  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            action,
            style: theme.textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.colorScheme.primary, theme.colorScheme.tertiary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: .22),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: Colors.white.withValues(alpha: .85),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(PhosphorIconsBold.plus, size: 14, color: theme.colorScheme.primary),
                        const SizedBox(width: 6),
                        Text(
                          'New design',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Mini artboard stack graphic (clean, modern, zero AI sparkle).
            SizedBox(
              width: 68,
              height: 78,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: -0.14,
                    child: Container(
                      width: 50,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Transform.rotate(
                    angle: 0.08,
                    child: Container(
                      width: 50,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .94),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 22,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: .16),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 5,
                            width: 28,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 4,
                            width: 20,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickSizeChip extends StatelessWidget {
  const _QuickSizeChip({
    required this.preset,
    required this.index,
    required this.onTap,
  });

  final CanvasPreset preset;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = switch (index) {
      0 => (const Color(0xFFD62828), const Color(0xFFFDF2F2), '1:1', 'Post'),
      1 => (const Color(0xFFDB2777), const Color(0xFFFDF2F8), '9:16', 'Story'),
      2 => (const Color(0xFFD97706), const Color(0xFFFFFBEB), 'A4', 'Poster'),
      3 => (const Color(0xFF2563EB), const Color(0xFFEFF6FF), '16:9', 'Slides'),
      _ => (const Color(0xFF0D9488), const Color(0xFFF0FDFA), '16:9', 'Thumb'),
    };
    final accent = meta.$1;
    final bg = meta.$2;
    final ratioLabel = meta.$3;
    final shortName = meta.$4;

    final aspect = preset.width / preset.height;
    final frameW = aspect >= 1 ? 26.0 : 26.0 * aspect;
    final frameH = aspect >= 1 ? 26.0 / aspect : 26.0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 126,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: theme.colorScheme.outlineVariant),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  alignment: Alignment.center,
                  child: Container(
                    width: frameW,
                    height: frameH,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: accent, width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        ratioLabel,
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              shortName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(fontSize: 13),
            ),
            Text(
              preset.sizeLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.tint,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: GlassSurface(
        borderRadius: 18,
        tint: tint.withValues(alpha: .10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template, required this.onTap});
  final TemplateItem template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .07),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: TemplatePreview(
                template: template,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            template.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 1),
          Text(
            '${template.category} · ${template.sizeLabel}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
