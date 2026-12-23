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
    this.swatchColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// When set, the action renders a filled color circle instead of its icon
  /// (Canva-style 'Color' entry showing the element's current color).
  final Color? swatchColor;

  /// Marks the entry as the current mode (e.g. the Done button).
  final bool highlight;
}

/// Solid white docked bottom toolbar for the canvas editor. Shows the tool
/// row by default, or the element-specific [actions] while a canvas element
/// is selected (Canva-style).
class EditorBottomBar extends StatelessWidget {
  const EditorBottomBar({
    super.key,
    required this.activeTool,
    required this.onTool,
    this.actions,
    this.header,
  });

  final EditorTool? activeTool;
  final ValueChanged<EditorTool> onTool;
  final List<EditorBarAction>? actions;

  /// Optional widget rendered above the selection bar (e.g. the quick color
  /// swatch strip).
  final Widget? header;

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
      final bar = _SelectionBar(
        actions: selectionItems,
        borderColor: theme.colorScheme.outlineVariant,
      );
      if (header == null) return bar;
      return Column(mainAxisSize: MainAxisSize.min, children: [header!, bar]);
    }
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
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
    final rowActions = actions.where((a) => !a.highlight).toList();
    final done = actions.firstWhere(
      (a) => a.highlight,
      orElse: () => rowActions.last,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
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
                      for (final action in rowActions)
                        _SelectionAction(
                          icon: action.icon,
                          label: action.label,
                          swatchColor: action.swatchColor,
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
/// circle) above a black label.
class _SelectionAction extends StatelessWidget {
  const _SelectionAction({
    required this.icon,
    required this.label,
    required this.swatchColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color? swatchColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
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
                              color: Colors.black.withValues(alpha: .15),
                            ),
                          ),
                        )
                      : Icon(icon, size: 24, color: Colors.black),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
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
