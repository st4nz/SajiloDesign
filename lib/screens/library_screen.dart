import 'dart:io';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/editor_element.dart';
import '../services/font_store.dart';
import '../widgets/element_image.dart';
import '../widgets/template_preview.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.onShowTemplates,
    required this.onUseTemplate,
  });

  final VoidCallback onShowTemplates;
  final ValueChanged<TemplateItem> onUseTemplate;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  List<File> _uploads = const [];

  @override
  void initState() {
    super.initState();
    _loadUploads();
  }

  Future<void> _loadUploads() async {
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/uploads');
      if (!await dir.exists()) return;
      final files = dir.listSync().whereType<File>().toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      if (!mounted) return;
      setState(() => _uploads = files);
    } catch (_) {
      // Best-effort outside real devices (e.g., web or widget tests).
    }
  }

  Future<void> _showUploadsSheet() async {
    await _loadUploads();
    if (!mounted) return;
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('My uploads', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (_uploads.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      'Photos you add in the editor show up here.',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 320),
                  child: GridView.builder(
                    shrinkWrap: true,
                    itemCount: _uploads.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                        ),
                    itemBuilder: (context, i) => ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: ElementImage(
                        path: _uploads[i].path,
                        fit: BoxFit.cover,
                        checkFileExists: true,
                        cacheWidth: 300,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showBackgroundsSheet() async {
    const swatches = <Color>[
      Color(0xFFFFFFFF),
      Color(0xFF111214),
      Color(0xFFC40D1E),
      Color(0xFFD62828),
      Color(0xFFF6C644),
      Color(0xFF1D4ED8),
      Color(0xFF0F766E),
      Color(0xFFE7B67B),
      Color(0xFFFDF2F2),
      Color(0xFF1E293B),
    ];
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Backgrounds',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Pick any color or fade scrim inside the editor.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final color in swatches)
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: .10),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showShapesSheet() async {
    const emojis = ['😀', '🔥', '✨', '❤️', '⭐', '🎉', '📸', '🚀'];
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Stickers & shapes',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final shape in ShapeType.values)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        shape.name,
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final emoji in emojis)
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 22)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showFontsSheet() async {
    await FontStore.loadAll();
    if (!mounted) return;
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModal) {
          final customFonts = FontStore.fonts;
          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.72,
              ),
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Fonts',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () async {
                          try {
                            final imported = await FontStore.importFromPicker();
                            if (imported == null || !context.mounted) return;
                            setModal(() {});
                            if (mounted) setState(() {});
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Could not import font: $e'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(
                          PhosphorIconsRegular.uploadSimple,
                          size: 16,
                        ),
                        label: const Text('Import .ttf'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Have a custom font like Preeti? Import its .ttf or .otf file from your phone.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  if (customFonts.isNotEmpty) ...[
                    for (final font in customFonts)
                      GlassListTile(
                        title: Text(
                          font.label,
                          style: TextStyle(fontFamily: font.family),
                        ),
                        subtitle: Text(
                          'नमस्ते · SajiloDesign',
                          style: TextStyle(
                            fontFamily: font.family,
                            fontSize: 16,
                          ),
                        ),
                        trailing: IconButton(
                          icon: const Icon(
                            PhosphorIconsRegular.trash,
                            size: 18,
                          ),
                          onPressed: () async {
                            await FontStore.remove(font);
                            if (!context.mounted) return;
                            setModal(() {});
                            if (mounted) setState(() {});
                          },
                        ),
                      ),
                    const Divider(),
                  ],
                  for (final font in editorFonts.where((f) => f.family != null))
                    GlassListTile(
                      title: Text(
                        font.label,
                        style: TextStyle(
                          fontFamily: font.family,
                          fontVariations: font.variableWeight
                              ? const [FontVariation('wght', 500)]
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        'नमस्ते · SajiloDesign',
                        style: TextStyle(
                          fontFamily: font.family,
                          fontSize: 16,
                          fontVariations: font.variableWeight
                              ? const [FontVariation('wght', 400)]
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bundledFonts = editorFonts.where((f) => f.family != null).toList();
    final importedCount = FontStore.fonts.length;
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
            margin: EdgeInsets.zero,
            surfaceStyle: GlassSurfaceStyle.solid,
            children: [
              _tile(
                PhosphorIconsRegular.cloudArrowUp,
                'My uploads',
                _uploads.isEmpty
                    ? 'Images saved from the editor'
                    : '${_uploads.length} saved images',
                const Color(0xFF15803D),
                _showUploadsSheet,
              ),
              _tile(
                PhosphorIconsRegular.layout,
                'Templates',
                '${templates.length} included templates',
                const Color(0xFF1D4ED8),
                widget.onShowTemplates,
              ),
              _tile(
                PhosphorIconsRegular.wall,
                'Backgrounds',
                'Solid colors & gradients',
                const Color(0xFF0F766E),
                _showBackgroundsSheet,
              ),
              _tile(
                PhosphorIconsRegular.smiley,
                'Stickers & shapes',
                '${ShapeType.values.length} shapes & 8 emoji',
                const Color(0xFFBE185D),
                _showShapesSheet,
              ),
              _tile(
                PhosphorIconsRegular.textAa,
                'Fonts',
                importedCount > 0
                    ? '${bundledFonts.length} Devanagari + $importedCount imported'
                    : '${bundledFonts.length} Devanagari fonts + .ttf import',
                const Color(0xFFB45309),
                _showFontsSheet,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Bundled templates',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              GestureDetector(
                onTap: widget.onShowTemplates,
                child: Text(
                  'See all',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: templates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => GestureDetector(
                onTap: () => widget.onUseTemplate(templates[i]),
                child: SizedBox(
                  width: 112,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .07),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: TemplatePreview(
                            template: templates[i],
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        templates[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Devanagari fonts',
                  style: theme.textTheme.titleMedium,
                ),
              ),
              GestureDetector(
                onTap: _showFontsSheet,
                child: Text(
                  'Import .ttf',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: bundledFonts.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final font = bundledFonts[i];
                return GestureDetector(
                  onTap: _showFontsSheet,
                  child: Container(
                    width: 110,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'अ क',
                          style: TextStyle(
                            fontFamily: font.family,
                            fontSize: 22,
                            fontVariations: font.variableWeight
                                ? const [FontVariation('wght', 600)]
                                : null,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          font.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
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
