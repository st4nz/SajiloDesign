import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

class DraftsScreen extends StatelessWidget {
  const DraftsScreen({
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: drafts.isEmpty
          ? _Empty(onCreate: onCreate)
          : CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Drafts',
                                style: theme.textTheme.headlineMedium,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color:
                                    theme.colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '${drafts.length}',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Saved locally on this phone.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 16,
                          childAspectRatio: .96,
                        ),
                    delegate: SliverChildBuilderDelegate(
                      (context, i) => _DraftGridCard(
                        draft: drafts[i],
                        onOpen: () => onOpen(drafts[i]),
                        onDelete: () => onDelete(drafts[i]),
                        onRename: onRename == null
                            ? null
                            : () => onRename!(drafts[i]),
                        onDuplicate: onDuplicate == null
                            ? null
                            : () => onDuplicate!(drafts[i]),
                      ),
                      childCount: drafts.length,
                    ),
                  ),
                ),
              ],
            ),
    );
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
        padding: const EdgeInsets.all(32),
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
