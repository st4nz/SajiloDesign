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
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: barBg,
              borderRadius: BorderRadius.circular(26),
              border: isDark
                  ? Border.all(color: const Color(0xFF2C2F38))
                  : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.05),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                // Reserve the right end for the Done circle.
                padding: const EdgeInsets.fromLTRB(10, 6, 70, 6),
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
                          if (i > 0) const SizedBox(width: 6),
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
          ),
          Positioned(
            right: 6,
            top: 0,
            bottom: 0,
            child: Center(
              child: Tooltip(
                message: done.label,
                child: Material(
                  color: barBg,
                  shape: const CircleBorder(),
                  elevation: 3,
                  shadowColor: Colors.black.withValues(alpha: .28),
                  child: InkWell(
                    onTap: done.onTap,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: Center(
                        child: Icon(done.icon, size: 24, color: ink),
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
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: active
                ? scheme.onSurface.withValues(alpha: 0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(18),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 26,
                    child: Center(
                      child: swatchColor != null
                          ? Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: swatchColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: ink.withValues(alpha: .2),
                                ),
                              ),
                            )
                          : glyph ?? Icon(icon, size: 24, color: ink),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Poppins',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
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
                fontFamily: 'Poppins',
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
