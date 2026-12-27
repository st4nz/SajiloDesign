import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../services/brand_kit_store.dart';
import '../../services/font_store.dart';
import '../../services/image_palette_service.dart';
import '../../widgets/camera_roll_sheet.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/element_image.dart';
import '../../widgets/glass_surface.dart';
import 'brand_kit_widgets.dart';

/// Canva-level local Brand Kit hub under More → Brand kit (and Editor → Brand
/// → Edit): multi-kit switcher, overview hero card, logos with auto-palette
/// extraction, multi-palette color manager, 6-tier typography hierarchy,
/// reusable brand graphics, voice guidelines, and portable JSON export/import.
class BrandKitPage extends StatefulWidget {
  const BrandKitPage({super.key});

  @override
  State<BrandKitPage> createState() => _BrandKitPageState();
}

class _BrandKitPageState extends State<BrandKitPage> {
  late final TextEditingController _nameCtrl = TextEditingController(
    text: BrandKitStore.current.name,
  );
  late final TextEditingController _taglineCtrl = TextEditingController(
    text: BrandKitStore.current.tagline,
  );
  late final TextEditingController _guidelinesCtrl = TextEditingController(
    text: BrandKitStore.current.guidelines,
  );
  String? _statusNote;

  @override
  void initState() {
    super.initState();
    unawaited(FontStore.loadAll());
    unawaited(
      BrandKitStore.load().then((kit) {
        if (!mounted) return;
        _syncControllers(kit);
        setState(() {});
      }),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _guidelinesCtrl.dispose();
    super.dispose();
  }

  void _syncControllers(BrandKit kit) {
    if (_nameCtrl.text != kit.name) _nameCtrl.text = kit.name;
    if (_taglineCtrl.text != kit.tagline) _taglineCtrl.text = kit.tagline;
    if (_guidelinesCtrl.text != kit.guidelines) {
      _guidelinesCtrl.text = kit.guidelines;
    }
  }

  void _flashStatus(String msg) {
    setState(() => _statusNote = msg);
    Timer(const Duration(seconds: 3), () {
      if (mounted && _statusNote == msg) setState(() => _statusNote = null);
    });
  }

  Future<void> _saveMeta() async {
    final trimmedName = _nameCtrl.text.trim();
    await BrandKitStore.save(
      BrandKitStore.current.copyWith(
        name: trimmedName.isEmpty ? BrandKitStore.current.name : trimmedName,
        tagline: _taglineCtrl.text,
        guidelines: _guidelinesCtrl.text,
      ),
    );
  }

  Future<void> _createKit() async {
    final name = await showBrandTextPrompt(
      context,
      title: 'New brand kit',
      hintText: 'e.g. Client Studio',
      confirmLabel: 'Create',
    );
    if (name == null || !mounted) return;
    final created = await BrandKitStore.createKit(name: name);
    if (!mounted) return;
    _syncControllers(created);
    setState(() {});
  }

  Future<void> _addColor(String paletteId) async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: const Color(0xFFD62828),
      allowGradient: false,
      title: 'Add brand color',
      documentColors: BrandKitStore.current.colors,
    );
    if (picked == null || !mounted) return;
    await BrandKitStore.addColor(picked.color, paletteId: paletteId);
  }

  Future<void> _editColor(String paletteId, Color color) async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: color,
      allowGradient: false,
      title: 'Edit brand color',
      documentColors: BrandKitStore.current.colors,
    );
    if (picked == null || !mounted) return;
    await BrandKitStore.updateColorInPalette(paletteId, color, picked.color);
  }

  Future<void> _addPalette() async {
    final name = await showBrandTextPrompt(
      context,
      title: 'New palette',
      hintText: 'e.g. Accents, Neutrals',
      confirmLabel: 'Add',
    );
    if (name == null || name.trim().isEmpty) return;
    await BrandKitStore.addPalette(name);
  }

  Future<void> _renamePalette(BrandPalette palette) async {
    final name = await showBrandTextPrompt(
      context,
      title: 'Rename palette',
      initialValue: palette.name,
      confirmLabel: 'Save',
    );
    if (name == null || name.trim().isEmpty) return;
    await BrandKitStore.renamePalette(palette.id, name);
  }

  Future<void> _addLogo() async {
    final picked = await CameraRollSheet.show(context);
    if (picked == null || !mounted) return;
    await BrandKitStore.addLogo(picked.path);
  }

  Future<void> _showLogoActions(BrandLogo logo) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F9FB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: ElementImage(path: logo.path, fit: BoxFit.contain),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    logo.label,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.sparkles, size: 20),
                title: const Text('Extract colors to palette'),
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  final colors = await ImagePaletteService.extractFromPath(
                    logo.path,
                    maxColors: 5,
                  );
                  if (!mounted) return;
                  if (colors.isEmpty) {
                    _flashStatus('No colors extracted from logo');
                    return;
                  }
                  await BrandKitStore.addColorsBatch(
                    colors,
                    newPaletteName: '${logo.label} palette',
                  );
                  _flashStatus('Added ${colors.length} colors from ${logo.label}');
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.pencil, size: 20),
                title: const Text('Rename label'),
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  final label = await showBrandTextPrompt(
                    context,
                    title: 'Logo label',
                    initialValue: logo.label,
                    hintText: 'Primary, Dark, Light, Icon',
                  );
                  if (label == null || label.trim().isEmpty) return;
                  await BrandKitStore.renameLogo(logo.id, label);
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
                  'Remove logo',
                  style: TextStyle(color: Color(0xFFD62828)),
                ),
                onTap: () async {
                  Navigator.of(sheetCtx).pop();
                  await BrandKitStore.removeLogo(logo.id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addGraphic() async {
    final picked = await CameraRollSheet.show(context);
    if (picked == null || !mounted) return;
    await BrandKitStore.addGraphic(picked.path);
  }

  Future<void> _editTextStyle(BrandTextRole role, BrandKit kit) async {
    final spec = await showBrandTextStyleEditor(
      context,
      role: role,
      initial: kit.styleFor(role),
    );
    if (spec == null || !mounted) return;
    await BrandKitStore.setTextStyle(role, spec);
  }

  Future<void> _handleMenuAction(String action, BrandKit kit) async {
    switch (action) {
      case 'duplicate':
        final copy = await BrandKitStore.duplicateKit(kit.id);
        if (!mounted) return;
        _syncControllers(copy);
        _flashStatus('Duplicated kit');
      case 'export':
        await Clipboard.setData(
          ClipboardData(text: BrandKitStore.exportKitJson(kit)),
        );
        if (!mounted) return;
        _flashStatus('Copied kit JSON');
      case 'import':
        final raw = await showBrandTextPrompt(
          context,
          title: 'Import brand kit JSON',
          hintText: '{"name": "...", "palettes": [...]}',
          confirmLabel: 'Import',
          multiline: true,
        );
        if (raw == null || raw.trim().isEmpty || !mounted) return;
        final imported = await BrandKitStore.importKitJson(raw);
        if (!mounted) return;
        if (imported == null) {
          _flashStatus('Invalid JSON');
        } else {
          _syncControllers(imported);
          _flashStatus('Imported "${imported.name}"');
        }
      case 'delete':
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.white,
            title: Text(
              BrandKitStore.kits.length > 1
                  ? 'Delete "${kit.name}"?'
                  : 'Reset brand kit?',
            ),
            content: Text(
              BrandKitStore.kits.length > 1
                  ? 'This removes the kit from this device.'
                  : 'This clears all saved palettes, fonts, logos, and notes.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFD62828),
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  BrandKitStore.kits.length > 1 ? 'Delete' : 'Reset',
                ),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await BrandKitStore.deleteKit(kit.id);
        if (!mounted) return;
        _syncControllers(BrandKitStore.current);
        _flashStatus(
          BrandKitStore.kits.length > 1 ? 'Deleted kit' : 'Kit reset',
        );
    }
  }

  Widget _sectionHeader(String title, {Widget? trailing}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF475569),
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: ValueListenableBuilder<BrandKit>(
            valueListenable: BrandKitStore.notifier,
            builder: (_, kit, _) => InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => showBrandKitSwitcherSheet(
                context,
                onCreate: _createKit,
              ).then((_) {
                if (mounted) _syncControllers(BrandKitStore.current);
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        kit.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(LucideIcons.chevronDown, size: 18),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'New brand kit',
              icon: const Icon(LucideIcons.plus, size: 20),
              onPressed: _createKit,
            ),
            PopupMenuButton<String>(
              icon: const Icon(LucideIcons.ellipsisVertical, size: 20),
              color: Colors.white,
              onSelected: (a) => _handleMenuAction(a, BrandKitStore.current),
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'duplicate',
                  child: Text('Duplicate kit'),
                ),
                const PopupMenuItem(
                  value: 'export',
                  child: Text('Copy kit JSON'),
                ),
                const PopupMenuItem(
                  value: 'import',
                  child: Text('Import kit JSON'),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    BrandKitStore.kits.length > 1 ? 'Delete kit' : 'Reset kit',
                    style: const TextStyle(color: Color(0xFFD62828)),
                  ),
                ),
              ],
            ),
          ],
        ),
        body: ValueListenableBuilder<BrandKit>(
          valueListenable: BrandKitStore.notifier,
          builder: (context, kit, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 48),
            children: [
              if (_statusNote != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF111214),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _statusNote!,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ),
              BrandOverviewCard(kit: kit),
              const SizedBox(height: 24),

              // ── Logos ───────────────────────────────────────────────────────
              _sectionHeader(
                'Logos',
                trailing: const Text(
                  'Tap for options',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF94A3B8)),
                ),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final logo in kit.logos)
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _showLogoActions(logo),
                      child: SizedBox(
                        width: 78,
                        child: Column(
                          children: [
                            Container(
                              width: 78,
                              height: 78,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: const Color(0xFFE5E7EB),
                                ),
                              ),
                              child: ElementImage(
                                path: logo.path,
                                fit: BoxFit.contain,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              logo.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF475569),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _addLogo,
                    child: SizedBox(
                      width: 78,
                      child: Column(
                        children: [
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFD1D5DB),
                              ),
                            ),
                            child: Icon(LucideIcons.plus, size: 22, color: ink),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Add logo',
                            style: TextStyle(
                              fontSize: 11,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Brand colors (multiple named palettes) ──────────────────────
              _sectionHeader(
                'Brand colors',
                trailing: TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: _addPalette,
                  icon: const Icon(LucideIcons.plus, size: 15),
                  label: const Text('Palette'),
                ),
              ),
              for (final palette in kit.palettes) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () => _renamePalette(palette),
                              child: Text(
                                palette.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ),
                          if (kit.palettes.length > 1)
                            IconButton(
                              tooltip: 'Delete palette',
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                LucideIcons.trash2,
                                size: 16,
                                color: Color(0xFF94A3B8),
                              ),
                              onPressed: () =>
                                  BrandKitStore.removePalette(palette.id),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final c in palette.colors)
                            GestureDetector(
                              onTap: () => showSwatchActionsSheet(
                                context,
                                color: c,
                                onEdit: () => _editColor(palette.id, c),
                                onRemove: () => BrandKitStore.removeColor(
                                  c,
                                  paletteId: palette.id,
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      color: c,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.black.withValues(
                                          alpha: 0.14,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    brandHexOf(c),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFF64748B),
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              InkWell(
                                borderRadius: BorderRadius.circular(22),
                                onTap: () => _addColor(palette.id),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    gradient: kRainbowSwatchGradient,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    LucideIcons.plus,
                                    size: 19,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Add',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              if (kit.colors.isEmpty) ...[
                const SizedBox(height: 2),
                const Text(
                  'Starter palettes',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 62,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: starterBrandPalettes.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final starter = starterBrandPalettes[i];
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => BrandKitStore.addColorsBatch(
                          starter.colors,
                          paletteId: kit.palettes.first.id,
                        ),
                        child: Container(
                          width: 148,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                starter.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Row(
                                children: [
                                  for (final c in starter.colors)
                                    Expanded(
                                      child: Container(
                                        height: 16,
                                        margin: const EdgeInsets.only(right: 3),
                                        decoration: BoxDecoration(
                                          color: c,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 28),

              // ── Brand fonts (6-tier hierarchy) ──────────────────────────────
              _sectionHeader('Brand fonts'),
              Material(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: Color(0xFFE5E7EB)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (var i = 0; i < BrandTextRole.values.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: 16),
                      () {
                        final role = BrandTextRole.values[i];
                        final spec = kit.styleFor(role);
                        return ListTile(
                          title: Text(
                            role.label,
                            style: TextStyle(
                              fontFamily: spec.family,
                              fontWeight: spec.weight,
                              fontSize: (spec.fontSize * 0.42).clamp(13.0, 22.0),
                            ),
                          ),
                          subtitle: Text(
                            '${brandFontLabel(spec.family)} · ${spec.fontWeight} · ${spec.fontSize.round()} pt',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: const Icon(
                            LucideIcons.chevronRight,
                            size: 16,
                          ),
                          onTap: () => _editTextStyle(role, kit),
                        );
                      }(),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── Brand graphics / photos ─────────────────────────────────────
              _sectionHeader('Graphics & watermarks'),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final path in kit.graphicsPaths)
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: ElementImage(path: path, fit: BoxFit.contain),
                        ),
                        Positioned(
                          right: -6,
                          top: -6,
                          child: GestureDetector(
                            onTap: () => BrandKitStore.removeGraphic(path),
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: const BoxDecoration(
                                color: Colors.black,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                LucideIcons.x,
                                size: 13,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _addGraphic,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFD1D5DB)),
                      ),
                      child: Icon(LucideIcons.plus, size: 22, color: ink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),

              // ── Brand identity & voice guidelines ───────────────────────────
              _sectionHeader('Brand voice & guidelines'),
              TextField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _saveMeta(),
                decoration: InputDecoration(
                  labelText: 'Brand name',
                  hintText: 'Your brand name',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _taglineCtrl,
                textInputAction: TextInputAction.next,
                onChanged: (_) => _saveMeta(),
                decoration: InputDecoration(
                  labelText: 'Tagline',
                  hintText: 'Short brand slogan',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _guidelinesCtrl,
                maxLines: 4,
                onChanged: (_) => _saveMeta(),
                decoration: InputDecoration(
                  labelText: 'Voice & usage notes',
                  hintText:
                      'Tone, logo safe zone, when to use dark vs light colors...',
                  alignLabelWithHint: true,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
