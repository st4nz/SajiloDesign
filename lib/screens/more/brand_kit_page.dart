import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../data/catalog.dart';
import '../../services/brand_kit_store.dart';
import '../../services/font_store.dart';
import '../../widgets/camera_roll_sheet.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/element_image.dart';
import '../../widgets/glass_surface.dart';

/// Minimalist local Brand Kit editor under More → Brand kit.
class BrandKitPage extends StatefulWidget {
  const BrandKitPage({super.key});

  @override
  State<BrandKitPage> createState() => _BrandKitPageState();
}

class _BrandKitPageState extends State<BrandKitPage> {
  late final TextEditingController _nameCtrl = TextEditingController(
    text: BrandKitStore.current.name,
  );

  @override
  void initState() {
    super.initState();
    unawaited(
      BrandKitStore.load().then((kit) {
        if (!mounted) return;
        _nameCtrl.text = kit.name;
        setState(() {});
      }),
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveName(String value) async {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    await BrandKitStore.save(BrandKitStore.current.copyWith(name: trimmed));
  }

  Future<void> _addColor() async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: const Color(0xFFD62828),
      allowGradient: false,
      title: 'Add brand color',
    );
    if (picked == null || !mounted) return;
    await BrandKitStore.addColor(picked.color);
    if (mounted) setState(() {});
  }

  Future<void> _addLogo() async {
    final picked = await CameraRollSheet.show(context);
    if (picked == null || !mounted) return;
    await BrandKitStore.addLogo(picked.path);
    if (mounted) setState(() {});
  }

  Future<void> _pickFont({required bool heading}) async {
    final allFonts = <FontOption>[
      ...editorFonts,
      for (final f in FontStore.fonts)
        FontOption(label: f.label, family: f.family, category: 'Custom'),
    ];
    final currentFamily = heading
        ? BrandKitStore.current.headingFont
        : BrandKitStore.current.bodyFont;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        top: false,
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.85,
          builder: (_, ctrl) => Column(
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    heading ? 'Heading font' : 'Body font',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: ctrl,
                  itemCount: allFonts.length,
                  itemBuilder: (_, i) {
                    final f = allFonts[i];
                    final selected = f.family == currentFamily;
                    return ListTile(
                      title: Text(
                        f.label,
                        style: TextStyle(fontFamily: f.family),
                      ),
                      trailing: selected
                          ? const Icon(LucideIcons.check, size: 18)
                          : null,
                      onTap: () =>
                          Navigator.of(sheetCtx).pop(f.family ?? ''),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !mounted) return;
    final next = heading
        ? BrandKitStore.current.copyWith(
            headingFont: picked.isEmpty ? null : picked,
            clearHeadingFont: picked.isEmpty,
          )
        : BrandKitStore.current.copyWith(
            bodyFont: picked.isEmpty ? null : picked,
            clearBodyFont: picked.isEmpty,
          );
    await BrandKitStore.save(next);
    if (mounted) setState(() {});
  }

  String _fontLabel(String? family) {
    if (family == null || family.isEmpty) return 'System';
    for (final f in editorFonts) {
      if (f.family == family) return f.label;
    }
    for (final f in FontStore.fonts) {
      if (f.family == family) return f.label;
    }
    return family;
  }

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
          title: const Text(
            'Brand kit',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        body: ValueListenableBuilder<BrandKit>(
          valueListenable: BrandKitStore.notifier,
          builder: (context, kit, _) => ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              const Text(
                'Brand name',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.done,
                onSubmitted: _saveName,
                onChanged: _saveName,
                decoration: InputDecoration(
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
              const SizedBox(height: 26),
              const Text(
                'Brand colors',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Shown in every color picker inside the editor.',
                style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final c in kit.colors)
                    GestureDetector(
                      onLongPress: () => BrandKitStore.removeColor(c),
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.black.withValues(alpha: 0.14),
                              ),
                            ),
                          ),
                          Positioned(
                            right: -4,
                            top: -4,
                            child: GestureDetector(
                              onTap: () => BrandKitStore.removeColor(c),
                              child: Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: Colors.black,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  LucideIcons.x,
                                  size: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: _addColor,
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFD1D5DB)),
                      ),
                      child: Icon(LucideIcons.plus, size: 20, color: ink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              const Text(
                'Brand fonts',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 6),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.type, size: 20),
                title: const Text('Heading font'),
                subtitle: Text(
                  _fontLabel(kit.headingFont),
                  style: TextStyle(fontFamily: kit.headingFont),
                ),
                trailing: const Icon(LucideIcons.chevronRight, size: 16),
                onTap: () => _pickFont(heading: true),
              ),
              const Divider(height: 1),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(LucideIcons.alignLeft, size: 20),
                title: const Text('Body font'),
                subtitle: Text(
                  _fontLabel(kit.bodyFont),
                  style: TextStyle(fontFamily: kit.bodyFont),
                ),
                trailing: const Icon(LucideIcons.chevronRight, size: 16),
                onTap: () => _pickFont(heading: false),
              ),
              const SizedBox(height: 26),
              const Text(
                'Logos',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final path in kit.logoPaths)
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
                            onTap: () => BrandKitStore.removeLogo(path),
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
                    onTap: _addLogo,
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
            ],
          ),
        ),
      ),
    );
  }
}
