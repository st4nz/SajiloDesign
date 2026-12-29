import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../data/catalog.dart';

/// Immutable snapshot of local user interactions used by [TemplateSuggestions].
class TemplateInteractions {
  const TemplateInteractions({
    this.templateUses = const {},
    this.templateLastUsedMs = const {},
    this.categoryUses = const {},
    this.categoryLastUsedMs = const {},
  });

  static const TemplateInteractions empty = TemplateInteractions();

  final Map<String, int> templateUses;
  final Map<String, int> templateLastUsedMs;
  final Map<String, int> categoryUses;
  final Map<String, int> categoryLastUsedMs;

  int usesFor(String templateKey) => templateUses[templateKey] ?? 0;

  DateTime? lastUsedFor(String templateKey) {
    final ms = templateLastUsedMs[templateKey];
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  int categoryUsesFor(String category) => categoryUses[category] ?? 0;

  DateTime? categoryLastUsedFor(String category) {
    final ms = categoryLastUsedMs[category];
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  Map<String, dynamic> toJson() => {
    'templateUses': templateUses,
    'templateLastUsedMs': templateLastUsedMs,
    'categoryUses': categoryUses,
    'categoryLastUsedMs': categoryLastUsedMs,
  };

  factory TemplateInteractions.fromJson(Map<String, dynamic> json) {
    Map<String, int> intMap(Object? raw) {
      if (raw is! Map) return const {};
      return {
        for (final entry in raw.entries)
          if (entry.key is String && entry.value is num)
            entry.key as String: (entry.value as num).toInt(),
      };
    }

    return TemplateInteractions(
      templateUses: intMap(json['templateUses']),
      templateLastUsedMs: intMap(json['templateLastUsedMs']),
      categoryUses: intMap(json['categoryUses']),
      categoryLastUsedMs: intMap(json['categoryLastUsedMs']),
    );
  }
}

/// On-device interaction tracker stored in `shared_preferences` (no telemetry,
/// no backend). Tracks which templates and categories the user actually opens
/// so Home suggestions improve over time.
class TemplateInteractionStore {
  static const String _prefsKey = 'template_interactions_v1';
  static const int _maxEntries = 100;

  static Future<TemplateInteractions> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw == null || raw.isEmpty) return TemplateInteractions.empty;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return TemplateInteractions.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupt cache.
    }
    return TemplateInteractions.empty;
  }

  static Future<TemplateInteractions> recordUse(
    TemplateItem template, {
    DateTime? now,
  }) async {
    final current = await load();
    final ms = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final tUses = Map<String, int>.from(current.templateUses);
    final tLast = Map<String, int>.from(current.templateLastUsedMs);
    final cUses = Map<String, int>.from(current.categoryUses);
    final cLast = Map<String, int>.from(current.categoryLastUsedMs);

    tUses[template.key] = (tUses[template.key] ?? 0) + 1;
    tLast[template.key] = ms;
    cUses[template.category] = (cUses[template.category] ?? 0) + 1;
    cLast[template.category] = ms;

    _trimOldest(tUses, tLast);
    _trimOldest(cUses, cLast);

    final next = TemplateInteractions(
      templateUses: tUses,
      templateLastUsedMs: tLast,
      categoryUses: cUses,
      categoryLastUsedMs: cLast,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(next.toJson()));
    return next;
  }

  static void _trimOldest(Map<String, int> uses, Map<String, int> lastMs) {
    if (lastMs.length <= _maxEntries) return;
    final sorted = lastMs.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final removeCount = lastMs.length - _maxEntries;
    for (var i = 0; i < removeCount; i++) {
      final key = sorted[i].key;
      uses.remove(key);
      lastMs.remove(key);
    }
  }
}
