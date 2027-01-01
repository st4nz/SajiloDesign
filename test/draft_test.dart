import 'dart:io';

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/services/draft_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Directory tempDir;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('sajilo_store_test_');
    JsonFileStore.directoryOverride = tempDir;
  });
  tearDown(() {
    JsonFileStore.directoryOverride = null;
    tempDir.deleteSync(recursive: true);
  });

  test('Draft JSON round-trips with elements and backgroundColor', () {
    final draft = Draft(
      id: '42',
      title: 'Bakery Sale Post',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 19, 10, 30),
      backgroundColor: const Color(0xFFFFE4EC),
      elements: [
        EditorElement(
          id: 'el_1',
          type: ElementType.text,
          x: 10,
          y: 20,
          text: 'SALE',
          fontFamily: 'Mukta',
          textAlign: 'left',
          lineHeight: 1.15,
          bold: true,
        ),
        EditorElement(
          id: 'el_2',
          type: ElementType.shape,
          shape: ShapeType.circle,
          color: const Color(0x00C40D1E),
          gradientEndColor: const Color(0xFFC40D1E),
        ),
      ],
    );

    final restored = Draft.fromJson(draft.toJson());

    expect(restored.id, '42');
    expect(restored.title, 'Bakery Sale Post');
    expect(restored.width, 1080);
    expect(restored.height, 1080);
    expect(restored.createdAt, draft.createdAt);
    expect(restored.sizeLabel, '1080 × 1080');
    expect(restored.backgroundColor, const Color(0xFFFFE4EC));
    expect(restored.elements.length, 2);
    expect(restored.elements.first.id, 'el_1');
    expect(restored.elements.first.text, 'SALE');
    expect(restored.elements.first.fontFamily, 'Mukta');
    expect(restored.elements.first.textAlign, 'left');
    expect(restored.elements.first.lineHeight, 1.15);
    expect(restored.elements.first.bold, isTrue);
    expect(restored.elements.last.shape, ShapeType.circle);
    expect(restored.elements.last.gradientEndColor, const Color(0xFFC40D1E));
  });

  test(
    'DraftStore.upsert serializes concurrent writes without losing drafts',
    () async {
      await Future.wait([
        for (var i = 0; i < 5; i++)
          DraftStore.upsert(
            Draft(
              id: 'd_$i',
              title: 'Draft $i',
              width: 1080,
              height: 1080,
              createdAt: DateTime(2026, 12, 19, 10, i),
            ),
          ),
      ]);

      final saved = await DraftStore.load();
      expect(saved.map((d) => d.id).toSet(), {
        'd_0',
        'd_1',
        'd_2',
        'd_3',
        'd_4',
      });
      // Loaded newest-edited first.
      expect(saved.first.id, 'd_4');
      expect(saved.last.id, 'd_0');
    },
  );

  test('upsert skips one broken draft instead of wiping the others', () async {
    SharedPreferences.setMockInitialValues({
      'drafts_v1':
          '[{"id":"good","title":"Good","width":1080,"height":1080,'
          '"backgroundColor":4294967295,"elements":[]},'
          '{"id":"bad","backgroundColor":"not-a-color"}]',
    });

    await DraftStore.upsert(
      Draft(
        id: 'new',
        title: 'New',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2026, 12, 20),
      ),
    );

    final saved = await DraftStore.load();
    expect(saved.map((d) => d.id).toSet(), {'good', 'new'});
  });

  test('upsert aborts instead of overwriting an unreadable store', () async {
    SharedPreferences.setMockInitialValues({'drafts_v1': '{not json'});

    await expectLater(
      DraftStore.upsert(
        Draft(
          id: 'new',
          title: 'New',
          width: 1080,
          height: 1080,
          createdAt: DateTime(2026, 12, 20),
        ),
      ),
      throwsA(anything),
    );
    expect(await DraftStore.load(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('drafts_v1'), '{not json');
  });

  test('Draft JSON round-trips a background gradient and photo', () {
    final draft = Draft(
      id: 'grad',
      title: 'Gradient',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 20),
      backgroundColor: const Color(0xFF6C3CE9),
      backgroundGradientEnd: const Color(0xFFF59E0B),
      backgroundImagePath: '/tmp/bg.jpg',
    );

    final restored = Draft.fromJson(draft.toJson());
    expect(restored.backgroundColor, const Color(0xFF6C3CE9));
    expect(restored.backgroundGradientEnd, const Color(0xFFF59E0B));
    expect(restored.backgroundImagePath, '/tmp/bg.jpg');

    final cleared = restored.copyWith(
      clearBackgroundGradient: true,
      clearBackgroundImage: true,
    );
    expect(cleared.backgroundGradientEnd, isNull);
    expect(cleared.backgroundImagePath, isNull);
    final reparsed = Draft.fromJson(cleared.toJson());
    expect(reparsed.backgroundGradientEnd, isNull);
    expect(reparsed.backgroundImagePath, isNull);
  });

  test('Draft JSON preserves category and updatedAt with legacy fallback', () {
    final created = DateTime(2026, 12, 19, 9, 0);
    final updated = DateTime(2026, 12, 19, 11, 15);
    final draft = Draft(
      id: '7',
      title: 'News Template 1',
      category: 'News',
      width: 1080,
      height: 1350,
      createdAt: created,
      updatedAt: updated,
    );

    final restored = Draft.fromJson(draft.toJson());
    expect(restored.category, 'News');
    expect(restored.updatedAt, updated);

    final legacyJson = draft.toJson()
      ..remove('updatedAt')
      ..remove('category');
    final legacy = Draft.fromJson(legacyJson);
    expect(legacy.updatedAt, created);
    expect(legacy.category, isNull);
  });

  test('migrates the legacy prefs blob into files and clears it', () async {
    SharedPreferences.setMockInitialValues({
      'drafts_v1':
          '[{"id":"old","title":"Old","width":1080,"height":1080,'
          '"elements":[]}]',
    });

    final saved = await DraftStore.load();
    expect(saved.single.id, 'old');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('drafts_v1'), isNull);
  });

  test('Draft JSON round-trips multi-page extraPages backwards-compatibly', () {
    final p1 = EditorElement(
      id: 'p1_el',
      type: ElementType.text,
      x: 10,
      y: 20,
      width: 200,
      height: 80,
      text: 'Page 1',
    );
    final p2 = EditorElement(
      id: 'p2_el',
      type: ElementType.shape,
      x: 30,
      y: 40,
      width: 150,
      height: 150,
      color: const Color(0xFFD62828),
    );
    final draft = Draft(
      id: 'multi_1',
      title: 'Carousel',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 24),
      elements: [p1],
      extraPages: [
        CanvasPage(elements: [p2], backgroundColor: const Color(0xFFFDE68A)),
      ],
    );
    expect(draft.pageCount, 2);

    final restored = Draft.fromJson(draft.toJson());
    expect(restored.pageCount, 2);
    expect(restored.elements.single.text, 'Page 1');
    expect(restored.extraPages.single.elements.single.id, 'p2_el');
    expect(restored.extraPages.single.backgroundColor, const Color(0xFFFDE68A));

    final rebuilt = Draft.fromPages(restored, [
      restored.pages[0],
      restored.pages[1],
    ]);
    expect(rebuilt.pageCount, 2);
    expect(rebuilt.elements.single.id, 'p1_el');
    expect(rebuilt.extraPages.single.elements.single.id, 'p2_el');

    final legacyJson = draft.toJson()..remove('extraPages');
    final legacy = Draft.fromJson(legacyJson);
    expect(legacy.pageCount, 1);
  });

  test('legacy template image paths migrate to WebP assets', () {
    final legacy = EditorElement.fromJson({
      'id': 'img',
      'type': 'image',
      'x': 0,
      'y': 0,
      'width': 100,
      'height': 100,
      'imagePath': 'asset:assets/templates/images/marriage_1_corner_tl.png',
    });
    expect(
      legacy.imagePath,
      'asset:assets/templates/images/marriage/marriage_1_corner_tl.webp',
    );

    expect(
      migrateTemplateImagePath('/data/user/0/app/photo.jpg'),
      '/data/user/0/app/photo.jpg',
    );
    expect(
      migrateTemplateImagePath('asset:assets/npl_logos/x.png'),
      'asset:assets/npl_logos/x.png',
    );
  });
}
