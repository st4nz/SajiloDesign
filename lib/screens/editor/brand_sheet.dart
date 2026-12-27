import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../services/brand_kit_store.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/element_image.dart';
import '../more/brand_kit_page.dart';
import '../more/brand_kit_widgets.dart';

/// Canva-level docked Brand Kit panel inside the canvas editor:
/// - Kit switcher (`My Brand ▾`) + `Edit` link to [BrandKitPage]
/// - Quick section filter (`All · Colors · Fonts · Logos · Graphics`)
/// - 1-tap **Shuffle** to harmoniously recolor the entire page
/// - Multi-palette swatches (recolors selected element or page background)
/// - 1-tap **Apply fonts** + all 6 typography hierarchy presets
/// - Labeled logos & reusable brand graphics
class BrandSheet extends StatefulWidget {
  const BrandSheet({
    super.key,
    required this.onApplyColor,
    required this.onShuffleColors,
    required this.onAddTextStyle,
    required this.onApplyFonts,
    required this.onAddAsset,
    this.hasSelection = false,
  });

  final ValueChanged<Color> onApplyColor;
  final void Function(List<Color> palette, int step) onShuffleColors;
  final void Function(BrandTextRole role, BrandTextStyleSpec spec)
  onAddTextStyle;
  final ValueChanged<BrandKit> onApplyFonts;
  final ValueChanged<String> onAddAsset;
  final bool hasSelection;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<Color> onApplyColor,
    required void Function(List<Color> palette, int step) onShuffleColors,
    required void Function(BrandTextRole role, BrandTextStyleSpec spec)
    onAddTextStyle,
    required ValueChanged<BrandKit> onApplyFonts,
    required ValueChanged<String> onAddAsset,
    bool hasSelection = false,
    bool docked = true,
  }) {
    return showCanvasModalPopup<void>(
      context: context,
      docked: docked,
      builder: (_) => BrandSheet(
        onApplyColor: onApplyColor,
        onShuffleColors: onShuffleColors,
        onAddTextStyle: onAddTextStyle,
        onApplyFonts: onApplyFonts,
        onAddAsset: onAddAsset,
        hasSelection: hasSelection,
      ),
    );
  }

  @override
  State<BrandSheet> createState() => _BrandSheetState();
}

class _BrandSheetState extends State<BrandSheet> {
  String _tab = 'All';
  int _shuffleStep = 0;

  static const _tabs = ['All', 'Colors', 'Fonts', 'Logos', 'Graphics'];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: ValueListenableBuilder<BrandKit>(
          valueListenable: BrandKitStore.notifier,
          builder: (context, kit, _) {
            final showColors = _tab == 'All' || _tab == 'Colors';
            final showFonts = _tab == 'All' || _tab == 'Fonts';
            final showLogos = _tab == 'All' || _tab == 'Logos';
            final showGraphics = _tab == 'All' || _tab == 'Graphics';
            final styles = kit.textStyles;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Header: Kit switcher + Edit button ────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 10, 4),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.palette, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => showBrandKitSwitcherSheet(
                            context,
                            onCreate: () async {
                              final name = await showBrandTextPrompt(
                                context,
                                title: 'New brand kit',
                                hintText: 'e.g. Client Studio',
                                confirmLabel: 'Create',
                              );
                              if (name == null) return;
                              await BrandKitStore.createKit(name: name);
                            },
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 2,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    kit.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(LucideIcons.chevronDown, size: 16),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () {
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const BrandKitPage(),
                            ),
                          );
                        },
                        icon: const Icon(LucideIcons.pencil, size: 14),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                ),

                // ── Filter chips ──────────────────────────────────────────
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _tabs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final tab = _tabs[i];
                      return ChoiceChip(
                        label: Text(tab),
                        selected: _tab == tab,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _tab = tab),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 6),

                // ── Scrollable content ────────────────────────────────────
                Expanded(
                  child: ListView(
                    key: const ValueKey('brand-sheet-list'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                    children: [
                      if (showColors) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.hasSelection
                                    ? 'Brand colors · selection'
                                    : 'Brand colors',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            if (kit.colors.isNotEmpty)
                              ActionChip(
                                visualDensity: VisualDensity.compact,
                                avatar: const Icon(
                                  LucideIcons.shuffle,
                                  size: 13,
                                ),
                                label: const Text(
                                  'Shuffle',
                                  style: TextStyle(fontSize: 12),
                                ),
                                onPressed: () {
                                  widget.onShuffleColors(
                                    kit.colors,
                                    _shuffleStep,
                                  );
                                  setState(() => _shuffleStep++);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (kit.colors.isEmpty) ...[
                          const Text(
                            'No brand colors yet. Start with a palette or tap Edit.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 44,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: starterBrandPalettes.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, i) {
                                final p = starterBrandPalettes[i];
                                return ActionChip(
                                  label: Text(
                                    p.name,
                                    style: const TextStyle(fontSize: 11.5),
                                  ),
                                  onPressed: () => BrandKitStore.addColorsBatch(
                                    p.colors,
                                    paletteId: kit.palettes.first.id,
                                  ),
                                );
                              },
                            ),
                          ),
                        ] else
                          for (final palette in kit.palettes)
                            if (palette.colors.isNotEmpty) ...[
                              if (kit.palettes.length > 1)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text(
                                    palette.name,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              Wrap(
                                spacing: 10,
                                runSpacing: 10,
                                children: [
                                  for (final c in palette.colors)
                                    Tooltip(
                                      message: brandHexOf(c),
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(21),
                                        onTap: () => widget.onApplyColor(c),
                                        child: Container(
                                          width: 40,
                                          height: 40,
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
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],
                        const SizedBox(height: 8),
                      ],
                      if (showFonts) ...[
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Brand fonts',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                            ActionChip(
                              visualDensity: VisualDensity.compact,
                              avatar: const Icon(
                                LucideIcons.wandSparkles,
                                size: 13,
                              ),
                              label: const Text(
                                'Apply',
                                style: TextStyle(fontSize: 12),
                              ),
                              onPressed: () => widget.onApplyFonts(kit),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        for (final role in BrandTextRole.values) ...[
                          () {
                            final spec = styles[role]!;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: const Color(0xFFF3F4F6),
                                borderRadius: BorderRadius.circular(12),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => widget.onAddTextStyle(role, spec),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Add ${role.label.toLowerCase()}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontFamily: spec.family,
                                              fontSize: (spec.fontSize * 0.42)
                                                  .clamp(13.0, 21.0),
                                              fontWeight: spec.weight,
                                              color: const Color(0xFF111214),
                                            ),
                                          ),
                                        ),
                                        Text(
                                          brandFontLabel(spec.family),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }(),
                        ],
                        const SizedBox(height: 8),
                      ],
                      if (showLogos) ...[
                        const Text(
                          'Logos',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (kit.logos.isEmpty)
                          const Text(
                            'No logos saved yet. Tap Edit to add logos.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF94A3B8),
                            ),
                          )
                        else
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final logo in kit.logos)
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => widget.onAddAsset(logo.path),
                                  child: SizedBox(
                                    width: 72,
                                    child: Column(
                                      children: [
                                        Container(
                                          width: 72,
                                          height: 72,
                                          padding: const EdgeInsets.all(6),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF8F9FB),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: const Color(0xFFE5E7EB),
                                            ),
                                          ),
                                          child: ElementImage(
                                            path: logo.path,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          logo.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            color: Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 16),
                      ],
                      if (showGraphics) ...[
                        const Text(
                          'Graphics & watermarks',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF475569),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (kit.graphicsPaths.isEmpty)
                          const Text(
                            'No graphics yet. Tap Edit to save badges or watermarks.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF94A3B8),
                            ),
                          )
                        else
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              for (final path in kit.graphicsPaths)
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => widget.onAddAsset(path),
                                  child: Container(
                                    width: 68,
                                    height: 68,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8F9FB),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: const Color(0xFFE5E7EB),
                                      ),
                                    ),
                                    child: ElementImage(
                                      path: path,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
