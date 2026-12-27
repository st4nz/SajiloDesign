import 'dart:convert';
import 'dart:typed_data';

import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/canvas_exporter.dart';
import 'package:design_maker/services/svg_exporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('PDF with cropMarks expands MediaBox and draws corner marks', () {
    final fakeJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
    final plain = latin1.decode(
      CanvasExporter.buildSinglePagePdf(fakeJpeg, 300, 300),
      allowInvalid: true,
    );
    final withMarks = latin1.decode(
      CanvasExporter.buildSinglePagePdf(fakeJpeg, 300, 300, cropMarks: true),
      allowInvalid: true,
    );

    expect(plain, contains('/MediaBox [0 0 144.00 144.00]'));
    expect(withMarks, contains('/MediaBox [0 0 180.00 180.00]'));
    expect(withMarks, contains('0.5 w'));
    expect(withMarks, contains(' l S'));
  });

  test('SvgExporter serializes gradient, shape, and escaped text', () {
    final svg = SvgExporter.buildSvg(
      width: 1080,
      height: 1080,
      backgroundColor: const Color(0xFFFFFFFF),
      backgroundGradientEnd: const Color(0xFF000000),
      elements: [
        EditorElement(
          id: 'rect1',
          type: ElementType.shape,
          x: 100,
          y: 100,
          width: 200,
          height: 150,
          shape: ShapeType.roundedRect,
          color: const Color(0xFFD62828),
        ),
        EditorElement(
          id: 'txt1',
          type: ElementType.text,
          x: 200,
          y: 400,
          width: 400,
          height: 100,
          text: 'A & B <C>',
          bold: true,
          fontSize: 48,
        ),
      ],
    );

    expect(svg, contains('<svg xmlns="http://www.w3.org/2000/svg"'));
    expect(svg, contains('<linearGradient id="bg-grad"'));
    expect(svg, contains('fill="#D62828"'));
    expect(svg, contains('A &amp; B &lt;C&gt;'));
    expect(svg, contains('</svg>'));
  });
}
