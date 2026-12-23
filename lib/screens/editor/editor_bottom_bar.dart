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
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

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
          child: selectionItems != null
              ? Row(
                  children: [
                    // Contextual mode: Canva-style icon-only row, evenly
                    // spread across the full width, no labels.
                    for (final action in selectionItems)
                      Expanded(
                        child: _IconAction(
                          icon: action.icon,
                          tooltip: action.label,
                          emphasized: action.highlight,
                          onTap: action.onTap,
                        ),
                      ),
                  ],
                )
              : SingleChildScrollView(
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

/// Icon-only contextual action (no label); the label doubles as the
/// accessibility tooltip, Canva-style.
class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.emphasized,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool emphasized;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 44,
          child: Center(
            child: Icon(
              icon,
              size: emphasized ? 24 : 22,
              color: emphasized
                  ? theme.colorScheme.onSurface
                  : theme.colorScheme.onSurfaceVariant,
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
    final color = selected
        ? theme.colorScheme.onSurface
        : theme.colorScheme.onSurfaceVariant;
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
