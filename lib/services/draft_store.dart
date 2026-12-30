import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/draft.dart';
import 'json_file_store.dart';
import 'serial_queue.dart';

/// Local-only draft persistence (no backend, no account): one JSON file per
/// draft in the app's documents directory, written through a serial queue.
///
/// Drafts saved by older versions live in shared_preferences (one list under
/// [_legacyKey], or one key per draft under [_legacyPrefix]) and are migrated
/// on first access.
class DraftStore {
  static const _legacyKey = 'drafts_v1';
  static const _legacyPrefix = 'draft_v2:';
  static final _files = JsonFileStore('drafts');
  static final _queue = SerialQueue();
  static bool _migrated = false;

  /// Moves old shared_preferences drafts into files, then removes them. A
  /// corrupt legacy blob throws so nothing is deleted before it is safely
  /// migrated; a single broken draft is skipped instead.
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
        if (json['id'] is String) json['id'] as String,
    };
    for (final key in legacyKeys) {
      final raw = prefs.getString(key);
      if (raw == null) {
        await prefs.remove(key);
        continue;
      }
      final List<dynamic> entries;
      if (key == _legacyKey) {
        final decoded = raw.isEmpty ? const <dynamic>[] : jsonDecode(raw);
        if (decoded is! List) {
          throw const FormatException('Stored drafts are not a list.');
        }
        entries = decoded;
      } else {
        try {
          entries = [jsonDecode(raw)];
        } catch (_) {
          // Keep an unreadable entry instead of deleting it.
          continue;
        }
      }
      for (final entry in entries) {
        if (entry is! Map<String, dynamic>) continue;
        try {
          final draft = Draft.fromJson(entry);
          if (draft.id.isEmpty || existingIds.contains(draft.id)) continue;
          await _files.write(draft.id, draft.toJson());
          existingIds.add(draft.id);
        } catch (_) {
          // Skip one broken draft instead of dropping the rest.
        }
      }
      await prefs.remove(key);
    }
    if (isRealStore) _migrated = true;
  }

  /// Reads the stored drafts. Throws when the store itself cannot be read or
  /// parsed, so write paths never mistake "unreadable" for "empty" and wipe
  /// every other draft. A single malformed entry is skipped instead.
  static Future<List<Draft>> _loadUnlocked() async {
    await _migrateLegacy();
    final drafts = <Draft>[];
    for (final json in (await _files.readAll()).values) {
      try {
        final draft = Draft.fromJson(json);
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
    await _migrateLegacy();
    await _files.remove(id);
  });

  /// Inserts or replaces [draft], writing only its own file.
  static Future<void> upsert(
    Draft draft, {
    Map<String, dynamic>? encodedJson,
  }) => _queue.run(() async {
    await _migrateLegacy();
    await _files.write(draft.id, encodedJson ?? draft.toJson());
  });
}
