import 'package:flutter/material.dart';

import '../../data/catalog.dart';
import '../../icons/phosphor_icons.dart';
import '../../widgets/template_preview.dart';

/// Template picker sheet body. Owns its search controller so the TextField
/// never outlives it during the pop animation.
class TemplatesSheet extends StatefulWidget {
  const TemplatesSheet({super.key, required this.onApply});

  final void Function(TemplateItem template, bool keepExisting) onApply;

  @override
  State<TemplatesSheet> createState() => TemplatesSheetState();
}

class TemplatesSheetState extends State<TemplatesSheet> {
  final TextEditingController _query = TextEditingController();
  String? _category;
  bool _keepExisting = false;

  late final List<String> _categories = {
    for (final t in templates)
      if (t.category.isNotEmpty) t.category,
  }.toList()..sort();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim().toLowerCase();
    final filtered = templates
        .where(
          (t) =>
              (q.isEmpty ||
                  t.name.toLowerCase().contains(q) ||
                  t.category.toLowerCase().contains(q)) &&
              (_category == null || t.category == _category),
        )
        .toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.68,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Templates',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Text(
                  '${filtered.length}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search templates…',
                prefixIcon: const Icon(
                  PhosphorIconsRegular.magnifyingGlass,
                  size: 18,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final c in _categories) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                ],
              ],
            ),
          ),
          SwitchListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: const Text('Keep existing elements'),
            value: _keepExisting,
            onChanged: (v) => setState(() => _keepExisting = v),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'No templates match.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView(
                    children: [
                      for (final t in filtered)
                        ListTile(
                          leading: SizedBox(
                            width: 44,
                            height: 54,
                            child: TemplatePreview(
                              template: t,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          title: Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('${t.category} · ${t.sizeLabel}'),
                          onTap: () {
                            Navigator.pop(context);
                            widget.onApply(t, _keepExisting);
                          },
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
