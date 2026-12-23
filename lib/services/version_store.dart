import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/draft.dart';

/// One stored snapshot of a draft, with when it was captured.
class DraftVersion {
  const DraftVersion({required this.savedAt, required this.draft});

  final DateTime savedAt;
  final Draft draft;
}

/// Keeps the last few saves of each draft so an edit can be rolled back from
/// the editor's version history.
///
/// shortcut: versions live in shared_preferences with the drafts; move to a
/// file store if designs grow large.
class VersionStore {
  static const _key = 'draft_versions_v1';
  static const _maxPerDraft = 8;
  static Future<void>? _inFlight;

  /// Serializes read-modify-write so a queued [record] can never overwrite a
  /// [clear] or another snapshot.
  static Future<T> _enqueue<T>(Future<T> Function() action) async {
    final prev = _inFlight;
    final completer = Completer<void>();
    _inFlight = completer.future;
    try {
      if (prev != null) await prev;
      return await action();
    } finally {
      completer.complete();
      if (identical(_inFlight, completer.future)) _inFlight = null;
    }
  }

  static Future<Map<String, dynamic>> _read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return <String, dynamic>{};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<void> _write(Map<String, dynamic> all) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(all));
  }

  static bool _sameDesign(Map<String, dynamic> a, Map<String, dynamic> b) {
    return jsonEncode(a['elements']) == jsonEncode(b['elements']) &&
        a['backgroundColor'] == b['backgroundColor'] &&
        a['backgroundGradientEnd'] == b['backgroundGradientEnd'] &&
        a['backgroundImagePath'] == b['backgroundImagePath'];
  }

  /// Records [draft] unless it matches the newest stored version.
  static Future<void> record(Draft draft) => _enqueue(() async {
    final all = await _read();
    final list = [
      for (final entry in (all[draft.id] as List? ?? const []))
        Map<String, dynamic>.from(entry as Map),
    ];
    final json = draft.toJson();
    final last = list.isEmpty
        ? null
        : list.last['draft'] as Map<String, dynamic>;
    if (last != null && _sameDesign(last, json)) return;
    list.add({'at': DateTime.now().toIso8601String(), 'draft': json});
    while (list.length > _maxPerDraft) {
      list.removeAt(0);
    }
    all[draft.id] = list;
    await _write(all);
  });

  /// Oldest first.
  static Future<List<DraftVersion>> load(String draftId) =>
      _enqueue(() async {
        final all = await _read();
        return [
          for (final entry in (all[draftId] as List? ?? const []))
            if (entry is Map && entry['draft'] is Map)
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

  static Future<void> clear(String draftId) => _enqueue(() async {
    final all = await _read();
    if (all.remove(draftId) == null) return;
    await _write(all);
  });
}
