import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/editor_element.dart' show migrateTemplateImagePath;
import 'serial_queue.dart';

enum RecentElementKind { shape, grid, emoji, text, photo, mockup, frame, gradient }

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
      value: migrateTemplateImagePath(json['value'] as String? ?? '') ?? '',
      label: json['label'] as String? ?? '',
    );
  }
}

/// Persists recently used shapes, grids, text, emojis, and photos locally via
/// `shared_preferences`.
class RecentElementsStore {
  static const _storageKey = 'recent_elements_v1';
  static const maxItems = 12;
  static final _queue = SerialQueue();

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
      _queue.run(_loadUnlocked);

  static Future<List<RecentElementEntry>> record(
    RecentElementEntry entry,
  ) => _queue.run(() async {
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
