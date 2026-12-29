part of '../more_screen.dart';

class _FontsPage extends StatefulWidget {
  const _FontsPage();

  @override
  State<_FontsPage> createState() => _FontsPageState();
}

class _FontsPageState extends State<_FontsPage> {
  static const _defaultPreview = 'नमस्ते · सजिलो डिजाइन';

  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  final _previewCtrl = TextEditingController();
  String _query = '';
  String _previewText = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    FontStore.loadAll().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    _previewCtrl.dispose();
    super.dispose();
  }

  Future<void> _jumpToSearch() async {
    if (_scrollCtrl.hasClients && _scrollCtrl.offset > 0) {
      await _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
    if (mounted) _searchFocus.requestFocus();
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
    final sample = _previewText.trim().isEmpty
        ? _defaultPreview
        : _previewText.trim();
    final q = _query.trim().toLowerCase();
    final customFonts = FontStore.fonts
        .where((f) => q.isEmpty || f.label.toLowerCase().contains(q))
        .toList();
    final bundled = editorFonts
        .where(
          (f) =>
              f.family != null &&
              (q.isEmpty || f.label.toLowerCase().contains(q)),
        )
        .toList();

    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _SubPageHeaderDelegate(
                  theme: theme,
                  title: 'My fonts',
                  onBack: () => Navigator.of(context).pop(),
                  searchController: _searchCtrl,
                  searchFocus: _searchFocus,
                  searchHint: 'Search fonts',
                  query: _query,
                  onQueryChanged: (v) => setState(() => _query = v),
                  onClear: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                  onSearchTap: _jumpToSearch,
                  trailingAction: TextButton.icon(
                    onPressed: _importFont,
                    style: TextButton.styleFrom(
                      foregroundColor: ink,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(
                      TablerIcons.upload,
                      size: 17,
                    ),
                    label: Text(
                      'Import',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    const _SectionLabel('Preview text'),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest
                            .withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _previewCtrl,
                              onChanged: (v) =>
                                  setState(() => _previewText = v),
                              onTapOutside: (_) =>
                                  FocusScope.of(context).unfocus(),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: ink,
                              ),
                              decoration: InputDecoration(
                                hintText: _defaultPreview,
                                hintStyle: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                filled: false,
                                isDense: true,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          if (_previewText.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _previewCtrl.clear();
                                setState(() => _previewText = '');
                              },
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  TablerIcons.x,
                                  size: 18,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    if (customFonts.isEmpty && bundled.isEmpty)
                      EmptyStateView(
                        imageAsset: 'assets/empty/search.png',
                        title: 'No fonts match "${_query.trim()}".',
                        message: 'Try another font name.',
                        compact: true,
                      )
                    else ...[
                      if (customFonts.isNotEmpty) ...[
                        const _SectionLabel('Imported'),
                        for (var i = 0; i < customFonts.length; i++) ...[
                          _FontRow(
                            label: customFonts[i].label,
                            family: customFonts[i].family,
                            previewText: sample,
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
                      if (bundled.isNotEmpty) ...[
                        const _SectionLabel('Included Devanagari'),
                        for (var i = 0; i < bundled.length; i++) ...[
                          _FontRow(
                            label: bundled[i].label,
                            family: bundled[i].family,
                            previewText: sample,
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
                    ],
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FontRow extends StatelessWidget {
  const _FontRow({
    required this.label,
    required this.family,
    required this.previewText,
    this.variableWeight = false,
    this.onDelete,
  });

  final String label;
  final String? family;
  final String previewText;
  final bool variableWeight;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  previewText,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: family,
                    fontSize: 20,
                    height: 1.35,
                    color: ink,
                    fontVariations: variableWeight
                        ? const [FontVariation('wght', 500)]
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
              icon: Icon(TablerIcons.trash, size: 19, color: ink),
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
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  List<File> _uploads = const [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _jumpToSearch() async {
    if (_scrollCtrl.hasClients && _scrollCtrl.offset > 0) {
      await _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
    if (mounted) _searchFocus.requestFocus();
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
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _uploads
        : _uploads
              .where((f) => f.uri.pathSegments.last.toLowerCase().contains(q))
              .toList();

    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _SubPageHeaderDelegate(
                  theme: theme,
                  title: 'My uploads',
                  onBack: () => Navigator.of(context).pop(),
                  searchController: _searchCtrl,
                  searchFocus: _searchFocus,
                  searchHint: 'Search uploads',
                  query: _query,
                  onQueryChanged: (v) => setState(() => _query = v),
                  onClear: () {
                    _searchCtrl.clear();
                    setState(() => _query = '');
                  },
                  onSearchTap: _jumpToSearch,
                  trailingAction: _uploads.isNotEmpty
                      ? TextButton(
                          onPressed: _clearAll,
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Clear all'),
                        )
                      : null,
                ),
              ),
              if (_uploads.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateView(
                    imageAsset: 'assets/empty/uploads.png',
                    title: 'No uploads yet',
                    message: 'Photos you add in the editor show up here.',
                  ),
                )
              else if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateView(
                    imageAsset: 'assets/empty/search.png',
                    title: 'No uploads match "${_query.trim()}".',
                    message: 'Try a different filename.',
                    compact: true,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                        ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => _PressScale(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: Colors.black.withValues(alpha: .06),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: .05),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: ElementImage(
                              path: filtered[i].path,
                              fit: BoxFit.cover,
                              cacheWidth: 300,
                            ),
                          ),
                        ),
                      ),
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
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
  final _scrollCtrl = ScrollController();
  late List<Draft> _items = [...widget.initialItems];

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _showTrashItemSheet(Draft draft) {
    final theme = Theme.of(context);
    final timeLabel = TemplateSuggestions.relativeTime(draft.updatedAt);

    GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 58,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: DraftPreview(
                        draft: draft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            draft.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${draft.sizeLabel} · $timeLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const GlassDivider(),
              GlassListTile(
                leading: const Icon(TablerIcons.rotate2),
                title: const Text('Restore'),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  widget.onRestore(draft);
                  setState(() {
                    _items = _items.where((d) => d.id != draft.id).toList();
                  });
                },
              ),
              const GlassDivider(),
              GlassListTile(
                leading: Icon(
                  TablerIcons.trash,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  'Delete permanently',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  widget.onDeleteForever(draft);
                  setState(() {
                    _items = _items.where((d) => d.id != draft.id).toList();
                  });
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            controller: _scrollCtrl,
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _SubPageHeaderDelegate(
                  theme: theme,
                  title: 'Trash',
                  onBack: () => Navigator.of(context).pop(),
                  trailingAction: _items.isNotEmpty
                      ? TextButton(
                          onPressed: () async {
                            final emptied = await widget.onEmptyTrash();
                            if (emptied && mounted) {
                              setState(() => _items = const []);
                            }
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.error,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('Empty'),
                        )
                      : null,
                ),
              ),
              if (_items.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyStateView(
                    imageAsset: 'assets/empty/trash.png',
                    title: 'Trash is empty',
                    message:
                        'Deleted designs appear here so you can restore them.',
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 16,
                          childAspectRatio: .96,
                        ),
                    delegate: SliverChildBuilderDelegate((context, i) {
                      final draft = _items[i];
                      return _PressScale(
                        child: GestureDetector(
                          onTap: () => _showTrashItemSheet(draft),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Stack(
                                  children: [
                                    GlassSurface(
                                      borderRadius: 18,
                                      padding: const EdgeInsets.all(8),
                                      child: SizedBox.expand(
                                        child: DraftPreview(
                                          draft: draft,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: DraftOptionsButton(
                                        onTap: () => _showTrashItemSheet(draft),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                draft.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall,
                              ),
                              const SizedBox(height: 1),
                              Text(
                                '${draft.sizeLabel} · ${TemplateSuggestions.relativeTime(draft.updatedAt)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    }, childCount: _items.length),
                  ),
                ),
            ],
          ),
        ),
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
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: _SubPageHeaderDelegate(
                  theme: theme,
                  title: title,
                  onBack: () => Navigator.of(context).pop(),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, i) {
                    if (i.isOdd) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        child: Divider(
                          height: 1,
                          thickness: 0.7,
                          color: Colors.black.withValues(alpha: .07),
                        ),
                      );
                    }
                    final (heading, body) = sections[i ~/ 2];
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
                  }, childCount: sections.length * 2 - 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
