import 'package:shared_preferences/shared_preferences.dart';

/// Local-only store for the user's most recent search queries.
class RecentSearchesStore {
  static const _key = 'recent_searches_v1';
  static const maxItems = 5;

  static Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return List<String>.from(prefs.getStringList(_key) ?? const <String>[]);
  }

  static Future<List<String>> record(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.isEmpty) return load();
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_key) ?? const <String>[];
    final lower = query.toLowerCase();
    final next = <String>[
      query,
      ...existing.where((item) => item.trim().toLowerCase() != lower),
    ];
    final capped = next.take(maxItems).toList();
    await prefs.setStringList(_key, capped);
    return capped;
  }

  static Future<List<String>> remove(String query) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_key) ?? const <String>[];
    final lower = query.trim().toLowerCase();
    final next = existing
        .where((item) => item.trim().toLowerCase() != lower)
        .toList();
    await prefs.setStringList(_key, next);
    return next;
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
