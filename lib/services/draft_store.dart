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

  static Future<List<Draft>> _loadUnlocked() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      final drafts = decoded
          .whereType<Map<String, dynamic>>()
          .map(Draft.fromJson)
          .where((draft) => draft.id.isNotEmpty)
          .toList();
      drafts.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return drafts;
    } catch (_) {
      return [];
    }
  }

  static Future<void> _saveUnlocked(List<Draft> drafts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(drafts.map((draft) => draft.toJson()).toList()),
    );
  }

  static Future<List<Draft>> load() => _enqueue(_loadUnlocked);

  static Future<void> save(List<Draft> drafts) =>
      _enqueue(() => _saveUnlocked(drafts));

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
