import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/catalog.dart';
import '../../models/editor_element.dart';
import '../../services/font_store.dart';
import '../../widgets/canvas_popup.dart';

const _recentFontsKey = 'recent_fonts_v1';
const _fontCategories = <String>[
  'All',
  'Recent',
  'Devanagari',
  'Sans',
  'Serif',
  'Display',
  'Script',
];

const _recommendedFontFamilies = <String>[
  'Poppins',
  'Mukta',
  'Inter',
  'PlayfairDisplay',
  'Lora',
  'BebasNeue',
];

Future<List<String>> _loadRecentFonts() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_recentFontsKey) ?? const [];
  } catch (_) {
    return const [];
  }
}

Future<void> recordRecentFont(String family) async {
  if (family.isEmpty) return;
  try {
    final prefs = await SharedPreferences.getInstance();
    final next = [
      family,
      ...(prefs.getStringList(_recentFontsKey) ?? const [])
          .where((f) => f != family),
    ];
    await prefs.setStringList(_recentFontsKey, next.take(8).toList());
  } catch (_) {
    // Ignore storage failures in restricted environments.
  }
}

/// Font chooser for [element]: search bar, style/recent filters, bundled
/// Devanagari/Latin fonts, imported custom fonts (with import/remove), and a
/// preview line in each face.
///
/// [updateElement] applies a change to [element] as one undoable step.
Future<void> showFontPicker(
  BuildContext context, {
  required EditorElement element,
  required void Function(EditorElement, void Function()) updateElement,
}) async {
  await FontStore.loadAll();
  final recents = await _loadRecentFonts();
  if (!context.mounted) return;
  final picked = await showCanvasModalPopup<String?>(
    context: context,
    builder: (context) => _FontPickerSheet(
      element: element,
      recents: recents,
      updateElement: updateElement,
    ),
  );
  if (picked != null) {
    if (picked.isNotEmpty) {
      await recordRecentFont(picked);
    }
    updateElement(
      element,
      () => element.fontFamily = picked.isEmpty ? null : picked,
    );
  }
}

class _FontPickerSheet extends StatefulWidget {
  const _FontPickerSheet({
    required this.element,
    required this.recents,
    required this.updateElement,
  });

  final EditorElement element;
  final List<String> recents;
  final void Function(EditorElement, void Function()) updateElement;

  @override
  State<_FontPickerSheet> createState() => _FontPickerSheetState();
}

class _FontPickerSheetState extends State<_FontPickerSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _activeCategory = 'All';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _query.trim().toLowerCase();
    final customFonts = FontStore.fonts.where((font) {
      if (_activeCategory == 'Recent') {
        if (!widget.recents.contains(font.family)) return false;
      } else if (_activeCategory != 'All') {
        return false;
      }
      if (q.isEmpty) return true;
      return font.label.toLowerCase().contains(q);
    }).toList();

    final filteredFonts = editorFonts.where((font) {
      if (_activeCategory == 'Recent') {
        final key = font.family ?? '';
        if (key.isEmpty || !widget.recents.contains(key)) return false;
      } else if (_activeCategory != 'All' &&
          font.category != _activeCategory) {
        return false;
      }
      if (q.isEmpty) return true;
      return font.label.toLowerCase().contains(q) ||
          font.category.toLowerCase().contains(q);
    }).toList();

    if (_activeCategory == 'Recent') {
      filteredFonts.sort((a, b) {
        final ai = widget.recents.indexOf(a.family ?? '');
        final bi = widget.recents.indexOf(b.family ?? '');
        return ai.compareTo(bi);
      });
    }

    final hasMatches = customFonts.isNotEmpty || filteredFonts.isNotEmpty;
    final showSections = _activeCategory == 'All' && q.isEmpty;
    final recentOptions = showSections
        ? widget.recents
            .map(
              (fam) => editorFonts
                  .where((f) => f.family == fam)
                  .firstOrNull,
            )
            .whereType<FontOption>()
            .toList()
        : const <FontOption>[];
    final recommendedOptions = showSections
        ? _recommendedFontFamilies
            .map(
              (fam) => editorFonts
                  .where((f) => f.family == fam)
                  .firstOrNull,
            )
            .whereType<FontOption>()
            .toList()
        : const <FontOption>[];

    return SafeArea(
      top: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Center(
              child: Text(
                'Font',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search fonts',
                    prefixIcon: const Icon(
                      TablerIcons.search,
                      size: 18,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(TablerIcons.x, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          ),
                    isDense: true,
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _fontCategories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final cat = _fontCategories[i];
                    return ChoiceChip(
                      label: Text(cat),
                      selected: _activeCategory == cat,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _activeCategory = cat),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  layoutBuilder: (currentChild, previousChildren) => Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      for (final prev in previousChildren)
                        Positioned.fill(child: IgnorePointer(child: prev)),
                      ?currentChild,
                    ],
                  ),
                  child: KeyedSubtree(
                    key: ValueKey('font-cat-$_activeCategory'),
                    child: hasMatches
                        ? ListView(
                        children: [
                          if (customFonts.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                              child: Text(
                                'Imported',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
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
                                selected:
                                    widget.element.fontFamily == font.family,
                                trailing: IconButton(
                                  icon: const Icon(
                                    TablerIcons.trash,
                                    size: 18,
                                  ),
                                  tooltip: 'Remove font',
                                  onPressed: () async {
                                    await FontStore.remove(font);
                                    if (!context.mounted) return;
                                    if (widget.element.fontFamily ==
                                        font.family) {
                                      widget.updateElement(
                                        widget.element,
                                        () => widget.element.fontFamily = null,
                                      );
                                    }
                                    setState(() {});
                                  },
                                ),
                                onTap: () =>
                                    Navigator.pop(context, font.family),
                              ),
                            const Divider(),
                          ],
                          if (recentOptions.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                              child: Text(
                                'Recently used',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            for (final font in recentOptions)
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
                                selected:
                                    widget.element.fontFamily == font.family,
                                onTap: () =>
                                    Navigator.pop(context, font.family ?? ''),
                              ),
                            const Divider(),
                          ],
                          if (recommendedOptions.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                              child: Text(
                                'Recommended',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            for (final font in recommendedOptions)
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
                                selected:
                                    widget.element.fontFamily == font.family,
                                onTap: () =>
                                    Navigator.pop(context, font.family ?? ''),
                              ),
                            const Divider(),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                              child: Text(
                                'All fonts',
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                          for (final font in filteredFonts)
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
                              selected:
                                  widget.element.fontFamily == font.family,
                              trailing:
                                  widget.element.fontFamily == font.family
                                  ? Icon(
                                      TablerIcons.check,
                                      size: 16,
                                      color: theme.colorScheme.onSurface,
                                    )
                                  : null,
                              onTap: () =>
                                  Navigator.pop(context, font.family ?? ''),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            child: Text(
                              'Have a custom font like Preeti? Import its .ttf or .otf file from your phone.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      )
                    : Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 28,
                        ),
                        child: Text(
                          _activeCategory == 'Recent' && q.isEmpty
                              ? 'No recently used fonts yet.'
                              : 'No fonts match your search.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ),
                ),
              ),
            ],
      ),
    );
  }
}
