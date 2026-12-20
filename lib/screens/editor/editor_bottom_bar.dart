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

/// Solid white docked bottom toolbar for the canvas editor.
class EditorBottomBar extends StatelessWidget {
  const EditorBottomBar({
    super.key,
    required this.activeTool,
    required this.onTool,
  });

  final EditorTool? activeTool;
  final ValueChanged<EditorTool> onTool;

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
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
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
        ? theme.colorScheme.primary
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
