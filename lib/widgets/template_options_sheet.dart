import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import 'glass_surface.dart';
import 'template_preview.dart';

/// Fitted solid bottom sheet for template actions on Home and Templates.
void showTemplateOptionsSheet(
  BuildContext context, {
  required TemplateItem template,
  required VoidCallback onUseTemplate,
  bool isFavorite = false,
  VoidCallback? onToggleFavorite,
}) {
  showAppSheet<void>(
    context: context,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    expandedColor: Colors.white,
    expandedDarkColor: const Color(0xFF1C1D22),
    builder: (sheetContext) => _TemplateOptionsSheetBody(
      hostContext: context,
      sheetContext: sheetContext,
      template: template,
      initialFavorite: isFavorite,
      onUseTemplate: onUseTemplate,
      onToggleFavorite: onToggleFavorite,
    ),
  );
}

class _TemplateOptionsSheetBody extends StatefulWidget {
  const _TemplateOptionsSheetBody({
    required this.hostContext,
    required this.sheetContext,
    required this.template,
    required this.initialFavorite,
    required this.onUseTemplate,
    this.onToggleFavorite,
  });

  final BuildContext hostContext;
  final BuildContext sheetContext;
  final TemplateItem template;
  final bool initialFavorite;
  final VoidCallback onUseTemplate;
  final VoidCallback? onToggleFavorite;

  @override
  State<_TemplateOptionsSheetBody> createState() =>
      _TemplateOptionsSheetBodyState();
}

class _TemplateOptionsSheetBodyState extends State<_TemplateOptionsSheetBody> {
  late bool _isFavorite = widget.initialFavorite;

  void _toggleFavorite() {
    widget.onToggleFavorite?.call();
    setState(() => _isFavorite = !_isFavorite);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final template = widget.template;

    return ColoredBox(
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 18, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      template.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.35,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            categoryIcon(template.category),
                            size: 15,
                            color: ink,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${template.category} · ${template.sizeLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
              const SizedBox(height: 6),
              if (widget.onToggleFavorite != null)
                _SheetActionRow(
                  icon: _HeartToggleIcon(filled: _isFavorite, size: 21),
                  label: _isFavorite
                      ? 'Saved to favorites'
                      : 'Save to favorites',
                  fontWeight: _isFavorite ? FontWeight.w600 : FontWeight.w500,
                  onTap: _toggleFavorite,
                ),
              _SheetActionRow(
                icon: Icon(TablerIcons.edit, size: 21, color: ink),
                label: 'Customize this template',
                onTap: () {
                  Navigator.of(widget.sheetContext).pop();
                  widget.onUseTemplate();
                },
              ),
              _SheetActionRow(
                icon: Icon(TablerIcons.zoomIn, size: 21, color: ink),
                label: 'Preview template',
                onTap: () {
                  Navigator.of(widget.sheetContext).pop();
                  showTemplatePreviewDialog(
                    widget.hostContext,
                    template: template,
                    onUseTemplate: widget.onUseTemplate,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetActionRow extends StatelessWidget {
  const _SheetActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.fontWeight = FontWeight.w500,
  });

  final Widget icon;
  final String label;
  final VoidCallback onTap;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        highlightColor: scheme.onSurface.withValues(alpha: 0.04),
        splashColor: scheme.onSurface.withValues(alpha: 0.06),
        child: SizedBox(
          height: 54,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  height: 24,
                  child: Center(child: icon),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurface,
                      fontSize: 15.5,
                      fontWeight: fontWeight,
                      letterSpacing: -0.15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Exact Lucide heart geometry with seamless outline-to-filled ink toggle.
class _HeartToggleIcon extends StatelessWidget {
  const _HeartToggleIcon({required this.filled, this.size = 21});

  final bool filled;
  final double size;

  static const _heartPath =
      'M2 9.5a5.5 5.5 0 0 1 9.591-3.676.56.56 0 0 0 .818 0'
      'A5.49 5.49 0 0 1 22 9.5c0 2.29-1.5 4-3 5.5'
      'l-5.492 5.313a2 2 0 0 1-3 .019L5 15'
      'c-1.5-1.5-3-3.2-3-5.5';

  @override
  Widget build(BuildContext context) {
    final ink = Theme.of(context).colorScheme.onSurface;
    final hex =
        '#${(ink.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    final fill = filled ? hex : 'none';
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="$fill" stroke="$hex" stroke-width="2" '
        'stroke-linecap="round" stroke-linejoin="round">'
        '<path d="$_heartPath"/></svg>';

    return AnimatedScale(
      scale: filled ? 1.06 : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutBack,
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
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
    builder: (dialogContext) {
      final scheme = Theme.of(dialogContext).colorScheme;
      final ink = scheme.onSurface;
      return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
      backgroundColor: scheme.surfaceContainer,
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
                            color: ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${template.category} · ${template.sizeLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close preview',
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    icon: Icon(TablerIcons.x, size: 20, color: ink),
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
                          color: scheme.outlineVariant,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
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
                style: FilledButton.styleFrom(
                  backgroundColor: ink,
                  foregroundColor: scheme.surface,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  onUseTemplate();
                },
                icon: const Icon(TablerIcons.edit, size: 17),
                label: const Text('Customize this template'),
              ),
            ],
          ),
        ),
      ),
    );
    },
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
            child: Icon(TablerIcons.dots, size: 15, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
