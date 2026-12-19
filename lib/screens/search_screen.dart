import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';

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
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          children: [
            Text('Templates', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'Search, filter, and start designing.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            TextField(
              decoration: const InputDecoration(
                hintText: 'Search templates',
                prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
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
                      color: selected ? theme.colorScheme.onPrimary : theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                    selectedColor: theme.colorScheme.primary,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    side: BorderSide.none,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            if (results.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 48),
                child: Text(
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
              )
            else
              for (final template in results) ...[
                _TemplateListTile(template: template, onTap: () => widget.onUseTemplate(template)),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _TemplateListTile extends StatelessWidget {
  const _TemplateListTile({required this.template, required this.onTap});
  final TemplateItem template;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.cardTheme.color,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: template.color,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(template.icon, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(template.name, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(
                    '${template.category} · ${template.sizeLabel}',
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Icon(PhosphorIconsRegular.caretRight, size: 16, color: theme.colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
