import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../services/brand_kit_store.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/element_image.dart';
import '../more/brand_kit_page.dart';
import '../more/brand_kit_widgets.dart';

/// Clean, borderless Canva-style docked Brand Kit panel inside the editor:
/// - Kit switcher (`My Brand ▾`) + `Edit` link to [BrandKitPage]
/// - Sleek underline tabs (`All · Colors · Fonts · Logos · Graphics`)
/// - 1-tap **Shuffle** to harmoniously recolor the entire page
/// - Open palette swatches (recolors selected element or page background)
/// - 1-tap **Apply** fonts + clean hairline-separated 6-tier typography list
/// - Borderless logo & graphic thumbnails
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

  Widget _pillAction({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: scheme.onSurface),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    return Material(
      color: scheme.surfaceContainer,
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
                // ── Header: Kit switcher + Edit ───────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 10, 0),
                  child: Row(
                    children: [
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
                                    style: TextStyle(
                                      fontSize: 16.5,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                Icon(
                                  TablerIcons.chevronDown,
                                  size: 16,
                                  color: ink,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: ink,
                        ),
                        onPressed: () {
                          Navigator.of(context, rootNavigator: true).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const BrandKitPage(),
                            ),
                          );
                        },
                        icon: const Icon(TablerIcons.pencil, size: 14),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                ),

                // ── Clean underline tabs (no boxy chips) ──────────────────
                Container(
                  height: 36,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _tabs.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 20),
                    itemBuilder: (_, i) {
                      final tab = _tabs[i];
                      final selected = _tab == tab;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _tab = tab),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              tab,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected ? ink : muted,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Container(
                              height: 2,
                              width: 28,
                              decoration: BoxDecoration(
                                color: selected ? ink : Colors.transparent,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                // ── Open borderless content ───────────────────────────────
                Expanded(
                  child: ListView(
                    key: const ValueKey('brand-sheet-list'),
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                    children: [
                      if (showColors) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.hasSelection
                                    ? 'Brand colors · selection'
                                    : 'Brand colors',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                            ),
                            if (kit.colors.isNotEmpty)
                              _pillAction(
                                context: context,
                                icon: TablerIcons.arrowsShuffle,
                                label: 'Shuffle',
                                onTap: () {
                                  widget.onShuffleColors(
                                    kit.colors,
                                    _shuffleStep,
                                  );
                                  setState(() => _shuffleStep++);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (kit.colors.isEmpty) ...[
                          const Text(
                            'Pick a starter palette or tap Edit.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 44,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: starterBrandPalettes.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 14),
                              itemBuilder: (_, i) {
                                final p = starterBrandPalettes[i];
                                return GestureDetector(
                                  onTap: () => BrandKitStore.addColorsBatch(
                                    p.colors,
                                    paletteId: kit.palettes.first.id,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          for (final c in p.colors)
                                            Container(
                                              width: 15,
                                              height: 15,
                                              margin: const EdgeInsets.only(
                                                right: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: c,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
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
                                            border: c.computeLuminance() > 0.9
                                                ? Border.all(
                                                    color: const Color(
                                                      0xFFD1D5DB,
                                                    ),
                                                  )
                                                : null,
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
                            Expanded(
                              child: Text(
                                'Brand fonts',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                            ),
                            _pillAction(
                              context: context,
                              icon: TablerIcons.wand,
                              label: 'Apply',
                              onTap: () => widget.onApplyFonts(kit),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        for (
                          var i = 0;
                          i < BrandTextRole.values.length;
                          i++
                        ) ...[
                          if (i > 0)
                            Divider(height: 1, color: scheme.outlineVariant),
                          () {
                            final role = BrandTextRole.values[i];
                            final spec = styles[role]!;
                            return InkWell(
                              onTap: () => widget.onAddTextStyle(role, spec),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 11,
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
                                              .clamp(13.5, 21.0),
                                          fontWeight: spec.weight,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      brandFontLabel(spec.family),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }(),
                        ],
                        const SizedBox(height: 14),
                      ],
                      if (showLogos) ...[
                        Text(
                          'Logos',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (kit.logos.isEmpty)
                          Text(
                            'No logos saved yet. Tap Edit to add logos.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: muted,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final logo in kit.logos)
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => widget.onAddAsset(logo.path),
                                  child: SizedBox(
                                    width: 72,
                                    child: Column(
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          child: Container(
                                            width: 72,
                                            height: 72,
                                            color:
                                                scheme.surfaceContainerHighest,
                                            padding: const EdgeInsets.all(6),
                                            child: ElementImage(
                                              path: logo.path,
                                              fit: BoxFit.contain,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          logo.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        const SizedBox(height: 18),
                      ],
                      if (showGraphics) ...[
                        Text(
                          'Graphics & watermarks',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (kit.graphicsPaths.isEmpty)
                          Text(
                            'No graphics yet. Tap Edit to save badges or watermarks.',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: muted,
                            ),
                          )
                        else
                          Wrap(
                            spacing: 12,
                            runSpacing: 12,
                            children: [
                              for (final path in kit.graphicsPaths)
                                InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () => widget.onAddAsset(path),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      width: 68,
                                      height: 68,
                                      color: scheme.surfaceContainerHighest,
                                      padding: const EdgeInsets.all(6),
                                      child: ElementImage(
                                        path: path,
                                        fit: BoxFit.contain,
                                      ),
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
