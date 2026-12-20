import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/element_catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/editor_element.dart';
import '../services/photo_search_service.dart';
import '../services/recent_elements_store.dart';
import 'shape_painter.dart';

enum _ElementsView { home, shapes, photos, grids }

/// Canva-style Elements browser with search, recently used strip, browse
/// categories (Shapes, Photos, Grids), plus quick text & emoji stickers.
class ElementsSheet extends StatefulWidget {
  const ElementsSheet({
    super.key,
    required this.onAddShape,
    required this.onAddGrid,
    required this.onAddText,
    required this.onAddEmoji,
    required this.onAddPhotoPath,
    required this.onPickGallery,
    this.photoService,
    this.scrollController,
    this.scrollPhysics,
  });

  final ValueChanged<ShapeType> onAddShape;
  final ValueChanged<GridDefinition> onAddGrid;
  final VoidCallback onAddText;
  final ValueChanged<String> onAddEmoji;
  final ValueChanged<String> onAddPhotoPath;
  final VoidCallback onPickGallery;
  final PhotoSearchService? photoService;
  final ScrollController? scrollController;
  final ScrollPhysics? scrollPhysics;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<ShapeType> onAddShape,
    required ValueChanged<GridDefinition> onAddGrid,
    required VoidCallback onAddText,
    required ValueChanged<String> onAddEmoji,
    required ValueChanged<String> onAddPhotoPath,
    required VoidCallback onPickGallery,
    PhotoSearchService? photoService,
  }) {
    return GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.medium, GlassSheetDetent.large},
      initialState: GlassSheetState.half,
      halfSize: 0.72,
      fullSize: 0.94,
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) {
        final scrollProvider = ScrollControllerProvider.of(sheetContext);
        return ElementsSheet(
          onAddShape: onAddShape,
          onAddGrid: onAddGrid,
          onAddText: onAddText,
          onAddEmoji: onAddEmoji,
          onAddPhotoPath: onAddPhotoPath,
          onPickGallery: onPickGallery,
          photoService: photoService,
          scrollController: scrollProvider?.controller,
          scrollPhysics: scrollProvider?.physics,
        );
      },
    );
  }

  @override
  State<ElementsSheet> createState() => _ElementsSheetState();
}

class _ElementsSheetState extends State<ElementsSheet> {
  final _searchController = TextEditingController();
  late final PhotoSearchService _photoService =
      widget.photoService ?? PhotoSearchService();

  _ElementsView _view = _ElementsView.home;
  String _query = '';
  List<RecentElementEntry> _recents = const <RecentElementEntry>[];

  Timer? _debounce;
  List<RemotePhoto> _photos = const <RemotePhoto>[];
  String _lastPhotoQuery = '';
  bool _loadingPhotos = false;
  String? _photoError;
  String? _downloadingPhotoId;

  @override
  void initState() {
    super.initState();
    _loadRecents();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRecents() async {
    final loaded = await RecentElementsStore.load();
    if (!mounted) return;
    setState(() => _recents = loaded);
  }

  void _recordAndClose(RecentElementEntry entry, VoidCallback apply) {
    unawaited(RecentElementsStore.record(entry));
    Navigator.of(context).pop();
    apply();
  }

  void _openView(_ElementsView view) {
    setState(() => _view = view);
    if (view == _ElementsView.photos && _photos.isEmpty && !_loadingPhotos) {
      final initialQuery = _query.trim().isNotEmpty ? _query.trim() : 'Nepal';
      _searchPhotos(initialQuery);
    }
  }

  void _onQueryChanged(String value) {
    setState(() => _query = value);
    if (_view == _ElementsView.photos) {
      _debounce?.cancel();
      final q = value.trim();
      if (q.length >= 2) {
        _debounce = Timer(
          const Duration(milliseconds: 350),
          () => _searchPhotos(q),
        );
      }
    }
  }

  void _onQuerySubmitted(String value) {
    final q = value.trim();
    if (q.isEmpty) return;
    if (_view != _ElementsView.photos) {
      setState(() => _view = _ElementsView.photos);
    }
    _searchPhotos(q);
  }

  Future<void> _searchPhotos(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    setState(() {
      _loadingPhotos = true;
      _photoError = null;
      _lastPhotoQuery = q;
    });
    try {
      final results = await _photoService.search(q);
      if (!mounted || _lastPhotoQuery != q) return;
      setState(() {
        _photos = results;
        _loadingPhotos = false;
        if (results.isEmpty) {
          _photoError = 'No photos found for "$q". Try another keyword.';
        }
      });
    } catch (_) {
      if (!mounted || _lastPhotoQuery != q) return;
      setState(() {
        _loadingPhotos = false;
        _photoError = 'Could not load photos. Check your connection.';
      });
    }
  }

  Future<void> _selectRemotePhoto(RemotePhoto photo) async {
    if (_downloadingPhotoId != null) return;
    setState(() => _downloadingPhotoId = photo.id);
    try {
      final path = await _photoService.downloadToUploads(photo);
      if (!mounted) return;
      _recordAndClose(
        RecentElementEntry(
          kind: RecentElementKind.photo,
          value: path,
          label: photo.title,
        ),
        () => widget.onAddPhotoPath(path),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _downloadingPhotoId = null;
        _photoError = 'Download failed. Try another photo or use gallery.';
      });
    }
  }

  void _applyRecent(RecentElementEntry entry) {
    switch (entry.kind) {
      case RecentElementKind.shape:
        final shape = ShapeType.values.firstWhere(
          (s) => s.name == entry.value,
          orElse: () => ShapeType.rectangle,
        );
        _recordAndClose(entry, () => widget.onAddShape(shape));
      case RecentElementKind.grid:
        final grid = findGridDefinition(entry.value);
        if (grid != null) {
          _recordAndClose(entry, () => widget.onAddGrid(grid));
        }
      case RecentElementKind.emoji:
        _recordAndClose(entry, () => widget.onAddEmoji(entry.value));
      case RecentElementKind.text:
        _recordAndClose(entry, widget.onAddText);
      case RecentElementKind.photo:
        _recordAndClose(entry, () => widget.onAddPhotoPath(entry.value));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final title = switch (_view) {
      _ElementsView.home => 'Elements',
      _ElementsView.shapes => 'Shapes',
      _ElementsView.photos => 'Photos',
      _ElementsView.grids => 'Grids',
    };
    final placeholder = switch (_view) {
      _ElementsView.home => 'Search shapes, grids, photos…',
      _ElementsView.shapes => 'Search shapes…',
      _ElementsView.photos => 'Search photos (Wikimedia / Openverse)…',
      _ElementsView.grids => 'Search grids…',
    };

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Row(
                children: [
                  if (_view != _ElementsView.home)
                    IconButton(
                      icon: const Icon(
                        PhosphorIconsRegular.caretLeft,
                        size: 22,
                      ),
                      tooltip: 'Back',
                      onPressed: () =>
                          setState(() => _view = _ElementsView.home),
                    )
                  else
                    const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GlassSearchBar(
                controller: _searchController,
                placeholder: placeholder,
                surfaceStyle: GlassSurfaceStyle.solid,
                onChanged: _onQueryChanged,
                onSubmitted: _onQuerySubmitted,
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: switch (_view) {
                  _ElementsView.home => _buildHome(theme),
                  _ElementsView.shapes => _buildShapesView(theme),
                  _ElementsView.photos => _buildPhotosView(theme),
                  _ElementsView.grids => _buildGridsView(theme),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHome(ThemeData theme) {
    final trimmed = _query.trim();
    if (trimmed.isNotEmpty) {
      return _buildSearchResults(theme, trimmed);
    }

    return ListView(
      key: const ValueKey('elements_home'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (_recents.isNotEmpty) ...[
          _sectionHeader(theme, 'Recently used'),
          const SizedBox(height: 10),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _recents.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) => _recentTile(_recents[i]),
            ),
          ),
          const SizedBox(height: 20),
        ],
        _sectionHeader(theme, 'Browse categories'),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _categoryCard(
                theme,
                icon: PhosphorIconsRegular.shapes,
                label: 'Shapes',
                accent: const Color(0xFFD62828),
                onTap: () => _openView(_ElementsView.shapes),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _categoryCard(
                theme,
                icon: PhosphorIconsRegular.image,
                label: 'Photos',
                accent: const Color(0xFF0E7490),
                onTap: () => _openView(_ElementsView.photos),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _categoryCard(
                theme,
                icon: PhosphorIconsRegular.squaresFour,
                label: 'Grids',
                accent: const Color(0xFF4338CA),
                onTap: () => _openView(_ElementsView.grids),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _sectionHeader(
          theme,
          'Shapes',
          actionLabel: 'See all',
          onAction: () => _openView(_ElementsView.shapes),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 8,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _shapeTile(elementShapes[i]),
          ),
        ),
        const SizedBox(height: 22),
        _sectionHeader(
          theme,
          'Grids',
          actionLabel: 'See all',
          onAction: () => _openView(_ElementsView.grids),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 98,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: 5,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) =>
                _gridTile(elementGrids[i], width: 76, height: 74),
          ),
        ),
        const SizedBox(height: 22),
        _sectionHeader(theme, 'Text & stickers'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _textQuickTile(),
            for (final e in elementEmojis.take(7)) _emojiTile(e),
          ],
        ),
      ],
    );
  }

  Widget _buildSearchResults(ThemeData theme, String query) {
    final shapes = elementShapes.where((s) => s.matches(query)).toList();
    final grids = elementGrids.where((g) => g.matches(query)).toList();
    final emojis = elementEmojis.where((e) => e.matches(query)).toList();
    final matchesText = 'text heading title label'.contains(
      query.toLowerCase(),
    );

    return ListView(
      key: const ValueKey('elements_search'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        _photoSearchCallout(theme, query),
        const SizedBox(height: 18),
        if (shapes.isNotEmpty) ...[
          _sectionHeader(theme, 'Shapes (${shapes.length})'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [for (final s in shapes) _shapeTile(s)],
          ),
          const SizedBox(height: 18),
        ],
        if (grids.isNotEmpty) ...[
          _sectionHeader(theme, 'Grids (${grids.length})'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final g in grids) _gridTile(g, width: 92, height: 84),
            ],
          ),
          const SizedBox(height: 18),
        ],
        if (matchesText || emojis.isNotEmpty) ...[
          _sectionHeader(theme, 'Text & stickers'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (matchesText) _textQuickTile(),
              for (final e in emojis) _emojiTile(e),
            ],
          ),
        ],
        if (shapes.isEmpty && grids.isEmpty && emojis.isEmpty && !matchesText)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Text(
              'No local elements match "$query". Tap above to search online photos.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ),
      ],
    );
  }

  Widget _buildShapesView(ThemeData theme) {
    final q = _query.trim();
    return ListView(
      key: const ValueKey('elements_shapes'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        for (final group in shapeGroups) ...[
          () {
            final items = elementShapes
                .where((s) => s.group == group && s.matches(q))
                .toList();
            if (items.isEmpty) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionHeader(theme, group),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.9,
                  ),
                  itemBuilder: (context, i) => _shapeTile(items[i]),
                ),
                const SizedBox(height: 20),
              ],
            );
          }(),
        ],
      ],
    );
  }

  Widget _buildGridsView(ThemeData theme) {
    final q = _query.trim();
    final grids = elementGrids.where((g) => g.matches(q)).toList();
    return ListView(
      key: const ValueKey('elements_grids'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Text(
          'Tap a grid to add photo slots. Double-tap any slot on the canvas to drop in a photo.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: grids.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (context, i) => _gridTile(grids[i], expanded: true),
        ),
      ],
    );
  }

  Widget _buildPhotosView(ThemeData theme) {
    return ListView(
      key: const ValueKey('elements_photos'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photoTopicChips.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              if (i == 0) {
                return ActionChip(
                  avatar: const Icon(PhosphorIconsRegular.images, size: 16),
                  label: const Text('Gallery'),
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.onPickGallery();
                  },
                );
              }
              final topic = photoTopicChips[i - 1];
              final selected =
                  _lastPhotoQuery.toLowerCase() == topic.toLowerCase();
              return ChoiceChip(
                label: Text(topic),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) {
                  _searchController.text = topic;
                  _query = topic;
                  _searchPhotos(topic);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Free photos via Wikimedia Commons / Openverse. Saved locally when added.',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        if (_loadingPhotos)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_photoError != null && _photos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Text(
                  _photoError!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => _searchPhotos(
                        _lastPhotoQuery.isEmpty ? 'Nepal' : _lastPhotoQuery,
                      ),
                      icon: const Icon(
                        PhosphorIconsRegular.arrowClockwise,
                        size: 16,
                      ),
                      label: const Text('Retry'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        widget.onPickGallery();
                      },
                      icon: const Icon(PhosphorIconsRegular.images, size: 16),
                      label: const Text('Pick from gallery'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else ...[
          if (_photoError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                _photoError!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _photos.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, i) => _remotePhotoTile(theme, _photos[i]),
          ),
        ],
      ],
    );
  }

  Widget _photoSearchCallout(ThemeData theme, String query) {
    return Material(
      color: const Color(0xFFF0F9FF),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _onQuerySubmitted(query),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              const Icon(
                PhosphorIconsRegular.magnifyingGlass,
                color: Color(0xFF0E7490),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Search online photos for "$query"',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF0E7490),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(
                PhosphorIconsRegular.caretRight,
                color: Color(0xFF0E7490),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader(
    ThemeData theme,
    String title, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(actionLabel),
          ),
      ],
    );
  }

  Widget _categoryCard(
    ThemeData theme, {
    required IconData icon,
    required String label,
    required Color accent,
    required VoidCallback onTap,
  }) {
    return Material(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 28, color: accent),
              const SizedBox(height: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shapeTile(ShapeDefinition def) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _recordAndClose(
        RecentElementEntry(
          kind: RecentElementKind.shape,
          value: def.shape.name,
          label: def.label,
        ),
        () => widget.onAddShape(def.shape),
      ),
      child: SizedBox(
        width: 72,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: ShapeIconPreview(shape: def.shape, size: 34),
            ),
            const SizedBox(height: 4),
            Text(
              def.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _gridTile(
    GridDefinition grid, {
    double width = 120,
    double height = 100,
    bool expanded = false,
  }) {
    final preview = Container(
      width: expanded ? double.infinity : width,
      height: expanded ? null : height,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: CustomPaint(painter: _GridPreviewPainter(grid.cells)),
    );

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _recordAndClose(
        RecentElementEntry(
          kind: RecentElementKind.grid,
          value: grid.id,
          label: grid.label,
        ),
        () => widget.onAddGrid(grid),
      ),
      child: SizedBox(
        width: expanded ? null : width,
        child: Column(
          mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
          children: [
            if (expanded) Expanded(child: preview) else preview,
            const SizedBox(height: 5),
            Text(
              grid.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _textQuickTile() {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _recordAndClose(
        const RecentElementEntry(
          kind: RecentElementKind.text,
          value: 'default',
          label: 'Text',
        ),
        widget.onAddText,
      ),
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: const Icon(PhosphorIconsRegular.textT, size: 26),
            ),
            const SizedBox(height: 4),
            const Text(
              'Text',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emojiTile(EmojiDefinition def) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _recordAndClose(
        RecentElementEntry(
          kind: RecentElementKind.emoji,
          value: def.emoji,
          label: def.label,
        ),
        () => widget.onAddEmoji(def.emoji),
      ),
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text(def.emoji, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(height: 4),
            Text(
              def.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _recentTile(RecentElementEntry entry) {
    Widget visual;
    switch (entry.kind) {
      case RecentElementKind.shape:
        final shape = ShapeType.values.firstWhere(
          (s) => s.name == entry.value,
          orElse: () => ShapeType.rectangle,
        );
        visual = ShapeIconPreview(shape: shape, size: 32);
      case RecentElementKind.grid:
        final grid = findGridDefinition(entry.value);
        visual = grid == null
            ? const Icon(PhosphorIconsRegular.squaresFour, size: 24)
            : Padding(
                padding: const EdgeInsets.all(6),
                child: SizedBox.expand(
                  child: CustomPaint(painter: _GridPreviewPainter(grid.cells)),
                ),
              );
      case RecentElementKind.emoji:
        visual = Text(entry.value, style: const TextStyle(fontSize: 26));
      case RecentElementKind.text:
        visual = const Icon(PhosphorIconsRegular.textT, size: 26);
      case RecentElementKind.photo:
        visual = ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: entry.value.startsWith('http')
              ? Image.network(
                  entry.value,
                  fit: BoxFit.cover,
                  width: 58,
                  height: 58,
                  errorBuilder: (_, _, _) =>
                      const Icon(PhosphorIconsRegular.image, size: 24),
                )
              : (!kIsWeb && File(entry.value).existsSync())
              ? Image.file(
                  File(entry.value),
                  fit: BoxFit.cover,
                  width: 58,
                  height: 58,
                )
              : const Icon(PhosphorIconsRegular.image, size: 24),
        );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _applyRecent(entry),
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: visual,
            ),
            const SizedBox(height: 4),
            Text(
              entry.label,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _remotePhotoTile(ThemeData theme, RemotePhoto photo) {
    final busy = _downloadingPhotoId == photo.id;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Material(
            color: const Color(0xFFECEEF2),
            child: InkWell(
              onTap: busy ? null : () => _selectRemotePhoto(photo),
              child: Image.network(
                photo.thumbnailUrl,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;
                  return const Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    PhosphorIconsRegular.image,
                    color: Color(0xFF9CA3AF),
                  ),
                ),
              ),
            ),
          ),
          if (busy)
            ColoredBox(
              color: Colors.black.withValues(alpha: 0.4),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GridPreviewPainter extends CustomPainter {
  const _GridPreviewPainter(this.cells);

  final List<Rect> cells;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF6366F1).withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    final border = Paint()
      ..color = const Color(0xFF4338CA).withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const gap = 3.0;
    for (final c in cells) {
      final left = c.left * size.width + (c.left > 0.001 ? gap / 2 : 0);
      final top = c.top * size.height + (c.top > 0.001 ? gap / 2 : 0);
      final right = c.right * size.width - (c.right < 0.999 ? gap / 2 : 0);
      final bottom = c.bottom * size.height - (c.bottom < 0.999 ? gap / 2 : 0);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTRB(left, top, right, bottom),
        const Radius.circular(3),
      );
      canvas.drawRRect(rrect, paint);
      canvas.drawRRect(rrect, border);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPreviewPainter oldDelegate) =>
      oldDelegate.cells != cells;
}
