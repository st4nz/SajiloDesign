import '../models/draft.dart';
import 'json_file_store.dart';
import 'serial_queue.dart';

/// Local-only storage for reusable user-created templates (`user_templates/`).
///
/// Each saved template keeps full [Draft] fidelity (multi-page drafts,
/// backgrounds, gradients, photos, shapes, mockups, frames, charts). Using a
/// template always clones it into a fresh [Draft] so the original stays intact.
class UserTemplatesStore {
  static final JsonFileStore _store = JsonFileStore('user_templates');
  static final SerialQueue _queue = SerialQueue();

  static Future<List<Draft>> loadAll() => _queue.run(() async {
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
  });

  /// Creates an independent reusable template snapshot from [source].
  static Future<Draft> saveFromDraft(
    Draft source, {
    String? title,
    String? id,
    DateTime? now,
  }) => _queue.run(() async {
    final stamp = now ?? DateTime.now();
    final resolvedTitle = (title ?? source.title).trim().isEmpty
        ? Draft.untitledTitle
        : (title ?? source.title).trim();
    final template = source.duplicate(
      id: id ?? 'ut_${stamp.microsecondsSinceEpoch}',
      title: resolvedTitle,
      now: stamp,
    );
    await _store.write(template.id, template.toJson());
    return template;
  });

  static Future<void> upsert(Draft template) =>
      _queue.run(() => _store.write(template.id, template.toJson()));

  static Future<void> delete(String id) => _queue.run(() => _store.remove(id));

  /// Returns a fresh editable draft copy from a saved [template] without
  /// modifying the stored template itself.
  static Draft instantiateDraft(Draft template, {String? id, DateTime? now}) =>
      template.duplicate(id: id, now: now);
}
