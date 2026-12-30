import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/chart_catalog.dart';
import '../../models/editor_element.dart';
import '../../widgets/chart_painter.dart';
import '../../widgets/element_image.dart';
import '../../widgets/shape_painter.dart';
import '../../widgets/table_painter.dart';

/// Bottom sheet listing every layer, top of the stack first. The canvas stays
/// the owner of element state: every action is reported through a callback.
class LayersSheet extends StatefulWidget {
  const LayersSheet({
    super.key,
    required this.elements,
    required this.selectedIds,
    required this.onReorder,
    required this.onSelect,
    required this.onToggleVisible,
    required this.onToggleLock,
    required this.onRename,
    required this.onDuplicate,
    required this.onDelete,
  });

  /// Reads the live element list: the canvas replaces it on delete and
  /// duplicate, so holding a snapshot would show stale rows.
  final List<EditorElement> Function() elements;
  final Set<String> selectedIds;

  /// Display order: both indexes refer to the reversed (top-first) list.
  final void Function(int oldIndex, int newIndex) onReorder;
  final void Function(EditorElement element, bool toggle) onSelect;
  final void Function(EditorElement element) onToggleVisible;
  final void Function(EditorElement element) onToggleLock;

  /// Called with the trimmed name; empty means "clear the custom name".
  final void Function(EditorElement element, String name) onRename;
  final void Function(EditorElement element) onDuplicate;
  final void Function(EditorElement element) onDelete;

  @override
  State<LayersSheet> createState() => _LayersSheetState();
}

class _LayersSheetState extends State<LayersSheet> {
  String _labelFor(EditorElement e) {
    final custom = e.name?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return switch (e.type) {
      ElementType.text => e.text.isEmpty ? 'Text' : e.text,
      ElementType.image => 'Image',
      ElementType.shape => e.shape?.name ?? 'Shape',
      ElementType.chart => findChartDefinition(e.chartType).label,
      ElementType.table => 'Table (${e.tableRows}×${e.tableCols})',
      ElementType.video => 'Video',
    };
  }

  Widget _layerThumb(EditorElement e) {
    const size = 40.0;
    final Widget child = switch (e.type) {
      ElementType.image => ElementImage(
        path: e.imagePath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: 120,
      ),
      ElementType.video => e.videoThumbPath != null && e.videoThumbPath!.isNotEmpty
          ? ElementImage(
              path: e.videoThumbPath,
              width: size,
              height: size,
              fit: BoxFit.cover,
              cacheWidth: 120,
            )
          : const ColoredBox(
              color: Color(0xFF18181B),
              child: Center(
                child: Icon(TablerIcons.video, size: 18, color: Colors.white),
              ),
            ),
      ElementType.shape => CustomPaint(
        size: const Size(size, size),
        painter: EditorShapePainter(e, 1),
      ),
      ElementType.chart => Padding(
        padding: const EdgeInsets.all(4),
        child: CustomPaint(
          size: const Size(size - 8, size - 8),
          painter: ChartPainter(
            chartType: e.chartType,
            data: e.chartData ?? defaultChartData,
            showLabels: false,
            showValues: false,
          ),
        ),
      ),
      ElementType.table => Padding(
        padding: const EdgeInsets.all(4),
        child: CustomPaint(
          size: const Size(size - 8, size - 8),
          painter: TablePainter(
            rows: e.tableRows,
            cols: e.tableCols,
            headerRow: e.tableHeaderRow,
            headerColor: e.tableHeaderColor ?? const Color(0xFFE2E8F0),
            cellColor: e.tableCellColor ?? const Color(0xFFFFFFFF),
            borderColor: e.strokeColor ?? const Color(0xFF334155),
          ),
        ),
      ),
      ElementType.text => ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: Center(
          child: Text(
            'T',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: e.color,
            ),
          ),
        ),
      ),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Future<void> _rename(EditorElement e) async {
    final name = await showDialog<String>(
      barrierColor: Colors.transparent,
      useRootNavigator: true,
      context: context,
      builder: (context) => _RenameDialog(initial: e.name ?? _labelFor(e)),
    );
    if (name == null || !mounted) return;
    widget.onRename(e, name);
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final elements = widget.elements();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Layers',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 2),
                Text(
                  'Long-press to multi-select · ⋮ to rename.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ReorderableListView(
              shrinkWrap: true,
              onReorderItem: (oldIndex, newIndex) {
                widget.onReorder(oldIndex, newIndex);
                setState(() {});
              },
              children: [
                for (final e in elements.reversed)
                  ListTile(
                    key: ValueKey(e.id),
                    leading: _layerThumb(e),
                    title: Text(_labelFor(e)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(
                            e.visible
                                ? TablerIcons.eye
                                : TablerIcons.eyeOff,
                          ),
                          onPressed: () {
                            widget.onToggleVisible(e);
                            setState(() {});
                          },
                        ),
                        IconButton(
                          isSelected: e.locked,
                          icon: const Icon(TablerIcons.lock),
                          tooltip: e.locked ? 'Unlock' : 'Lock',
                          onPressed: () {
                            widget.onToggleLock(e);
                            setState(() {});
                          },
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            switch (value) {
                              case 'rename':
                                _rename(e);
                              case 'duplicate':
                                widget.onDuplicate(e);
                                setState(() {});
                              case 'delete':
                                widget.onDelete(e);
                                setState(() {});
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('Rename'),
                            ),
                            PopupMenuItem(
                              value: 'duplicate',
                              child: Text('Duplicate'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ],
                    ),
                    selected: widget.selectedIds.contains(e.id),
                    onTap: () {
                      widget.onSelect(e, false);
                      setState(() {});
                    },
                    onLongPress: () {
                      widget.onSelect(e, true);
                      setState(() {});
                    },
                  ),
              ],
            ),
          ),
        ],
    );
  }
}

/// Rename-layer dialog body owning its text controller.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename layer'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Rename'),
        ),
      ],
    );
  }
}
