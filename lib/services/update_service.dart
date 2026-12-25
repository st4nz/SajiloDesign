import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A newer release published on GitHub.
class AppUpdate {
  const AppUpdate({
    required this.version,
    required this.notes,
    required this.apkUrl,
    required this.apkName,
    required this.apkSize,
  });

  final String version;
  final String notes;
  final String apkUrl;
  final String apkName;
  final int apkSize;
}

/// Checks this repo's GitHub Releases for a newer APK, downloads it to the
/// cache directory and hands it to Android's package installer.
///
/// This is the only network feature in the app: it talks to the GitHub API
/// of this repository and nothing else.
class UpdateService {
  UpdateService._();

  static const _repo = 'st4nz/SajiloDesign';
  static const _channel = MethodChannel('com.sajilodesign.app/updater');
  static const _lastCheckKey = 'update_last_check';
  static const _snoozeKey = 'update_snooze_until';
  static const checkInterval = Duration(hours: 1);

  static bool _checking = false;

  /// Returns the newer release, or null when up to date, offline, throttled
  /// or not running on Android.
  static Future<AppUpdate?> check({bool force = false}) async {
    // dart:io's Platform throws on web, so bail out before touching it.
    if (_checking || kIsWeb || !Platform.isAndroid) return null;
    _checking = true;
    try {
      if (!force && await isSnoozed()) return null;
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_lastCheckKey) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (!force && now - last < checkInterval.inMilliseconds) return null;

      final info = await PackageInfo.fromPlatform();
      final response = await http
          .get(
            Uri.parse('https://api.github.com/repos/$_repo/releases?per_page=20'),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'SajiloDesign',
            },
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;
      await prefs.setInt(_lastCheckKey, now);

      final decoded = jsonDecode(response.body);
      if (decoded is! List) return null;
      final releases = decoded.whereType<Map<String, dynamic>>().toList();
      final missed = newerReleases(releases, info.version);
      if (missed.isEmpty) return null;

      final latest = missed.first;
      final version = _versionOf(latest);
      final abi = await _channel.invokeMethod<String>('abi') ?? 'arm64-v8a';
      final asset = pickAsset(latest, abi);
      if (asset == null) return null;
      return AppUpdate(
        version: version,
        notes: combineReleaseNotes(missed),
        apkUrl: asset['browser_download_url'] as String,
        apkName: asset['name'] as String? ?? 'update.apk',
        apkSize: (asset['size'] as num?)?.toInt() ?? 0,
      );
    } catch (_) {
      // Offline, rate-limited, running in tests: updates are best effort.
      return null;
    } finally {
      _checking = false;
    }
  }

  /// Streams the APK into the cache directory, reporting 0..1 progress.
  static Future<File> download(
    AppUpdate update, {
    void Function(double)? onProgress,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${update.apkName}');
    if (await file.exists()) await file.delete();

    final client = http.Client();
    try {
      final response = await client.send(
        http.Request('GET', Uri.parse(update.apkUrl)),
      );
      if (response.statusCode != 200) {
        throw HttpException('Download failed (${response.statusCode})');
      }
      final total = response.contentLength ?? update.apkSize;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk in response.stream) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress?.call(received / total);
        }
      } finally {
        await sink.close();
      }
      if (update.apkSize > 0 && await file.length() != update.apkSize) {
        throw const HttpException('Download incomplete, try again');
      }
      onProgress?.call(1);
      return file;
    } catch (_) {
      // Remove any corrupt or partial APK so failed downloads don't linger.
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }
      rethrow;
    } finally {
      client.close();
    }
  }

  /// Opens Android's package installer. Returns 'opened', or 'permission'
  /// when the user first has to allow installing unknown apps.
  static Future<String> install(File apk) async {
    final result =
        await _channel.invokeMethod<String>('install', {'path': apk.path}) ??
        'unknown';
    return result;
  }

  /// True while the user has asked to be reminded later.
  static Future<bool> isSnoozed() async {
    final prefs = await SharedPreferences.getInstance();
    final until = prefs.getInt(_snoozeKey) ?? 0;
    return DateTime.now().millisecondsSinceEpoch < until;
  }

  /// Suppresses update reminders for [duration] ("Later" in the popup).
  static Future<void> snooze(Duration duration) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
      _snoozeKey,
      DateTime.now().add(duration).millisecondsSinceEpoch,
    );
  }

  /// True when [candidate] (e.g. 0.2.0) is a newer release than [current].
  static bool isNewerVersion(String candidate, String current) =>
      compareVersions(candidate, current) > 0;

  /// Compares two semantic-ish version strings numerically.
  static int compareVersions(String a, String b) {
    final leftParts = _versionParts(a);
    final rightParts = _versionParts(b);
    for (var i = 0; i < leftParts.length || i < rightParts.length; i++) {
      final left = i < leftParts.length ? leftParts[i] : 0;
      final right = i < rightParts.length ? rightParts[i] : 0;
      if (left != right) return left.compareTo(right);
    }
    return 0;
  }

  static String _versionOf(Map<String, dynamic> release) {
    final tag = (release['tag_name'] as String? ?? '').trim();
    return tag.startsWith('v') ? tag.substring(1) : tag;
  }

  /// Filters published releases newer than [currentVersion], sorted newest first.
  static List<Map<String, dynamic>> newerReleases(
    List<Map<String, dynamic>> releases,
    String currentVersion,
  ) {
    final newer = releases.where((r) {
      if (r['draft'] == true || r['prerelease'] == true) return false;
      final v = _versionOf(r);
      return v.isNotEmpty && isNewerVersion(v, currentVersion);
    }).toList();
    newer.sort((a, b) => compareVersions(_versionOf(b), _versionOf(a)));
    return newer;
  }

  /// Combines release notes across skipped versions. Single-version updates
  /// keep their original body; multi-version jumps prefix each with `## vX.Y.Z`.
  static String combineReleaseNotes(List<Map<String, dynamic>> releases) {
    if (releases.isEmpty) return '';
    if (releases.length == 1) {
      return (releases.first['body'] as String? ?? '').trim();
    }
    final buf = StringBuffer();
    for (final r in releases) {
      final body = (r['body'] as String? ?? '').trim();
      if (body.isEmpty) continue;
      if (buf.isNotEmpty) buf.writeln('\n');
      buf.writeln('## v${_versionOf(r)}');
      buf.writeln(body);
    }
    return buf.toString().trim();
  }

  static List<int> _versionParts(String version) {
    final core = version.split('+').first.split('-').first.trim();
    return core
        .split('.')
        .map((part) => int.tryParse(part.replaceAll(RegExp(r'\D'), '')) ?? 0)
        .toList();
  }

  /// Picks the APK asset matching the device ABI, falling back to any APK.
  static Map<String, dynamic>? pickAsset(
    Map<String, dynamic> release,
    String abi,
  ) {
    final assets = (release['assets'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .where(
          (asset) =>
              (asset['name'] as String? ?? '').toLowerCase().endsWith('.apk'),
        )
        .toList();
    if (assets.isEmpty) return null;
    for (final asset in assets) {
      final name = (asset['name'] as String? ?? '').toLowerCase();
      if (abi.isNotEmpty && name.contains(abi.toLowerCase())) return asset;
    }
    return assets.first;
  }
}
