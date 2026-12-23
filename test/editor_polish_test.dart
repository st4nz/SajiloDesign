import 'dart:convert';
import 'dart:typed_data';

import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/canvas_exporter.dart';
import 'package:design_maker/widgets/element_style_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('EditorElement serializes and restores new text & effect fields', () {
    final original = EditorElement(
      id: 'el_1',
      type: ElementType.text,
      text: 'Hello Nepal',
      letterSpacing: 3.5,
      uppercase: true,
      textBgColor: const Color(0xFFFEF08A),
      textShadow: true,
      borderRadius: 18,
      flipX: true,
      flipY: true,
      brightness: 0.2,
      contrast: 1.3,
      blur: 4.5,
    );

    final decoded = EditorElement.fromJson(original.toJson());
    expect(decoded.letterSpacing, 3.5);
    expect(decoded.uppercase, isTrue);
    expect(decoded.textBgColor?.toARGB32(), const Color(0xFFFEF08A).toARGB32());
    expect(decoded.textShadow, isTrue);
    expect(decoded.borderRadius, 18);
    expect(decoded.flipX, isTrue);
    expect(decoded.flipY, isTrue);
    expect(decoded.brightness, 0.2);
    expect(decoded.contrast, 1.3);
    expect(decoded.blur, 4.5);
  });

  test('EditorElement serializes image filter fields', () {
    final original = EditorElement(
      id: 'img',
      type: ElementType.image,
      saturation: 1.4,
      temperature: -0.3,
      tint: 0.2,
      vignette: 0.5,
      duotoneColor: const Color(0xFFFFB36B),
      imageZoom: 2.5,
      imageOffsetX: -0.4,
      imageOffsetY: 0.3,
    );
    final decoded = EditorElement.fromJson(original.toJson());
    expect(decoded.imageZoom, 2.5);
    expect(decoded.imageOffsetX, -0.4);
    expect(decoded.imageOffsetY, 0.3);
    expect(decoded.saturation, 1.4);
    expect(decoded.temperature, -0.3);
    expect(decoded.tint, 0.2);
    expect(decoded.vignette, 0.5);
    expect(decoded.duotoneColor, const Color(0xFFFFB36B));
  });

  testWidgets('image filter preset applies and effect pipeline renders', (
    tester,
  ) async {
    final e = EditorElement(id: 'i', type: ElementType.image);
    imageFilterPresets.firstWhere((p) => p.id == 'mono').applyTo(e);
    expect(e.saturation, 0);

    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: applyElementImageEffects(
            const SizedBox(width: 20, height: 20),
            e,
            1,
            isCircle: false,
          ),
        ),
      ),
    );
    expect(find.byType(ColorFiltered), findsOneWidget);
  });

  test('EditorElement serializes fill and shadow flags', () {
    final original = EditorElement(
      id: 's',
      type: ElementType.shape,
      filled: false,
      shadowEnabled: true,
    );
    final decoded = EditorElement.fromJson(original.toJson());
    expect(decoded.filled, isFalse);
    expect(decoded.shadowEnabled, isTrue);
  });

  test('EditorElement serializes a custom layer name', () {
    final original = EditorElement(
      id: 'n',
      type: ElementType.shape,
      name: 'Hero circle',
    );
    expect(EditorElement.fromJson(original.toJson()).name, 'Hero circle');
  });

  test('EditorElement serializes text outline, shadow, and decoration', () {
    final original = EditorElement(
      id: 'txt',
      type: ElementType.text,
      textStrokeColor: const Color(0xFF112233),
      textStrokeWidth: 2.5,
      textUnderline: true,
      textStrikethrough: true,
      textVerticalAlign: 'top',
      shadowColor: const Color(0x80222222),
      shadowOffsetX: -3,
      shadowOffsetY: 5,
      shadowBlur: 12,
      wordSpacing: 4,
    );

    final decoded = EditorElement.fromJson(original.toJson());
    expect(decoded.textStrokeColor, const Color(0xFF112233));
    expect(decoded.textStrokeWidth, 2.5);
    expect(decoded.textUnderline, isTrue);
    expect(decoded.textStrikethrough, isTrue);
    expect(decoded.textVerticalAlign, 'top');
    expect(decoded.shadowColor, const Color(0x80222222));
    expect(decoded.shadowOffsetX, -3);
    expect(decoded.shadowOffsetY, 5);
    expect(decoded.shadowBlur, 12);
    expect(decoded.wordSpacing, 4);
  });

  test('buildElementTextStyle applies outline, decoration and shadow', () {
    final el = EditorElement(
      id: 't',
      type: ElementType.text,
      textUnderline: true,
      textStrokeColor: Colors.white,
      textStrokeWidth: 2,
      textShadow: true,
      shadowBlur: 10,
    );
    final style = buildElementTextStyle(el, 1);
    expect(style.decoration?.contains(TextDecoration.underline), isTrue);
    // One drop shadow plus an 8-direction outline ring.
    expect(style.shadows, hasLength(9));
  });

  test('displayElementText and buildElementTextStyle apply formatting', () {
    final el = EditorElement(
      id: 't1',
      type: ElementType.text,
      text: 'Breaking News',
      fontSize: 40,
      letterSpacing: 2.0,
      uppercase: true,
      textBgColor: const Color(0xFFE50914),
      textShadow: true,
    );

    expect(displayElementText(el), 'BREAKING NEWS');
    final style = buildElementTextStyle(el, 0.5);
    expect(style.fontSize, 20);
    expect(style.letterSpacing, 1.0);
    expect(
      style.backgroundColor?.toARGB32(),
      const Color(0xFFE50914).toARGB32(),
    );
    expect(style.shadows, isNotEmpty);
  });

  test('buildSinglePagePdf emits a valid PDF 1.4 structure', () {
    final fakeJpeg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]);
    final pdf = CanvasExporter.buildSinglePagePdf(fakeJpeg, 1080, 1350);
    final text = latin1.decode(pdf);

    expect(text, startsWith('%PDF-1.4\n'));
    expect(text, contains('/MediaBox [0 0 518.40 648.00]'));
    expect(text, contains('/Filter /DCTDecode'));
    expect(text, contains('/Width 1080 /Height 1350'));
    expect(text, contains('xref\n0 6\n'));
    expect(text, endsWith('%%EOF\n'));
  });
}
