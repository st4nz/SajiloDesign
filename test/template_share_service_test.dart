import 'dart:convert';
import 'dart:io';

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/template_share_service.dart';
import 'package:design_maker/widgets/draft_options_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  test('safeFilename creates clean filename stems', () {
    expect(TemplateShareService.safeFilename('My New Year 2027!'), 'my_new_year_2027');
    expect(TemplateShareService.safeFilename('   '), 'template');
    expect(TemplateShareService.safeFilename('नयाँ वर्ष 2027'), isNotEmpty);
  });

  test('encodeTemplate and decodeTemplate round-trip embedded local images and keep asset paths', () async {
    final tempDir = await Directory.systemTemp.createTemp('sajilo_tpl_test_');
    addTearDown(() async {
      if (await tempDir.exists()) await tempDir.delete(recursive: true);
    });

    final localImg = File('${tempDir.path}/sample.png');
    final fakeBytes = <int>[137, 80, 78, 71, 13, 10, 26, 10, 1, 2, 3, 4];
    await localImg.writeAsBytes(fakeBytes);

    final draft = Draft(
      id: 'orig_1',
      title: 'Festival Poster',
      category: 'Festivals',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 29),
      backgroundColor: const Color(0xFFF8F9FA),
      backgroundGradientEnd: const Color(0xFFE0E7FF),
      backgroundImagePath: localImg.path,
      elements: [
        EditorElement(
          id: 'el_local',
          type: ElementType.image,
          x: 0,
          y: 0,
          width: 400,
          height: 400,
          imagePath: localImg.path,
        ),
        EditorElement(
          id: 'el_asset',
          type: ElementType.image,
          x: 100,
          y: 100,
          width: 300,
          height: 300,
          imagePath: 'asset:assets/templates/images/festivals/new_year/boudhanath_himalaya.webp',
        ),
        EditorElement(
          id: 'el_text',
          type: ElementType.text,
          x: 80,
          y: 500,
          width: 900,
          height: 160,
          text: 'नयाँ वर्ष २०२७',
          fontFamily: 'Mukta',
          fontSize: 96,
          bold: true,
          color: const Color(0xFFD62828),
        ),
      ],
      extraPages: [
        CanvasPage(
          backgroundColor: const Color(0xFF14213D),
          elements: [
            EditorElement(
              id: 'p2_text',
              type: ElementType.text,
              x: 40,
              y: 40,
              width: 500,
              height: 100,
              text: 'Page 2',
            ),
          ],
        ),
      ],
    );

    final encoded = await TemplateShareService.encodeTemplate(draft);
    final map = jsonDecode(encoded) as Map<String, dynamic>;
    expect(map['format'], TemplateShareService.format);
    expect(map['version'], TemplateShareService.version);
    expect(map['name'], 'Festival Poster');
    // The same local file should be embedded once and deduplicated.
    expect((map['assets'] as Map).length, 1);

    final restoreDir = Directory('${tempDir.path}/restored');
    final restored = await TemplateShareService.decodeTemplate(
      encoded,
      uploadsDir: restoreDir,
      newId: 'imported_1',
    );
    expect(restored.id, 'imported_1');
    expect(restored.title, 'Festival Poster');
    expect(restored.category, 'Festivals');
    expect(restored.width, 1080);
    expect(restored.height, 1350);
    expect(restored.backgroundColor, const Color(0xFFF8F9FA));
    expect(restored.backgroundGradientEnd, const Color(0xFFE0E7FF));
    expect(restored.elements.length, 3);
    expect(restored.extraPages.length, 1);
    expect(restored.extraPages.first.elements.single.text, 'Page 2');

    // Bundled asset path stays untouched.
    expect(
      restored.elements[1].imagePath,
      'asset:assets/templates/images/festivals/new_year/boudhanath_himalaya.webp',
    );

    // Embedded local file is restored with identical bytes.
    final restoredImgPath = restored.elements.first.imagePath!;
    expect(restoredImgPath.startsWith(restoreDir.path), isTrue);
    expect(await File(restoredImgPath).readAsBytes(), fakeBytes);
    expect(restored.backgroundImagePath, restoredImgPath);
  });

  test('decodeTemplate rejects invalid JSON payloads', () async {
    expect(
      () => TemplateShareService.decodeTemplate('{"hello":"world"}'),
      throwsA(isA<FormatException>()),
    );
    expect(
      () => TemplateShareService.decodeTemplate(
        '{"format":"sajilo_template","width":0,"height":1080}',
      ),
      throwsA(isA<FormatException>()),
    );
  });

  test('decodeTemplate blocks path traversal keys and unembedded paths', () async {
    final restoreDir = await Directory.systemTemp.createTemp('sajilo_sec_');
    addTearDown(() => restoreDir.delete(recursive: true));
    final payload = jsonEncode({
      'format': TemplateShareService.format,
      'version': TemplateShareService.version,
      'name': 'Untrusted',
      'width': 1080,
      'height': 1080,
      'assets': {
        '../../escape': {
          'ext': '.png',
          'data': base64Encode(const [1, 2, 3, 4]),
        },
      },
      'backgroundImagePath': 'https://evil.example/track.png',
      'elements': [
        {
          'id': 'img_safe',
          'type': 'image',
          'x': 0,
          'y': 0,
          'width': 100,
          'height': 100,
          'imagePath': 'embedded:../../escape',
        },
        {
          'id': 'img_local',
          'type': 'image',
          'x': 0,
          'y': 0,
          'width': 100,
          'height': 100,
          'imagePath': '/etc/passwd',
        },
        {
          'id': 'img_remote',
          'type': 'image',
          'x': 0,
          'y': 0,
          'width': 100,
          'height': 100,
          'imagePath': 'http://evil.example/pixel.png',
        },
        {
          'id': 'img_asset',
          'type': 'image',
          'x': 0,
          'y': 0,
          'width': 100,
          'height': 100,
          'imagePath': 'asset:assets/templates/images/festivals/new_year/boudhanath_himalaya.webp',
        },
      ],
    });

    final restored = await TemplateShareService.decodeTemplate(
      payload,
      uploadsDir: restoreDir,
      newId: 'sec_1',
    );
    final embeddedPath = restored.elements[0].imagePath!;
    expect(embeddedPath.startsWith(restoreDir.path), isTrue);
    expect(embeddedPath.contains('..'), isFalse);
    expect(restored.elements[1].imagePath, isNull);
    expect(restored.elements[2].imagePath, isNull);
    expect(restored.backgroundImagePath, isNull);
    expect(
      restored.elements[3].imagePath,
      'asset:assets/templates/images/festivals/new_year/boudhanath_himalaya.webp',
    );
  });

  testWidgets('DraftOptionsSheet exposes Share as template action', (
    tester,
  ) async {
    var shared = false;
    final draft = Draft(
      id: 'd1',
      title: 'Shareable Design',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 29),
    );
    await tester.pumpWidget(
      LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        brightnessResolver: Theme.maybeBrightnessOf,
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showDraftOptionsSheet(
                  context,
                  draft: draft,
                  onShareTemplate: () => shared = true,
                ),
                child: const Text('Open Menu'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Share as template'), findsOneWidget);

    await tester.tap(find.text('Share as template'));
    await tester.pumpAndSettle();
    expect(shared, isTrue);
  });
}
