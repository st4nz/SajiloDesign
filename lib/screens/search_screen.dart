import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../widgets/category_tile.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.onUseTemplate,
    this.selectedCategory,
    this.onCategoryChanged,
  });

  final ValueChanged<TemplateItem> onUseTemplate;
  final String? selectedCategory;
  final ValueChanged<String>? onCategoryChanged;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';
  String _category = 'All';

  Future<void> _jumpToSearch() async {
    if (_scrollCtrl.hasClients) {
      await _scrollCtrl.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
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

  String get _activeCategory => widget.selectedCategory ?? _category;

  void _selectCategory(String category) {
    final onChanged = widget.onCategoryChanged;
    if (onChanged != null) {
      onChanged(category);
    } else {
      setState(() => _category = category);
    }
  }

  List<String> get _categories => [
    ...{...templateCategories, for (final t in templates) t.category},
  ];

  Map<String, List<TemplateItem>> get _groupedResults {
    final q = _query.trim().toLowerCase();
    final activeCategory = _activeCategory;
    final filtered = templates.where((t) {
      final matchQuery =
          q.isEmpty ||
          t.name.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q) ||
          t.sizeLabel.contains(q);
      final matchCat = activeCategory == 'All' || t.category == activeCategory;
      return matchQuery && matchCat;
    });

    final grouped = <String, List<TemplateItem>>{};
    for (final cat in _categories) {
      final items = filtered.where((t) => t.category == cat).toList();
      if (items.isNotEmpty) grouped[cat] = items;
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeCategory = _activeCategory;
    final grouped = _groupedResults;

    return SafeArea(
      bottom: false,
      child: Stack(
        children: [
          ListView(
            controller: _scrollCtrl,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
            children: [
              Text('Templates', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 16),

              // Solid-glass search bar using bundled Phosphor icon.
              GlassSurface(
                borderRadius: 18,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 19,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        focusNode: _searchFocus,
                        onChanged: (v) => setState(() => _query = v),
                        style: theme.textTheme.bodyMedium,
                        decoration: const InputDecoration(
                          hintText: 'Search templates',
                          filled: false,
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 12),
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
                            Icons.close_rounded,
                            size: 18,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Browse categories matching Home.
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Browse categories',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (activeCategory != 'All')
                    TextButton(
                      onPressed: () => _selectCategory('All'),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.onSurface,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'All',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 136,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, i) {
                    final category = _categories[i];
                    final isSelected = category == activeCategory;
                    return CategoryTile(
                      label: category,
                      imageAsset: categoryImage(category),
                      icon: categoryIcon(category),
                      tint: categoryTint(category),
                      selected: isSelected,
                      onTap: () =>
                          _selectCategory(isSelected ? 'All' : category),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),

              // Category sections with horizontally scrollable template rails.
              if (grouped.isEmpty)
                GlassContainer.card(
                  surfaceStyle: GlassSurfaceStyle.solid,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 44,
                  ),
                  child: Column(
                    children: [
                      Icon(
                        PhosphorIconsRegular.layout,
                        size: 36,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        _query.trim().isNotEmpty
                            ? 'No templates match "${_query.trim()}".'
                            : activeCategory == 'All'
                            ? 'No templates yet.'
                            : 'No $activeCategory templates yet.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final entry in grouped.entries) ...[
                  Text(
                    entry.key,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 248,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: entry.value.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 14),
                      itemBuilder: (context, i) => _TemplateCard(
                        template: entry.value[i],
                        onTap: () => widget.onUseTemplate(entry.value[i]),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                ],
            ],
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _scrollCtrl,
                builder: (context, _) {
                  final offset = _scrollCtrl.hasClients
                      ? _scrollCtrl.offset
                      : 0.0;
                  final raw = ((offset - 16.0) / 56.0).clamp(0.0, 1.0);
                  final t = Curves.easeInOutCubic.transform(raw);
                  final ink = theme.colorScheme.onSurface.withValues(alpha: t);
                  // Interpolate color alphas directly (no Opacity saveLayer)
                  // and keep the header mounted so scrolling never triggers a
                  // mid-gesture layout/raster hitch.
                  return IgnorePointer(
                    ignoring: t < 0.5,
                    child: ExcludeSemantics(
                      excluding: t < 0.5,
                      child: Transform.translate(
                        offset: Offset(0, -10.0 * (1.0 - t)),
                        child: Container(
                          key: const ValueKey('compact_templates_header'),
                          height: 52,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.96 * t),
                            border: Border(
                              bottom: BorderSide(
                                color: theme.colorScheme.outlineVariant
                                    .withValues(alpha: t),
                              ),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04 * t),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Templates',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    color: ink,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Search templates',
                                onPressed: _jumpToSearch,
                                icon: Icon(
                                  PhosphorIconsRegular.magnifyingGlass,
                                  size: 20,
                                  color: ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  const _TemplateCard({required this.template, required this.onTap});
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
