import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../data/catalog.dart';
import '../../icons/phosphor_icons.dart';
import '../../models/editor_element.dart';
import '../../services/font_store.dart';

/// Font chooser for [element]: bundled Devanagari/Latin fonts, imported
/// custom fonts (with import/remove), and a preview line in each face.
///
/// [updateElement] applies a change to [element] as one undoable step.
Future<void> showFontPicker(
  BuildContext context, {
  required EditorElement element,
  required void Function(EditorElement, void Function()) updateElement,
}) async {
  await FontStore.loadAll();
  if (!context.mounted) return;
  final picked = await showModalBottomSheet<String?>(
    barrierColor: Colors.transparent,
    context: context,
    isScrollControlled: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setModal) {
        final customFonts = FontStore.fonts;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.75,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Font',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: () async {
                          try {
                            final imported = await FontStore.importFromPicker();
                            if (imported == null || !context.mounted) return;
                            Navigator.pop(context, imported.family);
                          } catch (e) {
                            if (!context.mounted) return;
                            await GlassDialog.show<void>(
                              context: context,
                              title: 'Could not import font',
                              message: '$e',
                              actions: [
                                GlassDialogAction(
                                  label: 'OK',
                                  isPrimary: true,
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                              ],
                            );
                          }
                        },
                        icon: const Icon(
                          PhosphorIconsRegular.uploadSimple,
                          size: 16,
                        ),
                        label: const Text('Import .ttf'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text(
                    'Have a custom font like Preeti? Import its .ttf or .otf file from your phone.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (customFonts.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text(
                      'Imported',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  for (final font in customFonts)
                    ListTile(
                      title: Text(
                        font.label,
                        style: TextStyle(fontFamily: font.family),
                      ),
                      subtitle: Text(
                        'नमस्ते · SajiloDesign',
                        style: TextStyle(
                          fontFamily: font.family,
                          fontSize: 16,
                        ),
                      ),
                      selected: element.fontFamily == font.family,
                      trailing: IconButton(
                        icon: const Icon(PhosphorIconsRegular.trash, size: 18),
                        tooltip: 'Remove font',
                        onPressed: () async {
                          await FontStore.remove(font);
                          if (!context.mounted) return;
                          if (element.fontFamily == font.family) {
                            updateElement(element, () => element.fontFamily = null);
                          }
                          setModal(() {});
                        },
                      ),
                      onTap: () => Navigator.pop(context, font.family),
                    ),
                  const Divider(),
                ],
                for (final font in editorFonts)
                  ListTile(
                    title: Text(
                      font.label,
                      style: TextStyle(
                        fontFamily: font.family,
                        fontVariations: font.variableWeight
                            ? const [FontVariation('wght', 500)]
                            : null,
                      ),
                    ),
                    subtitle: Text(
                      'नमस्ते · SajiloDesign',
                      style: TextStyle(
                        fontFamily: font.family,
                        fontSize: 16,
                        fontVariations: font.variableWeight
                            ? const [FontVariation('wght', 400)]
                            : null,
                      ),
                    ),
                    selected: element.fontFamily == font.family,
                    trailing: element.fontFamily == font.family
                        ? Icon(
                            PhosphorIconsRegular.caretRight,
                            size: 16,
                            color: Theme.of(context).colorScheme.onSurface,
                          )
                        : null,
                    onTap: () => Navigator.pop(context, font.family ?? ''),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
  if (picked != null) {
    updateElement(
      element,
      () => element.fontFamily = picked.isEmpty ? null : picked,
    );
  }
}
