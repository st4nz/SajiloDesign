import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/catalog.dart';
import '../../services/brand_kit_store.dart';
import '../../services/font_store.dart';
import '../../widgets/editor_slider.dart';
import '../../widgets/element_image.dart';

String brandHexOf(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';

String brandFontLabel(String? family) {
  if (family == null || family.isEmpty) return 'System';
  for (final f in editorFonts) {
    if (f.family == family) return f.label;
  }
  for (final f in FontStore.fonts) {
    if (f.family == family) return f.label;
  }
  return family;
}

/// Visual summary hero card at the top of [BrandKitPage].
class BrandOverviewCard extends StatelessWidget {
  const BrandOverviewCard({super.key, required this.kit});

  final BrandKit kit;

  @override
  Widget build(BuildContext context) {
    final stripColors = kit.colors.isEmpty
        ? const [
            Color(0xFFE5E7EB),
            Color(0xFFD1D5DB),
            Color(0xFFF3F4F6),
          ]
        : kit.colors.take(8).toList();
    final headingStyle = kit.styleFor(BrandTextRole.heading);
    final bodyStyle = kit.styleFor(BrandTextRole.body);
    final primaryLogo = kit.logos.isNotEmpty ? kit.logos.first : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 10,
            child: Row(
              children: [
                for (final c in stripColors)
                  Expanded(child: ColoredBox(color: c)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Row(
              children: [
                if (primaryLogo != null) ...[
                  Container(
                    width: 54,
                    height: 54,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: ElementImage(
                      path: primaryLogo.path,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kit.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: headingStyle.family,
                          fontSize: 20,
                          fontWeight: headingStyle.weight,
                          color: const Color(0xFF111214),
                        ),
                      ),
                      if (kit.tagline.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          kit.tagline.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: bodyStyle.family,
                            fontSize: 13,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        '${kit.colors.length} colors · ${kit.logos.length} logos · ${kit.graphicsPaths.length} graphics',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFF94A3B8),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Modal bottom sheet to switch between locally saved Brand Kits or create one.
Future<void> showBrandKitSwitcherSheet(
  BuildContext context, {
  required Future<void> Function() onCreate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => SafeArea(
      top: false,
      child: ValueListenableBuilder<BrandKitsState>(
        valueListenable: BrandKitStore.kitsNotifier,
        builder: (_, state, _) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Brand kits',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(sheetCtx).pop();
                      onCreate();
                    },
                    icon: const Icon(LucideIcons.plus, size: 16),
                    label: const Text('New kit'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: state.kits.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) {
                    final k = state.kits[i];
                    final active = k.id == state.activeId;
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: SizedBox(
                        width: 44,
                        height: 28,
                        child: Row(
                          children: [
                            for (final c
                                in (k.colors.isEmpty
                                        ? const [Color(0xFFE5E7EB)]
                                        : k.colors)
                                    .take(3))
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(right: 2),
                                  decoration: BoxDecoration(
                                    color: c,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: Colors.black.withValues(
                                        alpha: 0.08,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      title: Text(
                        k.name,
                        style: TextStyle(
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                      subtitle: Text(
                        '${k.colors.length} colors · ${k.logos.length} logos',
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: active
                          ? const Icon(LucideIcons.check, size: 18)
                          : null,
                      onTap: () async {
                        await BrandKitStore.selectKit(k.id);
                        if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Simple text-prompt dialog without snackbars.
Future<String?> showBrandTextPrompt(
  BuildContext context, {
  required String title,
  String initialValue = '',
  String hintText = '',
  String confirmLabel = 'Save',
  bool multiline = false,
}) async {
  final ctrl = TextEditingController(text: initialValue);
  final result = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      content: TextField(
        controller: ctrl,
        autofocus: true,
        maxLines: multiline ? 6 : 1,
        textInputAction: multiline
            ? TextInputAction.newline
            : TextInputAction.done,
        onSubmitted: multiline ? null : (v) => Navigator.of(ctx).pop(v),
        decoration: InputDecoration(
          hintText: hintText,
          filled: true,
          fillColor: const Color(0xFFF3F4F6),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(ctrl.text),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF111214),
            foregroundColor: Colors.white,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  ctrl.dispose();
  return result;
}

/// Action sheet for a single color swatch: Edit, Copy hex (inline), Remove.
Future<void> showSwatchActionsSheet(
  BuildContext context, {
  required Color color,
  required VoidCallback onEdit,
  required VoidCallback onRemove,
}) {
  final hex = brandHexOf(color);
  var copied = false;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheetCtx) => StatefulBuilder(
      builder: (_, setModalState) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.black.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    hex,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  copied ? LucideIcons.check : LucideIcons.copy,
                  size: 20,
                ),
                title: Text(copied ? 'Copied $hex' : 'Copy hex code'),
                onTap: () async {
                  await Clipboard.setData(ClipboardData(text: hex));
                  setModalState(() => copied = true);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.pencil, size: 20),
                title: const Text('Edit color'),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onEdit();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  LucideIcons.trash2,
                  size: 20,
                  color: Color(0xFFD62828),
                ),
                title: const Text(
                  'Remove color',
                  style: TextStyle(color: Color(0xFFD62828)),
                ),
                onTap: () {
                  Navigator.of(sheetCtx).pop();
                  onRemove();
                },
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Searchable font, weight, and size editor sheet for a [BrandTextRole].
Future<BrandTextStyleSpec?> showBrandTextStyleEditor(
  BuildContext context, {
  required BrandTextRole role,
  required BrandTextStyleSpec initial,
}) {
  return showModalBottomSheet<BrandTextStyleSpec>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _BrandTextStyleEditorSheet(role: role, initial: initial),
  );
}

class _BrandTextStyleEditorSheet extends StatefulWidget {
  const _BrandTextStyleEditorSheet({required this.role, required this.initial});

  final BrandTextRole role;
  final BrandTextStyleSpec initial;

  @override
  State<_BrandTextStyleEditorSheet> createState() =>
      _BrandTextStyleEditorSheetState();
}

class _BrandTextStyleEditorSheetState
    extends State<_BrandTextStyleEditorSheet> {
  final _searchCtrl = TextEditingController();
  late String? _family = widget.initial.family;
  late double _fontSize = widget.initial.fontSize;
  late int _fontWeight = widget.initial.fontWeight;
  String _category = 'All';

  static const _categories = [
    'All',
    'Devanagari',
    'Sans',
    'Serif',
    'Display',
    'Script',
    'Custom',
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _searchCtrl.text.trim().toLowerCase();
    final allFonts = <FontOption>[
      ...editorFonts,
      for (final f in FontStore.fonts)
        FontOption(label: f.label, family: f.family, category: 'Custom'),
    ];
    final filtered = allFonts.where((f) {
      if (_category != 'All' && f.category != _category) return false;
      if (q.isEmpty) return true;
      return f.label.toLowerCase().contains(q) ||
          f.category.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.92,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFD1D5DB),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${widget.role.label} style',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(
                      BrandTextStyleSpec(
                        family: _family,
                        fontSize: _fontSize,
                        fontWeight: _fontWeight,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF111214),
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Save'),
                  ),
                ],
              ),
            ),
            // Live specimen preview
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(20, 6, 20, 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F9FB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: Text(
                '${widget.role.label} · नमस्ते SajiloDesign',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: _family,
                  fontSize: _fontSize.clamp(14.0, 28.0),
                  fontWeight: BrandTextStyleSpec(
                    family: _family,
                    fontSize: _fontSize,
                    fontWeight: _fontWeight,
                  ).weight,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: EditorSlider(
                label: 'Default size',
                valueText: '${_fontSize.round()} pt',
                value: _fontSize.clamp(10.0, 96.0),
                min: 10,
                max: 96,
                onChanged: (v) => setState(() => _fontSize = v.roundToDouble()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final w in const [400, 500, 600, 700])
                    ChoiceChip(
                      label: Text('$w'),
                      selected: _fontWeight == w,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _fontWeight = w),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search fonts',
                  prefixIcon: const Icon(LucideIcons.search, size: 18),
                  isDense: true,
                  filled: true,
                  fillColor: const Color(0xFFF3F4F6),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _categories.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final cat = _categories[i];
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _category == cat,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _category = cat),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView.builder(
                controller: scrollCtrl,
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final f = filtered[i];
                  final selected = f.family == _family;
                  return ListTile(
                    title: Text(f.label, style: TextStyle(fontFamily: f.family)),
                    subtitle: Text(
                      'नमस्ते · SajiloDesign',
                      style: TextStyle(fontFamily: f.family, fontSize: 14),
                    ),
                    trailing: selected
                        ? const Icon(LucideIcons.check, size: 18)
                        : null,
                    onTap: () => setState(() => _family = f.family),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
