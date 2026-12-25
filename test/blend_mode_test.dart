import 'package:design_maker/models/editor_element.dart';
import 'package:design_maker/widgets/element_style_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('blendMode round-trips through JSON and defaults to normal', () {
    final base = EditorElement(id: 'b1', type: ElementType.shape);
    expect(base.blendMode, 'normal');
    expect(base.toJson().containsKey('blendMode'), isFalse);

    base.blendMode = 'multiply';
    expect(base.copy().blendMode, 'multiply');
    expect(parseElementBlendMode('multiply'), BlendMode.multiply);
    expect(parseElementBlendMode('screen'), BlendMode.screen);
    expect(parseElementBlendMode('unknown'), BlendMode.srcOver);
  });

  test('applyElementBlendMode skips wrapper for normal mode', () {
    const child = SizedBox();
    expect(identical(applyElementBlendMode(child, 'normal'), child), isTrue);
    expect(identical(applyElementBlendMode(child, 'multiply'), child), isFalse);
  });
}
