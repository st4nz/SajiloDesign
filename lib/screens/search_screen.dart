import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.onUseTemplate});

  final ValueChanged<TemplateItem> onUseTemplate;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  String _category = 'All';

  List<String> get _categories => [
    'All',
    ...{...templateCategories, for (final t in templates) t.category},
  ];

  List<TemplateItem> get _results {
    final q = _query.trim().toLowerCase();
    return templates.where((t) {
      final matchQuery = q.isEmpty ||
          t.name.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q) ||
          t.sizeLabel.contains(q);
      final matchCat = _category == 'All' || t.category == _category;
      return matchQuery && matchCat;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final results = _results;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassBackdrop(
        child: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 112),
          children: [
            Text('Templates', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 2),
            Text(
              'Ready-to-edit layouts for News & Sports.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            GlassSurface(
              borderRadius: 18,
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search templates',
                  fillColor: Colors.transparent,
                  prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass, size: 19),
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final c = _categories[i];
                  final selected = c == _category;
                  return ChoiceChip(
                    label: Text(c),
                    selected: selected,
                    onSelected: (_) => setState(() => _category = c),
                    showCheckmark: false,
                    labelStyle: TextStyle(
                      fontFamily: 'Poppins',
                      color: selected
                          ? theme.colorScheme.onPrimary
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                    selectedColor: theme.colorScheme.primary,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(999),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            if (results.isEmpty)
              Container(
                margin: const EdgeInsets.only(top: 12),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 44),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(20),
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
                          : _category == 'All'
                              ? 'No templates yet.'
                              : 'No $_category templates yet.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              )
            else
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: results.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 14,
                  mainAxisSpacing: 16,
                  childAspectRatio: .68,
                ),
                itemBuilder: (context, i) => _TemplateGridTile(
                  template: results[i],
                  onTap: () => widget.onUseTemplate(results[i]),
                ),
              ),
          ],
          ),
        ),
      ),
    );
  }
}

class _TemplateGridTile extends StatelessWidget {
  const _TemplateGridTile({required this.template, required this.onTap});
  final TemplateItem template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Container(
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
    );
  }
}
