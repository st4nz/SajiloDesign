import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../services/template_suggestions.dart';
import '../widgets/category_tile.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.drafts,
    required this.onUseTemplate,
    required this.onOpenDraft,
    required this.onOpenDrafts,
    required this.onCreate,
    required this.onCreatePreset,
    required this.onOpenTemplates,
    required this.onOpenCategory,
    this.onDownloadDraft,
    this.onDuplicateDraft,
    this.onDeleteDraft,
  });

  final List<Draft> drafts;
  final ValueChanged<TemplateItem> onUseTemplate;
  final ValueChanged<Draft> onOpenDraft;
  final ValueChanged<Draft>? onDownloadDraft;
  final ValueChanged<Draft>? onDuplicateDraft;
  final ValueChanged<Draft>? onDeleteDraft;
  final VoidCallback onOpenDrafts;
  final VoidCallback onCreate;
  final ValueChanged<CanvasPreset> onCreatePreset;
  final VoidCallback onOpenTemplates;
  final ValueChanged<String> onOpenCategory;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final drafts = widget.drafts;
    final onUseTemplate = widget.onUseTemplate;
    final onOpenDraft = widget.onOpenDraft;
    final onDownloadDraft = widget.onDownloadDraft;
    final onDuplicateDraft = widget.onDuplicateDraft;
    final onDeleteDraft = widget.onDeleteDraft;
    final onOpenDrafts = widget.onOpenDrafts;
    final onCreate = widget.onCreate;
    final onCreatePreset = widget.onCreatePreset;
    final onOpenTemplates = widget.onOpenTemplates;
    final onOpenCategory = widget.onOpenCategory;
    final recentDrafts = [...drafts]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final suggested = TemplateSuggestions.ranked(templates, recentDrafts);
    final suggestionReason = TemplateSuggestions.reason(recentDrafts);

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
            delegate: _HomeHeaderDelegate(
              theme: theme,
              scrollController: _scrollCtrl,
              onSearchTap: onOpenTemplates,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 112),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const SizedBox(height: 66),

                // Centered greeting headline above the search bar.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'What are you '),
                        TextSpan(
                          text: 'designing',
                          style: TextStyle(
                            color: theme.colorScheme.primary,
                            decoration: TextDecoration.underline,
                            decorationStyle: TextDecorationStyle.wavy,
                            decorationColor: theme.colorScheme.primary,
                            decorationThickness: 2,
                          ),
                        ),
                        const TextSpan(text: ' today?'),
                      ],
                    ),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 24,
                      height: 1.22,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Solid-glass search bar jumping straight to Templates.
                GestureDetector(
                  onTap: onOpenTemplates,
                  child: GlassSurface(
                    borderRadius: 18,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.magnifyingGlass,
                          size: 19,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Search News & Sports templates',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // 1. Recently opened strip or Start creating hero.
                if (recentDrafts.isNotEmpty) ...[
                  _SectionHeader(
                    title: 'Recently opened',
                    action: 'See all',
                    onAction: onOpenDrafts,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 162,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recentDrafts.length.clamp(0, 6),
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, i) {
                        final draft = recentDrafts[i];
                        return _RecentDraftTile(
                          draft: draft,
                          onTap: () => onOpenDraft(draft),
                          onDownload: onDownloadDraft != null
                              ? () => onDownloadDraft(draft)
                              : null,
                          onDuplicate: onDuplicateDraft != null
                              ? () => onDuplicateDraft(draft)
                              : null,
                          onDelete: onDeleteDraft != null
                              ? () => onDeleteDraft(draft)
                              : null,
                        );
                      },
                    ),
                  ),
                ] else
                  _HeroCard(
                    title: 'Start creating',
                    subtitle: 'Blank canvas or ready layout',
                    onTap: onCreate,
                  ),
                const SizedBox(height: 26),

                // 2. Start designing quick-create canvas size cards.
                Text(
                  'Start designing',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 136,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: canvasPresets.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) => _QuickSizeChip(
                      preset: canvasPresets[i],
                      index: i,
                      onTap: () => onCreatePreset(canvasPresets[i]),
                    ),
                  ),
                ),
                const SizedBox(height: 26),

                // 3. Dynamic personalized suggestions rail.
                _SectionHeader(
                  title: 'Templates you might like',
                  action: 'See all',
                  onAction: onOpenTemplates,
                ),
                const SizedBox(height: 2),
                Text(suggestionReason, style: theme.textTheme.bodySmall),
                const SizedBox(height: 12),
                if (suggested.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 32,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Text(
                      'No templates yet.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    height: 248,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: suggested.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, index) => _SuggestedTemplateCard(
                        template: suggested[index],
                        onTap: () => onUseTemplate(suggested[index]),
                      ),
                    ),
                  ),
                const SizedBox(height: 26),

                // 4. Browse template categories strip: preview image above label.
                Text(
                  'Browse template categories',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 136,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: templateCategories.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      final category = templateCategories[i];
                      return CategoryTile(
                        label: category,
                        imageAsset: categoryImage(category),
                        icon: categoryIcon(category),
                        tint: categoryTint(category),
                        onTap: () => onOpenCategory(category),
                      );
                    },
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pins the SajiloDesign wordmark with a scroll-linked shrink and white wash,
/// and glides in a search icon once the inline Home search bar scrolls past.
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
    this.onDownload,
    this.onDuplicate,
    this.onDelete,
  });

  final Draft draft;
  final VoidCallback onTap;
  final VoidCallback? onDownload;
  final VoidCallback? onDuplicate;
  final VoidCallback? onDelete;

  void _showOptionsSheet(BuildContext context) {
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
                    onDownload!();
                  },
                ),
              if (onDuplicate != null)
                GlassListTile(
                  leading: const Icon(PhosphorIconsRegular.copy),
                  title: const Text('Make a copy'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    onDuplicate!();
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
                    onDelete!();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasMenu =
        onDownload != null || onDuplicate != null || onDelete != null;
    final clampedRatio = (draft.width / draft.height).clamp(0.68, 1.5);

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
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(18),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Stack(
                  children: [
                    // Centered page preview rising from bottom edge of the tray.
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: AspectRatio(
                            aspectRatio: clampedRatio,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(10),
                                ),
                                border: Border(
                                  top: BorderSide(
                                    color: Colors.black.withValues(alpha: .06),
                                  ),
                                  left: BorderSide(
                                    color: Colors.black.withValues(alpha: .06),
                                  ),
                                  right: BorderSide(
                                    color: Colors.black.withValues(alpha: .06),
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: .07),
                                    blurRadius: 12,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: DraftPreview(
                                draft: draft,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(9),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // Floating white rounded-square overflow menu button.
                    if (hasMenu)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Tooltip(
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
                                onTap: () => _showOptionsSheet(context),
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
          ],
        ),
      ),
    );
  }
}

class _SuggestedTemplateCard extends StatelessWidget {
  const _SuggestedTemplateCard({required this.template, required this.onTap});

  final TemplateItem template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 156,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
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
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
            const SizedBox(height: 9),
            Text(
              template.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 1),
            Text(
              '${template.category} · ${template.sizeLabel}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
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
                          PhosphorIconsBold.plus,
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
    final meta = switch (index) {
      0 => (const Color(0xFFFDF2F2), 'assets/sizes/post.jpg', 'Post'),
      1 => (const Color(0xFFFDF2F8), 'assets/sizes/story.jpg', 'Story'),
      2 => (const Color(0xFFFFFBEB), 'assets/sizes/poster.jpg', 'Poster'),
      3 => (const Color(0xFFEFF6FF), 'assets/sizes/slides.jpg', 'Slides'),
      _ => (const Color(0xFFF0FDFA), 'assets/sizes/thumbnail.jpg', 'Thumb'),
    };
    final bg = meta.$1;
    final imageAsset = meta.$2;
    final shortName = meta.$3;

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
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              shortName,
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
