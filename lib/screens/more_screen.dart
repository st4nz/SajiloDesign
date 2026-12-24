import 'dart:io';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../services/font_store.dart';
import '../services/template_suggestions.dart';
import '../widgets/element_image.dart';
import '../widgets/template_preview.dart';

/// Minimalist, card-free More hub for local assets, Trash, support, and info.
class MoreScreen extends StatefulWidget {
  const MoreScreen({
    super.key,
    required this.trash,
    required this.onRestoreDraft,
    required this.onDeleteForever,
    required this.onEmptyTrash,
  });

  final List<Draft> trash;
  final ValueChanged<Draft> onRestoreDraft;
  final ValueChanged<Draft> onDeleteForever;
  final VoidCallback onEmptyTrash;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  List<File> _uploads = const [];
  String _versionLabel = '';

  @override
  void initState() {
    super.initState();
    _loadUploads();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _versionLabel = 'v${info.version}');
    } catch (_) {
      // Best-effort outside real devices (e.g., widget tests).
    }
  }

  Future<void> _loadUploads() async {
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/uploads');
      if (!await dir.exists()) {
        if (mounted && _uploads.isNotEmpty) {
          setState(() => _uploads = const []);
        }
        return;
      }
      final files = <(File, DateTime)>[];
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        files.add((entity, await entity.lastModified()));
      }
      files.sort((a, b) => b.$2.compareTo(a.$2));
      if (!mounted) return;
      setState(() => _uploads = [for (final (file, _) in files) file]);
    } catch (_) {
      // Best-effort outside real devices (e.g., web or widget tests).
    }
  }

  Future<void> _clearUploads() async {
    final confirmed = await GlassDialog.show<bool>(
      context: context,
      title: 'Clear uploads?',
      message: 'Every saved upload is deleted from this phone. This cannot be undone.',
      actions: [
        GlassDialogAction(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: 'Delete',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (confirmed != true) return;
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/uploads');
      if (await dir.exists()) {
        await for (final entity in dir.list()) {
          if (entity is File) await entity.delete();
        }
      }
    } catch (_) {
      // Best-effort outside real devices.
    }
    await _loadUploads();
  }

  Future<void> _showUploadsSheet() async {
    await _loadUploads();
    if (!mounted) return;
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModal) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'My uploads',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    if (_uploads.isNotEmpty)
                      TextButton(
                        onPressed: () async {
                          await _clearUploads();
                          if (context.mounted) setModal(() {});
                        },
                        child: const Text('Clear all'),
                      ),
                  ],
                ),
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
                    constraints: const BoxConstraints(maxHeight: 340),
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
                          cacheWidth: 300,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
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
                          'My fonts',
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
                    'Import custom .ttf or .otf fonts (like Preeti) from this phone.',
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

  Future<void> _showTrashSheet() async {
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModal) {
          final items = widget.trash;
          final theme = Theme.of(context);
          return SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.72,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Trash',
                            style: theme.textTheme.titleLarge,
                          ),
                        ),
                        if (items.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              widget.onEmptyTrash();
                              Navigator.of(sheetCtx).pop();
                            },
                            child: Text(
                              'Empty trash',
                              style: TextStyle(color: theme.colorScheme.error),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Center(
                          child: Text(
                            'Deleted designs appear here so you can restore them.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    else
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: items.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: theme.colorScheme.outlineVariant,
                          ),
                          itemBuilder: (context, i) {
                            final draft = items[i];
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 54,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.black.withValues(
                                          alpha: .08,
                                        ),
                                      ),
                                    ),
                                    child: DraftPreview(
                                      draft: draft,
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          draft.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleSmall,
                                        ),
                                        Text(
                                          '${draft.sizeLabel} · ${TemplateSuggestions.relativeTime(draft.updatedAt)}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Restore',
                                    onPressed: () {
                                      widget.onRestoreDraft(draft);
                                      Navigator.of(sheetCtx).pop();
                                    },
                                    icon: Icon(
                                      Icons.restore_rounded,
                                      size: 20,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Delete permanently',
                                    onPressed: () {
                                      widget.onDeleteForever(draft);
                                      Navigator.of(sheetCtx).pop();
                                    },
                                    icon: Icon(
                                      PhosphorIconsRegular.trash,
                                      size: 19,
                                      color: theme.colorScheme.error,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showInfoSheet({
    required String title,
    required List<String> paragraphs,
  }) {
    GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) {
        final theme = Theme.of(context);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleLarge),
                const SizedBox(height: 12),
                for (var i = 0; i < paragraphs.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  Text(
                    paragraphs[i],
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trashCount = widget.trash.length;
    final customFontsCount = FontStore.fonts.length;
    final uploadsCount = _uploads.length;

    return SafeArea(
      bottom: false,
      child: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
        children: [
          Text('More', style: theme.textTheme.headlineMedium),
          const SizedBox(height: 28),

          _SectionLabel('Assets'),
          _MenuRow(
            icon: PhosphorIconsRegular.textAa,
            label: 'My fonts',
            trailingText: customFontsCount > 0 ? '$customFontsCount' : null,
            onTap: _showFontsSheet,
          ),
          _rowDivider(theme),
          _MenuRow(
            icon: PhosphorIconsRegular.cloudArrowUp,
            label: 'My uploads',
            trailingText: uploadsCount > 0 ? '$uploadsCount' : null,
            onTap: _showUploadsSheet,
          ),
          const SizedBox(height: 28),

          _SectionLabel('Designs'),
          _MenuRow(
            icon: PhosphorIconsRegular.trash,
            label: 'Trash',
            trailingText: trashCount > 0 ? '$trashCount' : null,
            onTap: _showTrashSheet,
          ),
          const SizedBox(height: 28),

          _SectionLabel('Support & info'),
          _MenuRow(
            icon: Icons.help_outline_rounded,
            label: 'Help & feedback',
            onTap: () => _showInfoSheet(
              title: 'Help & feedback',
              paragraphs: const [
                'Tap any template or size on Home to start designing. Double-tap text on the canvas to edit it inline.',
                'Report bugs or suggest features at github.com/st4nz/SajiloDesign/issues.',
              ],
            ),
          ),
          _rowDivider(theme),
          _MenuRow(
            icon: Icons.shield_outlined,
            label: 'Privacy policy',
            onTap: () => _showInfoSheet(
              title: 'Privacy policy',
              paragraphs: const [
                'SajiloDesign is local-first. Your designs, imported fonts, and saved photos stay on this phone with no accounts, analytics, ads, or cloud sync.',
                'Only two optional network requests exist: checking GitHub Releases for app updates, and searching Wikimedia Commons or Openverse inside Elements (selected photos are saved locally).',
              ],
            ),
          ),
          _rowDivider(theme),
          _MenuRow(
            icon: Icons.info_outline_rounded,
            label: 'About',
            trailingText: _versionLabel.isEmpty ? null : _versionLabel,
            onTap: () => _showInfoSheet(
              title: 'About SajiloDesign',
              paragraphs: [
                'SajiloDesign ${_versionLabel.isEmpty ? '' : '$_versionLabel '}is an open-source, offline-first design app built with Flutter.',
                'Licensed under GPL-3.0. Source code lives at github.com/st4nz/SajiloDesign.',
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _rowDivider(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(left: 42),
      child: Divider(
        height: 1,
        thickness: 0.8,
        color: theme.colorScheme.outlineVariant,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 1.0,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.trailingText,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? trailingText;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 2),
        child: Row(
          children: [
            Icon(icon, size: 22, color: ink),
            const SizedBox(width: 18),
            Expanded(
              child: Text(
                label,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Icon(PhosphorIconsRegular.caretRight, size: 15, color: ink),
          ],
        ),
      ),
    );
  }
}
