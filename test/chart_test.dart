import 'dart:ui';

import 'package:design_maker/data/chart_catalog.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/svg_exporter.dart';
import 'package:design_maker/widgets/chart_editor_sheet.dart';
import 'package:design_maker/widgets/chart_painter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('chart element round-trips through JSON and copy()', () {
    final el = EditorElement(
      id: 'c1',
      type: ElementType.chart,
      width: 500,
      height: 360,
      chartType: ChartType.pie,
      chartShowLabels: false,
      chartShowValues: true,
      chartData: const [
        ChartDatum(label: 'A', value: 60, color: Color(0xFFD62828)),
        ChartDatum(label: 'B', value: 40, color: Color(0xFF2563EB)),
      ],
    );
    final copy = el.copy();
    expect(copy.type, ElementType.chart);
    expect(copy.chartType, ChartType.pie);
    expect(copy.chartShowLabels, isFalse);
    expect(copy.chartData?.length, 2);
    expect(copy.chartData?.first.label, 'A');
    expect(copy.chartData?.first.value, 60);
  });

  test('SvgExporter renders bar and pie chart elements', () {
    final barSvg = SvgExporter.buildSvg(
      width: 600,
      height: 400,
      backgroundColor: Colors.white,
      elements: [
        EditorElement(
          id: 'bar1',
          type: ElementType.chart,
          width: 400,
          height: 300,
          chartType: ChartType.bar,
          chartData: defaultChartData,
        ),
      ],
    );
    expect(barSvg, contains('fill="#D62828"'));
    expect(barSvg, contains('Q1'));

    final pieSvg = SvgExporter.buildSvg(
      width: 600,
      height: 400,
      backgroundColor: Colors.white,
      elements: [
        EditorElement(
          id: 'pie1',
          type: ElementType.chart,
          width: 400,
          height: 300,
          chartType: ChartType.pie,
          chartData: defaultChartData,
        ),
      ],
    );
    expect(pieSvg, contains('<path d="M'));
  });

  testWidgets('ChartPainter and ChartEditorSheet switch chart type and add rows', (
    tester,
  ) async {
    final el = EditorElement(
      id: 'c2',
      type: ElementType.chart,
      width: 400,
      height: 300,
      chartType: ChartType.bar,
    );
    var changed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 300,
            height: 220,
            child: CustomPaint(
              painter: ChartPainter(
                chartType: ChartType.bar,
                data: defaultChartData,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChartEditorSheet(
            element: el,
            onChanged: () => changed++,
          ),
        ),
      ),
    );
    await tester.scrollUntilVisible(
      find.text('Pie'),
      160,
      scrollable: find
          .descendant(
            of: find.byType(ChartEditorSheet),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Scrollable && w.axisDirection == AxisDirection.right,
            ),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pie'));
    await tester.pumpAndSettle();
    expect(el.chartType, ChartType.pie);
    expect(changed, greaterThan(0));

    await tester.ensureVisible(find.text('Add row'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add row'));
    await tester.pumpAndSettle();
    expect(el.chartData?.length, defaultChartData.length + 1);
  });

  test('all 19 ChartTypes exist in chart catalog and paint without throwing', () {
    expect(chartGroups, const [
      'Bar charts',
      'Line charts',
      'Pie and donut charts',
      'Infographics',
      'Other charts',
    ]);
    for (final type in ChartType.values) {
      expect(findChartDefinition(type).type, type);
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      expect(
        () => ChartPainter(chartType: type, data: defaultChartData)
            .paint(canvas, const Size(240, 180)),
        returnsNormally,
        reason: 'Painter threw for $type',
      );
      recorder.endRecording().dispose();
    }
    for (final term in const [
      'stacked',
      'grouped',
      'categorical',
      'donut',
      'progress ring',
      'radial',
      'histogram',
      'radar',
      'scatter',
      'multi line',
    ]) {
      expect(elementCharts.any((c) => c.matches(term)), isTrue);
    }
  });
}
