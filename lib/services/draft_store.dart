import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/draft.dart';

/// Local-only draft persistence (no backend, no account).
class DraftStore {
  static const _key = 'drafts_v1';

  static Future<List<Draft>> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(Draft.fromJson)
          .where((draft) => draft.id.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> save(List<Draft> drafts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(drafts.map((draft) => draft.toJson()).toList()),
    );
  }
}
