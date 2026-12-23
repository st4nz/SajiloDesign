import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/draft.dart';

/// Local-only draft persistence (no backend, no account).
class DraftStore {
  static const _key = 'drafts_v1';
  static Future<void>? _inFlight;

  static Future<T> _enqueue<T>(Future<T> Function() action) async {
    final prev = _inFlight;
    final completer = Completer<void>();
    _inFlight = completer.future;
    try {
      if (prev != null) {
        await prev;
      }
      return await action();
    } finally {
      completer.complete();
      if (identical(_inFlight, completer.future)) {
        _inFlight = null;
      }
    }
  }

  /// Reads the stored drafts. Throws when the store itself cannot be read or
  /// parsed, so write paths never mistake "unreadable" for "empty" and wipe
  /// every other draft. A single malformed entry is skipped instead.
  static Future<List<Draft>> _loadUnlocked() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored drafts are not a list.');
    }
    final drafts = <Draft>[];
    for (final entry in decoded) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final draft = Draft.fromJson(entry);
        if (draft.id.isNotEmpty) drafts.add(draft);
      } catch (_) {
        // Skip one broken draft instead of dropping the rest.
      }
    }
    drafts.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return drafts;
  }

  static Future<void> _saveUnlocked(List<Draft> drafts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(drafts.map((draft) => draft.toJson()).toList()),
    );
  }

  /// Drafts for display; an unreadable store shows as empty instead of throwing.
  static Future<List<Draft>> load() => _enqueue(() async {
    try {
      return await _loadUnlocked();
    } catch (_) {
      return const <Draft>[];
    }
  });

  static Future<void> save(List<Draft> drafts) =>
      _enqueue(() => _saveUnlocked(drafts));

  /// Removes one draft by id without touching the others, so a stale
  /// in-memory list can never overwrite newer writes.
  static Future<void> remove(String id) => _enqueue(() async {
    final all = await _loadUnlocked();
    final before = all.length;
    all.removeWhere((d) => d.id == id);
    if (all.length == before) return;
    await _saveUnlocked(all);
  });

  /// Atomically inserts or replaces [draft] on the serialized queue.
  static Future<void> upsert(Draft draft) => _enqueue(() async {
    final all = await _loadUnlocked();
    final idx = all.indexWhere((d) => d.id == draft.id);
    if (idx >= 0) {
      all[idx] = draft;
    } else {
      all.insert(0, draft);
    }
    await _saveUnlocked(all);
  });
}
