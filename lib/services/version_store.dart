import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/draft.dart';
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
/// Each draft's versions live under their own key, so recording one design
/// never re-encodes every other draft's history.
///
/// shortcut: versions live in shared_preferences with the drafts; move to a
/// file store if designs grow large.
class VersionStore {
  static const _legacyKey = 'draft_versions_v1';
  static const _prefix = 'draft_versions_v2:';
  static const _maxPerDraft = 8;
  static final _queue = SerialQueue();

  static String _keyOf(String draftId) => '$_prefix$draftId';

  /// Moves the old single-map store into per-draft keys.
  static Future<void> _migrateLegacy(SharedPreferences prefs) async {
    final raw = prefs.getString(_legacyKey);
    if (raw == null) return;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      for (final entry in decoded.entries) {
        if (entry.value is! List) continue;
        await prefs.setString(_keyOf(entry.key), jsonEncode(entry.value));
      }
    }
    await prefs.remove(_legacyKey);
  }

  static Future<List<Map<String, dynamic>>> _read(String draftId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await _migrateLegacy(prefs);
      final raw = prefs.getString(_keyOf(draftId));
      if (raw == null) return <Map<String, dynamic>>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <Map<String, dynamic>>[];
      return [
        for (final entry in decoded)
          if (entry is Map) Map<String, dynamic>.from(entry),
      ];
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<void> _write(
    String draftId,
    List<Map<String, dynamic>> versions,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (versions.isEmpty) {
      await prefs.remove(_keyOf(draftId));
    } else {
      await prefs.setString(_keyOf(draftId), jsonEncode(versions));
    }
  }

  static bool _sameDesign(Map<String, dynamic> a, Map<String, dynamic> b) {
    return jsonEncode(a['elements']) == jsonEncode(b['elements']) &&
        a['backgroundColor'] == b['backgroundColor'] &&
        a['backgroundGradientEnd'] == b['backgroundGradientEnd'] &&
        a['backgroundImagePath'] == b['backgroundImagePath'];
  }

  /// Records [draft] unless it matches the newest stored version.
  static Future<void> record(Draft draft) => _queue.run(() async {
    final list = await _read(draft.id);
    final json = draft.toJson();
    final last = list.isEmpty ? null : list.last['draft'] as Map<String, dynamic>;
    if (last != null && _sameDesign(last, json)) return;
    list.add({'at': DateTime.now().toIso8601String(), 'draft': json});
    while (list.length > _maxPerDraft) {
      list.removeAt(0);
    }
    await _write(draft.id, list);
  });

  /// Oldest first.
  static Future<List<DraftVersion>> load(String draftId) => _queue.run(() async {
    return [
      for (final entry in await _read(draftId))
        if (entry['draft'] is Map)
          DraftVersion(
            savedAt:
                DateTime.tryParse(entry['at'] as String? ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
            draft: Draft.fromJson(
              Map<String, dynamic>.from(entry['draft'] as Map),
            ),
          ),
    ];
  });

  static Future<void> clear(String draftId) => _queue.run(() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacy(prefs);
    await prefs.remove(_keyOf(draftId));
  });
}
