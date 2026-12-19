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
    return Scaffold(
      appBar: AppBar(title: const Text('Drafts')),
      body: drafts.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsRegular.folderOpen,
                      size: 64,
                      color: Theme.of(context).colorScheme.outline,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No drafts yet',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Designs you create are saved on this phone\nand show up here.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      onPressed: onCreate,
                      icon: const Icon(PhosphorIconsRegular.plus),
                      label: const Text('Create a design'),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: drafts.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final draft = drafts[index];
                return ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      PhosphorIconsRegular.image,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  title: Text(draft.title),
                  subtitle: Text(
                    '${draft.sizeLabel} · ${_formatDate(draft.createdAt)}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(PhosphorIconsRegular.trash),
                    tooltip: 'Delete draft',
                    onPressed: () => onDelete(draft),
                  ),
                  onTap: () => onOpen(draft),
                );
              },
            ),
    );
  }

  String _formatDate(DateTime date) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)} '
        '${two(date.hour)}:${two(date.minute)}';
  }
}
