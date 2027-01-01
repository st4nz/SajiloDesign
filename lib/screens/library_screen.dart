import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import '../models/draft.dart';
import '../widgets/draft_options_sheet.dart';
import '../widgets/edited_time_text.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/glass_surface.dart';
import '../widgets/rotating_search_hint.dart';
import '../widgets/template_options_sheet.dart';
import '../widgets/template_preview.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.drafts,
    required this.onCreate,
    required this.onOpen,
    required this.onDelete,
    this.onRename,
    this.onDownload,
    this.onDuplicate,
    this.onSaveAsTemplate,
    this.onShareTemplate,
    this.onImportTemplate,
    this.userTemplates = const [],
    this.onUseUserTemplate,
    this.onRenameUserTemplate,
    this.onDeleteUserTemplate,
    this.favoriteTemplateKeys = const {},
    this.onUseTemplate,
    this.onToggleFavoriteTemplate,
  });

  final List<Draft> drafts;
  final VoidCallback onCreate;
  final ValueChanged<Draft> onOpen;
  final ValueChanged<Draft> onDelete;
  final void Function(Draft draft, String newTitle)? onRename;
  final ValueChanged<Draft>? onDownload;
  final ValueChanged<Draft>? onDuplicate;
  final ValueChanged<Draft>? onSaveAsTemplate;
  final ValueChanged<Draft>? onShareTemplate;
  final VoidCallback? onImportTemplate;
  final List<Draft> userTemplates;
  final ValueChanged<Draft>? onUseUserTemplate;
  final void Function(Draft template, String newTitle)? onRenameUserTemplate;
  final ValueChanged<Draft>? onDeleteUserTemplate;
  final Set<String> favoriteTemplateKeys;
  final ValueChanged<TemplateItem>? onUseTemplate;
  final ValueChanged<TemplateItem>? onToggleFavoriteTemplate;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  bool _searchFocused = false;
  late List<Draft> _sortedDrafts = _sortDrafts(widget.drafts);

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    if (_searchFocused != _searchFocus.hasFocus) {
      setState(() => _searchFocused = _searchFocus.hasFocus);
    }
  }

  static List<Draft> _sortDrafts(List<Draft> drafts) =>
      [...drafts]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  @override
  void didUpdateWidget(covariant LibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.drafts != widget.drafts) {
      _sortedDrafts = _sortDrafts(widget.drafts);
    }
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
    final q = _query.trim().toLowerCase();
    final recentDrafts = _sortedDrafts;
    final filtered = q.isEmpty
        ? recentDrafts
        : recentDrafts.where((d) {
            return d.title.toLowerCase().contains(q) ||
                d.sizeLabel.contains(q) ||
                (d.category?.toLowerCase().contains(q) ?? false);
          }).toList();
    final allSaved = templates
        .where((t) => widget.favoriteTemplateKeys.contains(t.key))
        .toList();
    final filteredSaved = q.isEmpty ? allSaved : searchTemplates(allSaved, q);
    final filteredUserTemplates = q.isEmpty
        ? widget.userTemplates
        : widget.userTemplates.where((d) {
            return d.title.toLowerCase().contains(q) ||
                d.sizeLabel.contains(q) ||
                (d.category?.toLowerCase().contains(q) ?? false);
          }).toList();
    final hasAnyContent =
        recentDrafts.isNotEmpty ||
        allSaved.isNotEmpty ||
        widget.userTemplates.isNotEmpty;

    final topInset = MediaQuery.paddingOf(context).top;
    return CustomScrollView(
      controller: _scrollCtrl,
      physics: const BouncingScrollPhysics(
        parent: AlwaysScrollableScrollPhysics(),
      ),
      slivers: [
        SliverPersistentHeader(
          pinned: true,
          delegate: _LibraryHeaderDelegate(
            theme: theme,
            searchController: _searchCtrl,
            searchFocus: _searchFocus,
            searchFocused: _searchFocused,
            query: _query,
            onQueryChanged: (v) => setState(() => _query = v),
            onClear: () {
              _searchCtrl.clear();
              setState(() => _query = '');
            },
            onSearchTap: _jumpToSearch,
            topInset: topInset,
          ),
        ),
          if (!hasAnyContent)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(
                onCreate: widget.onCreate,
                onImportTemplate: widget.onImportTemplate,
              ),
            )
          else if (filtered.isEmpty &&
              filteredSaved.isEmpty &&
              filteredUserTemplates.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateView(
                imageAsset: 'assets/empty/search.webp',
                title: 'No items match "${_query.trim()}".',
                message: 'Try a different keyword or size.',
                compact: true,
              ),
            )
          else ...[
            if (filteredUserTemplates.isNotEmpty) ...[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'My templates',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (widget.onImportTemplate != null)
                        TextButton.icon(
                          onPressed: widget.onImportTemplate,
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.onSurface,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(TablerIcons.fileImport, size: 16),
                          label: const Text('Import'),
                        ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: kNormalizedDesignCardHeight + 26,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredUserTemplates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final template = filteredUserTemplates[i];
                      final cardWidth = normalizedDesignCardWidth(
                        template.width,
                        template.height,
                      );
                      return SizedBox(
                        width: cardWidth,
                        child: GestureDetector(
                          onTap: widget.onUseUserTemplate == null
                              ? null
                              : () => widget.onUseUserTemplate!(template),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                height: kNormalizedDesignCardHeight,
                                width: cardWidth,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color:
                                              theme.colorScheme.outlineVariant,
                                        ),
                                      ),
                                      child: DraftPreview(
                                        draft: template,
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                    ),
                                    Positioned(
                                      top: 8,
                                      right: 8,
                                      child: DraftOptionsButton(
                                        onTap: () => showDraftOptionsSheet(
                                          context,
                                          draft: template,
                                          onRename:
                                              widget.onRenameUserTemplate ==
                                                  null
                                              ? null
                                              : (next) => widget
                                                    .onRenameUserTemplate!(
                                                  template,
                                                  next,
                                                ),
                                          onShareTemplate:
                                              widget.onShareTemplate == null
                                              ? null
                                              : () => widget.onShareTemplate!(
                                                  template,
                                                ),
                                          onDelete:
                                              widget.onDeleteUserTemplate ==
                                                  null
                                              ? null
                                              : () => widget
                                                    .onDeleteUserTemplate!(
                                                  template,
                                                ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                template.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: (filteredSaved.isNotEmpty || filtered.isNotEmpty)
                      ? 22
                      : 112,
                ),
              ),
            ],
            if (filteredSaved.isNotEmpty) ...[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  filteredUserTemplates.isNotEmpty ? 0 : 10,
                  20,
                  12,
                ),
                sliver: SliverToBoxAdapter(
                  child: Text(
                    'Saved templates',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  height: kNormalizedDesignCardHeight,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredSaved.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (context, i) {
                      final template = filteredSaved[i];
                      final onUse = widget.onUseTemplate;
                      final onToggle = widget.onToggleFavoriteTemplate;
                      final cardWidth = normalizedDesignCardWidth(
                        template.width,
                        template.height,
                      );
                      return SizedBox(
                        width: cardWidth,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            GestureDetector(
                              onTap: onUse == null
                                  ? null
                                  : () => onUse(template),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: theme.colorScheme.outlineVariant,
                                  ),
                                ),
                                child: TemplatePreview(
                                  template: template,
                                  borderRadius: BorderRadius.circular(15),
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
                                  isFavorite: true,
                                  onUseTemplate: () => onUse?.call(template),
                                  onToggleFavorite: onToggle == null
                                      ? null
                                      : () => onToggle(template),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(height: filtered.isNotEmpty ? 22 : 112),
              ),
            ],
            if (filtered.isNotEmpty) ...[
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  (filteredSaved.isNotEmpty || filteredUserTemplates.isNotEmpty)
                      ? 0
                      : 10,
                  20,
                  12,
                ),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recents',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (filteredUserTemplates.isEmpty &&
                          widget.onImportTemplate != null)
                        TextButton.icon(
                          onPressed: widget.onImportTemplate,
                          style: TextButton.styleFrom(
                            foregroundColor: theme.colorScheme.onSurface,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          icon: const Icon(TablerIcons.fileImport, size: 16),
                          label: const Text('Import'),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    const gap = 10.0;
                    final rows = _buildDraftRows(
                      filtered,
                      constraints.crossAxisExtent,
                      gap: gap,
                    );
                    return SliverList.separated(
                      itemCount: rows.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 16),
                      itemBuilder: (context, rowIndex) {
                        final row = rows[rowIndex];
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var j = 0; j < row.drafts.length; j++) ...[
                              if (j > 0) const SizedBox(width: gap),
                              _DraftGridCard(
                                draft: row.drafts[j],
                                cardHeight: row.height,
                                cardWidth: normalizedDesignCardWidth(
                                  row.drafts[j].width,
                                  row.drafts[j].height,
                                  cardHeight: row.height,
                                ),
                                onOpen: () => widget.onOpen(row.drafts[j]),
                                onRename: widget.onRename == null
                                    ? null
                                    : (next) =>
                                          widget.onRename!(row.drafts[j], next),
                                onDownload: widget.onDownload == null
                                    ? null
                                    : () => widget.onDownload!(row.drafts[j]),
                                onDuplicate: widget.onDuplicate == null
                                    ? null
                                    : () => widget.onDuplicate!(row.drafts[j]),
                                onSaveAsTemplate:
                                    widget.onSaveAsTemplate == null
                                    ? null
                                    : () => widget.onSaveAsTemplate!(
                                        row.drafts[j],
                                      ),
                                onShareTemplate: widget.onShareTemplate == null
                                    ? null
                                    : () =>
                                          widget.onShareTemplate!(row.drafts[j]),
                                onDelete: () => widget.onDelete(row.drafts[j]),
                              ),
                            ],
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ],
      ],
    );
  }
}

/// Morphs the Library title and search bar into a compact pinned header bar
/// locked 1:1 to scroll position (matches Templates, zero Opacity saveLayer).
class _LibraryHeaderDelegate extends SliverPersistentHeaderDelegate {
  _LibraryHeaderDelegate({
    required this.theme,
    required this.searchController,
    required this.searchFocus,
    required this.searchFocused,
    required this.query,
    required this.onQueryChanged,
    required this.onClear,
    required this.onSearchTap,
    this.topInset = 0,
  });

  final ThemeData theme;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final bool searchFocused;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClear;
  final VoidCallback onSearchTap;
  final double topInset;

  static const double _baseMinExtent = 54.0;

  @override
  double get maxExtent => 136.0 + topInset;

  @override
  double get minExtent => _baseMinExtent + topInset;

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

    final searchLinear = (1.0 - (t / 0.55)).clamp(0.0, 1.0);
    final searchAlpha = Curves.easeOut.transform(searchLinear);
    final searchScale = lerpDouble(0.95, 1.0, searchAlpha)!;
    final searchTop = topInset + lerpDouble(64.0, 44.0, t)!;

    final iconLinear = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
    final iconAlpha = Curves.easeOutCubic.transform(iconLinear);
    final iconScale = 0.72 + 0.28 * Curves.easeOutBack.transform(iconLinear);

    final titleScale = lerpDouble(1.0, 0.70, ease)!;
    final titleHeight = lerpDouble(38.0, _baseMinExtent, ease)!;
    final titleTop = topInset + lerpDouble(12.0, 0.0, ease)!;

    return RepaintBoundary(
      child: ClipRect(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: barAlpha),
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
                        key: const ValueKey('library_search_bar'),
                        padding: const EdgeInsets.fromLTRB(18, 2, 10, 2),
                        decoration: glowSearchBarDecoration(
                          theme,
                          focused: searchFocused,
                          alpha: searchAlpha,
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
                                        hints: librarySearchHints,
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
                                    onChanged: onQueryChanged,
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
                      'Library',
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 8,
                top: topInset + 3,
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
                          tooltip: 'Search drafts',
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
  bool shouldRebuild(covariant _LibraryHeaderDelegate oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.query != query ||
        oldDelegate.searchController != searchController ||
        oldDelegate.searchFocus != searchFocus ||
        oldDelegate.searchFocused != searchFocused ||
        oldDelegate.topInset != topInset;
  }
}

double _draftAspect(Draft draft) =>
    (draft.width > 0 && draft.height > 0 ? draft.width / draft.height : 1.0)
        .clamp(0.54, 1.78);

List<({List<Draft> drafts, double height})> _buildDraftRows(
  List<Draft> drafts,
  double maxRowWidth, {
  double gap = 10,
  double targetHeight = kNormalizedDesignCardHeight,
  double maxRowHeight = 216,
}) {
  if (drafts.isEmpty || maxRowWidth <= 0) return const [];
  final rows = <({List<Draft> drafts, double height})>[];
  var current = <Draft>[];
  var ratioSum = 0.0;

  void flush({required bool isLast}) {
    if (current.isEmpty) return;
    final available = maxRowWidth - gap * (current.length - 1) - 0.5;
    final rawHeight = available > 0 && ratioSum > 0
        ? available / ratioSum
        : targetHeight;
    final height = (current.length == 1 || isLast)
        ? rawHeight.clamp(1.0, targetHeight)
        : rawHeight.clamp(1.0, maxRowHeight);
    rows.add((drafts: current, height: height));
    current = <Draft>[];
    ratioSum = 0.0;
  }

  for (final draft in drafts) {
    final aspect = _draftAspect(draft);
    final nextRatioSum = ratioSum + aspect;
    final nextRowWidth = nextRatioSum * targetHeight + gap * current.length;
    final nextScaledHeight =
        (maxRowWidth - gap * current.length - 0.5) / nextRatioSum;
    final fitsComfortably =
        current.isEmpty ||
        nextRowWidth <= maxRowWidth ||
        nextScaledHeight >= targetHeight * 0.80;
    if (!fitsComfortably) flush(isLast: false);
    current.add(draft);
    ratioSum += aspect;
  }
  flush(isLast: true);
  return rows;
}

class _DraftGridCard extends StatelessWidget {
  const _DraftGridCard({
    required this.draft,
    required this.cardHeight,
    required this.cardWidth,
    required this.onOpen,
    required this.onDelete,
    this.onRename,
    this.onDownload,
    this.onDuplicate,
    this.onSaveAsTemplate,
    this.onShareTemplate,
  });

  final Draft draft;
  final double cardHeight;
  final double cardWidth;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final ValueChanged<String>? onRename;
  final VoidCallback? onDownload;
  final VoidCallback? onDuplicate;
  final VoidCallback? onSaveAsTemplate;
  final VoidCallback? onShareTemplate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onOpen,
      child: SizedBox(
        width: cardWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: cardHeight,
              width: cardWidth,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                    ),
                    child: DraftPreview(
                      draft: draft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: DraftOptionsButton(
                      onTap: () => showDraftOptionsSheet(
                        context,
                        draft: draft,
                        onRename: onRename,
                        onDownload: onDownload,
                        onDuplicate: onDuplicate,
                        onSaveAsTemplate: onSaveAsTemplate,
                        onShareTemplate: onShareTemplate,
                        onDelete: onDelete,
                      ),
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
            EditedTimeText(
              updatedAt: draft.updatedAt,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate, this.onImportTemplate});
  final VoidCallback onCreate;
  final VoidCallback? onImportTemplate;

  @override
  Widget build(BuildContext context) {
    return EmptyStateView(
      imageAsset: 'assets/empty/drafts.webp',
      title: 'No drafts yet',
      message: 'Designs you create are saved on this phone\nand show up here.',
      action: Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(TablerIcons.plus, size: 18),
            label: const Text('Create a design'),
          ),
          if (onImportTemplate != null)
            OutlinedButton.icon(
              onPressed: onImportTemplate,
              icon: const Icon(TablerIcons.fileImport, size: 18),
              label: const Text('Import template'),
            ),
        ],
      ),
    );
  }
}
