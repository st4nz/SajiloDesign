import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../models/editor_element.dart';
import 'color_picker_sheet.dart';
import 'glass_surface.dart';

/// Pure vector renderer for [ElementType.table] elements across canvas,
/// previews, and layer thumbnails.
class TablePainter extends CustomPainter {
  const TablePainter({
    required this.rows,
    required this.cols,
    this.headerRow = true,
    this.cells,
    this.headerColor = const Color(0xFFE2E8F0),
    this.cellColor = const Color(0xFFFFFFFF),
    this.borderColor = const Color(0xFF334155),
    this.textColor = const Color(0xFF111214),
    this.borderWidth = 2.0,
    this.scale = 1.0,
  });

  final int rows;
  final int cols;
  final bool headerRow;
  final List<String>? cells;
  final Color headerColor;
  final Color cellColor;
  final Color borderColor;
  final Color textColor;
  final double borderWidth;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    final safeRows = rows.clamp(1, 12);
    final safeCols = cols.clamp(1, 12);
    if (size.width <= 2 || size.height <= 2) return;

    final bw = math.max(0.6, borderWidth * scale);
    final cellW = (size.width - bw) / safeCols;
    final cellH = (size.height - bw) / safeRows;
    final headerPaint = Paint()..color = headerColor;
    final bodyPaint = Paint()..color = cellColor;
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = bw;

    final fontSize = (math.min(cellH * 0.36, cellW * 0.16)).clamp(4.0, 22.0);
    for (var r = 0; r < safeRows; r++) {
      for (var c = 0; c < safeCols; c++) {
        final rect = Rect.fromLTWH(
          bw / 2 + c * cellW,
          bw / 2 + r * cellH,
          cellW,
          cellH,
        );
        canvas.drawRect(rect, (headerRow && r == 0) ? headerPaint : bodyPaint);
        canvas.drawRect(rect, borderPaint);

        final idx = r * safeCols + c;
        final text = (cells != null && idx < cells!.length) ? cells![idx] : '';
        if (text.isNotEmpty && cellW > 12 && cellH > 10 && fontSize >= 5) {
          final tp = TextPainter(
            text: TextSpan(
              text: text,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontFamilyFallback: const ['NotoSansDevanagari'],
                fontSize: fontSize,
                fontWeight: (headerRow && r == 0)
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: textColor,
              ),
            ),
            maxLines: 2,
            ellipsis: '…',
            textAlign: TextAlign.center,
            textDirection: TextDirection.ltr,
          )..layout(maxWidth: math.max(4.0, cellW - 6 * scale));
          canvas.save();
          canvas.clipRect(rect.deflate(bw / 2));
          tp.paint(
            canvas,
            Offset(
              rect.center.dx - tp.width / 2,
              rect.center.dy - tp.height / 2,
            ),
          );
          canvas.restore();
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant TablePainter old) =>
      old.rows != rows ||
      old.cols != cols ||
      old.headerRow != headerRow ||
      old.cells != cells ||
      old.headerColor != headerColor ||
      old.cellColor != cellColor ||
      old.borderColor != borderColor ||
      old.textColor != textColor ||
      old.borderWidth != borderWidth ||
      old.scale != scale;
}

/// Result returned from [showTableEditorSheet] when creating a table.
typedef TableConfig = ({
  int rows,
  int cols,
  bool headerRow,
  Color headerColor,
  Color cellColor,
  Color borderColor,
  double borderWidth,
  List<String> cells,
});

/// Opens a compact sheet to create a new table (`element == null`) or live-edit
/// an existing [ElementType.table] (`rows`, `cols`, header row, colors, cells).
Future<TableConfig?> showTableEditorSheet(
  BuildContext context, {
  EditorElement? element,
  VoidCallback? onChanged,
}) {
  return showModalBottomSheet<TableConfig>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(kAppSheetTopRadius),
      ),
    ),
    builder: (_) => _TableEditorSheet(element: element, onChanged: onChanged),
  );
}

class _TableEditorSheet extends StatefulWidget {
  const _TableEditorSheet({this.element, this.onChanged});

  final EditorElement? element;
  final VoidCallback? onChanged;

  @override
  State<_TableEditorSheet> createState() => _TableEditorSheetState();
}

class _TableEditorSheetState extends State<_TableEditorSheet> {
  late int _rows = widget.element?.tableRows ?? 3;
  late int _cols = widget.element?.tableCols ?? 3;
  late bool _headerRow = widget.element?.tableHeaderRow ?? true;
  late Color _headerColor =
      widget.element?.tableHeaderColor ?? const Color(0xFFE2E8F0);
  late Color _cellColor =
      widget.element?.tableCellColor ?? const Color(0xFFFFFFFF);
  late Color _borderColor =
      widget.element?.strokeColor ?? const Color(0xFF334155);
  late final double _borderWidth = (widget.element?.strokeWidth ?? 0) > 0
      ? widget.element!.strokeWidth
      : 2.0;
  late List<String> _cells = _normalizeCells(
    widget.element?.tableCells,
    _rows,
    _cols,
  );

  static List<String> _normalizeCells(List<String>? src, int rows, int cols) {
    final total = rows * cols;
    return [
      for (var i = 0; i < total; i++)
        (src != null && i < src.length) ? src[i] : '',
    ];
  }

  void _applyLive() {
    final el = widget.element;
    if (el == null) return;
    el
      ..tableRows = _rows
      ..tableCols = _cols
      ..tableHeaderRow = _headerRow
      ..tableHeaderColor = _headerColor
      ..tableCellColor = _cellColor
      ..strokeColor = _borderColor
      ..strokeWidth = _borderWidth
      ..tableCells = List<String>.from(_cells);
    widget.onChanged?.call();
  }

  void _resizeGrid(int nextRows, int nextCols) {
    final next = List<String>.filled(nextRows * nextCols, '');
    for (var r = 0; r < math.min(_rows, nextRows); r++) {
      for (var c = 0; c < math.min(_cols, nextCols); c++) {
        next[r * nextCols + c] = _cells[r * _cols + c];
      }
    }
    setState(() {
      _rows = nextRows;
      _cols = nextCols;
      _cells = next;
    });
    _applyLive();
  }

  Future<void> _pickColor(
    String title,
    Color current,
    ValueChanged<Color> onPicked,
  ) async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: current,
      allowGradient: false,
      title: title,
    );
    if (picked == null || !mounted) return;
    setState(() => onPicked(picked.color));
    _applyLive();
  }

  Widget _stepper(String label, int value, ValueChanged<int> onChanged) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: scheme.onSurface,
            ),
          ),
        ),
        IconButton(
          onPressed: value > 2 ? () => onChanged(value - 1) : null,
          icon: const Icon(TablerIcons.minus, size: 18),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
        ),
        IconButton(
          onPressed: value < 8 ? () => onChanged(value + 1) : null,
          icon: const Icon(TablerIcons.plus, size: 18),
        ),
      ],
    );
  }

  Widget _colorChip(
    String label,
    Color color,
    ValueChanged<Color> onPicked,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _pickColor(label, color, onPicked),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Row(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface,
                  ),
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
    final isEditing = widget.element != null;
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEditing ? 'Edit table' : 'Insert table',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _stepper('Rows', _rows, (v) => _resizeGrid(v, _cols)),
                    _stepper('Columns', _cols, (v) => _resizeGrid(_rows, v)),
                    SwitchListTile.adaptive(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Shaded header row'),
                      value: _headerRow,
                      onChanged: (v) {
                        setState(() => _headerRow = v);
                        _applyLive();
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _colorChip(
                          'Header',
                          _headerColor,
                          (c) => _headerColor = c,
                        ),
                        const SizedBox(width: 8),
                        _colorChip('Cells', _cellColor, (c) => _cellColor = c),
                        const SizedBox(width: 8),
                        _colorChip(
                          'Border',
                          _borderColor,
                          (c) => _borderColor = c,
                        ),
                      ],
                    ),
                    if (isEditing) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Cell text',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (var r = 0; r < _rows; r++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              for (var c = 0; c < _cols; c++) ...[
                                if (c > 0) const SizedBox(width: 6),
                                Expanded(
                                  child: TextFormField(
                                    key: ValueKey('table-cell-$r-$c'),
                                    initialValue: _cells[r * _cols + c],
                                    onChanged: (v) {
                                      _cells[r * _cols + c] = v;
                                      _applyLive();
                                    },
                                    style: const TextStyle(fontSize: 12.5),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      hintText: r == 0 && _headerRow
                                          ? 'H${c + 1}'
                                          : '',
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 8,
                                          ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.of(context).pop((
                        rows: _rows,
                        cols: _cols,
                        headerRow: _headerRow,
                        headerColor: _headerColor,
                        cellColor: _cellColor,
                        borderColor: _borderColor,
                        borderWidth: _borderWidth,
                        cells: List<String>.from(_cells),
                      )),
                      child: Text(
                        isEditing ? 'Done' : 'Insert $_rows × $_cols table',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
