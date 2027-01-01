import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';


enum EditorTool {
  templates,
  elements,
  text,
  brand,
  cameraRoll,
  uploads,
  tools,
  layers,
}

/// One entry of the selection-mode bottom bar.
class EditorBarAction {
  const EditorBarAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlight = false,
    this.active = false,
    this.swatchColor,
    this.glyph,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// When set, the action renders a filled color circle instead of its icon
  /// (Canva-style 'Color' entry showing the element's current color).
  final Color? swatchColor;

  /// Custom icon shown instead of [icon] when [swatchColor] is unset. Used
  /// for actions whose meaning a stock icon does not carry (transparency,
  /// stroke color).
  final Widget? glyph;

  /// Marks the entry as the current mode (e.g. the Done button).
  final bool highlight;

  /// Marks an inline action whose strip is currently open (light gray pill).
  final bool active;
}

/// Solid flat `#F3F4F7` bottom toolbar for the canvas editor (no heavy
/// refraction shaders). The main tool row matches the canvas stage; while a
/// canvas element is selected, renders the floating contextual [actions] pill
/// over the `#F3F4F7` stage (Canva-style).
class EditorBottomBar extends StatelessWidget {
  const EditorBottomBar({
    super.key,
    required this.activeTool,
    required this.onTool,
    this.actions,
  });

  final EditorTool? activeTool;
  final ValueChanged<EditorTool> onTool;
  final List<EditorBarAction>? actions;

  @override
  Widget build(BuildContext context) {
    final items = <(EditorTool, IconData, IconData, String)>[
      (
        EditorTool.templates,
        TablerIcons.template,
        TablerIcons.templateFilled,
        'Templates',
      ),
      (
        EditorTool.elements,
        TablerIcons.category2,
        TablerIcons.category2Filled,
        'Elements',
      ),
      (
        EditorTool.text,
        TablerIcons.typography,
        TablerIcons.squareRoundedLetterTFilled,
        'Text',
      ),
      (
        EditorTool.brand,
        TablerIcons.palette,
        TablerIcons.paletteFilled,
        'Brand',
      ),
      (
        EditorTool.cameraRoll,
        TablerIcons.camera,
        TablerIcons.cameraFilled,
        'Camera roll',
      ),
      (
        EditorTool.uploads,
        TablerIcons.cloudUpload,
        TablerIcons.cloudFilled,
        'Uploads',
      ),
      (
        EditorTool.tools,
        TablerIcons.pencil,
        TablerIcons.pencil,
        'Tools',
      ),
      (
        EditorTool.layers,
        TablerIcons.stack2,
        TablerIcons.stack2Filled,
        'Layers',
      ),
    ];
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectionItems = actions;
    if (selectionItems != null) {
      return _SelectionBar(
        actions: selectionItems,
        borderColor: theme.colorScheme.outlineVariant,
      );
    }
    return Container(
      color: isDark ? const Color(0xFF0D0E12) : const Color(0xFFECEEF2),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 18),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in items)
                  _BottomTool(
                    icon: item.$2,
                    activeIcon: item.$3,
                    label: item.$4,
                    selected: activeTool == item.$1,
                    activeAccent: item.$1 == EditorTool.tools
                        ? const Color(0xFF22C55E)
                        : null,
                    onTap: () => onTool(item.$1),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Canva-style floating contextual bar: rounded white pill above the bottom
/// edge, black icons with black labels, a raised Done circle overlapping the
/// right edge.
class _SelectionBar extends StatelessWidget {
  const _SelectionBar({required this.actions, required this.borderColor});

  final List<EditorBarAction> actions;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final rowActions = actions.where((a) => !a.highlight).toList();
    // The Done circle is the highlighted entry. Without one, the last action
    // stands in for it and is removed from the row so it is not shown twice.
    final highlighted = actions.where((a) => a.highlight).firstOrNull;
    final done = highlighted ?? rowActions.last;
    final inlineActions = highlighted != null
        ? rowActions
        : rowActions.sublist(0, rowActions.length - 1);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final barBg = isDark ? const Color(0xFF1C1E24) : Colors.white;
    final ink = scheme.onSurface;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              decoration: BoxDecoration(
                color: barBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF2C2F38)
                      : scheme.outlineVariant.withValues(alpha: 0.65),
                  width: 0.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.34 : 0.08),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.18 : 0.03),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Padding(
                // Reserve the right end for the Done circle.
                padding: const EdgeInsets.fromLTRB(8, 4, 56, 4),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [
                      Color(0x00FFFFFF),
                      Color(0xFFFFFFFF),
                      Color(0xFFFFFFFF),
                      Color(0x00FFFFFF),
                    ],
                    stops: [0.0, 0.04, 0.94, 1.0],
                  ).createShader(bounds),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      children: [
                        for (var i = 0; i < inlineActions.length; i++) ...[
                          if (i > 0) const SizedBox(width: 2),
                          _SelectionAction(
                            icon: inlineActions[i].icon,
                            label: inlineActions[i].label,
                            swatchColor: inlineActions[i].swatchColor,
                            glyph: inlineActions[i].glyph,
                            active: inlineActions[i].active,
                            onTap: inlineActions[i].onTap,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 6,
              child: Tooltip(
                message: done.label,
                child: Material(
                  color: barBg,
                  shape: CircleBorder(
                    side: BorderSide(
                      color: isDark
                          ? const Color(0xFF343844)
                          : scheme.outlineVariant.withValues(alpha: 0.8),
                      width: 0.8,
                    ),
                  ),
                  elevation: 1.5,
                  shadowColor: Colors.black.withValues(alpha: .16),
                  child: InkWell(
                    onTap: done.onTap,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: Center(
                        child: Icon(done.icon, size: 20, color: ink),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One labeled action inside [_SelectionBar]: black icon (or color swatch
/// circle) above a black label.
class _SelectionAction extends StatelessWidget {
  const _SelectionAction({
    required this.icon,
    required this.label,
    required this.swatchColor,
    required this.onTap,
    this.glyph,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final Color? swatchColor;
  final Widget? glyph;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: active
                ? scheme.onSurface.withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 50),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 22,
                    child: Center(
                      child: swatchColor != null
                          ? Container(
                              width: 21,
                              height: 21,
                              decoration: BoxDecoration(
                                color: swatchColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: ink.withValues(alpha: .2),
                                ),
                              ),
                            )
                          : glyph ?? Icon(icon, size: 21, color: ink),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'InterUI',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w400,
                      color: ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomTool extends StatelessWidget {
  const _BottomTool({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeAccent,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeAccent;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark ? const Color(0xFFE5E7EB) : Colors.black;
    final iconColor = (selected && activeAccent != null) ? activeAccent! : color;
    final pillColor = isDark ? const Color(0xFF23252E) : Colors.white;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: selected ? pillColor : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Icon(
                selected ? activeIcon : icon,
                size: 22,
                color: iconColor,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              style: TextStyle(
                fontFamily: 'InterUI',
                fontSize: 10.5,
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shared tap-region group so tapping controls in [InlineTextEditBar] does not
/// trigger the inline canvas `TextField`'s `onTapOutside` unfocus callback.
const Object kInlineTextEditTapGroup = 'canvas-inline-text-edit';

/// Canva-style floating pill that sits flush above the keyboard while editing
/// text inline on the canvas: Color, Font, Size (px), Bold, Italic, Underline,
/// Strikethrough, and a pinned circular Done checkmark button.
class InlineTextEditBar extends StatelessWidget {
  const InlineTextEditBar({
    super.key,
    required this.fontSize,
    required this.bold,
    required this.italic,
    required this.underline,
    required this.strikethrough,
    required this.onColor,
    required this.onFont,
    required this.onFontSize,
    required this.onToggleBold,
    required this.onToggleItalic,
    required this.onToggleUnderline,
    required this.onToggleStrikethrough,
    required this.onDone,
  });

  final double fontSize;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool strikethrough;
  final VoidCallback onColor;
  final VoidCallback onFont;
  final VoidCallback onFontSize;
  final VoidCallback onToggleBold;
  final VoidCallback onToggleItalic;
  final VoidCallback onToggleUnderline;
  final VoidCallback onToggleStrikethrough;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final bg = scheme.surfaceContainer;
    final ink = scheme.onSurface;
    final activeBg = isDark
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.08);

    Widget formatToggle({
      required String tooltip,
      required bool active,
      required VoidCallback onTap,
      required Widget child,
    }) {
      return Tooltip(
        message: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 34,
            height: 34,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? activeBg : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: child,
          ),
        ),
      );
    }

    Widget labelAction({
      required String tooltip,
      required VoidCallback onTap,
      required Widget child,
    }) {
      return Tooltip(
        message: tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
            child: child,
          ),
        ),
      );
    }

    return TextFieldTapRegion(
      groupId: kInlineTextEditTapGroup,
      child: ExcludeFocus(
        child: Container(
          height: 48,
          margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: scheme.outlineVariant.withValues(
                alpha: isDark ? 0.85 : 0.65,
              ),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.07),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(left: 10, right: 6),
                  child: Row(
                    children: [
                      labelAction(
                        tooltip: 'Text color',
                        onTap: onColor,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'A',
                              style: TextStyle(
                                fontFamily: 'InterUI',
                                fontSize: 15,
                                fontWeight: FontWeight.w400,
                                height: 1.0,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Container(
                              width: 18,
                              height: 3,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(2),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFEF4444),
                                    Color(0xFFF59E0B),
                                    Color(0xFF10B981),
                                    Color(0xFF3B82F6),
                                    Color(0xFF8B5CF6),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      labelAction(
                        tooltip: 'Font',
                        onTap: onFont,
                        child: Text(
                          'Font',
                          style: TextStyle(
                            fontFamily: 'InterUI',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            color: ink,
                          ),
                        ),
                      ),
                      labelAction(
                        tooltip: 'Font size',
                        onTap: onFontSize,
                        child: Text(
                          '${fontSize.round()} px',
                          style: TextStyle(
                            fontFamily: 'InterUI',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w400,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 2),
                      formatToggle(
                        tooltip: 'Bold',
                        active: bold,
                        onTap: onToggleBold,
                        child: Text(
                          'B',
                          style: TextStyle(
                            fontFamily: 'InterUI',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ),
                      formatToggle(
                        tooltip: 'Italic',
                        active: italic,
                        onTap: onToggleItalic,
                        child: Text(
                          'I',
                          style: TextStyle(
                            fontFamily: 'Lora',
                            fontSize: 17,
                            fontStyle: FontStyle.italic,
                            fontWeight: FontWeight.w400,
                            fontVariations: const [FontVariation('wght', 400)],
                            color: ink,
                          ),
                        ),
                      ),
                      formatToggle(
                        tooltip: 'Underline',
                        active: underline,
                        onTap: onToggleUnderline,
                        child: Text(
                          'U',
                          style: TextStyle(
                            fontFamily: 'InterUI',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w400,
                            decoration: TextDecoration.underline,
                            decorationColor: ink,
                            decorationThickness: 1.15,
                            color: ink,
                          ),
                        ),
                      ),
                      formatToggle(
                        tooltip: 'Strikethrough',
                        active: strikethrough,
                        onTap: onToggleStrikethrough,
                        child: Text(
                          'S',
                          style: TextStyle(
                            fontFamily: 'InterUI',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w400,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: ink,
                            decorationThickness: 1.15,
                            color: ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: 1,
                height: 20,
                margin: const EdgeInsets.only(right: 6),
                color: scheme.outlineVariant.withValues(alpha: 0.65),
              ),
              Tooltip(
                message: 'Done',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onDone,
                  child: Container(
                    width: 36,
                    height: 36,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: bg,
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(
                          alpha: isDark ? 0.85 : 0.75,
                        ),
                        width: 0.9,
                      ),
                    ),
                    child: Icon(TablerIcons.check, size: 18, color: ink),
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
