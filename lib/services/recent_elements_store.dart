import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

enum RecentElementKind { shape, grid, emoji, text, photo }

class RecentElementEntry {
  const RecentElementEntry({
    required this.kind,
    required this.value,
    required this.label,
  });

  final RecentElementKind kind;
  final String value;
  final String label;

  String get key => '${kind.name}:$value';

  Map<String, dynamic> toJson() => {
    'kind': kind.name,
    'value': value,
    'label': label,
  };

  factory RecentElementEntry.fromJson(Map<String, dynamic> json) {
    final kindName = json['kind'] as String? ?? 'shape';
    return RecentElementEntry(
      kind: RecentElementKind.values.firstWhere(
        (k) => k.name == kindName,
        orElse: () => RecentElementKind.shape,
      ),
      value: json['value'] as String? ?? '',
      label: json['label'] as String? ?? '',
    );
  }
}

/// Persists recently used shapes, grids, text, emojis, and photos locally via
/// `shared_preferences`.
class RecentElementsStore {
  static const _storageKey = 'recent_elements_v1';
  static const maxItems = 12;
  static Future<void>? _inFlight;

  /// Serializes read-modify-write so rapid picks never overwrite each other.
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

  static Future<List<RecentElementEntry>> _loadUnlocked() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null || raw.isEmpty) return const <RecentElementEntry>[];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const <RecentElementEntry>[];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(RecentElementEntry.fromJson)
          .where((e) => e.value.isNotEmpty)
          .toList();
    } catch (_) {
      return const <RecentElementEntry>[];
    }
  }

  static Future<List<RecentElementEntry>> load() =>
      _enqueue(_loadUnlocked);

  static Future<List<RecentElementEntry>> record(
    RecentElementEntry entry,
  ) => _enqueue(() async {
    final current = await _loadUnlocked();
    final updated = <RecentElementEntry>[
      entry,
      ...current.where((item) => item.key != entry.key),
    ];
    final trimmed = updated.take(maxItems).toList();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _storageKey,
        jsonEncode(trimmed.map((e) => e.toJson()).toList()),
      );
    } catch (_) {
      // Best-effort persistence outside real device storage.
    }
    return trimmed;
  });
}
