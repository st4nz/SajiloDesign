import 'dart:io';
import 'dart:ui' show lerpDouble;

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
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';
import '../widgets/update_prompt.dart';

/// Minimalist, card-free More hub matching SajiloDesign's visual language:
/// soft backdrop, Poppins hierarchy, black icons/text, and hairline dividers.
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
  final _scrollCtrl = ScrollController();
  List<File> _uploads = const [];
  String _versionLabel = '';

  @override
  void initState() {
    super.initState();
    _loadUploads();
    _loadVersion();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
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
    var upToDate = false;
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
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text('Sajilo', style: theme.textTheme.headlineSmall),
                      Text(
                        'Design',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Container(
                        width: 5,
                        height: 5,
                        margin: const EdgeInsets.only(top: 7),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const Spacer(),
                      if (_versionLabel.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _versionLabel,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Open-source, offline-first design app built with Flutter. Your work stays on this phone.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: ink,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'GPL-3.0 · github.com/st4nz/SajiloDesign',
                    style: theme.textTheme.bodySmall,
                  ),
                  const SizedBox(height: 20),
                  Divider(
                    height: 1,
                    color: Colors.black.withValues(alpha: .08),
                  ),
                  const SizedBox(height: 4),
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: checking
                        ? null
                        : () async {
                            setModal(() {
                              checking = true;
                              upToDate = false;
                            });
                            final found = await UpdatePrompt.checkAndShow(
                              this.context,
                              manual: true,
                            );
                            if (context.mounted) {
                              setModal(() {
                                checking = false;
                                upToDate = !found;
                              });
                            }
                          },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                        horizontal: 2,
                      ),
                      child: Row(
                        children: [
                          if (checking)
                            SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: ink,
                              ),
                            )
                          else if (upToDate)
                            Icon(Icons.check_rounded, size: 20, color: ink)
                          else
                            Icon(
                              Icons.system_update_outlined,
                              size: 20,
                              color: ink,
                            ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              checking
                                  ? 'Checking for updates…'
                                  : upToDate
                                  ? 'Up to date'
                                  : 'Check for updates',
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: ink,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (!checking && !upToDate)
                            Icon(
                              PhosphorIconsRegular.caretRight,
                              size: 14,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                        ],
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
      child: CustomScrollView(
        controller: _scrollCtrl,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _MoreHeaderDelegate(
              theme: theme,
              scrollController: _scrollCtrl,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const _SectionLabel('Assets'),
                _MenuRow(
                  icon: PhosphorIconsRegular.textAa,
                  label: 'My fonts',
                  trailingText: customFontsCount > 0
                      ? '$customFontsCount'
                      : null,
                  onTap: () => _push(const _FontsPage()),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: PhosphorIconsRegular.cloudArrowUp,
                  label: 'My uploads',
                  trailingText: uploadsCount > 0 ? '$uploadsCount' : null,
                  onTap: () => _push(const _UploadsPage()),
                ),
                const SizedBox(height: 30),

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
                const SizedBox(height: 30),

                const _SectionLabel('Support & info'),
                _MenuRow(
                  icon: Icons.help_outline_rounded,
                  label: 'Help & feedback',
                  onTap: () => _push(
                    const _InfoPage(
                      title: 'Help & feedback',
                      sections: [
                        (
                          'Quick tips',
                          'Tap any template or size on Home to start designing. Double-tap any text layer to edit it inline, or long-press multiple elements to group them.',
                        ),
                        (
                          'Recovering deleted work',
                          'Deleted designs move to More → Trash instead of disappearing right away. Tap restore to put any design back in Library.',
                        ),
                        (
                          'Feedback & bugs',
                          'Open an issue or feature request anytime at github.com/st4nz/SajiloDesign/issues.',
                        ),
                      ],
                    ),
                  ),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: Icons.shield_outlined,
                  label: 'Privacy policy',
                  onTap: () => _push(
                    const _InfoPage(
                      title: 'Privacy policy',
                      sections: [
                        (
                          'Local-first by design',
                          'Your designs, imported fonts, and saved photos stay directly on this phone. SajiloDesign has no accounts, no analytics, no ads, and no cloud sync.',
                        ),
                        (
                          'Optional network access',
                          'Only two features use the internet: checking GitHub Releases for app updates, and searching Wikimedia Commons or Openverse inside Elements. Selected photos are saved locally so your drafts remain offline-readable.',
                        ),
                        (
                          'Your data, your control',
                          'Remove imported fonts from My fonts, clear saved photos from My uploads, or permanently delete designs from Trash whenever you like.',
                        ),
                      ],
                    ),
                  ),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: Icons.info_outline_rounded,
                  label: 'About',
                  trailingText: _versionLabel.isEmpty ? null : _versionLabel,
                  onTap: _showAboutSheet,
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scroll-morphing pinned header matching Home, Templates, and Library.
class _MoreHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MoreHeaderDelegate({required this.theme, required this.scrollController});

  final ThemeData theme;
  final ScrollController scrollController;

  @override
  double get maxExtent => 60.0;

  @override
  double get minExtent => 54.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return RepaintBoundary(
      child: ClipRect(
        child: AnimatedBuilder(
          animation: scrollController,
          builder: (context, _) {
            final offset = scrollController.hasClients
                ? scrollController.offset
                : 0.0;
            final raw = ((offset - 8.0) / 56.0).clamp(0.0, 1.0);
            final ease = Curves.easeOutCubic.transform(raw);
            final barAlpha = Curves.easeInOutCubic.transform(raw);

            final titleScale = lerpDouble(1.0, 0.74, ease)!;
            final titleTop = lerpDouble(8.0, 0.0, ease)!;
            final titleHeight = lerpDouble(46.0, minExtent, ease)!;

            return DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.96 * barAlpha),
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: barAlpha,
                    ),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.045 * barAlpha),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: 20,
                    right: 20,
                    top: titleTop,
                    height: titleHeight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Transform.scale(
                        scale: titleScale,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'More',
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MoreHeaderDelegate oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.scrollController != scrollController;
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 1.1,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 40),
      child: Divider(
        height: 1,
        thickness: 0.7,
        color: Colors.black.withValues(alpha: .08),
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
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        highlightColor: Colors.black.withValues(alpha: .035),
        splashColor: Colors.black.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 2),
          child: Row(
            children: [
              SizedBox(width: 24, child: Icon(icon, size: 21, color: ink)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: ink,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 14,
                color: ink.withValues(alpha: .7),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shared clean backdrop + AppBar shell for More sub-pages so every page
/// matches the app's atmospheric aesthetic instead of flat white Material.
class _SubPageShell extends StatelessWidget {
  const _SubPageShell({required this.title, required this.body, this.actions});

  final String title;
  final Widget body;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).pop(),
            icon: Icon(
              PhosphorIconsRegular.caretLeft,
              color: theme.colorScheme.onSurface,
            ),
          ),
          title: Text(
            title,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          actions: actions,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 0.7,
              color: Colors.black.withValues(alpha: .07),
            ),
          ),
        ),
        body: body,
      ),
    );
  }
}

class _FontsPage extends StatefulWidget {
  const _FontsPage();

  @override
  State<_FontsPage> createState() => _FontsPageState();
}

class _FontsPageState extends State<_FontsPage> {
  String? _error;

  @override
  void initState() {
    super.initState();
    FontStore.loadAll().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _importFont() async {
    try {
      setState(() => _error = null);
      final imported = await FontStore.importFromPicker();
      if (imported == null || !mounted) return;
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not import font: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final customFonts = FontStore.fonts;
    final bundled = editorFonts.where((f) => f.family != null).toList();

    return _SubPageShell(
      title: 'My fonts',
      actions: [
        TextButton.icon(
          onPressed: _importFont,
          style: TextButton.styleFrom(
            foregroundColor: ink,
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          icon: const Icon(PhosphorIconsRegular.uploadSimple, size: 17),
          label: Text(
            'Import',
            style: theme.textTheme.labelLarge?.copyWith(
              color: ink,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 6),
      ],
      body: ListView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 40),
        children: [
          Text(
            'Import .ttf or .otf fonts (like Preeti) directly from this phone.',
            style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
          ),
          if (_error != null) ...[
            const SizedBox(height: 10),
            Text(
              _error!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
          const SizedBox(height: 24),
          if (customFonts.isNotEmpty) ...[
            const _SectionLabel('Imported'),
            for (var i = 0; i < customFonts.length; i++) ...[
              _FontRow(
                label: customFonts[i].label,
                family: customFonts[i].family,
                onDelete: () async {
                  await FontStore.remove(customFonts[i]);
                  if (mounted) setState(() {});
                },
              ),
              if (i < customFonts.length - 1)
                Divider(
                  height: 1,
                  thickness: 0.7,
                  color: Colors.black.withValues(alpha: .07),
                ),
            ],
            const SizedBox(height: 28),
          ],
          const _SectionLabel('Included Devanagari'),
          for (var i = 0; i < bundled.length; i++) ...[
            _FontRow(
              label: bundled[i].label,
              family: bundled[i].family,
              variableWeight: bundled[i].variableWeight,
            ),
            if (i < bundled.length - 1)
              Divider(
                height: 1,
                thickness: 0.7,
                color: Colors.black.withValues(alpha: .07),
              ),
          ],
        ],
      ),
    );
  }
}

class _FontRow extends StatelessWidget {
  const _FontRow({
    required this.label,
    required this.family,
    this.variableWeight = false,
    this.onDelete,
  });

  final String label;
  final String? family;
  final bool variableWeight;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Text(
              'अ क',
              style: TextStyle(
                fontFamily: family,
                fontSize: 22,
                color: ink,
                fontVariations: variableWeight
                    ? const [FontVariation('wght', 600)]
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(color: ink),
                ),
                const SizedBox(height: 2),
                Text(
                  'नमस्ते · SajiloDesign',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: family,
                    fontSize: 13.5,
                    color: theme.colorScheme.onSurfaceVariant,
                    fontVariations: variableWeight
                        ? const [FontVariation('wght', 400)]
                        : null,
                  ),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Remove font',
              onPressed: onDelete,
              icon: Icon(PhosphorIconsRegular.trash, size: 19, color: ink),
            ),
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
    return _SubPageShell(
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
        const SizedBox(width: 6),
      ],
      body: _uploads.isEmpty
          ? const _EmptyPageState(
              icon: PhosphorIconsRegular.cloudArrowUp,
              title: 'No uploads yet',
              message: 'Photos you add in the editor show up here.',
            )
          : GridView.builder(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.all(20),
              itemCount: _uploads.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemBuilder: (context, i) => DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: .06),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(13),
                  child: ElementImage(
                    path: _uploads[i].path,
                    fit: BoxFit.cover,
                    cacheWidth: 300,
                  ),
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
    final ink = theme.colorScheme.onSurface;
    return _SubPageShell(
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
        const SizedBox(width: 6),
      ],
      body: _items.isEmpty
          ? const _EmptyPageState(
              icon: PhosphorIconsRegular.trash,
              title: 'Trash is empty',
              message: 'Deleted designs appear here so you can restore them.',
            )
          : ListView.separated(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
              itemCount: _items.length,
              separatorBuilder: (_, _) => Divider(
                height: 1,
                thickness: 0.7,
                color: Colors.black.withValues(alpha: .07),
              ),
              itemBuilder: (context, i) {
                final draft = _items[i];
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: Colors.black.withValues(alpha: .08),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .05),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: DraftPreview(
                          draft: draft,
                          borderRadius: BorderRadius.circular(9),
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
                              style: theme.textTheme.titleSmall?.copyWith(
                                color: ink,
                              ),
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
                        icon: Icon(Icons.restore_rounded, size: 21, color: ink),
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
  const _InfoPage({required this.title, required this.sections});

  final String title;
  final List<(String, String)> sections;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return _SubPageShell(
      title: title,
      body: ListView.separated(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 40),
        itemCount: sections.length,
        separatorBuilder: (_, _) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 18),
          child: Divider(
            height: 1,
            thickness: 0.7,
            color: Colors.black.withValues(alpha: .07),
          ),
        ),
        itemBuilder: (context, i) {
          final (heading, body) = sections[i];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                heading,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: ink.withValues(alpha: .82),
                  height: 1.55,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyPageState extends StatelessWidget {
  const _EmptyPageState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .04),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(icon, size: 28, color: ink),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
