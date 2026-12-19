import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
import '../models/draft.dart';

class DraftsScreen extends StatelessWidget {
  const DraftsScreen({
    super.key,
    required this.drafts,
    required this.onCreate,
    required this.onOpen,
    required this.onDelete,
  });

  final List<Draft> drafts;
  final VoidCallback onCreate;
  final ValueChanged<Draft> onOpen;
  final ValueChanged<Draft> onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: drafts.isEmpty
            ? _Empty(onCreate: onCreate)
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                children: [
                  Row(
                    children: [
                      Expanded(child: Text('Drafts', style: theme.textTheme.headlineMedium)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: theme.colorScheme.outlineVariant),
                        ),
                        child: Text(
                          '${drafts.length}',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Saved on this phone. Tap to keep editing.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  for (final draft in drafts) ...[
                    _DraftCard(draft: draft, onOpen: () => onOpen(draft), onDelete: () => onDelete(draft)),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
      ),
    );
  }
}

class _DraftCard extends StatelessWidget {
  const _DraftCard({required this.draft, required this.onOpen, required this.onDelete});

  final Draft draft;
  final VoidCallback onOpen;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final aspect = (draft.width / draft.height).clamp(.45, 1.6);
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Center(
                child: Container(
                  width: 32,
                  height: 32 * aspect.clamp(.6, 1.2),
                  decoration: BoxDecoration(
                    color: draft.backgroundColor,
                    borderRadius: BorderRadius.circular(3),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    draft.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${draft.sizeLabel} · ${_formatDate(draft.createdAt)}',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(PhosphorIconsRegular.trash, size: 20),
              tooltip: 'Delete draft',
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)} ${two(date.hour)}:${two(date.minute)}';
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
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Icon(PhosphorIconsRegular.folderOpen, size: 38, color: theme.colorScheme.onSurface),
            ),
            const SizedBox(height: 20),
            Text('No drafts yet', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Designs you create are saved on this phone\nand show up here.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(PhosphorIconsRegular.plus),
              label: const Text('Create a design'),
            ),
          ],
        ),
      ),
    );
  }
}
