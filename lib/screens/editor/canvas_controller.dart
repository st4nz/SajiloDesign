import '../../models/draft.dart';

/// Immutable undo/redo snapshot of all canvas pages plus the active page index.
class EditorSnapshot {
  const EditorSnapshot(this.pages, this.pageIndex);

  final List<CanvasPage> pages;
  final int pageIndex;
}

/// Pure, widget-free undo/redo stack for the canvas editor.
/// Keeps snapshots capped at [maxDepth] and supports rolling back canceled
/// live-preview sessions (such as canceling `ColorPickerSheet`).
class CanvasHistoryController {
  CanvasHistoryController({this.maxDepth = 50});

  final int maxDepth;
  final List<EditorSnapshot> _undo = [];
  final List<EditorSnapshot> _redo = [];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  bool get isEmpty => _undo.isEmpty && _redo.isEmpty;
  int get undoDepth => _undo.length;

  /// Records [snapshot] onto the undo stack and clears redo history.
  void push(EditorSnapshot snapshot) {
    _undo.add(snapshot);
    if (_undo.length > maxDepth) _undo.removeAt(0);
    _redo.clear();
  }

  /// Drops the most recent undo entry (used for no-op gestures).
  void discardLast() {
    if (_undo.isNotEmpty) _undo.removeLast();
  }

  /// Rolls undo history back to [depth] and clears redo history.
  void rollbackTo(int depth) {
    while (_undo.length > depth) {
      _undo.removeLast();
    }
    _redo.clear();
  }

  /// Moves [current] to redo and returns the snapshot to restore, or null if
  /// undo history is empty.
  EditorSnapshot? undo(EditorSnapshot current) {
    if (_undo.isEmpty) return null;
    _redo.add(current);
    return _undo.removeLast();
  }

  /// Moves [current] to undo and returns the snapshot to restore, or null if
  /// redo history is empty.
  EditorSnapshot? redo(EditorSnapshot current) {
    if (_redo.isEmpty) return null;
    _undo.add(current);
    return _redo.removeLast();
  }
}
