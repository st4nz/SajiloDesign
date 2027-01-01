import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/chart_catalog.dart';
import '../models/editor_element.dart';
import 'chart_painter.dart';
import 'color_picker_sheet.dart';
import 'glass_surface.dart';

const _chartPalette = <Color>[
  Color(0xFFD62828),
  Color(0xFF2563EB),
  Color(0xFF0F766E),
  Color(0xFFEA580C),
  Color(0xFF7C3AED),
  Color(0xFF0891B2),
  Color(0xFF16A34A),
  Color(0xFF475569),
];

/// Solid modal editor sheet for chart type, labels/values visibility, and
/// editable data rows.
class ChartEditorSheet extends StatefulWidget {
  const ChartEditorSheet({
    super.key,
    required this.element,
    required this.onChanged,
    this.documentColors = const [],
    this.onPickFromCanvas,
  });

  final EditorElement element;
  final VoidCallback onChanged;
  final List<Color> documentColors;
  final Future<Color?> Function()? onPickFromCanvas;

  static Future<void> show(
    BuildContext context, {
    required EditorElement element,
    required VoidCallback onChanged,
    List<Color> documentColors = const [],
    Future<Color?> Function()? onPickFromCanvas,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChartEditorSheet(
        element: element,
        onChanged: onChanged,
        documentColors: documentColors,
        onPickFromCanvas: onPickFromCanvas,
      ),
    );
  }

  @override
  State<ChartEditorSheet> createState() => _ChartEditorSheetState();
}

class _ChartEditorSheetState extends State<ChartEditorSheet> {
  late ChartType _type = widget.element.chartType;
  late bool _showLabels = widget.element.chartShowLabels;
  late bool _showValues = widget.element.chartShowValues;
  late final List<ChartDatum> _rows =
      (widget.element.chartData ?? defaultChartData).toList();

  void _commit() {
    widget.element
      ..chartType = _type
      ..chartShowLabels = _showLabels
      ..chartShowValues = _showValues
      ..chartData = _rows.toList();
    widget.onChanged();
    setState(() {});
  }

  void _addRow() {
    final idx = _rows.length;
    _rows.add(
      ChartDatum(
        label: 'Item ${idx + 1}',
        value: 25,
        color: _chartPalette[idx % _chartPalette.length],
      ),
    );
    _commit();
  }

  Future<void> _pickRowColor(int index) async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: _rows[index].color,
      allowGradient: false,
      title: 'Series color',
      documentColors: widget.documentColors,
      onPickFromCanvas: widget.onPickFromCanvas,
    );
    if (picked == null || !mounted) return;
    _rows[index] = _rows[index].copyWith(color: picked.color);
    _commit();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(kAppSheetTopRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 20 + bottomInset),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.78,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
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
                  const SizedBox(height: 12),
                  Text(
                    'Edit chart',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 110,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: CustomPaint(
                      painter: ChartPainter(
                        chartType: _type,
                        data: _rows,
                        showLabels: _showLabels,
                        showValues: _showValues,
                        textColor: widget.element.color,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: elementCharts.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final def = elementCharts[i];
                        return ChoiceChip(
                          label: Text(def.label),
                          selected: _type == def.type,
                          showCheckmark: false,
                          onSelected: (_) {
                            _type = def.type;
                            _commit();
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Labels',
                            style: TextStyle(fontSize: 13.5),
                          ),
                          value: _showLabels,
                          onChanged: (v) {
                            _showLabels = v;
                            _commit();
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SwitchListTile.adaptive(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Values',
                            style: TextStyle(fontSize: 13.5),
                          ),
                          value: _showValues,
                          onChanged: (v) {
                            _showValues = v;
                            _commit();
                          },
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  for (var i = 0; i < _rows.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => _pickRowColor(i),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: _rows[i].color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.black.withValues(alpha: 0.14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              key: ValueKey('chart-label-$i'),
                              initialValue: _rows[i].label,
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: scheme.surfaceContainerHighest,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (v) {
                                _rows[i] = _rows[i].copyWith(label: v);
                                _commit();
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              key: ValueKey('chart-val-$i'),
                              initialValue: _rows[i].value % 1 == 0
                                  ? _rows[i].value.toInt().toString()
                                  : _rows[i].value.toString(),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: scheme.surfaceContainerHighest,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (v) {
                                final parsed = double.tryParse(v.trim());
                                if (parsed == null) return;
                                final clamped = parsed.clamp(0.0, 1e9);
                                final oldVals = _rows[i].values;
                                _rows[i] = _rows[i].copyWith(
                                  value: clamped,
                                  values: oldVals == null
                                      ? null
                                      : [clamped, ...oldVals.skip(1)],
                                );
                                _commit();
                              },
                            ),
                          ),
                          if (findChartDefinition(_type).isMultiSeries) ...[
                            for (var s = 1; s < 3; s++) ...[
                              const SizedBox(width: 6),
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  key: ValueKey('chart-val-$i-s$s'),
                                  initialValue: (() {
                                    final v = _rows[i].seriesValues(count: 3)[s];
                                    return v % 1 == 0
                                        ? v.toInt().toString()
                                        : v.toString();
                                  })(),
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  decoration: InputDecoration(
                                    isDense: true,
                                    hintText: 'S${s + 1}',
                                    filled: true,
                                    fillColor: scheme.surfaceContainerHighest,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onChanged: (v) {
                                    final parsed = double.tryParse(v.trim());
                                    if (parsed == null) return;
                                    final series = _rows[i].seriesValues(
                                      count: 3,
                                    );
                                    series[s] = parsed.clamp(0.0, 1e9);
                                    _rows[i] = _rows[i].copyWith(
                                      values: series,
                                    );
                                    _commit();
                                  },
                                ),
                              ),
                            ],
                          ],
                          IconButton(
                            tooltip: 'Remove row',
                            onPressed: _rows.length <= 2
                                ? null
                                : () {
                                    _rows.removeAt(i);
                                    _commit();
                                  },
                            icon: const Icon(TablerIcons.trash, size: 17),
                          ),
                        ],
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _rows.length >= 10 ? null : _addRow,
                    icon: const Icon(TablerIcons.plus, size: 16),
                    label: const Text('Add row'),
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
