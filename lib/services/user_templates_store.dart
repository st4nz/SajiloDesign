import '../models/draft.dart';
import 'json_file_store.dart';

/// Local-only storage for reusable user-created templates (`user_templates/`).
///
/// Each saved template keeps full [Draft] fidelity (multi-page drafts,
/// backgrounds, gradients, photos, shapes, mockups, frames, charts). Using a
/// template always clones it into a fresh [Draft] so the original stays intact.
class UserTemplatesStore {
  static final JsonFileStore _store = JsonFileStore('user_templates');

  static Future<List<Draft>> loadAll() async {
    final docs = await _store.readAll();
    final out = <Draft>[];
    for (final json in docs.values) {
      try {
        out.add(Draft.fromJson(json));
      } catch (_) {
        // Skip corrupt entries instead of dropping the rest.
      }
    }
    out.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return out;
  }

  /// Creates an independent reusable template snapshot from [source].
  static Future<Draft> saveFromDraft(
    Draft source, {
    String? title,
    String? id,
    DateTime? now,
  }) async {
    final stamp = now ?? DateTime.now();
    final template = Draft(
      id: id ?? 'ut_${stamp.microsecondsSinceEpoch}',
      title: (title ?? source.title).trim().isEmpty
          ? Draft.untitledTitle
          : (title ?? source.title).trim(),
      width: source.width,
      height: source.height,
      category: source.category,
      createdAt: stamp,
      updatedAt: stamp,
      backgroundColor: source.backgroundColor,
      backgroundGradientEnd: source.backgroundGradientEnd,
      backgroundImagePath: source.backgroundImagePath,
      elements: source.elements.map((e) => e.copy()).toList(),
      extraPages: source.extraPages.map((p) => p.copy()).toList(),
    );
    await _store.write(template.id, template.toJson());
    return template;
  }

  static Future<void> upsert(Draft template) =>
      _store.write(template.id, template.toJson());

  static Future<void> delete(String id) => _store.remove(id);

  /// Returns a fresh editable draft copy from a saved [template] without
  /// modifying the stored template itself.
  static Draft instantiateDraft(Draft template, {String? id, DateTime? now}) {
    final stamp = now ?? DateTime.now();
    return Draft(
      id: id ?? stamp.microsecondsSinceEpoch.toString(),
      title: template.title,
      width: template.width,
      height: template.height,
      category: template.category,
      createdAt: stamp,
      updatedAt: stamp,
      backgroundColor: template.backgroundColor,
      backgroundGradientEnd: template.backgroundGradientEnd,
      backgroundImagePath: template.backgroundImagePath,
      elements: template.elements.map((e) => e.copy()).toList(),
      extraPages: template.extraPages.map((p) => p.copy()).toList(),
    );
  }
}
