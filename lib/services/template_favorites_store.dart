import 'package:shared_preferences/shared_preferences.dart';

/// Local-only persistence for saved/favorite template keys (`category::name`).
class TemplateFavoritesStore {
  static const _prefsKey = 'favorite_templates_v1';

  static Future<Set<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_prefsKey);
    if (raw == null || raw.isEmpty) return <String>{};
    return raw.toSet();
  }

  static Future<void> save(Set<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_prefsKey, keys.toList()..sort());
  }

  static Future<Set<String>> toggle(Set<String> current, String key) async {
    final next = <String>{...current};
    if (!next.remove(key)) {
      next.add(key);
    }
    await save(next);
    return next;
  }
}
