import 'dart:convert';
import 'dart:io';

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/editor/editor_bottom_bar.dart';
import 'package:design_maker/services/json_file_store.dart';
import 'package:design_maker/services/photo_search_service.dart';
import 'package:design_maker/services/recent_elements_store.dart';
import 'package:design_maker/services/svg_exporter.dart';
import 'package:design_maker/services/template_share_service.dart';
import 'package:design_maker/services/trash_store.dart';
import 'package:design_maker/services/version_store.dart';
import 'package:design_maker/widgets/elements/elements_photos_view.dart';
import 'package:design_maker/widgets/elements_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakePhotoService extends PhotoSearchService {
  int downloads = 0;

  @override
  Future<List<RemotePhoto>> search(String query, {int limit = 20}) async {
    return const [
      RemotePhoto(
        id: 'p1',
        title: 'Test photo',
        thumbnailUrl: '',
        imageUrl: '',
        source: 'Test',
      ),
    ];
  }

  @override
  Future<String> downloadToUploads(RemotePhoto photo) async {
    downloads++;
    return '/tmp/fake_${photo.id}.jpg';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('concurrent recent-element records keep every entry', () async {
    await Future.wait([
      for (var i = 0; i < 6; i++)
        RecentElementsStore.record(
          RecentElementEntry(
            kind: RecentElementKind.shape,
            value: 'shape_$i',
            label: 'Shape $i',
          ),
        ),
    ]);

    final saved = await RecentElementsStore.load();
    expect(saved.map((e) => e.value).toSet(), {
      for (var i = 0; i < 6; i++) 'shape_$i',
    });
  });

  test('VersionStore serializes clear against record', () async {
    final draft = Draft(
      id: 'v1',
      title: 'Versioned',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
    );

    await Future.wait([VersionStore.record(draft), VersionStore.clear('v1')]);

    expect(await VersionStore.load('v1'), isEmpty);
  });

  testWidgets('selection bar with no actions does not throw', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: EditorBottomBar(
            activeTool: null,
            onTool: (_) {},
            actions: const [],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('inline photo picker resets after downloading a photo', (
    tester,
  ) async {
    final service = _FakePhotoService();
    final added = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 600,
            width: 400,
            child: ElementsSheet(
              closeOnSelect: false,
              photoService: service,
              onAddShape: (_) {},
              onAddGrid: (_) {},
              onAddText: () {},
              onAddEmoji: (_) {},
              onAddPhotoPath: added.add,
              onPickGallery: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Photos'));
    await tester.pumpAndSettle();

    final tiles = find.descendant(
      of: find.byType(ElementsPhotosView),
      matching: find.byType(InkWell),
    );
    // First InkWell in the photos view is the first photo tile (chips are
    // separate widgets); tap whichever tile is a photo via the grid.
    final photoTile = find.descendant(
      of: find.byType(GridView),
      matching: find.byType(InkWell),
    );
    expect(tiles, findsWidgets);
    await tester.tap(photoTile.first);
    await tester.pumpAndSettle();
    expect(service.downloads, 1);
    expect(added, ['/tmp/fake_p1.jpg']);

    // A second tap must not be blocked by a stuck download id.
    await tester.tap(photoTile.first);
    await tester.pumpAndSettle();
    expect(service.downloads, 2);
  });

  test('TrashStore round-trips upsert, load, remove, and clear', () async {
    final a = Draft(
      id: 't1',
      title: 'Deleted A',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
    );
    final b = Draft(
      id: 't2',
      title: 'Deleted B',
      width: 1080,
      height: 1350,
      createdAt: DateTime(2026, 12, 21),
    );

    await TrashStore.upsert(a);
    await TrashStore.upsert(b);
    expect((await TrashStore.load()).map((d) => d.id), ['t2', 't1']);

    await TrashStore.remove('t1');
    expect((await TrashStore.load()).map((d) => d.id), ['t2']);

    await TrashStore.clear();
    expect(await TrashStore.load(), isEmpty);
  });

  test('VersionStore records resizing an empty canvas', () async {
    final orig = Draft(
      id: 'resize_v1',
      title: 'Blank',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 20),
    );
    final resized = orig.copyWith(width: 1080, height: 1920);

    await VersionStore.record(orig);
    await VersionStore.record(resized);
    expect((await VersionStore.load('resize_v1')).length, 2);
  });

  test('SvgExporter embeds background image, single pie slice, and non-rect shapes', () async {
    final bgFile = File('${tempDir.path}/bg.png');
    await bgFile.writeAsBytes(const [137, 80, 78, 71, 13, 10, 26, 10]);

    final bytes = await SvgExporter.buildSvgBytesAsync(
      width: 400,
      height: 400,
      backgroundColor: Colors.white,
      backgroundImagePath: bgFile.path,
      elements: [
        EditorElement(
          id: 'pie1',
          type: ElementType.chart,
          x: 0,
          y: 0,
          width: 200,
          height: 200,
          chartType: ChartType.pie,
          chartData: const [
            ChartDatum(label: 'All', value: 100, color: Color(0xFFD62828)),
          ],
        ),
        EditorElement(
          id: 'hex1',
          type: ElementType.shape,
          x: 20,
          y: 20,
          width: 100,
          height: 100,
          shape: ShapeType.hexagon,
          color: const Color(0xFF2563EB),
        ),
        EditorElement(
          id: 'heart1',
          type: ElementType.shape,
          x: 120,
          y: 20,
          width: 100,
          height: 100,
          shape: ShapeType.heart,
          color: const Color(0xFFD62828),
        ),
        EditorElement(
          id: 'arr1',
          type: ElementType.shape,
          x: 20,
          y: 120,
          width: 120,
          height: 60,
          shape: ShapeType.arrowRight,
          color: const Color(0xFF111214),
        ),
      ],
    );
    final svg = utf8.decode(bytes);
    expect(svg, contains('<image '));
    expect(svg, contains('<circle '));
    expect(svg, contains('<polygon '));
    expect(svg, contains('<path '));
  });

  test('decodeTemplate rejects oversized dimensions', () async {
    expect(
      () => TemplateShareService.decodeTemplate(
        '{"format":"sajilo_template","width":99999,"height":1080}',
      ),
      throwsA(isA<FormatException>()),
    );
  });
}
