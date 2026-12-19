import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';

import '../data/catalog.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.onUseTemplate});

  final ValueChanged<TemplateItem> onUseTemplate;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';

  List<TemplateItem> get _results {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return templates;
    return templates
        .where(
          (template) =>
              template.name.toLowerCase().contains(query) ||
              template.category.toLowerCase().contains(query) ||
              template.sizeLabel.contains(query),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final results = _results;
    return Scaffold(
      appBar: AppBar(title: const Text('Templates')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              hintText: 'Search templates',
              prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass),
              border: OutlineInputBorder(),
            ),
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 16),
          if (results.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Text(
                'No templates match "${_query.trim()}".',
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final template in results)
              ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: template.color,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(template.icon, color: Colors.white),
                ),
                title: Text(template.name),
                subtitle: Text('${template.category} · ${template.sizeLabel}'),
                trailing: const Icon(PhosphorIconsRegular.caretRight, size: 16),
                onTap: () => widget.onUseTemplate(template),
              ),
        ],
      ),
    );
  }
}
