import 'package:design_maker/widgets/update_prompt.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parseReleaseNotes strips markdown headings, bold scopes, and hashes', () {
    const raw = '''
### Added

- **editor:** Add layer blend modes (3752f08)
- **text:** Add curved arc text painter (4b9a67b)

### Fixed

- **nav:** Shrink bottom bar icons (b505144)
''';
    final sections = parseReleaseNotes(raw);
    expect(sections.length, 2);
    expect(sections[0].heading, 'Added');
    expect(sections[0].items, [
      'Add layer blend modes',
      'Add curved arc text painter',
    ]);
    expect(sections[1].heading, 'Fixed');
    expect(sections[1].items, ['Shrink bottom bar icons']);
  });
}
