import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/chart_catalog.dart';
import '../data/element_catalog.dart';
import '../data/flag_names.dart';
import '../data/frames.dart';
import '../data/mockups.dart';
import '../models/editor_element.dart';
import '../services/photo_search_service.dart';
import '../services/recent_elements_store.dart';
import '../widgets/chart_painter.dart';
import 'element_image.dart';
import 'elements/element_tiles.dart';
import 'elements/elements_photos_view.dart';
import 'grid_placeholder_painter.dart';
import 'section_header.dart';

enum _ElementsView {
  home,
  shapes,
  graphics,
  photos,
  grids,
  nplLogos,
  flags,
  premierLeague,
  laliga,
  social,
  gradients,
  mockups,
  frames,
  charts,
}

const _searchFilterTabs = <String>[
  'All',
  'Graphics',
  'Photos',
  'Shapes',
  'Grids',
  'Mockups',
  'Frames',
  'Charts',
];

const _nplLogosPrefix = 'assets/npl_logos/';
const _nplSearchTerms = <String>[
  'npl',
  'npl logos',
  'nepal premier league',
  'nepal cricket',
  'nepal t20',
  'cricket',
  't20',
  'nepal',
  'franchise',
  'team logos',
];

bool _matchesNplGroup(String lowerQ) {
  if (lowerQ.isEmpty) return true;
  if (lowerQ.length < 2) return false;
  return _nplSearchTerms.any(
    (term) =>
        lowerQ.contains(term) ||
        (lowerQ.length >= 3 && term.startsWith(lowerQ)),
  );
}
const _flagsPrefix = 'assets/flags/';
const _premierLeaguePrefix = 'assets/premier_league/';
const _laligaPrefix = 'assets/laliga/';
const _socialPrefix = 'assets/social/';
const _socialDisplayNames = <String, String>{
  'googledrive': 'Google Drive',
  'googlemaps': 'Google Maps',
  'tiktok': 'TikTok',
  'whatsapp': 'WhatsApp',
  'youtube': 'YouTube',
  'youtubemusic': 'YouTube Music',
  'youtubeshorts': 'YouTube Shorts',
};

String formatSocialIconLabel(String assetPath) {
  final file = assetPath.split('/').last;
  final dot = file.lastIndexOf('.');
  final stem = (dot > 0 ? file.substring(0, dot) : file).toLowerCase();
  return _socialDisplayNames[stem] ?? formatNplLogoLabel(assetPath);
}
const _bundledImageExtensions = <String>{'.png', '.jpg', '.jpeg', '.webp', '.svg'};

/// Formats an asset path like `assets/npl_logos/biratnagar_kings.png` into
/// `Biratnagar Kings`.
String formatNplLogoLabel(String assetPath) {
  final file = assetPath.split('/').last;
  final dot = file.lastIndexOf('.');
  final stem = dot > 0 ? file.substring(0, dot) : file;
  final words = stem
      .replaceAll(RegExp(r'[_-]+'), ' ')
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty);
  return words
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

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
    this.onAddLogoPath,
    this.onSelectMockup,
    this.onAddFrame,
    this.onAddGradient,
    this.onAddChart,
    this.nplLogoAssets,
    this.flagAssets,
    this.premierLeagueAssets,
    this.laligaAssets,
    this.socialAssets,
    required this.onPickGallery,
    this.photoService,
    this.scrollController,
    this.scrollPhysics,
    this.closeOnSelect = true,
  });

  /// Whether tapping an element closes the sheet. Keep true for the modal
  /// presentation; pass false when embedded inline above the editor toolbar.

  final ValueChanged<ShapeType> onAddShape;
  final ValueChanged<GridDefinition> onAddGrid;
  final VoidCallback onAddText;
  final ValueChanged<String> onAddEmoji;
  final ValueChanged<String> onAddPhotoPath;
  final ValueChanged<String>? onAddLogoPath;
  final ValueChanged<MockupScene>? onSelectMockup;
  final ValueChanged<FrameDefinition>? onAddFrame;
  final ValueChanged<GradientPreset>? onAddGradient;
  final ValueChanged<ChartType>? onAddChart;
  final List<String>? nplLogoAssets;
  final List<String>? flagAssets;
  final List<String>? premierLeagueAssets;
  final List<String>? laligaAssets;
  final List<String>? socialAssets;
  final VoidCallback onPickGallery;
  final PhotoSearchService? photoService;
  final ScrollController? scrollController;
  final ScrollPhysics? scrollPhysics;
  final bool closeOnSelect;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<ShapeType> onAddShape,
    required ValueChanged<GridDefinition> onAddGrid,
    required VoidCallback onAddText,
    required ValueChanged<String> onAddEmoji,
    required ValueChanged<String> onAddPhotoPath,
    ValueChanged<String>? onAddLogoPath,
    ValueChanged<MockupScene>? onSelectMockup,
    ValueChanged<FrameDefinition>? onAddFrame,
    ValueChanged<GradientPreset>? onAddGradient,
    ValueChanged<ChartType>? onAddChart,
    List<String>? nplLogoAssets,
    List<String>? flagAssets,
    List<String>? premierLeagueAssets,
    List<String>? laligaAssets,
    List<String>? socialAssets,
    required VoidCallback onPickGallery,
    PhotoSearchService? photoService,
  }) {
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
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
          onAddLogoPath: onAddLogoPath,
          onSelectMockup: onSelectMockup,
          onAddFrame: onAddFrame,
          onAddGradient: onAddGradient,
          onAddChart: onAddChart,
          nplLogoAssets: nplLogoAssets,
          flagAssets: flagAssets,
          premierLeagueAssets: premierLeagueAssets,
          laligaAssets: laligaAssets,
          socialAssets: socialAssets,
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
  String _searchFilterTab = 'All';
  final Map<String, GlobalKey> _searchTabKeys = {
    for (final tab in _searchFilterTabs) tab: GlobalKey(),
  };
  List<RecentElementEntry> _recents = const <RecentElementEntry>[];
  List<String> _nplLogos = const <String>[];
  List<String> _flags = const <String>[];
  List<String> _premierLeague = const <String>[];
  List<String> _laliga = const <String>[];
  List<String> _social = const <String>[];

  Timer? _debounce;
  List<RemotePhoto> _photos = const <RemotePhoto>[];
  List<RemotePhoto> _recommendedPhotos = const <RemotePhoto>[];
  List<RemotePhoto> _trendingPhotos = const <RemotePhoto>[];
  bool _loadingPhotoFeeds = false;
  String _lastPhotoQuery = '';
  bool _loadingPhotos = false;
  String? _photoError;
  String? _downloadingPhotoId;

  @override
  void initState() {
    super.initState();
    _loadRecents();
    final providedLogos = widget.nplLogoAssets;
    final providedFlags = widget.flagAssets;
    final providedPl = widget.premierLeagueAssets;
    final providedLaliga = widget.laligaAssets;
    final providedSocial = widget.socialAssets;
    if (providedLogos != null) _nplLogos = providedLogos;
    if (providedFlags != null) _flags = sortFlagAssets(providedFlags);
    if (providedPl != null) _premierLeague = providedPl;
    if (providedLaliga != null) _laliga = providedLaliga;
    if (providedSocial != null) _social = providedSocial;
    if (providedLogos == null ||
        providedFlags == null ||
        providedPl == null ||
        providedLaliga == null ||
        providedSocial == null) {
      unawaited(
        _loadBundledAssets(
          loadLogos: providedLogos == null,
          loadFlags: providedFlags == null,
          loadPremierLeague: providedPl == null,
          loadLaliga: providedLaliga == null,
          loadSocial: providedSocial == null,
        ),
      );
    }
  }

  Future<void> _loadBundledAssets({
    required bool loadLogos,
    required bool loadFlags,
    required bool loadPremierLeague,
    required bool loadLaliga,
    required bool loadSocial,
  }) async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final all = manifest.listAssets();
      List<String> pick(String prefix) => all
          .where((path) {
            if (!path.startsWith(prefix)) return false;
            final lower = path.toLowerCase();
            return _bundledImageExtensions.any(lower.endsWith);
          })
          .toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      final logos = loadLogos ? pick(_nplLogosPrefix) : null;
      final flags = loadFlags ? sortFlagAssets(pick(_flagsPrefix)) : null;
      final pl = loadPremierLeague ? pick(_premierLeaguePrefix) : null;
      final laliga = loadLaliga ? pick(_laligaPrefix) : null;
      final social = loadSocial ? pick(_socialPrefix) : null;
      if (!mounted) return;
      setState(() {
        if (logos != null) _nplLogos = logos;
        if (flags != null) _flags = flags;
        if (pl != null) _premierLeague = pl;
        if (laliga != null) _laliga = laliga;
        if (social != null) _social = social;
      });
    } catch (_) {
      // Asset manifest unavailable in minimal test harnesses.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    if (widget.photoService == null) _photoService.close();
    super.dispose();
  }

  Future<void> _loadRecents() async {
    final loaded = await RecentElementsStore.load();
    if (!mounted) return;
    setState(() => _recents = loaded);
  }

  void _recordAndClose(RecentElementEntry entry, VoidCallback apply) {
    unawaited(RecentElementsStore.record(entry));
    if (widget.closeOnSelect) Navigator.of(context).pop();
    apply();
  }

  void _openView(_ElementsView view) {
    setState(() {
      _view = view;
      _searchFilterTab = 'All';
    });
    if (view == _ElementsView.photos) {
      if (_query.trim().isNotEmpty) {
        _searchPhotos(_query.trim());
      } else if (_recommendedPhotos.isEmpty &&
          _trendingPhotos.isEmpty &&
          !_loadingPhotoFeeds) {
        _loadPhotoFeeds();
      }
    }
  }

  List<RecentElementEntry> get _recentPhotos => _recents
      .where(
        (r) =>
            r.kind == RecentElementKind.photo &&
            !r.value.startsWith('asset:$_nplLogosPrefix') &&
            !r.value.startsWith('asset:$_premierLeaguePrefix') &&
            !r.value.startsWith('asset:$_laligaPrefix') &&
            !r.value.startsWith('asset:$_socialPrefix') &&
            !r.value.startsWith('asset:$_flagsPrefix'),
      )
      .toList();

  Future<void> _loadPhotoFeeds() async {
    setState(() {
      _loadingPhotoFeeds = true;
      _photoError = null;
    });
    try {
      final results = await Future.wait([
        _photoService.search('Nepal mountains landscape'),
        _photoService.search('minimal aesthetic background'),
      ]);
      if (!mounted) return;
      setState(() {
        _recommendedPhotos = results[0];
        _trendingPhotos = results[1];
        _loadingPhotoFeeds = false;
        if (_recommendedPhotos.isEmpty && _trendingPhotos.isEmpty) {
          _photoError = 'No photos found right now. Try searching above.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingPhotoFeeds = false;
        _photoError = 'Could not load photos. Check your connection.';
      });
    }
  }

  void _onQueryChanged(String value) {
    final q = value.trim();
    setState(() {
      _query = value;
      if (q.isEmpty) _searchFilterTab = 'All';
    });
    if (_view == _ElementsView.photos || _view == _ElementsView.home) {
      _debounce?.cancel();
      if (q.isEmpty) {
        setState(() {
          _photos = const <RemotePhoto>[];
          _lastPhotoQuery = '';
          _photoError = null;
        });
        if (_view == _ElementsView.photos &&
            _recommendedPhotos.isEmpty &&
            _trendingPhotos.isEmpty &&
            !_loadingPhotoFeeds) {
          _loadPhotoFeeds();
        }
      } else if (q.length >= 3) {
        _debounce = Timer(
          const Duration(milliseconds: 700),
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
      // Clear the spinner before handing off: with closeOnSelect false the
      // panel stays open and a stuck id blocks every later photo tap.
      setState(() => _downloadingPhotoId = null);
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
        final isContain =
            entry.value.startsWith('asset:$_nplLogosPrefix') ||
            entry.value.startsWith('asset:$_premierLeaguePrefix') ||
            entry.value.startsWith('asset:$_laligaPrefix') ||
            entry.value.startsWith('asset:$_socialPrefix') ||
            entry.value.startsWith('asset:$_flagsPrefix');
        final addFn = isContain
            ? (widget.onAddLogoPath ?? widget.onAddPhotoPath)
            : widget.onAddPhotoPath;
        _recordAndClose(entry, () => addFn(entry.value));
      case RecentElementKind.mockup:
        final scene = mockupScenes
            .where((s) => s.id == entry.value)
            .firstOrNull;
        if (scene != null) {
          _recordAndClose(entry, () => widget.onSelectMockup?.call(scene));
        }
      case RecentElementKind.frame:
        final frame = findFrameDefinition(entry.value);
        if (frame != null) {
          _recordAndClose(entry, () => widget.onAddFrame?.call(frame));
        }
      case RecentElementKind.gradient:
        final preset = findGradientPreset(entry.value);
        if (preset != null) {
          _recordAndClose(entry, () => widget.onAddGradient?.call(preset));
        }
    }
  }

  Widget _shapeTile(ShapeDefinition def) => ShapeElementTile(
    definition: def,
    onTap: () => _recordAndClose(
      RecentElementEntry(
        kind: RecentElementKind.shape,
        value: def.shape.name,
        label: def.label,
      ),
      () => widget.onAddShape(def.shape),
    ),
  );

  Widget _gridTile(
    GridDefinition grid, {
    double width = 120,
    double height = 100,
    bool expanded = false,
  }) => GridElementTile(
    grid: grid,
    width: width,
    height: height,
    expanded: expanded,
    onTap: () => _recordAndClose(
      RecentElementEntry(
        kind: RecentElementKind.grid,
        value: grid.id,
        label: grid.label,
      ),
      () => widget.onAddGrid(grid),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final placeholder = switch (_view) {
      _ElementsView.home => 'Search shapes, grids, photos, logos, flags…',
      _ElementsView.shapes => 'Search shapes…',
      _ElementsView.graphics => 'Search graphics…',
      _ElementsView.photos => 'Search photos (Wikimedia / Openverse)…',
      _ElementsView.grids => 'Search grids…',
      _ElementsView.nplLogos => 'Search NPL logos…',
      _ElementsView.flags => 'Search flags…',
      _ElementsView.premierLeague => 'Search Premier League…',
      _ElementsView.laliga => 'Search LaLiga…',
      _ElementsView.social => 'Search social icons…',
      _ElementsView.gradients => 'Search gradients…',
      _ElementsView.mockups => 'Search mockups…',
      _ElementsView.frames => 'Search frames…',
      _ElementsView.charts => 'Search charts…',
    };

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                _view == _ElementsView.home ? 16 : 4,
                6,
                16,
                0,
              ),
              child: Row(
                children: [
                  if (_view != _ElementsView.home)
                    IconButton(
                      icon: const Icon(
                        TablerIcons.chevronLeft,
                        size: 22,
                      ),
                      tooltip: 'Back',
                      onPressed: () => setState(() {
                        final backToGraphics =
                            _view == _ElementsView.nplLogos ||
                            _view == _ElementsView.flags ||
                            _view == _ElementsView.premierLeague ||
                            _view == _ElementsView.laliga ||
                            _view == _ElementsView.social ||
                            _view == _ElementsView.gradients;
                        _view = backToGraphics
                            ? _ElementsView.graphics
                            : _ElementsView.home;
                        _searchFilterTab = 'All';
                      }),
                    ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: _onQuerySubmitted,
                      style: TextStyle(
                        fontSize: 15,
                        color: theme.colorScheme.onSurface,
                      ),
                      decoration: InputDecoration(
                        hintText: placeholder,
                        hintStyle: TextStyle(
                          fontSize: 15,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        prefixIcon: Icon(
                          TablerIcons.search,
                          size: 20,
                          color: theme.colorScheme.onSurface,
                        ),
                        suffixIcon: _query.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Clear',
                                icon: Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                  child: Icon(
                                    TablerIcons.x,
                                    size: 13,
                                    color: theme.colorScheme.surface,
                                  ),
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  _onQueryChanged('');
                                },
                              ),
                        filled: false,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.outlineVariant,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: theme.colorScheme.primary,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_view == _ElementsView.home && _query.trim().isNotEmpty)
              _buildSearchTabBar(theme)
            else
              const SizedBox(height: 12),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                // Keep only the incoming view mounted: two live ListViews
                // would fight over the shared sheet scroll controller.
                layoutBuilder: (current, _) =>
                    current ?? const SizedBox.shrink(),
                child: switch (_view) {
                  _ElementsView.home => _buildHome(theme),
                  _ElementsView.shapes => _buildShapesView(),
                  _ElementsView.graphics => _buildGraphicsView(theme),
                  _ElementsView.photos => ElementsPhotosView(
                    key: const ValueKey('elements_photos'),
                    photos: _photos,
                    loading: _loadingPhotos,
                    lastQuery: _lastPhotoQuery,
                    error: _photoError,
                    downloadingPhotoId: _downloadingPhotoId,
                    searchActive: _query.trim().isNotEmpty,
                    recentPhotos: _recentPhotos,
                    recommendedPhotos: _recommendedPhotos,
                    trendingPhotos: _trendingPhotos,
                    loadingFeeds: _loadingPhotoFeeds,
                    onSelectRecent: _applyRecent,
                    scrollController: widget.scrollController,
                    scrollPhysics: widget.scrollPhysics,
                    onTopicSelected: (topic) {
                      _searchController.text = topic;
                      _query = topic;
                      _searchPhotos(topic);
                    },
                    onRetry: () {
                      final q = _query.trim();
                      if (q.isNotEmpty) {
                        _searchPhotos(q);
                      } else {
                        _loadPhotoFeeds();
                      }
                    },
                    onSelectPhoto: _selectRemotePhoto,
                    onPickGallery: () {
                      if (widget.closeOnSelect) Navigator.of(context).pop();
                      widget.onPickGallery();
                    },
                  ),
                  _ElementsView.grids => _buildGridsView(theme),
                  _ElementsView.frames => _buildFramesView(theme),
                  _ElementsView.charts => _buildChartsView(theme),
                  _ElementsView.nplLogos => _buildAssetGridView(
                    theme,
                    viewKey: 'elements_npl_logos',
                    assets: _nplLogos,
                    labelFor: formatNplLogoLabel,
                    emptyIcon: TablerIcons.trophy,
                    emptyIconColor: const Color(0xFFB45309),
                    emptyTitle: 'No NPL logos yet',
                    emptySubtitle:
                        'Paste PNG, JPG, WebP, or SVG files into assets/npl_logos/ and they will appear here automatically.',
                    noMatchLabel: 'logos',
                  ),
                  _ElementsView.flags => _buildAssetGridView(
                    theme,
                    viewKey: 'elements_flags',
                    assets: _flags,
                    labelFor: flagDisplayName,
                    matchesQuery: _matchesFlag,
                    emptyIcon: TablerIcons.flag,
                    emptyIconColor: const Color(0xFF0F766E),
                    emptyTitle: 'No flags yet',
                    emptySubtitle:
                        'Paste PNG, JPG, WebP, or SVG files into assets/flags/ and they will appear here automatically.',
                    noMatchLabel: 'flags',
                  ),
                  _ElementsView.premierLeague => _buildAssetGridView(
                    theme,
                    viewKey: 'elements_premier_league',
                    assets: _premierLeague,
                    labelFor: formatNplLogoLabel,
                    emptyIcon: TablerIcons.shield,
                    emptyIconColor: const Color(0xFF38003C),
                    emptyTitle: 'No Premier League logos yet',
                    emptySubtitle:
                        'Paste PNG, JPG, WebP, or SVG files into assets/premier_league/ and they will appear here automatically.',
                    noMatchLabel: 'logos',
                  ),
                  _ElementsView.laliga => _buildAssetGridView(
                    theme,
                    viewKey: 'elements_laliga',
                    assets: _laliga,
                    labelFor: formatNplLogoLabel,
                    emptyIcon: TablerIcons.shield,
                    emptyIconColor: const Color(0xFFFF4B44),
                    emptyTitle: 'No LaLiga logos yet',
                    emptySubtitle:
                        'Paste PNG, JPG, WebP, or SVG files into assets/laliga/ and they will appear here automatically.',
                    noMatchLabel: 'logos',
                  ),
                  _ElementsView.social => _buildAssetGridView(
                    theme,
                    viewKey: 'elements_social',
                    assets: _social,
                    labelFor: formatSocialIconLabel,
                    emptyIcon: TablerIcons.share,
                    emptyIconColor: const Color(0xFF2563EB),
                    emptyTitle: 'No social icons yet',
                    emptySubtitle:
                        'Paste PNG, JPG, WebP, or SVG files into assets/social/ and they will appear here automatically.',
                    noMatchLabel: 'icons',
                  ),
                  _ElementsView.gradients => _buildGradientsGridView(theme),
                  _ElementsView.mockups => _buildMockupsView(theme),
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
    if (trimmed.isNotEmpty) return _buildSearchResults(theme, trimmed);

    return ListView(
      key: const ValueKey('elements_home'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (_recents.isNotEmpty) ...[
          const SectionHeader(title: 'Recently used'),
          const SizedBox(height: 10),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _recents.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => RecentElementTile(
                entry: _recents[i],
                onTap: () => _applyRecent(_recents[i]),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        const SectionHeader(title: 'Browse categories'),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: ElementCategoryCard(
                icon: TablerIcons.category2,
                label: 'Shapes',
                accent: const Color(0xFF06B6D4),
                imageAsset: 'assets/elements/shapes.webp',
                onTap: () => _openView(_ElementsView.shapes),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElementCategoryCard(
                icon: TablerIcons.sparkles,
                label: 'Graphics',
                accent: const Color(0xFFF97316),
                imageAsset: 'assets/elements/graphics.webp',
                onTap: () => _openView(_ElementsView.graphics),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElementCategoryCard(
                icon: TablerIcons.photo,
                label: 'Photos',
                accent: const Color(0xFF2563EB),
                imageAsset: 'assets/elements/photos.webp',
                onTap: () => _openView(_ElementsView.photos),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElementCategoryCard(
                icon: TablerIcons.layoutGrid,
                label: 'Grids',
                accent: const Color(0xFFC026D3),
                imageAsset: 'assets/elements/grids.webp',
                onTap: () => _openView(_ElementsView.grids),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElementCategoryCard(
                icon: TablerIcons.deviceMobile,
                label: 'Mockups',
                accent: const Color(0xFF0D9488),
                imageAsset: 'assets/elements/mockups.webp',
                onTap: () => _openView(_ElementsView.mockups),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElementCategoryCard(
                icon: TablerIcons.frame,
                label: 'Frames',
                accent: const Color(0xFF16A34A),
                imageAsset: 'assets/elements/frames.webp',
                onTap: () => _openView(_ElementsView.frames),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: ElementCategoryCard(
                icon: TablerIcons.chartBar,
                label: 'Charts',
                accent: const Color(0xFF0891B2),
                imageAsset: 'assets/elements/charts.webp',
                onTap: () => _openView(_ElementsView.charts),
              ),
            ),
            const SizedBox(width: 8),
            const Spacer(),
            const SizedBox(width: 8),
            const Spacer(),
          ],
        ),
        const SizedBox(height: 22),
      ],
    );
  }

  bool _isGraphicAssetPath(String value) =>
      value.startsWith('asset:$_nplLogosPrefix') ||
      value.startsWith('asset:$_flagsPrefix') ||
      value.startsWith('asset:$_premierLeaguePrefix') ||
      value.startsWith('asset:$_laligaPrefix') ||
      value.startsWith('asset:$_socialPrefix');

  Widget _buildGraphicsView(ThemeData theme) {
    final q = _query.trim();
    final lowerQ = q.toLowerCase();
    final recentGraphics = q.isEmpty
        ? _recents
            .where(
              (r) =>
                  (r.kind == RecentElementKind.photo &&
                      _isGraphicAssetPath(r.value)) ||
                  r.kind == RecentElementKind.gradient,
            )
            .toList()
        : const <RecentElementEntry>[];

    final nplMatches = _nplLogos
        .where(
          (p) =>
              _matchesNplGroup(lowerQ) ||
              formatNplLogoLabel(p).toLowerCase().contains(lowerQ),
        )
        .toList();
    final flagMatches = _flags
        .where(
          (p) =>
              lowerQ.isEmpty ||
              'flags'.contains(lowerQ) ||
              _matchesFlag(p, lowerQ),
        )
        .toList();
    final plMatches = _premierLeague
        .where(
          (p) =>
              lowerQ.isEmpty ||
              'premier league'.contains(lowerQ) ||
              formatNplLogoLabel(p).toLowerCase().contains(lowerQ),
        )
        .toList();
    final laligaMatches = _laliga
        .where(
          (p) =>
              lowerQ.isEmpty ||
              'laliga'.contains(lowerQ) ||
              formatNplLogoLabel(p).toLowerCase().contains(lowerQ),
        )
        .toList();
    final socialMatches = _social
        .where(
          (p) =>
              lowerQ.isEmpty ||
              'social media icons'.contains(lowerQ) ||
              formatSocialIconLabel(p).toLowerCase().contains(lowerQ),
        )
        .toList();
    final gradientMatches = widget.onAddGradient == null
        ? const <GradientPreset>[]
        : elementGradients.where((g) => g.matches(q)).toList();

    final hasAny =
        gradientMatches.isNotEmpty ||
        socialMatches.isNotEmpty ||
        nplMatches.isNotEmpty ||
        flagMatches.isNotEmpty ||
        plMatches.isNotEmpty ||
        laligaMatches.isNotEmpty;

    Widget sectionRow({
      required String title,
      required List<String> assets,
      required _ElementsView viewAll,
      required Widget Function(String path) tileBuilder,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            actionLabel: 'See all',
            onAction: () => _openView(viewAll),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 98,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: assets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) =>
                  SizedBox(width: 78, child: tileBuilder(assets[i])),
            ),
          ),
          const SizedBox(height: 22),
        ],
      );
    }

    return ListView(
      key: const ValueKey('elements_graphics'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (recentGraphics.isNotEmpty) ...[
          const SectionHeader(title: 'Recently used'),
          const SizedBox(height: 10),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recentGraphics.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => RecentElementTile(
                entry: recentGraphics[i],
                onTap: () => _applyRecent(recentGraphics[i]),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (!hasAny)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
            child: Text(
              q.isEmpty
                  ? 'No graphics added yet.'
                  : 'No graphics match "$q"',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          )
        else ...[
          if (gradientMatches.isNotEmpty) ...[
            SectionHeader(
              title: 'Gradients',
              actionLabel: 'See all',
              onAction: () => _openView(_ElementsView.gradients),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 98,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: gradientMatches.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final preset = gradientMatches[i];
                  return SizedBox(
                    width: 78,
                    child: GradientPresetTile(
                      preset: preset,
                      onTap: () => _recordAndClose(
                        RecentElementEntry(
                          kind: RecentElementKind.gradient,
                          value: preset.id,
                          label: preset.label,
                        ),
                        () => widget.onAddGradient?.call(preset),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 22),
          ],
          if (socialMatches.isNotEmpty)
            sectionRow(
              title: 'Social Media',
              assets: socialMatches,
              viewAll: _ElementsView.social,
              tileBuilder: (p) => _assetTile(p, labelFor: formatSocialIconLabel),
            ),
          if (nplMatches.isNotEmpty)
            sectionRow(
              title: 'NPL Logos',
              assets: nplMatches,
              viewAll: _ElementsView.nplLogos,
              tileBuilder: _nplLogoTile,
            ),
          if (flagMatches.isNotEmpty)
            sectionRow(
              title: 'Flags',
              assets: flagMatches,
              viewAll: _ElementsView.flags,
              tileBuilder: (p) => _assetTile(p, labelFor: flagDisplayName),
            ),
          if (plMatches.isNotEmpty)
            sectionRow(
              title: 'Premier League',
              assets: plMatches,
              viewAll: _ElementsView.premierLeague,
              tileBuilder: (p) => _assetTile(p, labelFor: formatNplLogoLabel),
            ),
          if (laligaMatches.isNotEmpty)
            sectionRow(
              title: 'LaLiga',
              assets: laligaMatches,
              viewAll: _ElementsView.laliga,
              tileBuilder: (p) => _assetTile(p, labelFor: formatNplLogoLabel),
            ),
        ],
      ],
    );
  }

  Widget _buildSearchTabBar(ThemeData theme) {
    return Container(
      height: 44,
      margin: const EdgeInsets.only(top: 6),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _searchFilterTabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 18),
        itemBuilder: (context, i) {
          final tab = _searchFilterTabs[i];
          final active = _searchFilterTab == tab;
          final tabKey = _searchTabKeys[tab]!;
          return GestureDetector(
            key: tabKey,
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() => _searchFilterTab = tab);
              final ctx = tabKey.currentContext;
              if (ctx != null) {
                Scrollable.ensureVisible(
                  ctx,
                  alignmentPolicy:
                      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                );
              }
            },
            child: IntrinsicWidth(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Text(
                      tab,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                        color: active
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 2.5,
                    decoration: BoxDecoration(
                      color: active
                          ? theme.colorScheme.primary
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(2),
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

  Widget _remotePhotoTile(ThemeData theme, RemotePhoto photo) {
    final busy = _downloadingPhotoId == photo.id;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Material(
            color: theme.colorScheme.surfaceContainerHighest,
            child: InkWell(
              onTap: busy ? null : () => _selectRemotePhoto(photo),
              child: Image.network(
                photo.thumbnailUrl,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.35),
                cacheWidth: 400,
                errorBuilder: (_, _, _) => Center(
                  child: Icon(
                    TablerIcons.photo,
                    color: theme.colorScheme.onSurfaceVariant,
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
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _frameTile(FrameDefinition frame) {
    final frameW = (82 * frame.aspectRatio).clamp(48.0, 128.0);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _recordAndClose(
        RecentElementEntry(
          kind: RecentElementKind.frame,
          value: frame.id,
          label: frame.label,
        ),
        () => widget.onAddFrame?.call(frame),
      ),
      child: SizedBox(
        width: frameW,
        height: 82,
        child: Center(
          child: AspectRatio(
            aspectRatio: frame.aspectRatio,
            child: FrameGraphic(
              frame: frame,
              child: const SizedBox.expand(
                child: CustomPaint(painter: CanvaPlaceholderPainter()),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _chartTile(ThemeData theme, ChartDefinition def) {
    return SizedBox(
      width: 104,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          if (widget.closeOnSelect) Navigator.of(context).pop();
          widget.onAddChart?.call(def.type);
        },
        child: Column(
          children: [
            Container(
              height: 76,
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: SizedBox.expand(
                child: CustomPaint(
                  painter: ChartPainter(
                    chartType: def.type,
                    data: defaultChartData,
                    showLabels: false,
                    showValues: false,
                    textColor: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              def.label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: theme.colorScheme.onSurface,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(ThemeData theme, String query) {
    final lowerQ = query.toLowerCase();
    final shapes = elementShapes.where((s) => s.matches(query)).toList();
    final grids = elementGrids.where((g) => g.matches(query)).toList();
    final logos = _nplLogos
        .where(
          (p) =>
              _matchesNplGroup(lowerQ) ||
              formatNplLogoLabel(p).toLowerCase().contains(lowerQ),
        )
        .toList();
    final flags = _flags.where((p) => _matchesFlag(p, lowerQ)).toList();
    final premierLeague = _premierLeague
        .where((p) => formatNplLogoLabel(p).toLowerCase().contains(lowerQ))
        .toList();
    final laliga = _laliga
        .where((p) => formatNplLogoLabel(p).toLowerCase().contains(lowerQ))
        .toList();
    final social = _social
        .where((p) => formatSocialIconLabel(p).toLowerCase().contains(lowerQ))
        .toList();
    final gradients = widget.onAddGradient == null
        ? const <GradientPreset>[]
        : elementGradients.where((g) => g.matches(query)).toList();
    final mockups = mockupScenes.where((s) => s.matches(lowerQ)).toList();
    final frames = widget.onAddFrame == null
        ? const <FrameDefinition>[]
        : elementFrames.where((f) => f.matches(query)).toList();
    final charts = widget.onAddChart == null
        ? const <ChartDefinition>[]
        : elementCharts.where((c) => c.matches(query)).toList();

    final graphicTiles = <Widget>[
      for (final p in flags) _assetTile(p, labelFor: flagDisplayName),
      for (final p in logos) _nplLogoTile(p),
      for (final p in premierLeague)
        _assetTile(p, labelFor: formatNplLogoLabel),
      for (final p in laliga) _assetTile(p, labelFor: formatNplLogoLabel),
      for (final p in social) _assetTile(p, labelFor: formatSocialIconLabel),
      for (final preset in gradients)
        GradientPresetTile(
          preset: preset,
          onTap: () => _recordAndClose(
            RecentElementEntry(
              kind: RecentElementKind.gradient,
              value: preset.id,
              label: preset.label,
            ),
            () => widget.onAddGradient?.call(preset),
          ),
        ),
    ];

    final hasPhotosForQuery = _lastPhotoQuery == query && _photos.isNotEmpty;
    final hasAnyLocal =
        graphicTiles.isNotEmpty ||
        shapes.isNotEmpty ||
        grids.isNotEmpty ||
        mockups.isNotEmpty ||
        frames.isNotEmpty ||
        charts.isNotEmpty;

    Widget horizontalSection({
      required String title,
      required String tab,
      required double height,
      required int count,
      required IndexedWidgetBuilder itemBuilder,
      double spacing = 10,
      VoidCallback? onSeeAll,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: title,
            actionLabel: 'See all',
            onAction: onSeeAll ?? () => setState(() => _searchFilterTab = tab),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: height,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: count,
              separatorBuilder: (_, _) => SizedBox(width: spacing),
              itemBuilder: itemBuilder,
            ),
          ),
          const SizedBox(height: 22),
        ],
      );
    }

    Widget emptyTab(String label) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Text(
        'No $label match "$query"',
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        textAlign: TextAlign.center,
      ),
    );

    if (_searchFilterTab != 'All') {
      return ListView(
        key: ValueKey('elements_search_$_searchFilterTab'),
        controller: widget.scrollController,
        physics: widget.scrollPhysics,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        children: switch (_searchFilterTab) {
          'Graphics' => [
            if (graphicTiles.isEmpty)
              emptyTab('graphics')
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: graphicTiles.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemBuilder: (_, i) => graphicTiles[i],
              ),
          ],
          'Photos' => [
            if (_loadingPhotos && _lastPhotoQuery == query)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (hasPhotosForQuery)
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
              )
            else
              _photoSearchCallout(theme, query),
          ],
          'Shapes' => [
            if (shapes.isEmpty)
              emptyTab('shapes')
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [for (final s in shapes) _shapeTile(s)],
              ),
          ],
          'Grids' => [
            if (grids.isEmpty)
              emptyTab('grids')
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final g in grids) _gridTile(g, width: 92, height: 84),
                ],
              ),
          ],
          'Mockups' => [
            if (mockups.isEmpty)
              emptyTab('mockups')
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final scene in mockups)
                    SizedBox(
                      width: (96 * scene.aspectRatio).clamp(76.0, 132.0),
                      height: 118,
                      child: MockupCard(
                        scene: scene,
                        onTap: () => _recordAndClose(
                          RecentElementEntry(
                            kind: RecentElementKind.mockup,
                            value: scene.id,
                            label: scene.name,
                          ),
                          () => widget.onSelectMockup?.call(scene),
                        ),
                      ),
                    ),
                ],
              ),
          ],
          'Frames' => [
            if (frames.isEmpty)
              emptyTab('frames')
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [for (final frame in frames) _frameTile(frame)],
              ),
          ],
          'Charts' => [
            if (charts.isEmpty)
              emptyTab('charts')
            else
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [for (final c in charts) _chartTile(theme, c)],
              ),
          ],
          _ => const [],
        },
      );
    }

    return ListView(
      key: const ValueKey('elements_search'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
      children: [
        if (graphicTiles.isNotEmpty)
          horizontalSection(
            title: 'Graphics',
            tab: 'Graphics',
            height: 100,
            count: graphicTiles.length,
            itemBuilder: (_, i) => SizedBox(width: 80, child: graphicTiles[i]),
          ),
        // Always surface Photos under All: live strip once loaded, otherwise
        // instant tap-to-search callout.
        SectionHeader(
          title: 'Photos',
          actionLabel: 'See all',
          onAction: () => _onQuerySubmitted(query),
        ),
        const SizedBox(height: 10),
        if (hasPhotosForQuery)
          SizedBox(
            height: 116,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => SizedBox(
                width: 140,
                child: _remotePhotoTile(theme, _photos[i]),
              ),
            ),
          )
        else if (_loadingPhotos && _lastPhotoQuery == query)
          const SizedBox(
            height: 76,
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else
          _photoSearchCallout(theme, query),
        const SizedBox(height: 22),
        if (shapes.isNotEmpty)
          horizontalSection(
            title: 'Shapes',
            tab: 'Shapes',
            height: 92,
            count: shapes.length,
            itemBuilder: (_, i) => _shapeTile(shapes[i]),
          ),
        if (grids.isNotEmpty)
          horizontalSection(
            title: 'Grids',
            tab: 'Grids',
            height: 88,
            count: grids.length,
            itemBuilder: (_, i) => _gridTile(grids[i], width: 92, height: 84),
          ),
        if (mockups.isNotEmpty)
          horizontalSection(
            title: 'Mockups',
            tab: 'Mockups',
            height: 118,
            count: mockups.length,
            itemBuilder: (_, i) {
              final scene = mockups[i];
              return SizedBox(
                width: (96 * scene.aspectRatio).clamp(76.0, 132.0),
                child: MockupCard(
                  scene: scene,
                  onTap: () => _recordAndClose(
                    RecentElementEntry(
                      kind: RecentElementKind.mockup,
                      value: scene.id,
                      label: scene.name,
                    ),
                    () => widget.onSelectMockup?.call(scene),
                  ),
                ),
              );
            },
          ),
        if (frames.isNotEmpty)
          horizontalSection(
            title: 'Frames',
            tab: 'Frames',
            height: 86,
            count: frames.length,
            spacing: 12,
            itemBuilder: (_, i) => _frameTile(frames[i]),
          ),
        if (charts.isNotEmpty)
          horizontalSection(
            title: 'Charts',
            tab: 'Charts',
            height: 102,
            count: charts.length,
            itemBuilder: (_, i) => _chartTile(theme, charts[i]),
          ),
        if (!hasAnyLocal && !hasPhotosForQuery && !_loadingPhotos)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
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

  Widget _buildShapesView() {
    final q = _query.trim();
    final recentShapes = q.isEmpty
        ? _recents
            .where((r) => r.kind == RecentElementKind.shape)
            .toList()
        : const <RecentElementEntry>[];
    final sections = <(String, List<ShapeDefinition>)>[
      for (final group in shapeGroups)
        () {
          final items = elementShapes
              .where((s) => s.group == group && s.matches(q))
              .toList();
          return (group, items);
        }(),
    ].where((entry) => entry.$2.isNotEmpty).toList();

    return ListView(
      key: const ValueKey('elements_shapes'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (recentShapes.isNotEmpty) ...[
          const SectionHeader(title: 'Recently used'),
          const SizedBox(height: 10),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recentShapes.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => RecentElementTile(
                entry: recentShapes[i],
                onTap: () => _applyRecent(recentShapes[i]),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
            child: Text(
              'No shapes match "$q"',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          )
        else
          for (final (group, items) in sections) ...[
            SectionHeader(title: group),
            const SizedBox(height: 10),
            SizedBox(
              height: 84,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) => _shapeTile(items[i]),
              ),
            ),
            const SizedBox(height: 18),
          ],
      ],
    );
  }

  Widget _buildGradientsGridView(ThemeData theme) {
    final q = _query.trim();
    final items = elementGradients.where((g) => g.matches(q)).toList();
    if (items.isEmpty) {
      return ListView(
        key: const ValueKey('elements_gradients_empty'),
        controller: widget.scrollController,
        physics: widget.scrollPhysics,
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
        children: [
          Icon(
            TablerIcons.palette,
            size: 38,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'No gradients match "$q"',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }
    return GridView.builder(
      key: const ValueKey('elements_gradients'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 10,
        childAspectRatio: 0.88,
      ),
      itemBuilder: (context, i) {
        final preset = items[i];
        return GradientPresetTile(
          preset: preset,
          onTap: () => _recordAndClose(
            RecentElementEntry(
              kind: RecentElementKind.gradient,
              value: preset.id,
              label: preset.label,
            ),
            () => widget.onAddGradient?.call(preset),
          ),
        );
      },
    );
  }

  Widget _buildFramesView(ThemeData theme) {
    final q = _query.trim();
    final recentFrames = q.isEmpty
        ? _recents
            .where((r) => r.kind == RecentElementKind.frame)
            .toList()
        : const <RecentElementEntry>[];
    final sections = <(String, List<FrameDefinition>)>[
      for (final group in frameGroups)
        () {
          final items = elementFrames
              .where((f) => f.group == group && f.matches(q))
              .toList();
          return (group, items);
        }(),
    ].where((entry) => entry.$2.isNotEmpty).toList();

    if (sections.isEmpty) {
      return ListView(
        key: const ValueKey('elements_frames_empty'),
        controller: widget.scrollController,
        physics: widget.scrollPhysics,
        padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
        children: [
          Icon(
            TablerIcons.frame,
            size: 38,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            'No frames match "$q"',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Try "circle", "polaroid", "phone", or "paper".',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    return ListView(
      key: const ValueKey('elements_frames'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (recentFrames.isNotEmpty) ...[
          const SectionHeader(title: 'Recently used'),
          const SizedBox(height: 10),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recentFrames.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => RecentElementTile(
                entry: recentFrames[i],
                onTap: () => _applyRecent(recentFrames[i]),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        for (final (group, items) in sections) ...[
          SectionHeader(title: group),
          const SizedBox(height: 10),
          SizedBox(
            height: 92,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final frame = items[i];
                final frameW = (82 * frame.aspectRatio).clamp(48.0, 128.0);
                return InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _recordAndClose(
                    RecentElementEntry(
                      kind: RecentElementKind.frame,
                      value: frame.id,
                      label: frame.label,
                    ),
                    () => widget.onAddFrame?.call(frame),
                  ),
                  child: SizedBox(
                    width: frameW,
                    height: 82,
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: frame.aspectRatio,
                        child: FrameGraphic(
                          frame: frame,
                          child: const SizedBox.expand(
                            child: CustomPaint(
                              painter: CanvaPlaceholderPainter(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ],
    );
  }

  Widget _buildChartsView(ThemeData theme) {
    final q = _query.trim();
    final sections = <(String, List<ChartDefinition>)>[
      for (final group in chartGroups)
        () {
          final items = elementCharts
              .where((c) => c.group == group && c.matches(q))
              .toList();
          return (group, items);
        }(),
    ].where((entry) => entry.$2.isNotEmpty).toList();

    return ListView(
      key: const ValueKey('elements_charts'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (widget.onAddChart == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'Charts are available inside the canvas editor.',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          )
        else if (sections.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Text(
              'No charts match "$q"',
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          )
        else
          for (final (group, items) in sections) ...[
            SectionHeader(title: group),
            const SizedBox(height: 10),
            SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final def = items[i];
                  return SizedBox(
                    width: 104,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        if (widget.closeOnSelect) Navigator.of(context).pop();
                        widget.onAddChart?.call(def.type);
                      },
                      child: Column(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: SizedBox.expand(
                                child: CustomPaint(
                                  painter: ChartPainter(
                                    chartType: def.type,
                                    data: defaultChartData,
                                    showLabels: false,
                                    showValues: false,
                                    textColor: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            def.label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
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
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: grids.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.90,
          ),
          itemBuilder: (context, i) => _gridTile(grids[i], expanded: true),
        ),
      ],
    );
  }

  bool _matchesFlag(String assetPath, String lowerQuery) {
    return flagDisplayName(assetPath).toLowerCase().contains(lowerQuery) ||
        flagCodeFromPath(assetPath).contains(lowerQuery);
  }

  Widget _buildMockupsView(ThemeData theme) {
    final q = _query.trim();
    final recentMockups = q.isEmpty
        ? _recents
            .where((r) => r.kind == RecentElementKind.mockup)
            .toList()
        : const <RecentElementEntry>[];
    final sections = <(String, List<MockupScene>)>[
      for (final group in mockupGroups)
        () {
          final items = mockupScenes
              .where((s) => s.category == group && s.matches(q))
              .toList();
          return (group, items);
        }(),
    ].where((entry) => entry.$2.isNotEmpty).toList();

    if (sections.isEmpty) {
      return ListView(
        key: const ValueKey('elements_mockups_empty'),
        controller: widget.scrollController,
        physics: widget.scrollPhysics,
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
        children: [
          const Icon(
            TablerIcons.deviceMobile,
            size: 36,
            color: Color(0xFF0F766E),
          ),
          const SizedBox(height: 12),
          Text(
            'No mockups match "$q"',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Try "smartphone", "laptop", or another name.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }
    return ListView(
      key: const ValueKey('elements_mockups'),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        if (recentMockups.isNotEmpty) ...[
          const SectionHeader(title: 'Recently used'),
          const SizedBox(height: 10),
          SizedBox(
            height: 108,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: recentMockups.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, i) => RecentElementTile(
                entry: recentMockups[i],
                onTap: () => _applyRecent(recentMockups[i]),
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
        for (final (group, items) in sections) ...[
          SectionHeader(title: group),
          const SizedBox(height: 10),
          SizedBox(
            height: 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, i) {
                final scene = items[i];
                final cardWidth = (96 * scene.aspectRatio).clamp(76.0, 132.0);
                return SizedBox(
                  width: cardWidth,
                  child: MockupCard(
                    scene: scene,
                    onTap: () => _recordAndClose(
                      RecentElementEntry(
                        kind: RecentElementKind.mockup,
                        value: scene.id,
                        label: scene.name,
                      ),
                      () => widget.onSelectMockup?.call(scene),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
        ],
      ],
    );
  }

  Widget _nplLogoTile(String assetPath) =>
      _assetTile(assetPath, labelFor: formatNplLogoLabel);

  Widget _assetTile(
    String assetPath, {
    required String Function(String) labelFor,
  }) {
    final label = labelFor(assetPath);
    final value = 'asset:$assetPath';
    final addFn = widget.onAddLogoPath ?? widget.onAddPhotoPath;
    void handleTap() => _recordAndClose(
      RecentElementEntry(
        kind: RecentElementKind.photo,
        value: value,
        label: label,
      ),
      () => addFn(value),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: handleTap,
      child: Column(
        children: [
          Expanded(
            child: Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: handleTap,
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Center(
                    child: ElementImage(
                      path: value,
                      fit: BoxFit.contain,
                      cacheWidth: 240,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildAssetGridView(
    ThemeData theme, {
    required String viewKey,
    required List<String> assets,
    required String Function(String) labelFor,
    bool Function(String assetPath, String lowerQuery)? matchesQuery,
    required IconData emptyIcon,
    required Color emptyIconColor,
    required String emptyTitle,
    required String emptySubtitle,
    required String noMatchLabel,
  }) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? assets
        : assets
              .where(
                (p) => matchesQuery != null
                    ? matchesQuery(p, q)
                    : labelFor(p).toLowerCase().contains(q),
              )
              .toList();

    if (filtered.isEmpty) {
      return ListView(
        key: ValueKey('${viewKey}_empty'),
        controller: widget.scrollController,
        physics: widget.scrollPhysics,
        padding: const EdgeInsets.fromLTRB(24, 36, 24, 24),
        children: [
          Icon(emptyIcon, size: 36, color: emptyIconColor),
          const SizedBox(height: 12),
          Text(
            q.isEmpty ? emptyTitle : 'No $noMatchLabel match "${_query.trim()}"',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            q.isEmpty ? emptySubtitle : 'Try another name.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return GridView.builder(
      key: ValueKey(viewKey),
      controller: widget.scrollController,
      physics: widget.scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: filtered.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, i) => _assetTile(filtered[i], labelFor: labelFor),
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
                TablerIcons.search,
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
                TablerIcons.chevronRight,
                color: Color(0xFF0E7490),
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
