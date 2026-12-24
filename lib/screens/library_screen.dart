import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.drafts,
    required this.onCreate,
    required this.onOpen,
    required this.onDelete,
    this.onRename,
    this.onDuplicate,
  });

  final List<Draft> drafts;
  final VoidCallback onCreate;
  final ValueChanged<Draft> onOpen;
  final ValueChanged<Draft> onDelete;
  final ValueChanged<Draft>? onRename;
  final ValueChanged<Draft>? onDuplicate;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final recentDrafts = [...widget.drafts]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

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
              scrollController: _scrollCtrl,
            ),
          ),
          if (recentDrafts.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _Empty(onCreate: widget.onCreate),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 16,
                  childAspectRatio: .96,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => _DraftGridCard(
                    draft: recentDrafts[i],
                    onOpen: () => widget.onOpen(recentDrafts[i]),
                    onDelete: () => widget.onDelete(recentDrafts[i]),
                    onRename: widget.onRename == null
                        ? null
                        : () => widget.onRename!(recentDrafts[i]),
                    onDuplicate: widget.onDuplicate == null
                        ? null
                        : () => widget.onDuplicate!(recentDrafts[i]),
                  ),
                  childCount: recentDrafts.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Pins the Library title with the same scroll-linked shrink and white wash
/// used on Home and Templates (no Opacity saveLayer).
class _LibraryHeaderDelegate extends SliverPersistentHeaderDelegate {
  _LibraryHeaderDelegate({required this.theme, required this.scrollController});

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
                          'Library',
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
  bool shouldRebuild(covariant _LibraryHeaderDelegate oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.scrollController != scrollController;
  }
}

class _DraftGridCard extends StatelessWidget {
  const _DraftGridCard({
    required this.draft,
    required this.onOpen,
    required this.onDelete,
    this.onRename,
    this.onDuplicate,
  });

  final Draft draft;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final VoidCallback? onRename;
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
                  top: 6,
                  right: 6,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (onRename != null || onDuplicate != null) ...[
                        Material(
                          color: Colors.white.withValues(alpha: .92),
                          shape: const CircleBorder(),
                          child: PopupMenuButton<String>(
                            padding: EdgeInsets.zero,
                            iconSize: 16,
                            icon: const Icon(
                              Icons.more_horiz_rounded,
                              size: 16,
                              color: Color(0xFF4B5563),
                            ),
                            onSelected: (value) {
                              if (value == 'rename') onRename?.call();
                              if (value == 'duplicate') onDuplicate?.call();
                            },
                            itemBuilder: (_) => [
                              if (onRename != null)
                                const PopupMenuItem(
                                  value: 'rename',
                                  child: Text('Rename'),
                                ),
                              if (onDuplicate != null)
                                const PopupMenuItem(
                                  value: 'duplicate',
                                  child: Text('Duplicate'),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Material(
                        color: Colors.white.withValues(alpha: .92),
                        shape: const CircleBorder(),
                        child: InkWell(
                          onTap: onDelete,
                          customBorder: const CircleBorder(),
                          child: const Padding(
                            padding: EdgeInsets.all(6),
                            child: Icon(
                              PhosphorIconsRegular.trash,
                              size: 16,
                              color: Color(0xFF4B5563),
                            ),
                          ),
                        ),
                      ),
                    ],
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
