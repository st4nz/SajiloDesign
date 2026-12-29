import '../models/editor_element.dart';

class ChartDefinition {
  const ChartDefinition({
    required this.type,
    required this.label,
    required this.group,
    this.keywords = const <String>[],
  });

  final ChartType type;
  final String label;
  final String group;
  final List<String> keywords;

  bool get isMultiSeries =>
      type == ChartType.groupedBar ||
      type == ChartType.groupedRow ||
      type == ChartType.stackedBar ||
      type == ChartType.stackedRow ||
      type == ChartType.stackedProportionalBar ||
      type == ChartType.stackedProportionalRow ||
      type == ChartType.multiLine;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return label.toLowerCase().contains(q) ||
        group.toLowerCase().contains(q) ||
        type.name.toLowerCase().contains(q) ||
        'charts'.contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// Ordered chart categories shown inside Elements → Charts.
const chartGroups = <String>[
  'Bar charts',
  'Line charts',
  'Pie and donut charts',
  'Infographics',
  'Other charts',
];

const elementCharts = <ChartDefinition>[
  // ── Bar charts ─────────────────────────────────────────────────────────────
  ChartDefinition(
    type: ChartType.bar,
    label: 'Bar',
    group: 'Bar charts',
    keywords: ['column', 'vertical', 'bar chart'],
  ),
  ChartDefinition(
    type: ChartType.horizontalBar,
    label: 'Row',
    group: 'Bar charts',
    keywords: ['horizontal', 'bar', 'row chart'],
  ),
  ChartDefinition(
    type: ChartType.categoricalBar,
    label: 'Categorical bar',
    group: 'Bar charts',
    keywords: ['category', 'column', 'vertical', 'color'],
  ),
  ChartDefinition(
    type: ChartType.categoricalRow,
    label: 'Categorical row',
    group: 'Bar charts',
    keywords: ['category', 'horizontal', 'row', 'color'],
  ),
  ChartDefinition(
    type: ChartType.groupedBar,
    label: 'Grouped bar',
    group: 'Bar charts',
    keywords: ['cluster', 'compare', 'multi', 'series', 'column'],
  ),
  ChartDefinition(
    type: ChartType.groupedRow,
    label: 'Grouped row',
    group: 'Bar charts',
    keywords: ['cluster', 'compare', 'multi', 'horizontal', 'row'],
  ),
  ChartDefinition(
    type: ChartType.stackedBar,
    label: 'Stacked bar',
    group: 'Bar charts',
    keywords: ['stack', 'total', 'multi', 'column'],
  ),
  ChartDefinition(
    type: ChartType.stackedRow,
    label: 'Stacked row',
    group: 'Bar charts',
    keywords: ['stack', 'total', 'multi', 'horizontal', 'row'],
  ),
  ChartDefinition(
    type: ChartType.stackedProportionalBar,
    label: 'Stacked % bar',
    group: 'Bar charts',
    keywords: ['stacked', 'proportional', 'percent', '100%', 'column'],
  ),
  ChartDefinition(
    type: ChartType.stackedProportionalRow,
    label: 'Stacked % row',
    group: 'Bar charts',
    keywords: ['stacked', 'proportional', 'percent', '100%', 'horizontal', 'row'],
  ),

  // ── Line charts ────────────────────────────────────────────────────────────
  ChartDefinition(
    type: ChartType.line,
    label: 'Line',
    group: 'Line charts',
    keywords: ['trend', 'graph', 'series', 'time'],
  ),
  ChartDefinition(
    type: ChartType.multiLine,
    label: 'Multi line',
    group: 'Line charts',
    keywords: ['trend', 'compare', 'multiple', 'lines', 'series'],
  ),

  // ── Pie and donut charts ───────────────────────────────────────────────────
  ChartDefinition(
    type: ChartType.pie,
    label: 'Pie',
    group: 'Pie and donut charts',
    keywords: ['circle', 'slice', 'percent', 'share'],
  ),
  ChartDefinition(
    type: ChartType.donut,
    label: 'Donut',
    group: 'Pie and donut charts',
    keywords: ['ring', 'circle', 'slice', 'percent', 'doughnut'],
  ),

  // ── Infographics ───────────────────────────────────────────────────────────
  ChartDefinition(
    type: ChartType.progressRing,
    label: 'Progress ring',
    group: 'Infographics',
    keywords: ['progress', 'ring', 'percent', 'goal', 'circle', 'kpi'],
  ),
  ChartDefinition(
    type: ChartType.radialProgress,
    label: 'Radial progress',
    group: 'Infographics',
    keywords: ['radial', 'rings', 'concentric', 'activity', 'kpi', 'progress'],
  ),

  // ── Other charts ───────────────────────────────────────────────────────────
  ChartDefinition(
    type: ChartType.histogram,
    label: 'Histogram',
    group: 'Other charts',
    keywords: ['distribution', 'frequency', 'bins', 'stats'],
  ),
  ChartDefinition(
    type: ChartType.radar,
    label: 'Radar',
    group: 'Other charts',
    keywords: ['spider', 'web', 'polygon', 'skill', 'comparison'],
  ),
  ChartDefinition(
    type: ChartType.scatterPlot,
    label: 'Scatter plot',
    group: 'Other charts',
    keywords: ['dot', 'points', 'xy', 'correlation', 'bubble'],
  ),
];

ChartDefinition findChartDefinition(ChartType type) {
  for (final c in elementCharts) {
    if (c.type == type) return c;
  }
  return elementCharts.first;
}
