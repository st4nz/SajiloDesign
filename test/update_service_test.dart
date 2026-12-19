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

      await UpdateService.snooze(const Duration(hours: 24));

      expect(await UpdateService.isSnoozed(), isTrue);
    });

    test('an expired snooze no longer suppresses reminders', () async {
      await UpdateService.snooze(Duration.zero);

      expect(await UpdateService.isSnoozed(), isFalse);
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
}
