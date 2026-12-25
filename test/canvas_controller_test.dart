import 'package:design_maker/models/draft.dart';
import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/screens/editor/canvas_controller.dart';
import 'package:flutter_test/flutter_test.dart';

EditorSnapshot _snap(int n) => EditorSnapshot([
  CanvasPage(
    elements: [EditorElement(id: 'e$n', type: ElementType.text, text: '$n')],
  ),
], 0);

void main() {
  test('push, undo, redo, and clear redo on new branch', () {
    final history = CanvasHistoryController(maxDepth: 50);
    expect(history.isEmpty, isTrue);

    history.push(_snap(1));
    history.push(_snap(2));
    expect(history.canUndo, isTrue);
    expect(history.canRedo, isFalse);

    final undone = history.undo(_snap(3));
    expect(undone?.pages.single.elements.single.id, 'e2');
    expect(history.canRedo, isTrue);

    final redone = history.redo(_snap(2));
    expect(redone?.pages.single.elements.single.id, 'e3');

    history.undo(_snap(3));
    history.push(_snap(4));
    expect(history.canRedo, isFalse);
  });

  test('caps undo stack at maxDepth and supports rollbackTo', () {
    final history = CanvasHistoryController(maxDepth: 3);
    history.push(_snap(1));
    history.push(_snap(2));
    history.push(_snap(3));
    history.push(_snap(4));
    expect(history.undoDepth, 3);

    history.rollbackTo(1);
    expect(history.undoDepth, 1);
    expect(history.canRedo, isFalse);
    expect(history.undo(_snap(9))?.pages.single.elements.single.id, 'e2');
  });
}
