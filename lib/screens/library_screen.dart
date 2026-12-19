import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';

import '../data/catalog.dart';

class LibraryScreen extends StatelessWidget {
  const LibraryScreen({super.key, required this.onShowTemplates});

  final VoidCallback onShowTemplates;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Library')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Your library',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 4),
          Text(
            'Bundled with the app — works fully offline.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          ListTile(
            leading: const Icon(PhosphorIconsRegular.uploadSimple),
            title: const Text('My uploads'),
            subtitle: const Text(
              'No uploads yet — added from the editor later',
            ),
          ),
          ListTile(
            leading: const Icon(PhosphorIconsRegular.squaresFour),
            title: const Text('Templates'),
            subtitle: Text('${templates.length} included templates'),
            trailing: const Icon(PhosphorIconsRegular.caretRight, size: 16),
            onTap: onShowTemplates,
          ),
          const ListTile(
            leading: Icon(PhosphorIconsRegular.image),
            title: Text('Backgrounds'),
            subtitle: Text('Arrives with the editor'),
          ),
          const ListTile(
            leading: Icon(PhosphorIconsRegular.sticker),
            title: Text('Stickers & shapes'),
            subtitle: Text('Arrives with the editor'),
          ),
          const ListTile(
            leading: Icon(PhosphorIconsRegular.textAa),
            title: Text('Fonts'),
            subtitle: Text('Open-licensed fonts only'),
          ),
        ],
      ),
    );
  }
}
