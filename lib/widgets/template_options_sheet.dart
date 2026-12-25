import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/catalog.dart';
import 'template_preview.dart';

/// Fitted solid bottom sheet for template actions on the Templates tab.
void showTemplateOptionsSheet(
  BuildContext context, {
  required TemplateItem template,
  required VoidCallback onUseTemplate,
  bool isFavorite = false,
  VoidCallback? onToggleFavorite,
}) {
  final theme = Theme.of(context);
  final tint = categoryTint(template.category);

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
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    template.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: tint.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          categoryIcon(template.category),
                          size: 14,
                          color: tint,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${template.category} · ${template.sizeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const GlassDivider(),
            if (onToggleFavorite != null)
              GlassListTile(
                leading: Icon(
                  LucideIcons.star,
                  color: isFavorite ? theme.colorScheme.primary : null,
                ),
                title: Text(
                  isFavorite ? 'Remove from favorites' : 'Save to favorites',
                  style: isFavorite
                      ? TextStyle(color: theme.colorScheme.primary)
                      : null,
                ),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  onToggleFavorite();
                },
              ),
            GlassListTile(
              leading: const Icon(LucideIcons.squarePen),
              title: const Text('Customize this template'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                onUseTemplate();
              },
            ),
            GlassListTile(
              leading: const Icon(LucideIcons.zoomIn),
              title: const Text('Preview template'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                showTemplatePreviewDialog(
                  context,
                  template: template,
                  onUseTemplate: onUseTemplate,
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// Full preview dialog opened from the template options sheet.
void showTemplatePreviewDialog(
  BuildContext context, {
  required TemplateItem template,
  required VoidCallback onUseTemplate,
}) {
  final theme = Theme.of(context);
  final aspect = template.width / template.height;

  showDialog<void>(
    context: context,
    builder: (dialogContext) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          template.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${template.category} · ${template.sizeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close preview',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: const Icon(LucideIcons.x, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: aspect.clamp(0.45, 2.2),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.black.withValues(alpha: 0.08),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: TemplatePreview(
                        template: template,
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onUseTemplate();
                },
                icon: const Icon(LucideIcons.squarePen, size: 17),
                label: const Text('Customize this template'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Compact translucent circular overflow trigger for template cards.
class TemplateOptionsButton extends StatelessWidget {
  const TemplateOptionsButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Template options',
      child: Material(
        color: Colors.black.withValues(alpha: .36),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 28,
            height: 28,
            child: Icon(LucideIcons.ellipsis, size: 15, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
