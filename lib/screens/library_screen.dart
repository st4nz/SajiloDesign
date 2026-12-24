import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../widgets/draft_options_sheet.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.drafts,
    required this.onCreate,
    required this.onOpen,
    required this.onDelete,
    this.onDownload,
    this.onDuplicate,
  });

  final List<Draft> drafts;
  final VoidCallback onCreate;
  final ValueChanged<Draft> onOpen;
  final ValueChanged<Draft> onDelete;
  final ValueChanged<Draft>? onDownload;
  final ValueChanged<Draft>? onDuplicate;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';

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
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _query.trim().toLowerCase();
    final recentDrafts = [...widget.drafts]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final filtered = q.isEmpty
        ? recentDrafts
        : recentDrafts.where((d) {
            return d.title.toLowerCase().contains(q) ||
                d.sizeLabel.contains(q) ||
                (d.category?.toLowerCase().contains(q) ?? false);
          }).toList();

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
            delegate: _LibraryHeaderDelegate(
              theme: theme,
              searchController: _searchCtrl,
              searchFocus: _searchFocus,
              query: _query,
              onQueryChanged: (v) => setState(() => _query = v),
              onClear: () {
                _searchCtrl.clear();
                setState(() => _query = '');
              },
              onSearchTap: _jumpToSearch,
            ),
          ),
          if (recentDrafts.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(onCreate: widget.onCreate),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Recents',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (filtered.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
                sliver: SliverToBoxAdapter(
                  child: GlassSurface(
                    borderRadius: 18,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 40,
                    ),
                    child: Text(
                      'No drafts match "${_query.trim()}".',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 16,
                    childAspectRatio: .96,
                  ),
                  delegate: SliverChildBuilderDelegate((context, i) {
                    final draft = filtered[i];
                    return _DraftGridCard(
                      draft: draft,
                      onOpen: () => widget.onOpen(draft),
                      onDownload: widget.onDownload == null
                          ? null
                          : () => widget.onDownload!(draft),
                      onDuplicate: widget.onDuplicate == null
                          ? null
                          : () => widget.onDuplicate!(draft),
                      onDelete: () => widget.onDelete(draft),
                    );
                  }, childCount: filtered.length),
                ),
              ),
          ],
        ],
      ),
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
    required this.query,
    required this.onQueryChanged,
    required this.onClear,
    required this.onSearchTap,
  });

  final ThemeData theme;
  final TextEditingController searchController;
  final FocusNode searchFocus;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClear;
  final VoidCallback onSearchTap;

  @override
  double get maxExtent => 126.0;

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

    final searchLinear = (1.0 - (t / 0.55)).clamp(0.0, 1.0);
    final searchAlpha = Curves.easeOut.transform(searchLinear);
    final searchScale = lerpDouble(0.95, 1.0, searchAlpha)!;
    final searchTop = lerpDouble(64.0, 44.0, t)!;

    final iconLinear = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
    final iconAlpha = Curves.easeOutCubic.transform(iconLinear);
    final iconScale = 0.72 + 0.28 * Curves.easeOutBack.transform(iconLinear);

    final titleScale = lerpDouble(1.0, 0.70, ease)!;
    final titleHeight = lerpDouble(38.0, minExtent, ease)!;
    final titleTop = lerpDouble(12.0, 0.0, ease)!;

    return RepaintBoundary(
      child: ClipRect(
        child: DecoratedBox(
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
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                left: 20,
                right: 20,
                top: searchTop,
                height: 48,
                child: IgnorePointer(
                  ignoring: t > 0.45,
                  child: ExcludeSemantics(
                    excluding: t > 0.45,
                    child: Transform.scale(
                      scale: searchScale,
                      alignment: Alignment.topCenter,
                      child: Container(
                        key: const ValueKey('library_search_bar'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: searchAlpha),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.black.withValues(
                              alpha: 0.06 * searchAlpha,
                            ),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(
                                alpha: 0.04 * searchAlpha,
                              ),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Icon(
                              PhosphorIconsRegular.magnifyingGlass,
                              size: 19,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: searchAlpha),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: searchController,
                                focusNode: searchFocus,
                                onChanged: onQueryChanged,
                                onTapOutside: (_) =>
                                    FocusScope.of(context).unfocus(),
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: searchAlpha,
                                  ),
                                ),
                                decoration: InputDecoration(
                                  hintText: 'Search drafts',
                                  hintStyle: theme.textTheme.bodyMedium
                                      ?.copyWith(
                                        color: theme
                                            .colorScheme
                                            .onSurfaceVariant
                                            .withValues(alpha: searchAlpha),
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
                            if (query.isNotEmpty)
                              GestureDetector(
                                onTap: onClear,
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: theme.colorScheme.onSurfaceVariant
                                        .withValues(alpha: searchAlpha),
                                  ),
                                ),
                              ),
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
                          tooltip: 'Search drafts',
                          onPressed: onSearchTap,
                          icon: Icon(
                            PhosphorIconsRegular.magnifyingGlass,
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
        oldDelegate.searchFocus != searchFocus;
  }
}

class _DraftGridCard extends StatelessWidget {
  const _DraftGridCard({
    required this.draft,
    required this.onOpen,
    required this.onDelete,
    this.onDownload,
    this.onDuplicate,
  });

  final Draft draft;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final VoidCallback? onDownload;
  final VoidCallback? onDuplicate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onOpen,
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
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: DraftOptionsButton(
                    onTap: () => showDraftOptionsSheet(
                      context,
                      draft: draft,
                      onDownload: onDownload,
                      onDuplicate: onDuplicate,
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
          Text(
            '${draft.sizeLabel} · ${_formatDate(draft.updatedAt)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(32, 0, 32, 96),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GlassSurface(
              borderRadius: 24,
              child: SizedBox(
                width: 84,
                height: 84,
                child: Icon(
                  PhosphorIconsRegular.folderOpen,
                  size: 38,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('No drafts yet', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Designs you create are saved on this phone\nand show up here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(PhosphorIconsRegular.plus, size: 18),
              label: const Text('Create a design'),
            ),
          ],
        ),
      ),
    );
  }
}
