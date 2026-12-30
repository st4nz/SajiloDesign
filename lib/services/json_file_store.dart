import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path_provider/path_provider.dart';

/// One JSON document per key, stored as files in a private app directory and
/// written atomically (temp file + rename), so a crash mid-write never
/// truncates saved data.
///
/// Used for user content (drafts, version history) that is too big to keep
/// rewriting inside shared_preferences.
class JsonFileStore {
  JsonFileStore(this.folderName);

  final String folderName;

  /// Test hook: overrides the base directory. Plain tests run real IO and use
  /// a temp directory.
  static Directory? directoryOverride;

  /// Test hook: keeps documents in memory, keyed `folder/key`. Widget tests run
  /// in a fake-async zone where real IO futures never complete.
  static Map<String, Map<String, dynamic>>? memoryOverride;

  /// Web has no documents directory, so documents live in memory there.
  static final Map<String, Map<String, dynamic>> _webMemory = {};
  static int _tmpSeq = 0;

  static Map<String, Map<String, dynamic>>? get _memory =>
      memoryOverride ?? (kIsWeb ? _webMemory : null);

  String get _memoryPrefix => '$folderName/';

  /// Keys become file names, so anything outside [A-Za-z0-9_-] is replaced.
  static String _safeKey(String key) =>
      key.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');

  Future<Directory> _dir() async {
    final base = directoryOverride ?? await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/$folderName');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Every parseable document, keyed by file name. A single broken file is
  /// skipped instead of dropping the rest.
  Future<Map<String, Map<String, dynamic>>> readAll() async {
    final memory = _memory;
    if (memory != null) {
      return {
        for (final entry in memory.entries)
          if (entry.key.startsWith(_memoryPrefix))
            entry.key.substring(_memoryPrefix.length): entry.value,
      };
    }
    final dir = await _dir();
    final files = <File>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        files.add(entity);
      }
    }
    final out = <String, Map<String, dynamic>>{};
    await Future.wait(
      files.map((entity) async {
        try {
          final decoded = jsonDecode(await entity.readAsString());
          if (decoded is Map<String, dynamic>) {
            final name = entity.uri.pathSegments.last;
            out[name.substring(0, name.length - 5)] = decoded;
          }
        } catch (_) {
          // Skip one broken document instead of dropping the rest.
        }
      }),
    );
    return out;
  }

  Future<Map<String, dynamic>?> read(String key) async {
    final memory = _memory;
    if (memory != null) return memory['$_memoryPrefix${_safeKey(key)}'];
    final dir = await _dir();
    final file = File('${dir.path}/${_safeKey(key)}.json');
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString());
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> write(String key, Map<String, dynamic> json) async {
    final memory = _memory;
    if (memory != null) {
      memory['$_memoryPrefix${_safeKey(key)}'] = json;
      return;
    }
    final dir = await _dir();
    final file = File('${dir.path}/${_safeKey(key)}.json');
    final tmp = File('${file.path}.${_tmpSeq++}.tmp');
    await tmp.writeAsString(jsonEncode(json), flush: true);
    await tmp.rename(file.path);
  }

  Future<void> remove(String key) async {
    final memory = _memory;
    if (memory != null) {
      memory.remove('$_memoryPrefix${_safeKey(key)}');
      return;
    }
    final dir = await _dir();
    final file = File('${dir.path}/${_safeKey(key)}.json');
    if (await file.exists()) await file.delete();
  }

  /// Deletes every `.json` document in this folder without reading or parsing.
  Future<void> removeAll() async {
    final memory = _memory;
    if (memory != null) {
      memory.removeWhere((k, _) => k.startsWith(_memoryPrefix));
      return;
    }
    final dir = await _dir();
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.json')) {
        await entity.delete();
      }
    }
  }
}
