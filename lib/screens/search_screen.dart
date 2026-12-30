import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import '../services/recent_searches_store.dart';
import '../widgets/category_tile.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/recent_searches_strip.dart';
import '../widgets/rotating_search_hint.dart';
import '../widgets/template_options_sheet.dart';
import '../widgets/template_preview.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.onUseTemplate,
    this.selectedCategory,
    this.onCategoryChanged,
    this.searchQuery,
    this.onSearchQueryChanged,
    this.favoriteTemplateKeys = const {},
    this.onToggleFavoriteTemplate,
  });

  final ValueChanged<TemplateItem> onUseTemplate;
  final String? selectedCategory;
  final ValueChanged<String>? onCategoryChanged;
  final String? searchQuery;
  final ValueChanged<String>? onSearchQueryChanged;
  final Set<String> favoriteTemplateKeys;
  final ValueChanged<TemplateItem>? onToggleFavoriteTemplate;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  String _category = 'All';
  List<String> _recentSearches = const [];
  bool _searchFocused = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.searchQuery;
    if (initial != null && initial.isNotEmpty) {
      _searchCtrl.text = initial;
      _query = initial;
    }
    _searchFocus.addListener(_onSearchFocusChanged);
    unawaited(_loadRecentSearches());
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.searchQuery;
    if (next != null && next != oldWidget.searchQuery && next != _searchCtrl.text) {
      _searchCtrl.value = TextEditingValue(
        text: next,
        selection: TextSelection.collapsed(offset: next.length),
      );
      _query = next;
    }
  }

  String get _activeQuery => widget.searchQuery ?? _query;

  void _setQuery(String value) {
    final onChanged = widget.onSearchQueryChanged;
    if (onChanged != null) {
      onChanged(value);
    } else {
      setState(() => _query = value);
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
    if (mounted) setState(() => _recentSearches = loaded);
  }

  Future<void> _recordSearch(String query) async {
    if (query.trim().isEmpty) return;
    final next = await RecentSearchesStore.record(query);
    if (mounted) setState(() => _recentSearches = next);
  }

  Future<void> _clearRecentSearches() async {
    await RecentSearchesStore.clear();
    if (mounted) setState(() => _recentSearches = const []);
  }

  void _applyRecentQuery(String query) {
    _searchCtrl.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _setQuery(query);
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

  String get _activeCategory => widget.selectedCategory ?? _category;

  void _selectCategory(String category) {
    final onChanged = widget.onCategoryChanged;
    if (onChanged != null) {
      onChanged(category);
    } else {
      setState(() => _category = category);
    }
  }

  late final List<String> _categories = [
    ...{...templateCategories, for (final t in templates) t.category},
  ];

  String? _cachedKey;
  List<TemplateItem>? _cachedRanked;
  Map<String, List<TemplateItem>>? _cachedGrouped;

  void _ensureResultsCached() {
    final key = '$_activeCategory\x00$_activeQuery';
    if (_cachedKey == key && _cachedRanked != null) return;
    _cachedKey = key;
    final ranked = searchTemplates(
      templates,
      _activeQuery,
      category: _activeCategory,
    );
    _cachedRanked = ranked;
    final grouped = <String, List<TemplateItem>>{};
    for (final cat in _categories) {
      final items = ranked.where((t) => t.category == cat).toList();
      if (items.isEmpty) continue;
      if (cat == 'Festivals') {
        final newYear = items.where(_isNewYearTemplate).toList();
        final tamuLhosar = items
            .where((t) => !_isNewYearTemplate(t) && _isTamuLhosarTemplate(t))
            .toList();
        final other = items
            .where((t) => !_isNewYearTemplate(t) && !_isTamuLhosarTemplate(t))
            .toList();
        if (newYear.isNotEmpty) grouped['New Year'] = newYear;
        if (tamuLhosar.isNotEmpty) grouped['Tamu Lhosar'] = tamuLhosar;
        if (other.isNotEmpty) grouped['Festivals'] = other;
      } else {
        grouped[cat] = items;
      }
    }
    _cachedGrouped = grouped;
  }

  List<TemplateItem> get _rankedResults {
    _ensureResultsCached();
    return _cachedRanked!;
  }

  static bool _isNewYearTemplate(TemplateItem t) =>
      t.name.toLowerCase().contains('new year') ||
      t.keywords.any((k) => k.toLowerCase() == 'new year');

  static bool _isTamuLhosarTemplate(TemplateItem t) =>
      t.name.toLowerCase().contains('lhosar') ||
      t.keywords.any((k) => k.toLowerCase().contains('lhosar'));

  Map<String, List<TemplateItem>> get _groupedResults {
    _ensureResultsCached();
    return _cachedGrouped!;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeCategory = _activeCategory;
    final activeQuery = _activeQuery;
    final isSearching = activeQuery.trim().isNotEmpty;
    final ranked = isSearching ? _rankedResults : const <TemplateItem>[];
    final grouped = isSearching ? const <String, List<TemplateItem>>{} : _groupedResults;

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
            delegate: _TemplatesHeaderDelegate(
              theme: theme,
              searchController: _searchCtrl,
              searchFocus: _searchFocus,
              searchFocused: _searchFocused,
              query: activeQuery,
              onQueryChanged: _setQuery,
              onSubmitted: (v) => unawaited(_recordSearch(v)),
              onClear: () {
                _searchCtrl.clear();
                _setQuery('');
              },
              onSearchTap: _jumpToSearch,
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              isSearching && ranked.isNotEmpty ? 0 : 112,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (!isSearching &&
                    _searchFocused &&
                    _recentSearches.isNotEmpty) ...[
                  RecentSearchesStrip(
                    queries: _recentSearches,
                    onSelect: _applyRecentQuery,
                    onClear: () => unawaited(_clearRecentSearches()),
                  ),
                  const SizedBox(height: 18),
                ],
                // Browse categories matching Home.
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Browse categories',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      child: activeCategory != 'All'
                          ? TextButton(
                              onPressed: () => _selectCategory('All'),
                              style: TextButton.styleFrom(
                                foregroundColor: theme.colorScheme.onSurface,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 4,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: Text(
                                'All',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 136,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _categories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final category = _categories[i];
                      final isSelected = category == activeCategory;
                      return _PressScale(
                        child: CategoryTile(
                          label: category,
                          imageAsset: categoryImage(category),
                          icon: categoryIcon(category),
                          tint: categoryTint(category),
                          selected: isSelected,
                          onTap: () =>
                              _selectCategory(isSelected ? 'All' : category),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 22),

                // Ranked grid when searching; category carousels when browsing.
                if (isSearching ? ranked.isEmpty : grouped.isEmpty)
                  EmptyStateView(
                    imageAsset: isSearching
                        ? 'assets/empty/search.webp'
                        : 'assets/empty/templates.webp',
                    title: isSearching
                        ? 'No templates match "${activeQuery.trim()}".'
                        : activeCategory == 'All'
                        ? 'No templates yet.'
                        : 'No $activeCategory templates yet.',
                    message: isSearching
                        ? 'Try a color, style, size, or category.'
                        : 'New layouts for this category will appear here.',
                    compact: true,
                  )
                else if (isSearching)
                  const SizedBox.shrink()
                else
                  for (final entry in grouped.entries) ...[
                    Text(
                      entry.key,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 198,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: entry.value.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (context, i) {
                          final template = entry.value[i];
                          final onToggle = widget.onToggleFavoriteTemplate;
                          return _TemplateCard(
                            template: template,
                            onTap: () => widget.onUseTemplate(template),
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
                  ],
              ]),
            ),
          ),
          if (isSearching && ranked.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.78,
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final template = ranked[i];
                  final onToggle = widget.onToggleFavoriteTemplate;
                  return _TemplateCard(
                    width: null,
                    template: template,
                    onTap: () {
                      unawaited(_recordSearch(activeQuery));
                      widget.onUseTemplate(template);
                    },
                    isFavorite: widget.favoriteTemplateKeys.contains(
                      template.key,
                    ),
                    onToggleFavorite: onToggle == null
                        ? null
                        : () => onToggle(template),
                  );
                }, childCount: ranked.length),
              ),
            ),
        ],
      ),
    );
  }
}

/// Morphs the single large "Templates" title and search bar into a compact
/// pinned header bar locked 1:1 to scroll position, with zero Opacity saveLayer.
class _TemplatesHeaderDelegate extends SliverPersistentHeaderDelegate {
  _TemplatesHeaderDelegate({
    required this.theme,
    required this.searchController,
    required this.searchFocus,
    required this.searchFocused,
    required this.query,
    required this.onQueryChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onSearchTap,
  });

  final ThemeData theme;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final bool searchFocused;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onSearchTap;

  @override
  double get maxExtent => 136.0;

  @override
  double get minExtent => 54.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final ease = Curves.easeOutCubic.transform(t);
    final barAlpha = Curves.easeInOutCubic.transform(
      ((t - 0.12) / 0.72).clamp(0.0, 1.0),
    );

    // Search bar gently lifts and fades out before it can touch the title.
    final searchLinear = (1.0 - (t / 0.55)).clamp(0.0, 1.0);
    final searchAlpha = Curves.easeOut.transform(searchLinear);
    final searchScale = lerpDouble(0.95, 1.0, searchAlpha)!;
    final searchTop = lerpDouble(64.0, 44.0, t)!;

    // Compact search icon slides & softly pops into the right slot.
    final iconLinear = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
    final iconAlpha = Curves.easeOutCubic.transform(iconLinear);
    final iconScale = 0.72 + 0.28 * Curves.easeOutBack.transform(iconLinear);

    // Single shared title morphs from 28px large title down to ~19px compact.
    final titleScale = lerpDouble(1.0, 0.70, ease)!;
    final titleHeight = lerpDouble(38.0, minExtent, ease)!;
    final titleTop = lerpDouble(12.0, 0.0, ease)!;

    return RepaintBoundary(
      child: ClipRect(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: 0.96 * barAlpha),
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
            clipBehavior: Clip.hardEdge,
            children: [
              // Collapsing inline search bar (fades alphas directly; no saveLayer).
              Positioned(
                left: 12,
                right: 12,
                top: searchTop,
                height: 54,
                child: IgnorePointer(
                  ignoring: t > 0.45,
                  child: ExcludeSemantics(
                    excluding: t > 0.45,
                    child: Transform.scale(
                      scale: searchScale,
                      alignment: Alignment.topCenter,
                      child: Container(
                        key: const ValueKey('templates_search_bar'),
                        padding: const EdgeInsets.fromLTRB(18, 2, 10, 2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainer
                              .withValues(alpha: searchAlpha),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: (searchFocused
                                    ? theme.colorScheme.onSurface
                                    : theme.colorScheme.outlineVariant)
                                .withValues(
                                  alpha:
                                      (searchFocused ? 0.28 : 1.0) *
                                      searchAlpha,
                                ),
                            width: searchFocused ? 1.25 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha:
                                    (searchFocused ? 0.09 : 0.06) * searchAlpha,
                              ),
                              blurRadius: searchFocused ? 28 : 22,
                              offset: const Offset(0, 8),
                            ),
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: 0.03 * searchAlpha,
                              ),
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
                              color: (searchFocused
                                      ? theme.colorScheme.onSurface
                                      : theme.colorScheme.onSurfaceVariant)
                                  .withValues(alpha: searchAlpha),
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
                                        controller: searchController,
                                        hints: templateSearchHints,
                                        style: theme.textTheme.bodyMedium
                                            ?.copyWith(
                                              fontSize: 15,
                                              color: theme
                                                  .colorScheme
                                                  .onSurfaceVariant
                                                  .withValues(
                                                    alpha: searchAlpha,
                                                  ),
                                            ),
                                      ),
                                    ),
                                  ),
                                  TextField(
                                    controller: searchController,
                                    focusNode: searchFocus,
                                    textInputAction: TextInputAction.search,
                                    onChanged: onQueryChanged,
                                    onSubmitted: onSubmitted,
                                    onTapOutside: (_) =>
                                        FocusScope.of(context).unfocus(),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontSize: 15,
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: searchAlpha),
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
                            if (query.isNotEmpty)
                              GestureDetector(
                                onTap: onClear,
                                behavior: HitTestBehavior.opaque,
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  margin: const EdgeInsets.only(left: 6),
                                  decoration: BoxDecoration(
                                    color: theme
                                        .colorScheme
                                        .surfaceContainerHighest
                                        .withValues(alpha: searchAlpha),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    TablerIcons.x,
                                    size: 15,
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: searchAlpha),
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
                ),
              ),

              // Single morphing "Templates" title.
              Positioned(
                left: 20,
                right: 64,
                top: titleTop,
                height: titleHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.scale(
                    scale: titleScale,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Templates',
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                ),
              ),

              // Compact top-right search button that glides in as search collapses.
              Positioned(
                right: 8,
                top: 3,
                width: 48,
                height: 48,
                child: IgnorePointer(
                  ignoring: t < 0.5,
                  child: ExcludeSemantics(
                    excluding: t < 0.5,
                    child: Transform.translate(
                      offset: Offset(10.0 * (1.0 - iconAlpha), 0),
                      child: Transform.scale(
                        scale: iconScale,
                        child: IconButton(
                          tooltip: 'Search templates',
                          onPressed: onSearchTap,
                          icon: Icon(
                            TablerIcons.search,
                            size: 20,
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: iconAlpha,
                            ),
                          ),
                        ),
                      ),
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

  @override
  bool shouldRebuild(covariant _TemplatesHeaderDelegate oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.query != query ||
        oldDelegate.searchController != searchController ||
        oldDelegate.searchFocus != searchFocus ||
        oldDelegate.searchFocused != searchFocused;
  }
}

/// Subtle tactile press-scale spring for cards and category tiles.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});
  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed != next) setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: Duration(milliseconds: _pressed ? 90 : 180),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({
    required this.template,
    required this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.width = 156,
  });
  final TemplateItem template;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _PressScale(
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: Colors.black.withValues(alpha: .06),
                  ),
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
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: TemplateOptionsButton(
              onTap: () => showTemplateOptionsSheet(
                context,
                template: template,
                isFavorite: isFavorite,
                onUseTemplate: onTap,
                onToggleFavorite: onToggleFavorite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
