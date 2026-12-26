import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/draft.dart';
import '../../services/version_store.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/empty_state_view.dart';

/// Shows the saved versions of draft [draftId]. [onRestore] applies a chosen
/// version to the canvas.
Future<void> showVersionHistorySheet(
  BuildContext context, {
  required String draftId,
  required void Function(Draft) onRestore,
}) async {
  final versions = await VersionStore.load(draftId);
  if (!context.mounted) return;
  await showCanvasModalPopup<void>(
    context: context,
    builder: (context) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Version history',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (versions.isNotEmpty)
                  TextButton(
                    onPressed: () async {
                      await VersionStore.clear(draftId);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Clear'),
                  ),
              ],
            ),
          ),
          Flexible(
            child: versions.isEmpty
                ? const EmptyStateView(
                    imageAsset: 'assets/empty/history.png',
                    title: 'No saved versions yet.',
                    message: 'Snapshots save automatically as you edit.',
                    compact: true,
                  )
                : ListView(
                    shrinkWrap: true,
                    children: [
                      for (final (i, v) in versions.reversed.indexed)
                        ListTile(
                          leading: const Icon(
                            LucideIcons.rotateCcw,
                          ),
                          title: Text(_formatVersionTime(v.savedAt)),
                          subtitle: Text(
                            '${v.draft.elements.length} elements · '
                            '${v.draft.sizeLabel}',
                          ),
                          trailing: i == 0
                              ? const Text('Latest')
                              : const Text('Restore'),
                          onTap: () {
                            Navigator.pop(context);
                            onRestore(v.draft);
                          },
                        ),
                    ],
                  ),
          ),
        ],
    ),
  );
}

String _formatVersionTime(DateTime t) {
  final local = t.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  return '${local.day}/${local.month} · $hh:$mm';
}
