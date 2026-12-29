part of '../home_screen.dart';

class _HomeHeaderDelegate extends SliverPersistentHeaderDelegate {
  _HomeHeaderDelegate({
    required this.theme,
    required this.scrollController,
    required this.onSearchTap,
  });

  final ThemeData theme;
  final ScrollController scrollController;
  final VoidCallback onSearchTap;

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
            final headerRaw = ((offset - 8.0) / 56.0).clamp(0.0, 1.0);
            final headerT = Curves.easeOutCubic.transform(headerRaw);
            final barAlpha = Curves.easeInOutCubic.transform(headerRaw);

            // Bring in the compact search icon right as the inline bar leaves.
            final iconRaw = ((offset - 150.0) / 64.0).clamp(0.0, 1.0);
            final iconAlpha = Curves.easeOutCubic.transform(iconRaw);
            final iconScale =
                0.72 + 0.28 * Curves.easeOutBack.transform(iconRaw);

            final wordmarkScale = lerpDouble(1.0, 0.76, headerT)!;
            final wordmarkTop = lerpDouble(8.0, 0.0, headerT)!;
            final wordmarkHeight = lerpDouble(46.0, minExtent, headerT)!;

            return DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(
                  alpha: 0.96 * barAlpha,
                ),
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
                    right: 64,
                    top: wordmarkTop,
                    height: wordmarkHeight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Transform.scale(
                        scale: wordmarkScale,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'Sajilo',
                              style: theme.textTheme.headlineMedium,
                            ),
                            Text(
                              'Design',
                              style: theme.textTheme.headlineMedium?.copyWith(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Container(
                              width: 6,
                              height: 6,
                              margin: const EdgeInsets.only(top: 10),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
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
                      ignoring: iconRaw < 0.5,
                      child: ExcludeSemantics(
                        excluding: iconRaw < 0.5,
                        child: Transform.translate(
                          offset: Offset(10.0 * (1.0 - iconAlpha), 0),
                          child: Transform.scale(
                            scale: iconScale,
                            child: IconButton(
                              tooltip: 'Search templates',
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
            );
          },
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _HomeHeaderDelegate oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.scrollController != scrollController;
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            foregroundColor: theme.colorScheme.onSurface,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            action,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentDraftTile extends StatelessWidget {
  const _RecentDraftTile({
    required this.draft,
    required this.onTap,
    this.onRename,
    this.onDownload,
    this.onDuplicate,
    this.onDelete,
  });

  final Draft draft;
  final VoidCallback onTap;
  final ValueChanged<String>? onRename;
  final VoidCallback? onDownload;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasMenu =
        onRename != null ||
        onDownload != null ||
        onDuplicate != null ||
        onDelete != null;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 152,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 126,
              width: 152,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.colorScheme.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .06),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: DraftPreview(
                        draft: draft,
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    // Floating white rounded-square overflow menu button.
                    if (hasMenu)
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
                            onDelete: onDelete,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              draft.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall?.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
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

class _SuggestedTemplateCard extends StatelessWidget {
  const _SuggestedTemplateCard({
    required this.template,
    required this.onTap,
    this.isFavorite = false,
    this.onToggleFavorite,
    this.width = 156,
  });

  final TemplateItem template;
  final VoidCallback onTap;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.black.withValues(alpha: .06),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .07),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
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
                isFavorite: isFavorite,
                onUseTemplate: onTap,
                onToggleFavorite: onToggleFavorite,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [theme.colorScheme.primary, theme.colorScheme.tertiary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: theme.colorScheme.primary.withValues(alpha: .22),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'Poppins',
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      color: Colors.white.withValues(alpha: .85),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          TablerIcons.plus,
                          size: 14,
                          color: theme.colorScheme.onSurface,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'New design',
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Mini artboard stack graphic (clean, modern, zero AI sparkle).
            SizedBox(
              width: 68,
              height: 78,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Transform.rotate(
                    angle: -0.14,
                    child: Container(
                      width: 50,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  Transform.rotate(
                    angle: 0.08,
                    child: Container(
                      width: 50,
                      height: 62,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .94),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 22,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(
                                alpha: .16,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 5,
                            width: 28,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            height: 4,
                            width: 20,
                            decoration: BoxDecoration(
                              color: const Color(0xFFD1D5DB),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

(Color, String, String) _quickSizeMeta(int index) => switch (index) {
  0 => (
    const Color(0xFFFDF2F8),
    'assets/sizes/instagram_post.jpg',
    'Instagram Post',
  ),
  1 => (const Color(0xFFFDF2F8), 'assets/sizes/story.jpg', 'Story'),
  2 => (const Color(0xFFFFFBEB), 'assets/sizes/poster.jpg', 'Poster'),
  3 => (const Color(0xFFEFF6FF), 'assets/sizes/slides.jpg', 'Presentation'),
  _ => (
    const Color(0xFFF0FDFA),
    'assets/sizes/thumbnail.jpg',
    'YouTube Thumbnail',
  ),
};

void _showStartFromSheet(
  BuildContext context, {
  required CanvasPreset preset,
  required int index,
  required VoidCallback onBlankDesign,
  required ValueChanged<TemplateItem> onUseTemplate,
}) {
  GlassModalSheet.show<void>(
    context: context,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    expandedColor: Colors.white,
    expandedDarkColor: const Color(0xFF1C1D22),
    builder: (sheetContext) => _StartFromSheetBody(
      sheetContext: sheetContext,
      preset: preset,
      index: index,
      onBlankDesign: onBlankDesign,
      onUseTemplate: onUseTemplate,
    ),
  );
}

class _StartFromSheetBody extends StatefulWidget {
  const _StartFromSheetBody({
    required this.sheetContext,
    required this.preset,
    required this.index,
    required this.onBlankDesign,
    required this.onUseTemplate,
  });

  final BuildContext sheetContext;
  final CanvasPreset preset;
  final int index;
  final VoidCallback onBlankDesign;
  final ValueChanged<TemplateItem> onUseTemplate;

  @override
  State<_StartFromSheetBody> createState() => _StartFromSheetBodyState();
}

class _StartFromSheetBodyState extends State<_StartFromSheetBody> {
  bool _showTemplates = false;

  List<TemplateItem> get _matchingTemplates {
    final targetRatio = widget.preset.width / widget.preset.height;
    return templates
        .where((t) => ((t.width / t.height) - targetRatio).abs() < 0.02)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final meta = _quickSizeMeta(widget.index);

    return ColoredBox(
      color: scheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: _showTemplates
              ? _buildTemplatesView(theme, scheme)
              : _buildChoiceView(theme, scheme, meta.$2),
        ),
      ),
    );
  }

  Widget _buildChoiceView(
    ThemeData theme,
    ColorScheme scheme,
    String imageAsset,
  ) {
    return Padding(
      key: const ValueKey('start_from_choice'),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              imageAsset,
              width: 34,
              height: 34,
              fit: BoxFit.cover,
              cacheWidth: 128,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Start from',
            style: theme.textTheme.titleLarge?.copyWith(
              color: scheme.onSurface,
              fontSize: 21,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _StartFromOptionCard(
                  icon: TablerIcons.copyPlus,
                  label: 'Blank design',
                  onTap: () {
                    Navigator.of(widget.sheetContext).pop();
                    widget.onBlankDesign();
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StartFromOptionCard(
                  icon: TablerIcons.layoutBoard,
                  label: 'Templates',
                  onTap: () => setState(() => _showTemplates = true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTemplatesView(ThemeData theme, ColorScheme scheme) {
    final matching = _matchingTemplates;
    final maxBodyHeight = MediaQuery.sizeOf(context).height * 0.6;
    final presetRatio = (widget.preset.width / widget.preset.height).clamp(
      0.55,
      1.8,
    );

    return Padding(
      key: const ValueKey('start_from_templates'),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Back',
                icon: const Icon(TablerIcons.chevronLeft, size: 22),
                onPressed: () => setState(() => _showTemplates = false),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.preset.name} templates',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      widget.preset.sizeLabel,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (matching.isEmpty)
            EmptyStateView(
              imageAsset: 'assets/empty/templates.png',
              title: 'No ${widget.preset.name} templates yet.',
              message: 'New layouts for this size will appear here.',
              compact: true,
            )
          else
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxBodyHeight),
              child: GridView.builder(
                shrinkWrap: true,
                itemCount: matching.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                  childAspectRatio: (presetRatio * 0.86).clamp(0.55, 1.35),
                ),
                itemBuilder: (context, i) {
                  final template = matching[i];
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(widget.sheetContext).pop();
                      widget.onUseTemplate(template);
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: TemplatePreview(
                              template: template,
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          template.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _StartFromOptionCard extends StatelessWidget {
  const _StartFromOptionCard({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: onTap,
              child: SizedBox(
                height: 118,
                width: double.infinity,
                child: Center(
                  child: Icon(icon, size: 32, color: scheme.onSurface),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickSizeChip extends StatelessWidget {
  const _QuickSizeChip({
    required this.preset,
    required this.index,
    required this.onTap,
  });

  final CanvasPreset preset;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final meta = _quickSizeMeta(index);
    final bg = meta.$1;
    final imageAsset = meta.$2;
    final shortName = meta.$3;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 96,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.black.withValues(alpha: .06),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.asset(
                  imageAsset,
                  width: 90,
                  height: 90,
                  cacheWidth: (90 * MediaQuery.devicePixelRatioOf(context))
                      .round()
                      .clamp(90, 512),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              shortName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                height: 1.15,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              preset.sizeLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomSizeChip extends StatelessWidget {
  const _CustomSizeChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 90,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F3FF),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFF7C3AED).withValues(alpha: .16),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  TablerIcons.resize,
                  size: 30,
                  color: Color(0xFF6D28D9),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Custom',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 1),
            Text(
              'px · in · cm · mm',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontSize: 10,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
