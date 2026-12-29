import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/catalog.dart';
import '../../services/font_store.dart';
import 'text_context_sheets.dart';

/// Canva-style floating font strip shown directly above the contextual bottom
/// bar when Font is tapped: pinned active font pill with a primary double-ring
/// border, vertical divider, horizontally scrollable font chips fading out to
/// the right, and a floating circular up-arrow button opening the full
/// searchable font picker.
class FontSwatchStrip extends StatelessWidget {
  const FontSwatchStrip({
    required this.currentFamily,
    required this.onPick,
    required this.onExpand,
    super.key,
  });

  final String? currentFamily;
  final ValueChanged<String?> onPick;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF20222A) : Colors.white;
    final chipBg = isDark ? const Color(0xFF2C2F3A) : const Color(0xFFF3F4F7);
    final ink = scheme.onSurface;
    final currentLabel = fontLabelFor(currentFamily);
    final currentVarWeight = editorFonts.any(
      (f) => f.family == currentFamily && f.variableWeight,
    );
    final customFonts = FontStore.fonts;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Stack(
        children: [
          Container(
            height: 58,
            decoration: BoxDecoration(
              color: barBg,
              borderRadius: BorderRadius.circular(29),
              border: Border.all(color: scheme.outlineVariant),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? .3 : .08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 6, 0),
              child: Row(
                children: [
                  // Pinned active font chip with crisp outer ring + white gap.
                  Container(
                    constraints: const BoxConstraints(maxWidth: 150),
                    padding: const EdgeInsets.all(2.5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: theme.colorScheme.primary,
                        width: 2.2,
                      ),
                    ),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: chipBg,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        currentLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: currentFamily,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: ink,
                          fontVariations: currentVarWeight
                              ? const [FontVariation('wght', 500)]
                              : null,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 1,
                    height: 24,
                    color: scheme.outlineVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ShaderMask(
                      blendMode: BlendMode.dstIn,
                      shaderCallback: (bounds) => const LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.white,
                          Colors.white,
                          Colors.transparent,
                        ],
                        stops: [0.0, 0.72, 1.0],
                      ).createShader(bounds),
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(right: 52),
                        children: [
                          for (final font in customFonts)
                            _StripFontChip(
                              label: font.label,
                              family: font.family,
                              variableWeight: false,
                              onTap: () => onPick(font.family),
                            ),
                          for (final font in editorFonts)
                            _StripFontChip(
                              label: font.label,
                              family: font.family,
                              variableWeight: font.variableWeight,
                              onTap: () => onPick(font.family),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 7,
            top: 0,
            bottom: 0,
            child: Center(
              child: Tooltip(
                message: 'More fonts',
                child: Material(
                  color: barBg,
                  shape: const CircleBorder(),
                  elevation: 3,
                  shadowColor: Colors.black.withValues(alpha: .28),
                  child: InkWell(
                    onTap: onExpand,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: Icon(
                          TablerIcons.arrowUp,
                          size: 20,
                          color: ink,
                        ),
                      ),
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

class _StripFontChip extends StatelessWidget {
  const _StripFontChip({
    required this.label,
    required this.family,
    required this.variableWeight,
    required this.onTap,
  });

  final String label;
  final String? family;
  final bool variableWeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Center(
        child: Material(
          color: isDark ? const Color(0xFF2C2F3A) : const Color(0xFFF3F4F7),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.center,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontFamily: family,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurface,
                  fontVariations: variableWeight
                      ? const [FontVariation('wght', 500)]
                      : null,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
