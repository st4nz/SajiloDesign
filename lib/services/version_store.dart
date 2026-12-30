import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/draft.dart';
import 'json_file_store.dart';
import 'serial_queue.dart';

/// One stored snapshot of a draft, with when it was captured.
class DraftVersion {
  const DraftVersion({required this.savedAt, required this.draft});

  final DateTime savedAt;
  final Draft draft;
}

/// Keeps the last few saves of each draft so an edit can be rolled back from
/// the editor's version history.
///
/// One JSON file per draft in the app's documents directory, so recording a
/// design never re-encodes every other draft's history. Older
/// shared_preferences layouts migrate on first use.
class VersionStore {
  static const _legacyKey = 'draft_versions_v1';
  static const _legacyPrefix = 'draft_versions_v2:';
  static const _maxPerDraft = 8;
  static final _files = JsonFileStore('versions');
  static final _queue = SerialQueue();
  static bool _migrated = false;

  /// Imports version lists left in shared_preferences and removes them once
  /// written. Unreadable values are kept, never deleted.
  static Future<void> _migrateLegacy() async {
    final isRealStore =
        JsonFileStore.directoryOverride == null &&
        JsonFileStore.memoryOverride == null;
    if (isRealStore && _migrated) return;
    final prefs = await SharedPreferences.getInstance();
    final legacyKeys = prefs
        .getKeys()
        .where((k) => k == _legacyKey || k.startsWith(_legacyPrefix))
        .toList();
    if (legacyKeys.isEmpty) {
      if (isRealStore) _migrated = true;
      return;
    }
    final existingIds = {
      for (final json in (await _files.readAll()).values)
        if (json['draftId'] is String) json['draftId'] as String,
    };
    for (final key in legacyKeys) {
      final raw = prefs.getString(key);
      if (raw == null) {
        await prefs.remove(key);
        continue;
      }
      try {
        final decoded = jsonDecode(raw);
        final entries = <String, dynamic>{};
        if (key == _legacyKey) {
          if (decoded is Map<String, dynamic>) entries.addAll(decoded);
        } else {
          entries[key.substring(_legacyPrefix.length)] = decoded;
        }
        for (final entry in entries.entries) {
          if (entry.value is! List || existingIds.contains(entry.key)) continue;
          await _files.write(entry.key, {
            'draftId': entry.key,
            'versions': entry.value,
          });
          existingIds.add(entry.key);
        }
        await prefs.remove(key);
      } catch (_) {
        // Keep an unreadable legacy value instead of deleting it.
      }
    }
    if (isRealStore) _migrated = true;
  }

  static Future<List<Map<String, dynamic>>> _read(String draftId) async {
    await _migrateLegacy();
    final list = (await _files.read(draftId))?['versions'];
    if (list is! List) return <Map<String, dynamic>>[];
    return [
      for (final entry in list)
        if (entry is Map) Map<String, dynamic>.from(entry),
    ];
  }

  static Future<void> _write(
    String draftId,
    List<Map<String, dynamic>> versions,
  ) async {
    if (versions.isEmpty) {
      await _files.remove(draftId);
    } else {
      await _files.write(draftId, {
        'draftId': draftId,
        'versions': versions,
      });
    }
  }

  static bool _sameDesign(Map<String, dynamic> a, Map<String, dynamic> b) {
    return a['width'] == b['width'] &&
        a['height'] == b['height'] &&
        jsonEncode(a['elements']) == jsonEncode(b['elements']) &&
        jsonEncode(a['extraPages']) == jsonEncode(b['extraPages']) &&
        a['backgroundColor'] == b['backgroundColor'] &&
        a['backgroundGradientEnd'] == b['backgroundGradientEnd'] &&
        a['backgroundImagePath'] == b['backgroundImagePath'];
  }

  /// Records [draft] unless it matches the newest stored version.
  static Future<void> record(
    Draft draft, {
    Map<String, dynamic>? encodedJson,
  }) => _queue.run(() async {
    final list = await _read(draft.id);
    final json = encodedJson ?? draft.toJson();
    final rawLast = list.isEmpty ? null : list.last['draft'];
    final last = rawLast is Map ? Map<String, dynamic>.from(rawLast) : null;
    if (last != null && _sameDesign(last, json)) return;
    list.add({'at': DateTime.now().toIso8601String(), 'draft': json});
    while (list.length > _maxPerDraft) {
      list.removeAt(0);
    }
    await _write(draft.id, list);
  });

  /// Oldest first. Malformed snapshots are skipped instead of breaking history.
  static Future<List<DraftVersion>> load(String draftId) => _queue.run(() async {
    final out = <DraftVersion>[];
    for (final entry in await _read(draftId)) {
      final rawDraft = entry['draft'];
      if (rawDraft is! Map) continue;
      try {
        out.add(
          DraftVersion(
            savedAt:
                DateTime.tryParse(entry['at'] as String? ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
            draft: Draft.fromJson(Map<String, dynamic>.from(rawDraft)),
          ),
        );
      } catch (_) {
        // Skip one unreadable snapshot instead of dropping the rest.
      }
    }
    return out;
  });

  static Future<void> clear(String draftId) => _queue.run(() async {
    await _migrateLegacy();
    await _files.remove(draftId);
  });
}
