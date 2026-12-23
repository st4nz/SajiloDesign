import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/draft.dart';
import 'serial_queue.dart';

/// Local-only draft persistence (no backend, no account).
///
/// Each draft is stored under its own key, so saving one design never
/// re-encodes the whole library. Drafts saved by older versions (one JSON list
/// under [_legacyKey]) are migrated on first access.
class DraftStore {
  static const _legacyKey = 'drafts_v1';
  static const _prefix = 'draft_v2:';
  static final _queue = SerialQueue();

  static String _keyOf(String id) => '$_prefix$id';

  /// Moves the old single-blob store into per-draft keys. A blob that cannot
  /// be parsed throws, so nothing is deleted before it is safely rewritten.
  static Future<void> _migrateLegacy(SharedPreferences prefs) async {
    final raw = prefs.getString(_legacyKey);
    if (raw == null) return;
    final decoded = raw.isEmpty ? const <dynamic>[] : jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored drafts are not a list.');
    }
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final draft = Draft.fromJson(entry);
        if (draft.id.isEmpty) continue;
        await prefs.setString(_keyOf(draft.id), jsonEncode(draft.toJson()));
      } catch (_) {
        // Skip one broken draft instead of dropping the rest.
      }
    }
    await prefs.remove(_legacyKey);
  }

  /// Reads the stored drafts. Throws when the store itself cannot be read or
  /// parsed, so write paths never mistake "unreadable" for "empty" and wipe
  /// every other draft. A single malformed entry is skipped instead.
  static Future<List<Draft>> _loadUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacy(prefs);
    final drafts = <Draft>[];
    for (final key in prefs.getKeys()) {
      if (!key.startsWith(_prefix)) continue;
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) continue;
      try {
        final draft = Draft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
        if (draft.id.isNotEmpty) drafts.add(draft);
      } catch (_) {
        // Skip one broken draft instead of dropping the rest.
      }
    }
    drafts.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return drafts;
  }

  /// Drafts for display; an unreadable store shows as empty instead of throwing.
  static Future<List<Draft>> load() => _queue.run(() async {
    try {
      return await _loadUnlocked();
    } catch (_) {
      return const <Draft>[];
    }
  });

  /// Removes one draft by id without touching the others.
  static Future<void> remove(String id) => _queue.run(() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacy(prefs);
    await prefs.remove(_keyOf(id));
  });

  /// Inserts or replaces [draft], writing only its own key.
  static Future<void> upsert(Draft draft) => _queue.run(() async {
    final prefs = await SharedPreferences.getInstance();
    await _migrateLegacy(prefs);
    await prefs.setString(_keyOf(draft.id), jsonEncode(draft.toJson()));
  });
}
