import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../data/catalog.dart';
import '../models/draft.dart';
import '../services/template_suggestions.dart';
import '../widgets/category_tile.dart';
import '../widgets/draft_options_sheet.dart';
import '../widgets/edited_time_text.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/template_options_sheet.dart';
import '../widgets/template_preview.dart';

part 'home/home_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.drafts,
    required this.onUseTemplate,
    required this.onOpenDraft,
    required this.onOpenDrafts,
    required this.onCreate,
    required this.onCreatePreset,
    this.onCreateCustom,
    required this.onOpenTemplates,
    required this.onOpenCategory,
    this.onRenameDraft,
    this.onDownloadDraft,
    this.onDuplicateDraft,
    this.onDeleteDraft,
    this.favoriteTemplateKeys = const {},
    this.onToggleFavoriteTemplate,
  });

  final List<Draft> drafts;
  final ValueChanged<TemplateItem> onUseTemplate;
  final ValueChanged<Draft> onOpenDraft;
  final void Function(Draft draft, String newTitle)? onRenameDraft;
  final ValueChanged<Draft>? onDownloadDraft;
  final ValueChanged<Draft>? onDuplicateDraft;
  final ValueChanged<Draft>? onDeleteDraft;
  final Set<String> favoriteTemplateKeys;
  final ValueChanged<TemplateItem>? onToggleFavoriteTemplate;
  final VoidCallback onOpenDrafts;
  final VoidCallback onCreate;
  final ValueChanged<CanvasPreset> onCreatePreset;
  final VoidCallback? onCreateCustom;
  final VoidCallback onOpenTemplates;
  final ValueChanged<String> onOpenCategory;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';

  Future<void> _jumpToSearch() async {
    if (_scrollCtrl.hasClients && _scrollCtrl.offset > 0) {
      await _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
    if (mounted) _searchFocus.requestFocus();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final drafts = widget.drafts;
    final onUseTemplate = widget.onUseTemplate;
    final onOpenDraft = widget.onOpenDraft;
    final onRenameDraft = widget.onRenameDraft;
    final onDownloadDraft = widget.onDownloadDraft;
    final onDuplicateDraft = widget.onDuplicateDraft;
    final onDeleteDraft = widget.onDeleteDraft;
    final onOpenDrafts = widget.onOpenDrafts;
    final onCreate = widget.onCreate;
    final onCreatePreset = widget.onCreatePreset;
    final onCreateCustom = widget.onCreateCustom;
    final onOpenTemplates = widget.onOpenTemplates;
    final onOpenCategory = widget.onOpenCategory;
    final recentDrafts = [...drafts]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final trimmedQuery = _query.trim();
    final isSearching = trimmedQuery.isNotEmpty;
    final matchedDrafts = isSearching
        ? recentDrafts.where((d) {
            final q = trimmedQuery.toLowerCase();
            return d.title.toLowerCase().contains(q) ||
                d.sizeLabel.contains(q) ||
                (d.category?.toLowerCase().contains(q) ?? false);
          }).toList()
        : const <Draft>[];
    final matchedTemplates = isSearching
        ? searchTemplates(templates, trimmedQuery)
        : const <TemplateItem>[];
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
              onSearchTap: _jumpToSearch,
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

                // Live inline search across both drafts and templates.
                Container(
                  key: const ValueKey('home_search_bar'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.black.withValues(alpha: 0.06),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(
                        LucideIcons.search,
                        size: 19,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          focusNode: _searchFocus,
                          textInputAction: TextInputAction.search,
                          onChanged: (v) => setState(() => _query = v),
                          onTapOutside: (_) =>
                              FocusScope.of(context).unfocus(),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurface,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search templates & drafts',
                            hintStyle: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                            filled: false,
                            isDense: true,
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      if (_query.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              LucideIcons.x,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),

                if (isSearching) ...[
                  if (matchedDrafts.isEmpty && matchedTemplates.isEmpty)
                    EmptyStateView(
                      imageAsset: 'assets/empty/search.png',
                      title: 'No results for "$trimmedQuery".',
                      message: 'Try a color, style, size, or category.',
                      compact: true,
                    )
                  else ...[
                    if (matchedDrafts.isNotEmpty) ...[
                      Text(
                        'Drafts',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 178,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: matchedDrafts.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 14),
                          itemBuilder: (context, i) {
                            final draft = matchedDrafts[i];
                            return _RecentDraftTile(
                              draft: draft,
                              onTap: () => onOpenDraft(draft),
                              onRename: onRenameDraft != null
                                  ? (next) => onRenameDraft(draft, next)
                                  : null,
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
                      const SizedBox(height: 24),
                    ],
                    if (matchedTemplates.isNotEmpty) ...[
                      Text(
                        'Templates',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: matchedTemplates.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 2,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.78,
                            ),
                        itemBuilder: (context, i) {
                          final template = matchedTemplates[i];
                          final onToggle = widget.onToggleFavoriteTemplate;
                          return _SuggestedTemplateCard(
                            width: null,
                            template: template,
                            onTap: () => onUseTemplate(template),
                            isFavorite: widget.favoriteTemplateKeys.contains(
                              template.key,
                            ),
                            onToggleFavorite: onToggle == null
                                ? null
                                : () => onToggle(template),
                          );
                        },
                      ),
                    ],
                  ],
                ] else ...[
                // 1. Recently opened strip or Start creating hero.
                if (recentDrafts.isNotEmpty) ...[
                  _SectionHeader(
                    title: 'Recently opened',
                    action: 'See all',
                    onAction: onOpenDrafts,
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 178,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: recentDrafts.length.clamp(0, 6),
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, i) {
                        final draft = recentDrafts[i];
                        return _RecentDraftTile(
                          draft: draft,
                          onTap: () => onOpenDraft(draft),
                          onRename: onRenameDraft != null
                              ? (next) => onRenameDraft(draft, next)
                              : null,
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
                    itemCount:
                        canvasPresets.length + (onCreateCustom != null ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, i) {
                      if (i == canvasPresets.length) {
                        return _CustomSizeChip(onTap: onCreateCustom!);
                      }
                      return _QuickSizeChip(
                        preset: canvasPresets[i],
                        index: i,
                        onTap: () => onCreatePreset(canvasPresets[i]),
                      );
                    },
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
                    height: 198,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: suggested.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, index) {
                        final template = suggested[index];
                        final onToggle = widget.onToggleFavoriteTemplate;
                        return _SuggestedTemplateCard(
                          template: template,
                          onTap: () => onUseTemplate(template),
                          isFavorite: widget.favoriteTemplateKeys.contains(
                            template.key,
                          ),
                          onToggleFavorite: onToggle == null
                              ? null
                              : () => onToggle(template),
                        );
                      },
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
                ],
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
