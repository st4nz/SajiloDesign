import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import '../models/draft.dart';
import '../services/brand_kit_store.dart';
import '../services/font_store.dart';
import '../services/template_suggestions.dart';
import '../services/theme_store.dart';
import '../widgets/draft_options_sheet.dart';
import '../widgets/element_image.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';
import '../widgets/update_prompt.dart';
import 'more/brand_kit_page.dart';

part 'more/more_headers.dart';
part 'more/more_pages.dart';

/// Minimalist, card-free More hub matching SajiloDesign's visual language:
/// soft backdrop, scroll-morphing headers, black icons/text, and hairlines.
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

  void _showAppearanceSheet() {
    GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final ink = theme.colorScheme.onSurface;
        final current = ThemeStore.mode.value;
        const options = [
          (ThemeMode.light, TablerIcons.sun, 'Light'),
          (ThemeMode.dark, TablerIcons.moon, 'Dark'),
          (ThemeMode.system, TablerIcons.deviceMobile, 'System'),
        ];
        return Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('Appearance', style: theme.textTheme.titleLarge),
                  ),
                  for (var i = 0; i < options.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 0.7,
                        color: theme.colorScheme.outlineVariant,
                      ),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        ThemeStore.setMode(options[i].$1);
                        Navigator.of(sheetCtx).pop();
                        if (mounted) setState(() {});
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 2,
                        ),
                        child: Row(
                          children: [
                            Icon(options[i].$2, size: 21, color: ink),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                options[i].$3,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: ink,
                                  fontWeight: current == options[i].$1
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (current == options[i].$1)
                              Icon(
                                TablerIcons.check,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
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
          return Material(
            type: MaterialType.transparency,
            child: SafeArea(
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
                      color: theme.colorScheme.outlineVariant,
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
                              Icon(TablerIcons.check, size: 20, color: ink)
                            else
                              Icon(
                                TablerIcons.cloudDownload,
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
                                TablerIcons.chevronRight,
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
                  icon: TablerIcons.palette,
                  label: 'Brand kit',
                  trailingText: BrandKitStore.kits.length > 1
                      ? '${BrandKitStore.kits.length} kits'
                      : (BrandKitStore.current.colors.isNotEmpty
                            ? '${BrandKitStore.current.colors.length}'
                            : null),
                  onTap: () => _push(const BrandKitPage()),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: TablerIcons.letterCase,
                  label: 'My fonts',
                  trailingText: customFontsCount > 0
                      ? '$customFontsCount'
                      : null,
                  onTap: () => _push(const _FontsPage()),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: TablerIcons.cloudUpload,
                  label: 'My uploads',
                  trailingText: uploadsCount > 0 ? '$uploadsCount' : null,
                  onTap: () => _push(const _UploadsPage()),
                ),
                const SizedBox(height: 30),

                const _SectionLabel('Designs'),
                _MenuRow(
                  icon: TablerIcons.trash,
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

                const _SectionLabel('Preferences'),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: ThemeStore.mode,
                  builder: (context, mode, _) => _MenuRow(
                    icon: mode == ThemeMode.dark
                        ? TablerIcons.moon
                        : TablerIcons.sun,
                    label: 'Appearance',
                    trailingText: ThemeStore.labelFor(mode),
                    onTap: _showAppearanceSheet,
                  ),
                ),
                const SizedBox(height: 30),

                const _SectionLabel('Support & info'),
                _MenuRow(
                  icon: TablerIcons.helpCircle,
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
                          'Deleted designs move to More → Trash instead of disappearing right away. Open a card menu to restore it back to Library.',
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
                  icon: TablerIcons.shieldCheck,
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
                  icon: TablerIcons.infoCircle,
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

