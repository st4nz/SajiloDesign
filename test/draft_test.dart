import 'package:design_maker/models/draft.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Draft JSON round-trips', () {
    final draft = Draft(
      id: '42',
      title: 'Bakery Sale Post',
      width: 1080,
      height: 1080,
      createdAt: DateTime(2026, 12, 19, 10, 30),
    );

    final restored = Draft.fromJson(draft.toJson());

    expect(restored.id, '42');
    expect(restored.title, 'Bakery Sale Post');
    expect(restored.width, 1080);
    expect(restored.height, 1080);
    expect(restored.createdAt, draft.createdAt);
    expect(restored.sizeLabel, '1080 × 1080');
  });
}
