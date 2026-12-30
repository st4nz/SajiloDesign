import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import '../data/element_catalog.dart';
import '../data/flag_names.dart';
import '../models/draft.dart';
import '../services/recent_searches_store.dart';
import '../services/template_interaction_store.dart';
import '../services/template_suggestions.dart';
import '../widgets/category_tile.dart';
import '../widgets/draft_options_sheet.dart';
import '../widgets/edited_time_text.dart';
import '../widgets/element_image.dart';
import '../widgets/elements_sheet.dart' show formatNplLogoLabel;
import '../widgets/empty_state_view.dart';
import '../widgets/recent_searches_strip.dart';
import '../widgets/rotating_search_hint.dart';
import '../widgets/template_options_sheet.dart';
import '../widgets/template_preview.dart';

part 'home/home_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.drafts,
    required this.onUseTemplate,
    this.onUseElement,
    required this.onOpenDraft,
    required this.onOpenDrafts,
    required this.onCreate,
    required this.onCreatePreset,
    this.onCreateCustom,
    required this.onOpenTemplates,
    required this.onOpenCategory,
    this.onBrowseTemplatesForPreset,
    this.onRenameDraft,
    this.onDownloadDraft,
    this.onDuplicateDraft,
    this.onSaveAsTemplateDraft,
    this.onShareTemplateDraft,
    this.onDeleteDraft,
    this.favoriteTemplateKeys = const {},
    this.interactions = TemplateInteractions.empty,
    this.onToggleFavoriteTemplate,
  });

  final List<Draft> drafts;
  final ValueChanged<TemplateItem> onUseTemplate;
  final ValueChanged<String>? onUseElement;
  final ValueChanged<Draft> onOpenDraft;
  final void Function(Draft draft, String newTitle)? onRenameDraft;
  final ValueChanged<Draft>? onDownloadDraft;
  final ValueChanged<Draft>? onDuplicateDraft;
  final ValueChanged<Draft>? onSaveAsTemplateDraft;
  final ValueChanged<Draft>? onShareTemplateDraft;
  final ValueChanged<Draft>? onDeleteDraft;
  final Set<String> favoriteTemplateKeys;
  final TemplateInteractions interactions;
  final ValueChanged<TemplateItem>? onToggleFavoriteTemplate;
  final VoidCallback onOpenDrafts;
  final VoidCallback onCreate;
  final ValueChanged<CanvasPreset> onCreatePreset;
  final VoidCallback? onCreateCustom;
  final VoidCallback onOpenTemplates;
  final ValueChanged<String> onOpenCategory;
  final ValueChanged<CanvasPreset>? onBrowseTemplatesForPreset;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

enum _HomeSearchFilter { all, templates, drafts, favorites, elements }

class _IndexedElement {
  const _IndexedElement({
    required this.assetPath,
    required this.label,
    required this.group,
  });

  final String assetPath;
  final String label;
  final String group;
}

class _HomeScreenState extends State<HomeScreen> {
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  _HomeSearchFilter _filter = _HomeSearchFilter.all;
  List<String> _recentSearches = const [];
  List<_IndexedElement> _elements = const [];
  bool _searchFocused = false;
  late List<Draft> _sortedDrafts = _sortDrafts(widget.drafts);
  List<TemplateItem>? _cachedSuggested;
  String? _cachedSuggestionReason;
  String? _cachedSearchKey;
  List<Draft>? _cachedSearchDrafts;
  List<Draft> _cachedMatchedDrafts = const [];
  List<TemplateItem> _cachedMatchedTemplates = const [];
  List<TemplateItem> _cachedMatchedFavorites = const [];
  List<_IndexedElement> _cachedMatchedElements = const [];
  Set<String>? _cachedSearchFavs;
  List<_IndexedElement>? _cachedSearchSourceElements;

  static List<Draft> _sortDrafts(List<Draft> drafts) =>
      [...drafts]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  void _invalidateSuggestions() {
    _cachedSuggested = null;
    _cachedSuggestionReason = null;
  }

  void _ensureSearchCached(String trimmedQuery) {
    if (trimmedQuery.isEmpty) return;
    if (_cachedSearchKey == trimmedQuery &&
        identical(_cachedSearchDrafts, _sortedDrafts) &&
        identical(_cachedSearchFavs, widget.favoriteTemplateKeys) &&
        identical(_cachedSearchSourceElements, _elements)) {
      return;
    }
    _cachedSearchKey = trimmedQuery;
    _cachedSearchDrafts = _sortedDrafts;
    _cachedSearchFavs = widget.favoriteTemplateKeys;
    _cachedSearchSourceElements = _elements;

    final scoredDrafts = <({Draft draft, int score})>[];
    for (final d in _sortedDrafts) {
      final score = fuzzyTextScore(
        d.title,
        trimmedQuery,
        extraTerms: [d.sizeLabel, if (d.category != null) d.category!],
      );
      if (score > 0) scoredDrafts.add((draft: d, score: score));
    }
    scoredDrafts.sort((a, b) => b.score.compareTo(a.score));
    _cachedMatchedDrafts = scoredDrafts.map((e) => e.draft).toList();

    final matchedTemplates = searchTemplates(templates, trimmedQuery);
    _cachedMatchedTemplates = matchedTemplates;
    _cachedMatchedFavorites = matchedTemplates
        .where((t) => widget.favoriteTemplateKeys.contains(t.key))
        .toList();

    final scoredElements = <({_IndexedElement item, int score})>[];
    for (final e in _elements) {
      final score = fuzzyTextScore(e.label, trimmedQuery, extraTerms: [e.group]);
      if (score > 0) scoredElements.add((item: e, score: score));
    }
    scoredElements.sort((a, b) => b.score.compareTo(a.score));
    _cachedMatchedElements = scoredElements.map((e) => e.item).take(24).toList();
  }

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocusChanged);
    unawaited(_loadRecentSearches());
    unawaited(_loadElementIndex());
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drafts != widget.drafts) {
      _sortedDrafts = _sortDrafts(widget.drafts);
      _invalidateSuggestions();
    } else if (oldWidget.favoriteTemplateKeys != widget.favoriteTemplateKeys ||
        oldWidget.interactions != widget.interactions) {
      _invalidateSuggestions();
    }
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    if (_searchFocused != _searchFocus.hasFocus) {
      setState(() => _searchFocused = _searchFocus.hasFocus);
    }
  }

  Future<void> _loadRecentSearches() async {
    final loaded = await RecentSearchesStore.load();
    if (mounted) {
      setState(() {
        _recentSearches = loaded;
        _invalidateSuggestions();
      });
    }
  }

  Future<void> _recordSearch(String query) async {
    if (query.trim().isEmpty) return;
    final next = await RecentSearchesStore.record(query);
    if (mounted) {
      setState(() {
        _recentSearches = next;
        _invalidateSuggestions();
      });
    }
  }

  Future<void> _clearRecentSearches() async {
    await RecentSearchesStore.clear();
    if (mounted) {
      setState(() {
        _recentSearches = const [];
        _invalidateSuggestions();
      });
    }
  }

  Future<void> _loadElementIndex() async {
    try {
      final all = await loadAssetManifestPaths();
      const exts = {'.png', '.jpg', '.jpeg', '.webp', '.svg'};
      final items = <_IndexedElement>[];
      void collect(String prefix, String group, String Function(String) label) {
        final paths = all
            .where(
              (p) =>
                  p.startsWith(prefix) &&
                  exts.any(p.toLowerCase().endsWith),
            )
            .toList()
          ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
        for (final p in paths) {
          items.add(_IndexedElement(assetPath: p, label: label(p), group: group));
        }
      }

      collect('assets/npl_logos/', 'NPL Logos', formatNplLogoLabel);
      collect('assets/premier_league/', 'Premier League', formatNplLogoLabel);
      collect('assets/laliga/', 'LaLiga', formatNplLogoLabel);
      final flagPaths = sortFlagAssets(
        all.where(
          (p) =>
              p.startsWith('assets/flags/') &&
              exts.any(p.toLowerCase().endsWith),
        ),
      );
      for (final p in flagPaths) {
        items.add(
          _IndexedElement(
            assetPath: p,
            label: flagDisplayName(p),
            group: 'Flags',
          ),
        );
      }
      if (mounted) setState(() => _elements = items);
    } catch (_) {
      // Asset manifest unavailable in minimal test harnesses.
    }
  }

  void _applyRecentQuery(String query) {
    _searchCtrl.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    setState(() => _query = query);
    unawaited(_recordSearch(query));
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

  @override
  void dispose() {
    _searchFocus.removeListener(_onSearchFocusChanged);
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onUseTemplate = widget.onUseTemplate;
    final onOpenDraft = widget.onOpenDraft;
    final onRenameDraft = widget.onRenameDraft;
    final onDownloadDraft = widget.onDownloadDraft;
    final onDuplicateDraft = widget.onDuplicateDraft;
    final onSaveAsTemplateDraft = widget.onSaveAsTemplateDraft;
    final onShareTemplateDraft = widget.onShareTemplateDraft;
    final onDeleteDraft = widget.onDeleteDraft;
    final onOpenDrafts = widget.onOpenDrafts;
    final onCreate = widget.onCreate;
    final onCreatePreset = widget.onCreatePreset;
    final onCreateCustom = widget.onCreateCustom;
    final onOpenTemplates = widget.onOpenTemplates;
    final onOpenCategory = widget.onOpenCategory;
    final recentDrafts = _sortedDrafts;
    final trimmedQuery = _query.trim();
    final isSearching = trimmedQuery.isNotEmpty;
    if (isSearching) _ensureSearchCached(trimmedQuery);
    final matchedDrafts = isSearching ? _cachedMatchedDrafts : const <Draft>[];
    final matchedTemplates = isSearching
        ? _cachedMatchedTemplates
        : const <TemplateItem>[];
    final matchedFavorites = isSearching
        ? _cachedMatchedFavorites
        : const <TemplateItem>[];
    final matchedElements = isSearching
        ? _cachedMatchedElements
        : const <_IndexedElement>[];
    final visibleDrafts =
        _filter == _HomeSearchFilter.all || _filter == _HomeSearchFilter.drafts
        ? matchedDrafts
        : const <Draft>[];
    final visibleTemplates = _filter == _HomeSearchFilter.favorites
        ? matchedFavorites
        : (_filter == _HomeSearchFilter.all ||
              _filter == _HomeSearchFilter.templates)
        ? matchedTemplates
        : const <TemplateItem>[];
    final visibleElements =
        _filter == _HomeSearchFilter.all ||
            _filter == _HomeSearchFilter.elements
        ? matchedElements
        : const <_IndexedElement>[];
    final suggested = isSearching
        ? const <TemplateItem>[]
        : (_cachedSuggested ??= TemplateSuggestions.ranked(
            templates,
            recentDrafts,
            favoriteKeys: widget.favoriteTemplateKeys,
            interactions: widget.interactions,
            recentSearches: _recentSearches,
          ));
    final suggestionReason = isSearching
        ? ''
        : (_cachedSuggestionReason ??= TemplateSuggestions.reason(
            recentDrafts,
          ));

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
            delegate: _HomeHeaderDelegate(
              theme: theme,
              scrollController: _scrollCtrl,
              onSearchTap: _jumpToSearch,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 66),

                  // Centered greeting headline above the search bar.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: 'What are you '),
                          TextSpan(
                            text: 'designing',
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              decoration: TextDecoration.underline,
                              decorationStyle: TextDecorationStyle.wavy,
                              decorationColor: theme.colorScheme.primary,
                              decorationThickness: 2,
                            ),
                          ),
                          const TextSpan(text: ' today?'),
                        ],
                      ),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontSize: 24,
                        height: 1.22,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),

          // Live inline search across drafts, templates, and elements.
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverToBoxAdapter(
              child: AnimatedContainer(
                key: const ValueKey('home_search_bar'),
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                constraints: const BoxConstraints(minHeight: 54),
                padding: const EdgeInsets.fromLTRB(18, 2, 10, 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: _searchFocused
                        ? theme.colorScheme.onSurface.withValues(alpha: 0.28)
                        : theme.colorScheme.outlineVariant,
                    width: _searchFocused ? 1.25 : 1.0,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: _searchFocused ? 0.09 : 0.06,
                      ),
                      blurRadius: _searchFocused ? 28 : 22,
                      offset: const Offset(0, 8),
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Icon(
                      TablerIcons.search,
                      size: 20,
                      color: _searchFocused
                          ? theme.colorScheme.onSurface
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          Positioned.fill(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: RotatingSearchHint(
                                controller: _searchCtrl,
                                hints: homeSearchHints,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontSize: 15,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ),
                          TextField(
                            controller: _searchCtrl,
                            focusNode: _searchFocus,
                            textInputAction: TextInputAction.search,
                            onChanged: (v) => setState(() {
                              _query = v;
                              if (v.trim().isEmpty) {
                                _filter = _HomeSearchFilter.all;
                              }
                            }),
                            onSubmitted: (v) => unawaited(_recordSearch(v)),
                            onTapOutside: (_) =>
                                FocusScope.of(context).unfocus(),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                            decoration: const InputDecoration(
                              filled: false,
                              isDense: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 15,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          setState(() {
                            _query = '';
                            _filter = _HomeSearchFilter.all;
                          });
                        },
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          width: 30,
                          height: 30,
                          margin: const EdgeInsets.only(left: 6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            TablerIcons.x,
                            size: 15,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 8),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              20,
              0,
              20,
              isSearching && visibleTemplates.isNotEmpty ? 0 : 112,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (!isSearching &&
                    _searchFocused &&
                    _recentSearches.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  RecentSearchesStrip(
                    queries: _recentSearches,
                    onSelect: _applyRecentQuery,
                    onClear: () => unawaited(_clearRecentSearches()),
                  ),
                ],
                const SizedBox(height: 20),

                if (isSearching) ...[
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: [
                        for (final entry in const [
                          (_HomeSearchFilter.all, 'All'),
                          (_HomeSearchFilter.templates, 'Templates'),
                          (_HomeSearchFilter.drafts, 'Drafts'),
                          (_HomeSearchFilter.favorites, 'Favorites'),
                          (_HomeSearchFilter.elements, 'Elements'),
                        ]) ...[
                          if (entry.$1 != _HomeSearchFilter.all)
                            const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => setState(() => _filter = entry.$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: _filter == entry.$1
                                    ? theme.colorScheme.onSurface
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                entry.$2,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _filter == entry.$1
                                      ? theme.colorScheme.surface
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (visibleDrafts.isEmpty &&
                      visibleTemplates.isEmpty &&
                      visibleElements.isEmpty)
                    EmptyStateView(
                      imageAsset: 'assets/empty/search.webp',
                      title: 'No results for "$trimmedQuery".',
                      message: 'Try a color, style, logo, flag, or Nepali term.',
                      compact: true,
                    )
                  else ...[
                    if (visibleDrafts.isNotEmpty) ...[
                      Text(
                        'Drafts',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 178,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: visibleDrafts.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 14),
                          itemBuilder: (context, i) {
                            final draft = visibleDrafts[i];
                            return _RecentDraftTile(
                              draft: draft,
                              onTap: () {
                                unawaited(_recordSearch(trimmedQuery));
                                onOpenDraft(draft);
                              },
                              onRename: onRenameDraft != null
                                  ? (next) => onRenameDraft(draft, next)
                                  : null,
                              onDownload: onDownloadDraft != null
                                  ? () => onDownloadDraft(draft)
                                  : null,
                              onDuplicate: onDuplicateDraft != null
                                  ? () => onDuplicateDraft(draft)
                                  : null,
                              onSaveAsTemplate: onSaveAsTemplateDraft != null
                                  ? () => onSaveAsTemplateDraft(draft)
                                  : null,
                              onShareTemplate: onShareTemplateDraft != null
                                  ? () => onShareTemplateDraft(draft)
                                  : null,
                              onDelete: onDeleteDraft != null
                                  ? () => onDeleteDraft(draft)
                                  : null,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    if (visibleElements.isNotEmpty) ...[
                      Text(
                        'Elements',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 108,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: visibleElements.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 12),
                          itemBuilder: (context, i) {
                            final item = visibleElements[i];
                            return GestureDetector(
                              onTap: widget.onUseElement == null
                                  ? null
                                  : () {
                                      unawaited(_recordSearch(trimmedQuery));
                                      widget.onUseElement!(item.assetPath);
                                    },
                              child: SizedBox(
                                width: 82,
                                child: Column(
                                  children: [
                                    Container(
                                      width: 72,
                                      height: 72,
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: theme
                                            .colorScheme
                                            .surfaceContainerHighest,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color:
                                              theme.colorScheme.outlineVariant,
                                        ),
                                      ),
                                      child: ElementImage(
                                        path: 'asset:${item.assetPath}',
                                        fit: BoxFit.contain,
                                        cacheWidth:
                                            (72 *
                                                    MediaQuery.devicePixelRatioOf(
                                                      context,
                                                    ))
                                                .round()
                                                .clamp(96, 320),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: theme.colorScheme.onSurface,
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
                      const SizedBox(height: 24),
                    ],
                    if (visibleTemplates.isNotEmpty)
                      Text(
                        _filter == _HomeSearchFilter.favorites
                            ? 'Favorites'
                            : 'Templates',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ] else ...[
                // 1. Recently opened strip or Start creating hero.
                if (recentDrafts.isNotEmpty) ...[
                  _SectionHeader(
                    title: 'Recently opened',
                    action: 'See all',
                    onAction: onOpenDrafts,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 178,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recentDrafts.length.clamp(0, 6),
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, i) {
                        final draft = recentDrafts[i];
                        return _RecentDraftTile(
                          draft: draft,
                          onTap: () => onOpenDraft(draft),
                          onRename: onRenameDraft != null
                              ? (next) => onRenameDraft(draft, next)
                              : null,
                          onDownload: onDownloadDraft != null
                              ? () => onDownloadDraft(draft)
                              : null,
                          onDuplicate: onDuplicateDraft != null
                              ? () => onDuplicateDraft(draft)
                              : null,
                          onSaveAsTemplate: onSaveAsTemplateDraft != null
                              ? () => onSaveAsTemplateDraft(draft)
                              : null,
                          onShareTemplate: onShareTemplateDraft != null
                              ? () => onShareTemplateDraft(draft)
                              : null,
                          onDelete: onDeleteDraft != null
                              ? () => onDeleteDraft(draft)
                              : null,
                        );
                      },
                    ),
                  ),
                ] else
                  _HeroCard(
                    title: 'Start creating',
                    subtitle: 'Blank canvas or ready layout',
                    onTap: onCreate,
                  ),
                const SizedBox(height: 26),

                // 2. Start designing quick-create canvas size cards.
                Text(
                  'Start designing',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 150,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount:
                        canvasPresets.length + (onCreateCustom != null ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      if (i == canvasPresets.length) {
                        return _CustomSizeChip(onTap: onCreateCustom!);
                      }
                      return _QuickSizeChip(
                        preset: canvasPresets[i],
                        index: i,
                        onTap: () => _showStartFromSheet(
                          context,
                          index: i,
                          onBlankDesign: () => onCreatePreset(canvasPresets[i]),
                          onBrowseTemplates: () {
                            final callback = widget.onBrowseTemplatesForPreset;
                            if (callback != null) {
                              callback(canvasPresets[i]);
                            } else {
                              onOpenTemplates();
                            }
                          },
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 26),

                // 3. Dynamic personalized suggestions rail.
                _SectionHeader(
                  title: 'Templates you might like',
                  action: 'See all',
                  onAction: onOpenTemplates,
                ),
                const SizedBox(height: 2),
                Text(suggestionReason, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                if (suggested.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 32,
                    ),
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
                  SizedBox(
                    height: 198,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: suggested.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, index) {
                        final template = suggested[index];
                        final onToggle = widget.onToggleFavoriteTemplate;
                        return _SuggestedTemplateCard(
                          template: template,
                          onTap: () => onUseTemplate(template),
                          isFavorite: widget.favoriteTemplateKeys.contains(
                            template.key,
                          ),
                          onToggleFavorite: onToggle == null
                              ? null
                              : () => onToggle(template),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 26),

                // 4. Browse template categories strip: preview image above label.
                Text(
                  'Browse template categories',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 136,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: templateCategories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final category = templateCategories[i];
                      return CategoryTile(
                        label: category,
                        imageAsset: categoryImage(category),
                        icon: categoryIcon(category),
                        tint: categoryTint(category),
                        onTap: () => onOpenCategory(category),
                      );
                    },
                  ),
                ),
                ],
              ]),
            ),
          ),
          if (isSearching && visibleTemplates.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.78,
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final template = visibleTemplates[i];
                  final onToggle = widget.onToggleFavoriteTemplate;
                  return _SuggestedTemplateCard(
                    width: null,
                    template: template,
                    onTap: () {
                      unawaited(_recordSearch(trimmedQuery));
                      onUseTemplate(template);
                    },
                    isFavorite: widget.favoriteTemplateKeys.contains(
                      template.key,
                    ),
                    onToggleFavorite: onToggle == null
                        ? null
                        : () => onToggle(template),
                  );
                }, childCount: visibleTemplates.length),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pins the SajiloDesign wordmark with a scroll-linked shrink and white wash,
/// and glides in a search icon once the inline Home search bar scrolls past.
