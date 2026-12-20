import 'package:flutter_test/flutter_test.dart';

import '../tool/update_changelog.dart';

void main() {
  const sampleChangelog = '''
# Changelog

Intro text.

## [Unreleased]

## [0.2.0] - 2026-12-20

### Added

- Existing feature

[0.2.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.2.0
''';

  test('categorizes Conventional Commits and skips housekeeping commits', () {
    final body = buildCategorizedBody(const <CommitEntry>[
      CommitEntry(sha: 'aaa1111', subject: 'feat(export): add WebP export'),
      CommitEntry(sha: 'bbb2222', subject: 'fix: handle empty draft title'),
      CommitEntry(sha: 'ccc3333', subject: 'perf(canvas): cache layer bounds'),
      CommitEntry(sha: 'ddd4444', subject: 'refactor(editor): split tool dock'),
      CommitEntry(sha: 'eee5555', subject: 'docs: clarify build steps'),
      CommitEntry(sha: 'fff6666', subject: 'ci: cache pub dependencies'),
      CommitEntry(sha: '1111111', subject: 'chore(release): 0.3.0'),
      CommitEntry(
        sha: '2222222',
        subject: 'chore(changelog): update for v0.3.0 [skip ci]',
      ),
      CommitEntry(sha: '3333333', subject: 'feat(api)!: change draft schema'),
    ]);

    expect(
      body,
      contains('### Added\n\n- **export:** Add WebP export (aaa1111)'),
    );
    expect(
      body,
      contains(
        '### Changed\n\n- **editor:** Split tool dock (ddd4444)\n- **api:** **Breaking:** Change draft schema (3333333)',
      ),
    );
    expect(body, contains('### Fixed\n\n- Handle empty draft title (bbb2222)'));
    expect(
      body,
      contains('### Performance\n\n- **canvas:** Cache layer bounds (ccc3333)'),
    );
    expect(
      body,
      contains('### Documentation\n\n- Clarify build steps (eee5555)'),
    );
    expect(
      body,
      contains('### Maintenance\n\n- Cache pub dependencies (fff6666)'),
    );
    expect(body, isNot(contains('chore(release)')));
    expect(body, isNot(contains('skip ci')));
  });

  test('updates Unreleased without touching existing versions', () {
    final updated = updateChangelogContent(
      content: sampleChangelog,
      commits: const <CommitEntry>[
        CommitEntry(sha: 'aaa1111', subject: 'feat(editor): add ruler guides'),
      ],
    );

    expect(
      updated,
      contains(
        '## [Unreleased]\n\n### Added\n\n- **editor:** Add ruler guides (aaa1111)',
      ),
    );
    expect(updated, contains('## [0.2.0] - 2026-12-20'));
    expect(updated, contains('- Existing feature'));
  });

  test('inserts release section, clears Unreleased, and adds release link', () {
    final withUnreleased = updateChangelogContent(
      content: sampleChangelog,
      commits: const <CommitEntry>[
        CommitEntry(sha: 'aaa1111', subject: 'feat(editor): add ruler guides'),
      ],
    );
    final released = updateChangelogContent(
      content: withUnreleased,
      commits: const <CommitEntry>[
        CommitEntry(sha: 'aaa1111', subject: 'feat(editor): add ruler guides'),
        CommitEntry(sha: 'bbb2222', subject: 'fix(export): keep transparency'),
      ],
      version: 'v0.3.0',
      date: '2026-12-25',
    );

    expect(released, contains('## [Unreleased]\n\n## [0.3.0] - 2026-12-25'));
    expect(
      released,
      contains(
        '[0.3.0]: https://github.com/st4nz/SajiloDesign/releases/tag/v0.3.0',
      ),
    );
    expect(
      extractSection(released, '0.3.0'),
      '### Added\n\n- **editor:** Add ruler guides (aaa1111)\n\n### Fixed\n\n- **export:** Keep transparency (bbb2222)',
    );
    expect(
      extractSection(released, '0.2.0'),
      '### Added\n\n- Existing feature',
    );
  });

  test('preserves existing release section unless force is true', () {
    final kept = updateChangelogContent(
      content: sampleChangelog,
      commits: const <CommitEntry>[
        CommitEntry(sha: 'zzz9999', subject: 'feat: should not overwrite'),
      ],
      version: '0.2.0',
      date: '2026-12-25',
    );
    expect(kept, contains('- Existing feature'));
    expect(kept, isNot(contains('zzz9999')));

    final overwritten = updateChangelogContent(
      content: sampleChangelog,
      commits: const <CommitEntry>[
        CommitEntry(sha: 'zzz9999', subject: 'feat: replaced'),
      ],
      version: '0.2.0',
      date: '2026-12-25',
      force: true,
    );
    expect(overwritten, contains('## [0.2.0] - 2026-12-25'));
    expect(overwritten, contains('- Replaced (zzz9999)'));
    expect(overwritten, isNot(contains('Existing feature')));
  });
}
