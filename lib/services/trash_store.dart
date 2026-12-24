import '../models/draft.dart';
import 'json_file_store.dart';
import 'serial_queue.dart';

/// Local-only store for deleted drafts (one JSON file per item under `trash/`),
/// allowing users to restore or permanently remove them from More → Trash.
class TrashStore {
  static final _files = JsonFileStore('trash');
  static final _queue = SerialQueue();

  static Future<List<Draft>> load() => _queue.run(() async {
    try {
      final items = <Draft>[];
      for (final json in (await _files.readAll()).values) {
        try {
          final draft = Draft.fromJson(json);
          if (draft.id.isNotEmpty) items.add(draft);
        } catch (_) {
          // Skip one unreadable item instead of dropping the rest.
        }
      }
      items.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return items;
    } catch (_) {
      return const <Draft>[];
    }
  });

  static Future<void> upsert(Draft draft) =>
      _queue.run(() => _files.write(draft.id, draft.toJson()));

  static Future<void> remove(String id) => _queue.run(() => _files.remove(id));

  static Future<void> clear() => _queue.run(() async {
    for (final id in (await _files.readAll()).keys) {
      await _files.remove(id);
    }
  });
}
