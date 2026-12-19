import 'package:flutter/material.dart';

import '../data/catalog.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onUseTemplate});

  final ValueChanged<TemplateItem> onUseTemplate;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Design Maker')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Start with a template',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Pick one, then make it yours. Everything stays on this phone.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: templates.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: .85,
            ),
            itemBuilder: (context, index) {
              final template = templates[index];
              return InkWell(
                onTap: () => onUseTemplate(template),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: template.color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(template.icon, size: 32, color: Colors.white),
                      const Spacer(),
                      Text(
                        template.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${template.category} · ${template.sizeLabel}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
