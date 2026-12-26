import 'package:design_maker/services/update_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('isNewerVersion', () {
    test('compares numerically, not lexicographically', () {
      expect(UpdateService.isNewerVersion('0.10.0', '0.9.0'), isTrue);
    });

    test('newer patch and minor versions win', () {
      expect(UpdateService.isNewerVersion('0.2.0', '0.1.0'), isTrue);
      expect(UpdateService.isNewerVersion('0.1.1', '0.1.0'), isTrue);
    });

    test('same or older version is not newer', () {
      expect(UpdateService.isNewerVersion('0.1.0', '0.1.0'), isFalse);
      expect(UpdateService.isNewerVersion('0.1.0', '0.2.0'), isFalse);
    });

    test('ignores build suffixes and handles missing parts', () {
      expect(UpdateService.isNewerVersion('0.2.0+7', '0.2.0+3'), isFalse);
      expect(UpdateService.isNewerVersion('0.2', '0.1.9'), isTrue);
    });
  });

  group('snooze', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('"Later" suppresses reminders until the snooze expires', () async {
      expect(await UpdateService.isSnoozed(), isFalse);
      expect(UpdateService.laterSnooze, const Duration(hours: 5));

      await UpdateService.snooze(UpdateService.laterSnooze);

      expect(await UpdateService.isSnoozed(), isTrue);
    });

    test('an expired snooze no longer suppresses reminders', () async {
      await UpdateService.snooze(Duration.zero);

      expect(await UpdateService.isSnoozed(), isFalse);
    });
  });

  group('cached update', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    const sample = AppUpdate(
      version: '0.8.0',
      notes: '### Added\n- New thing',
      apkUrl: 'https://example.com/app.apk',
      apkName: 'app-arm64-v8a-release.apk',
      apkSize: 1234,
    );

    test('returns cached update while current version is older', () async {
      await UpdateService.saveCachedUpdate(sample);

      final loaded = await UpdateService.loadCachedUpdate(
        currentVersion: '0.7.0',
      );
      expect(loaded, isNotNull);
      expect(loaded!.version, sample.version);
      expect(loaded.notes, sample.notes);
      expect(loaded.apkUrl, sample.apkUrl);
      expect(loaded.apkName, sample.apkName);
      expect(loaded.apkSize, sample.apkSize);
    });

    test('clears stale cache when installed version catches up', () async {
      await UpdateService.saveCachedUpdate(sample);

      expect(
        await UpdateService.loadCachedUpdate(currentVersion: '0.8.0'),
        isNull,
      );
      expect(
        await UpdateService.loadCachedUpdate(currentVersion: '0.7.0'),
        isNull,
      );
    });

    test('clearCachedUpdate removes the stored release', () async {
      await UpdateService.saveCachedUpdate(sample);
      await UpdateService.clearCachedUpdate();

      expect(
        await UpdateService.loadCachedUpdate(currentVersion: '0.7.0'),
        isNull,
      );
    });
  });

  group('pickAsset', () {
    final release = <String, dynamic>{
      'assets': [
        {'name': 'app-armeabi-v7a-release.apk'},
        {'name': 'app-arm64-v8a-release.apk'},
        {'name': 'app-x86_64-release.apk'},
        {'name': 'notes.txt'},
      ],
    };

    test('picks the APK matching the device ABI', () {
      expect(
        UpdateService.pickAsset(release, 'arm64-v8a')?['name'],
        'app-arm64-v8a-release.apk',
      );
      expect(
        UpdateService.pickAsset(release, 'armeabi-v7a')?['name'],
        'app-armeabi-v7a-release.apk',
      );
    });

    test('falls back to the first APK for an unknown ABI', () {
      expect(
        UpdateService.pickAsset(release, 'mips')?['name'],
        'app-armeabi-v7a-release.apk',
      );
    });

    test('returns null when the release has no APK', () {
      expect(
        UpdateService.pickAsset({
          'assets': [
            {'name': 'notes.txt'},
          ],
        }, 'arm64-v8a'),
        isNull,
      );
    });
  });

  group('newerReleases and combineReleaseNotes', () {
    test('filters drafts/prereleases, sorts newest first, and merges notes', () {
      final releases = [
        {'tag_name': 'v1.1.0', 'body': 'Old'},
        {'tag_name': 'v1.2.0', 'body': '### Fixed\n- Fix A'},
        {'tag_name': 'v1.3.0-beta', 'prerelease': true, 'body': 'Beta'},
        {'tag_name': 'v1.4.0', 'draft': true, 'body': 'Draft'},
        {'tag_name': 'v1.6.0', 'body': '### Added\n- Feature B'},
      ];

      final missed = UpdateService.newerReleases(releases, '1.1.0');
      expect(missed.map((r) => r['tag_name']).toList(), ['v1.6.0', 'v1.2.0']);

      final combined = UpdateService.combineReleaseNotes(missed);
      expect(combined, contains('## v1.6.0'));
      expect(combined, contains('Feature B'));
      expect(combined, contains('## v1.2.0'));
      expect(combined, contains('Fix A'));
      expect(combined, isNot(contains('Beta')));
      expect(combined, isNot(contains('Draft')));
      expect(combined, isNot(contains('Old')));
    });

    test('keeps single-version release body unprefixed', () {
      final single = [
        {'tag_name': 'v1.2.0', 'body': '### Fixed\n- Only fix'},
      ];
      expect(
        UpdateService.combineReleaseNotes(single),
        '### Fixed\n- Only fix',
      );
    });
  });
}
