import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../services/template_suggestions.dart';
import 'template_preview.dart';

/// Shared fitted solid bottom sheet for draft actions on Home and Library.
void showDraftOptionsSheet(
  BuildContext context, {
  required Draft draft,
  VoidCallback? onDownload,
  VoidCallback? onDuplicate,
  VoidCallback? onDelete,
}) {
  final theme = Theme.of(context);
  final timeLabel = TemplateSuggestions.relativeTime(draft.updatedAt);

  GlassModalSheet.show<void>(
    context: context,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (sheetContext) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.black.withValues(alpha: .08),
                      ),
                    ),
                    child: DraftPreview(
                      draft: draft,
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          draft.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${draft.sizeLabel} · $timeLabel',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const GlassDivider(),
            if (onDownload != null)
              GlassListTile(
                leading: const Icon(PhosphorIconsRegular.downloadSimple),
                title: const Text('Download'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onDownload();
                },
              ),
            if (onDuplicate != null)
              GlassListTile(
                leading: const Icon(PhosphorIconsRegular.copy),
                title: const Text('Make a copy'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onDuplicate();
                },
              ),
            if (onDelete != null) ...[
              const GlassDivider(),
              GlassListTile(
                leading: Icon(
                  PhosphorIconsRegular.trash,
                  color: theme.colorScheme.error,
                ),
                title: Text(
                  'Delete',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onDelete();
                },
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// Consistent floating white rounded-square overflow trigger for draft cards.
class DraftOptionsButton extends StatelessWidget {
  const DraftOptionsButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: 'Draft options',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(11),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .09),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(11),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              width: 36,
              height: 36,
              child: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
