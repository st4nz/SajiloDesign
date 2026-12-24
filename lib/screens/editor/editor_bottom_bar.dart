import 'package:flutter/material.dart';

import '../../icons/phosphor_icons.dart';

enum EditorTool {
  templates,
  elements,
  text,
  cameraRoll,
  uploads,
  background,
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

  /// Highlights the entry while its docked panel is open above the bar.
  final bool active;
}

/// Solid flat bottom toolbar for the canvas editor matching the `#F1F2F4`
/// stage (no heavy refraction shaders). Shows the tool row by default, or the
/// element-specific [actions] while a canvas element is selected (Canva-style).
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
    final items = <(EditorTool, IconData, String)>[
      (EditorTool.templates, PhosphorIconsRegular.layout, 'Templates'),
      (EditorTool.elements, PhosphorIconsRegular.shapes, 'Elements'),
      (EditorTool.text, PhosphorIconsRegular.textT, 'Text'),
      (EditorTool.cameraRoll, PhosphorIconsRegular.camera, 'Camera roll'),
      (EditorTool.uploads, PhosphorIconsRegular.cloudArrowUp, 'Uploads'),
      (EditorTool.background, PhosphorIconsRegular.palette, 'BG color'),
      (EditorTool.layers, PhosphorIconsRegular.stack, 'Layers'),
    ];
    final theme = Theme.of(context);
    final selectionItems = actions;
    if (selectionItems != null) {
      return _SelectionBar(
        actions: selectionItems,
        borderColor: theme.colorScheme.outlineVariant,
      );
    }
    return Container(
      color: const Color(0xFFF1F2F4),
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
                    label: item.$3,
                    selected: activeTool == item.$1,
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: borderColor, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                // Reserve the right end for the Done circle.
                padding: const EdgeInsets.fromLTRB(4, 6, 66, 6),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final action in inlineActions)
                        _SelectionAction(
                          icon: action.icon,
                          label: action.label,
                          swatchColor: action.swatchColor,
                          glyph: action.glyph,
                          active: action.active,
                          onTap: action.onTap,
                        ),
                    ],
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
                  color: Colors.white,
                  shape: const CircleBorder(),
                  elevation: 3,
                  shadowColor: Colors.black.withValues(alpha: .2),
                  child: InkWell(
                    onTap: done.onTap,
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: Center(
                        child: Icon(done.icon, size: 24, color: Colors.black),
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
/// circle) above a black label, tinted with a soft brand-red pill when active.
class _SelectionAction extends StatelessWidget {
  const _SelectionAction({
    required this.icon,
    required this.label,
    required this.swatchColor,
    required this.onTap,
    this.active = false,
    this.glyph,
  });

  final IconData icon;
  final String label;
  final Color? swatchColor;
  final Widget? glyph;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active ? const Color(0xFFD62828) : Colors.black;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          decoration: BoxDecoration(
            color: active
                ? const Color(0xFFD62828).withValues(alpha: 0.10)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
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
                              color: active
                                  ? const Color(0xFFD62828)
                                  : Colors.black.withValues(alpha: .15),
                              width: active ? 2 : 1,
                            ),
                          ),
                        )
                      : glyph ?? Icon(icon, size: 24, color: fg),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomTool extends StatelessWidget {
  const _BottomTool({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const color = Colors.black;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: selected
                    ? theme.colorScheme.primary.withValues(alpha: .10)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10.5,
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
