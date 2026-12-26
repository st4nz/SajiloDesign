import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/catalog.dart';
import '../../services/font_store.dart';
import 'font_picker_sheet.dart';

/// Fitted Canva-style Text popup sheet: font search bar on top, a primary
/// "Add a text box" button, and three default heading styles.
class TextSheet extends StatefulWidget {
  const TextSheet({
    super.key,
    required this.onAddTextBox,
    required this.onAddHeading,
    required this.onAddSubheading,
    required this.onAddBodyText,
    required this.onAddWithFont,
  });

  final VoidCallback onAddTextBox;
  final VoidCallback onAddHeading;
  final VoidCallback onAddSubheading;
  final VoidCallback onAddBodyText;
  final ValueChanged<String?> onAddWithFont;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onAddTextBox,
    required VoidCallback onAddHeading,
    required VoidCallback onAddSubheading,
    required VoidCallback onAddBodyText,
    required ValueChanged<String?> onAddWithFont,
  }) async {
    await FontStore.loadAll();
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (_) => TextSheet(
        onAddTextBox: onAddTextBox,
        onAddHeading: onAddHeading,
        onAddSubheading: onAddSubheading,
        onAddBodyText: onAddBodyText,
        onAddWithFont: onAddWithFont,
      ),
    );
  }

  @override
  State<TextSheet> createState() => _TextSheetState();
}

class _TextSheetState extends State<TextSheet> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _pickAndClose(VoidCallback action) {
    Navigator.of(context).pop();
    action();
  }

  Future<void> _pickFontAndClose(String? family) async {
    if (family != null && family.isNotEmpty) {
      await recordRecentFont(family);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    widget.onAddWithFont(family);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final q = _query.trim().toLowerCase();
    final isSearching = q.isNotEmpty;

    final customMatches = isSearching
        ? FontStore.fonts
            .where((f) => f.label.toLowerCase().contains(q))
            .toList()
        : const <CustomFont>[];

    final fontMatches = isSearching
        ? editorFonts
            .where(
              (f) =>
                  f.label.toLowerCase().contains(q) ||
                  f.category.toLowerCase().contains(q),
            )
            .toList()
        : const <FontOption>[];

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.62,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: TextField(
                  controller: _searchCtrl,
                  textInputAction: TextInputAction.search,
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    hintText: 'Search fonts',
                    prefixIcon: const Icon(
                      LucideIcons.search,
                      size: 18,
                    ),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(LucideIcons.x, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          ),
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFF3F4F6),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              if (isSearching)
                Flexible(
                  child: (customMatches.isEmpty && fontMatches.isEmpty)
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                          child: Text(
                            'No fonts match your search.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.only(bottom: 12),
                          children: [
                            for (final font in customMatches)
                              ListTile(
                                title: Text(
                                  font.label,
                                  style: TextStyle(fontFamily: font.family),
                                ),
                                subtitle: Text(
                                  'नमस्ते · SajiloDesign',
                                  style: TextStyle(
                                    fontFamily: font.family,
                                    fontSize: 15,
                                  ),
                                ),
                                onTap: () => _pickFontAndClose(font.family),
                              ),
                            for (final font in fontMatches)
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
                                    fontSize: 15,
                                    fontVariations: font.variableWeight
                                        ? const [FontVariation('wght', 400)]
                                        : null,
                                  ),
                                ),
                                onTap: () => _pickFontAndClose(font.family),
                              ),
                          ],
                        ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: () => _pickAndClose(widget.onAddTextBox),
                        icon: const Icon(LucideIcons.type, size: 18),
                        label: const Text('Add a text box'),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Default text styles',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _TextStyleCard(
                        label: 'Add a heading',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: Color(0xFF111214),
                        ),
                        onTap: () => _pickAndClose(widget.onAddHeading),
                      ),
                      const SizedBox(height: 8),
                      _TextStyleCard(
                        label: 'Add a subheading',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                          color: Color(0xFF111214),
                        ),
                        onTap: () => _pickAndClose(widget.onAddSubheading),
                      ),
                      const SizedBox(height: 8),
                      _TextStyleCard(
                        label: 'Add a little bit of body text',
                        style: const TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: 13.5,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF374151),
                        ),
                        onTap: () => _pickAndClose(widget.onAddBodyText),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TextStyleCard extends StatelessWidget {
  const _TextStyleCard({
    required this.label,
    required this.style,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFECEEF1)),
          ),
          child: Text(label, style: style),
        ),
      ),
    );
  }
}
