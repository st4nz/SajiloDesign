import 'dart:convert';
import 'dart:io';

import 'package:design_maker/models/draft.dart';
import 'package:design_maker/services/version_store.dart';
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

  Draft draft(int i) => Draft(
    id: 'v1',
    title: 'v$i',
    width: 1080,
    height: 1080,
    createdAt: DateTime(2026, 12, 20),
    updatedAt: DateTime(2026, 12, 20),
    backgroundColor: Color(0xFF000000 + i),
  );

  test('records distinct versions, dedupes, and caps the list', () async {
    for (var i = 0; i < 12; i++) {
      await VersionStore.record(draft(i));
    }
    // Same design as the newest version: not stored twice.
    await VersionStore.record(draft(11));
    final versions = await VersionStore.load('v1');
    expect(versions, hasLength(8));
    expect(versions.last.draft.backgroundColor, const Color(0xFF00000B));

    await VersionStore.clear('v1');
    expect(await VersionStore.load('v1'), isEmpty);
  });

  test('migrates legacy prefs versions and clears the key', () async {
    SharedPreferences.setMockInitialValues({
      'draft_versions_v1': jsonEncode({
        'v1': [
          {'at': '2026-12-20T00:00:00.000', 'draft': draft(3).toJson()},
        ],
      }),
    });

    final versions = await VersionStore.load('v1');
    expect(versions, hasLength(1));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('draft_versions_v1'), isNull);
  });

  test('records a new version when only extraPages change', () async {
    final base = Draft(
      id: 'mp_ver',
      title: 'Deck',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    await VersionStore.clear(base.id);
    await VersionStore.record(base);
    final withPage2 = base.copyWith(extraPages: [CanvasPage()]);
    await VersionStore.record(withPage2);
    final loaded = await VersionStore.load(base.id);
    expect(loaded.length, 2);
    expect(loaded.last.draft.extraPages.length, 1);
  });
}
