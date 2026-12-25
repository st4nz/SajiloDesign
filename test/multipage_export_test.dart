import 'dart:convert';
import 'dart:typed_data';

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/screens/editor/export_sheet.dart';
import 'package:design_maker/services/canvas_exporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('buildMultiPagePdf writes valid PDF with multiple pages', () {
    final fakeJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
    final pdf = CanvasExporter.buildMultiPagePdf([
      (jpegBytes: fakeJpeg, widthPx: 100, heightPx: 200),
      (jpegBytes: fakeJpeg, widthPx: 100, heightPx: 200),
    ]);
    final text = latin1.decode(pdf);
    expect(text, startsWith('%PDF-1.4'));
    expect(text, contains('/Kids [3 0 R 6 0 R] /Count 2'));
    expect(text, contains('3 0 obj'));
    expect(text, contains('6 0 obj'));
    expect(text, endsWith('%%EOF\n'));
  });

  testWidgets('ExportSheet shows page selector when draft has multiple pages', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    ExportOptions? captured;
    final draft = Draft(
      id: 'd1',
      title: 'Deck',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ExportSheet(
              draft: draft,
              pageCount: 3,
              currentPageIndex: 0,
              onDownload: (opts) async => captured = opts,
              onShare: (opts) async => captured = opts,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Select pages'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilterChip, 'Page 2'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Download').last);
    await tester.tap(find.text('Download').last);
    await tester.pumpAndSettle();

    expect(captured?.pageIndices, [1]);
  });
}
