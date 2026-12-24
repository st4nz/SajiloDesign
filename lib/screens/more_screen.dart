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
import '../widgets/update_prompt.dart';

/// Minimalist, card-free More hub for local assets, Trash, support, and info.
/// Every item pushes a dedicated full page except About, which stays a popup
/// with a manual "Check for updates" action.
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
  final Future<bool> Function() onEmptyTrash;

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

  Future<void> _push(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      await _loadUploads();
      setState(() {});
    }
  }

  void _showAboutSheet() {
    var checking = false;
    GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModal) {
          final theme = Theme.of(context);
          final ink = theme.colorScheme.onSurface;
          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'About SajiloDesign',
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      if (_versionLabel.isNotEmpty)
                        Text(
                          _versionLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'SajiloDesign is an open-source, offline-first design app built with Flutter.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: ink,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Licensed under GPL-3.0. Source code lives at github.com/st4nz/SajiloDesign.',
                    style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
                  ),
                  const SizedBox(height: 18),
                  Divider(height: 1, color: theme.colorScheme.outlineVariant),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: checking
                          ? null
                          : () async {
                              setModal(() => checking = true);
                              await UpdatePrompt.checkAndShow(
                                this.context,
                                manual: true,
                              );
                              if (context.mounted) {
                                setModal(() => checking = false);
                              }
                            },
                      style: TextButton.styleFrom(
                        foregroundColor: ink,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(
                          vertical: 12,
                          horizontal: 4,
                        ),
                      ),
                      icon: checking
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: ink,
                              ),
                            )
                          : Icon(
                              Icons.system_update_outlined,
                              size: 20,
                              color: ink,
                            ),
                      label: Text(
                        checking
                            ? 'Checking for updates…'
                            : 'Check for updates',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w500,
                        ),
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

          const _SectionLabel('Assets'),
          _MenuRow(
            icon: PhosphorIconsRegular.textAa,
            label: 'My fonts',
            trailingText: customFontsCount > 0 ? '$customFontsCount' : null,
            onTap: () => _push(const _FontsPage()),
          ),
          _rowDivider(theme),
          _MenuRow(
            icon: PhosphorIconsRegular.cloudArrowUp,
            label: 'My uploads',
            trailingText: uploadsCount > 0 ? '$uploadsCount' : null,
            onTap: () => _push(const _UploadsPage()),
          ),
          const SizedBox(height: 28),

          const _SectionLabel('Designs'),
          _MenuRow(
            icon: PhosphorIconsRegular.trash,
            label: 'Trash',
            trailingText: trashCount > 0 ? '$trashCount' : null,
            onTap: () => _push(
              _TrashPage(
                initialItems: widget.trash,
                onRestore: widget.onRestoreDraft,
                onDeleteForever: widget.onDeleteForever,
                onEmptyTrash: widget.onEmptyTrash,
              ),
            ),
          ),
          const SizedBox(height: 28),

          const _SectionLabel('Support & info'),
          _MenuRow(
            icon: Icons.help_outline_rounded,
            label: 'Help & feedback',
            onTap: () => _push(
              const _InfoPage(
                title: 'Help & feedback',
                paragraphs: [
                  'Tap any template or size on Home to start designing. Double-tap text on the canvas to edit it inline.',
                  'To restore a deleted design, open More → Trash and tap the restore icon.',
                  'Report bugs or suggest features at github.com/st4nz/SajiloDesign/issues.',
                ],
              ),
            ),
          ),
          _rowDivider(theme),
          _MenuRow(
            icon: Icons.shield_outlined,
            label: 'Privacy policy',
            onTap: () => _push(
              const _InfoPage(
                title: 'Privacy policy',
                paragraphs: [
                  'SajiloDesign is local-first. Your designs, imported fonts, and saved photos stay on this phone with no accounts, analytics, ads, or cloud sync.',
                  'Only two optional network requests exist: checking GitHub Releases for app updates, and searching Wikimedia Commons or Openverse inside Elements (selected photos are saved locally).',
                ],
              ),
            ),
          ),
          _rowDivider(theme),
          _MenuRow(
            icon: Icons.info_outline_rounded,
            label: 'About',
            trailingText: _versionLabel.isEmpty ? null : _versionLabel,
            onTap: _showAboutSheet,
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

PreferredSizeWidget _pageAppBar(
  BuildContext context, {
  required String title,
  List<Widget>? actions,
}) {
  final theme = Theme.of(context);
  return AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    leading: IconButton(
      tooltip: 'Back',
      onPressed: () => Navigator.of(context).pop(),
      icon: Icon(
        PhosphorIconsRegular.caretLeft,
        color: theme.colorScheme.onSurface,
      ),
    ),
    title: Text(title, style: theme.textTheme.titleLarge),
    actions: actions,
    bottom: PreferredSize(
      preferredSize: const Size.fromHeight(1),
      child: Divider(height: 1, color: theme.colorScheme.outlineVariant),
    ),
  );
}

class _FontsPage extends StatefulWidget {
  const _FontsPage();

  @override
  State<_FontsPage> createState() => _FontsPageState();
}

class _FontsPageState extends State<_FontsPage> {
  @override
  void initState() {
    super.initState();
    FontStore.loadAll().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _importFont() async {
    try {
      final imported = await FontStore.importFromPicker();
      if (imported == null || !mounted) return;
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not import font: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final customFonts = FontStore.fonts;
    final bundled = editorFonts.where((f) => f.family != null).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _pageAppBar(
        context,
        title: 'My fonts',
        actions: [
          TextButton.icon(
            onPressed: _importFont,
            style: TextButton.styleFrom(
              foregroundColor: theme.colorScheme.onSurface,
            ),
            icon: const Icon(PhosphorIconsRegular.uploadSimple, size: 17),
            label: const Text('Import'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text(
            'Import custom .ttf or .otf fonts (like Preeti) from this phone.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          if (customFonts.isNotEmpty) ...[
            const _SectionLabel('Imported'),
            for (var i = 0; i < customFonts.length; i++) ...[
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  customFonts[i].label,
                  style: TextStyle(fontFamily: customFonts[i].family),
                ),
                subtitle: Text(
                  'नमस्ते · SajiloDesign',
                  style: TextStyle(
                    fontFamily: customFonts[i].family,
                    fontSize: 16,
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Remove font',
                  icon: Icon(
                    PhosphorIconsRegular.trash,
                    size: 19,
                    color: theme.colorScheme.onSurface,
                  ),
                  onPressed: () async {
                    await FontStore.remove(customFonts[i]);
                    if (mounted) setState(() {});
                  },
                ),
              ),
              if (i < customFonts.length - 1)
                Divider(height: 1, color: theme.colorScheme.outlineVariant),
            ],
            const SizedBox(height: 24),
          ],
          const _SectionLabel('Included Devanagari fonts'),
          for (var i = 0; i < bundled.length; i++) ...[
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                bundled[i].label,
                style: TextStyle(
                  fontFamily: bundled[i].family,
                  fontVariations: bundled[i].variableWeight
                      ? const [FontVariation('wght', 500)]
                      : null,
                ),
              ),
              subtitle: Text(
                'नमस्ते · SajiloDesign',
                style: TextStyle(
                  fontFamily: bundled[i].family,
                  fontSize: 16,
                  fontVariations: bundled[i].variableWeight
                      ? const [FontVariation('wght', 400)]
                      : null,
                ),
              ),
            ),
            if (i < bundled.length - 1)
              Divider(height: 1, color: theme.colorScheme.outlineVariant),
          ],
        ],
      ),
    );
  }
}

class _UploadsPage extends StatefulWidget {
  const _UploadsPage();

  @override
  State<_UploadsPage> createState() => _UploadsPageState();
}

class _UploadsPageState extends State<_UploadsPage> {
  List<File> _uploads = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/uploads');
      if (!await dir.exists()) {
        if (mounted) setState(() => _uploads = const []);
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
      // Best-effort outside real devices.
    }
  }

  Future<void> _clearAll() async {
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
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _pageAppBar(
        context,
        title: 'My uploads',
        actions: [
          if (_uploads.isNotEmpty)
            TextButton(
              onPressed: _clearAll,
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: const Text('Clear all'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _uploads.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsRegular.cloudArrowUp,
                      size: 36,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text('No uploads yet', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Photos you add in the editor show up here.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          : GridView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _uploads.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
    );
  }
}

class _TrashPage extends StatefulWidget {
  const _TrashPage({
    required this.initialItems,
    required this.onRestore,
    required this.onDeleteForever,
    required this.onEmptyTrash,
  });

  final List<Draft> initialItems;
  final ValueChanged<Draft> onRestore;
  final ValueChanged<Draft> onDeleteForever;
  final Future<bool> Function() onEmptyTrash;

  @override
  State<_TrashPage> createState() => _TrashPageState();
}

class _TrashPageState extends State<_TrashPage> {
  late List<Draft> _items = [...widget.initialItems];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _pageAppBar(
        context,
        title: 'Trash',
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: () async {
                final emptied = await widget.onEmptyTrash();
                if (emptied && mounted) {
                  setState(() => _items = const []);
                }
              },
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: const Text('Empty'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: _items.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsRegular.trash,
                      size: 36,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 12),
                    Text('Trash is empty', style: theme.textTheme.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Deleted designs appear here so you can restore them.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              itemCount: _items.length,
              separatorBuilder: (_, _) =>
                  Divider(height: 1, color: theme.colorScheme.outlineVariant),
              itemBuilder: (context, i) {
                final draft = _items[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 58,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: .08),
                          ),
                        ),
                        child: DraftPreview(
                          draft: draft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              draft.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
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
                          widget.onRestore(draft);
                          setState(() {
                            _items = _items
                                .where((d) => d.id != draft.id)
                                .toList();
                          });
                        },
                        icon: Icon(
                          Icons.restore_rounded,
                          size: 21,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Delete permanently',
                        onPressed: () {
                          widget.onDeleteForever(draft);
                          setState(() {
                            _items = _items
                                .where((d) => d.id != draft.id)
                                .toList();
                          });
                        },
                        icon: Icon(
                          PhosphorIconsRegular.trash,
                          size: 20,
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }
}

class _InfoPage extends StatelessWidget {
  const _InfoPage({required this.title, required this.paragraphs});

  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _pageAppBar(context, title: title),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          for (var i = 0; i < paragraphs.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            Text(
              paragraphs[i],
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface,
                height: 1.55,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
