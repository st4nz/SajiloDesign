import 'package:design_maker/models/draft.dart';
import 'package:design_maker/services/version_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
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
}
