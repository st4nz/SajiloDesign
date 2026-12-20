import 'dart:io';

const String defaultChangelogPath = 'brain/changelog.md';
const String defaultRepoUrl = 'https://github.com/st4nz/SajiloDesign';

/// Ordered Keep a Changelog-style sections emitted by the generator.
const List<String> categoryOrder = <String>[
  'Added',
  'Changed',
  'Fixed',
  'Performance',
  'Documentation',
  'Maintenance',
];

class CommitEntry {
  const CommitEntry({required this.sha, required this.subject});

  final String sha;
  final String subject;
}

class CategorizedCommit {
  const CategorizedCommit({required this.category, required this.bullet});

  final String category;
  final String bullet;
}

final RegExp _conventionalPattern = RegExp(
  r'^([a-zA-Z]+)(?:\(([^)]+)\))?(!)?:\s*(.+)$',
);

final RegExp _versionHeadingPattern = RegExp(r'^## \[([^\]]+)\]', multiLine: true);

/// Maps a commit into a changelog category and formatted bullet, or returns
/// `null` for release/changelog housekeeping commits that should be skipped.
CategorizedCommit? categorizeCommit(CommitEntry commit) {
  final subject = commit.subject.trim();
  if (subject.isEmpty) return null;

  if (subject.contains('[skip ci]')) return null;

  final match = _conventionalPattern.firstMatch(subject);
  if (match == null) {
    return CategorizedCommit(
      category: 'Changed',
      bullet: '- ${_capitalize(subject)} (${commit.sha})',
    );
  }

  final type = match.group(1)!.toLowerCase();
  final scope = match.group(2)?.trim();
  final isBreaking = match.group(3) == '!';
  final description = match.group(4)!.trim();

  if (type == 'chore' && (scope == 'release' || scope == 'changelog')) {
    return null;
  }

  final String category;
  if (isBreaking) {
    category = 'Changed';
  } else {
    switch (type) {
      case 'feat':
        category = 'Added';
      case 'fix':
        category = 'Fixed';
      case 'perf':
        category = 'Performance';
      case 'docs':
        category = 'Documentation';
      case 'refactor':
      case 'style':
      case 'revert':
        category = 'Changed';
      case 'test':
      case 'ci':
      case 'build':
      case 'chore':
      default:
        category = 'Maintenance';
    }
  }

  final prefix = scope != null && scope.isNotEmpty ? '**$scope:** ' : '';
  final breakingTag = isBreaking ? '**Breaking:** ' : '';
  final formatted = '- $prefix$breakingTag${_capitalize(description)} (${commit.sha})';
  return CategorizedCommit(category: category, bullet: formatted);
}

String _capitalize(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}

/// Renders categorized commit entries as markdown grouped by [categoryOrder].
String buildCategorizedBody(List<CommitEntry> commits) {
  final grouped = <String, List<String>>{};
  for (final commit in commits) {
    final item = categorizeCommit(commit);
    if (item == null) continue;
    grouped.putIfAbsent(item.category, () => <String>[]).add(item.bullet);
  }

  if (grouped.isEmpty) return '';

  final buffer = StringBuffer();
  for (final category in categoryOrder) {
    final bullets = grouped[category];
    if (bullets == null || bullets.isEmpty) continue;
    if (buffer.isNotEmpty) buffer.writeln();
    buffer.writeln('### $category');
    buffer.writeln();
    for (final bullet in bullets) {
      buffer.writeln(bullet);
    }
  }
  return buffer.toString().trimRight();
}

/// Returns the trimmed markdown body for `## [<version>]`, or `null` if absent.
String? extractSection(String content, String version) {
  final target = _normalizeVersion(version);
  final lines = content.split('\n');
  final buffer = StringBuffer();
  var inside = false;
  final targetHeading = RegExp('^## \\[${RegExp.escape(target)}\\]');

  for (final line in lines) {
    if (targetHeading.hasMatch(line)) {
      inside = true;
      continue;
    }
    if (inside && (line.startsWith('## [') || RegExp(r'^\[[^\]]+\]:\s').hasMatch(line))) {
      break;
    }
    if (inside) {
      buffer.writeln(line);
    }
  }

  if (!inside) return null;
  return buffer.toString().trim();
}

/// Inserts or replaces a version section (or `Unreleased` when [version] is null)
/// in [content] while preserving existing version history and link references.
String updateChangelogContent({
  required String content,
  required List<CommitEntry> commits,
  String? version,
  String? date,
  bool force = false,
  String repoUrl = defaultRepoUrl,
}) {
  final normalized = content.replaceAll('\r\n', '\n');
  final body = buildCategorizedBody(commits);
  final isRelease = version != null && version.trim().isNotEmpty;
  final target = isRelease ? _normalizeVersion(version) : 'Unreleased';
  final sectionDate = date ?? _todayUtc();

  if (isRelease && !force && _hasSection(normalized, target)) {
    return normalized;
  }

  final newSection = isRelease
      ? (body.isEmpty
            ? '## [$target] - $sectionDate\n\nNo notable changes recorded.'
            : '## [$target] - $sectionDate\n\n$body')
      : (body.isEmpty ? '## [Unreleased]' : '## [Unreleased]\n\n$body');

  var updated = normalized;

  if (isRelease) {
    // Clear existing Unreleased body since those commits are now released.
    if (_hasSection(updated, 'Unreleased')) {
      updated = _replaceSection(updated, 'Unreleased', '## [Unreleased]');
    }
    if (_hasSection(updated, target)) {
      updated = _replaceSection(updated, target, newSection);
    } else {
      updated = _insertReleaseSection(updated, newSection);
    }
    updated = _ensureReleaseLink(updated, target, repoUrl);
  } else {
    if (_hasSection(updated, 'Unreleased')) {
      updated = _replaceSection(updated, 'Unreleased', newSection);
    } else {
      updated = _insertBeforeFirstVersion(updated, newSection);
    }
  }

  return '${updated.trimRight()}\n';
}

String _normalizeVersion(String version) {
  final trimmed = version.trim();
  return trimmed.startsWith('v') ? trimmed.substring(1) : trimmed;
}

String _todayUtc() {
  final now = DateTime.now().toUtc();
  final y = now.year.toString().padLeft(4, '0');
  final m = now.month.toString().padLeft(2, '0');
  final d = now.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

bool _hasSection(String content, String name) {
  return RegExp('^## \\[${RegExp.escape(name)}\\]', multiLine: true).hasMatch(content);
}

String _replaceSection(String content, String name, String replacement) {
  final lines = content.split('\n');
  final heading = RegExp('^## \\[${RegExp.escape(name)}\\]');
  final start = lines.indexWhere(heading.hasMatch);
  if (start == -1) return content;

  var end = lines.length;
  for (var i = start + 1; i < lines.length; i++) {
    if (lines[i].startsWith('## [') || RegExp(r'^\[[^\]]+\]:\s').hasMatch(lines[i])) {
      end = i;
      break;
    }
  }

  final before = lines.sublist(0, start);
  final after = lines.sublist(end);
  final parts = <String>[
    if (before.isNotEmpty) before.join('\n').trimRight(),
    replacement,
    if (after.isNotEmpty) after.join('\n').trimLeft(),
  ];
  return parts.join('\n\n');
}

String _insertReleaseSection(String content, String newSection) {
  final lines = content.split('\n');
  final unreleasedIdx = lines.indexWhere((l) => l.startsWith('## [Unreleased]'));
  if (unreleasedIdx != -1) {
    final before = lines.sublist(0, unreleasedIdx + 1);
    var nextIdx = lines.length;
    for (var i = unreleasedIdx + 1; i < lines.length; i++) {
      if (lines[i].startsWith('## [') || RegExp(r'^\[[^\]]+\]:\s').hasMatch(lines[i])) {
        nextIdx = i;
        break;
      }
    }
    final after = lines.sublist(nextIdx);
    return <String>[
      before.join('\n').trimRight(),
      newSection,
      if (after.isNotEmpty) after.join('\n').trimLeft(),
    ].join('\n\n');
  }
  return _insertBeforeFirstVersion(content, newSection);
}

String _insertBeforeFirstVersion(String content, String newSection) {
  final match = _versionHeadingPattern.firstMatch(content);
  if (match == null) {
    return '${content.trimRight()}\n\n$newSection';
  }
  final before = content.substring(0, match.start).trimRight();
  final after = content.substring(match.start).trimLeft();
  return '$before\n\n$newSection\n\n$after';
}

String _ensureReleaseLink(String content, String version, String repoUrl) {
  final linkDef = '[$version]: $repoUrl/releases/tag/v$version';
  final existing = RegExp('^\\[${RegExp.escape(version)}\\]:\\s', multiLine: true);
  if (existing.hasMatch(content)) return content;

  final lines = content.split('\n');
  final firstLinkIdx = lines.indexWhere((l) => RegExp(r'^\[[^\]]+\]:\s').hasMatch(l));
  if (firstLinkIdx == -1) {
    return '${content.trimRight()}\n\n$linkDef';
  }
  lines.insert(firstLinkIdx, linkDef);
  return lines.join('\n');
}

String _runGit(List<String> args) {
  final result = Process.runSync('git', args);
  if (result.exitCode != 0) {
    throw ProcessException('git', args, result.stderr.toString(), result.exitCode);
  }
  return result.stdout.toString().trim();
}

String? _findPreviousTag(String? targetVersion) {
  final raw = _runGit(<String>['tag', '--list', 'v*', '--sort=-v:refname']);
  if (raw.isEmpty) return null;
  final tags = raw.split('\n').map((t) => t.trim()).where((t) => t.isNotEmpty);
  final targetTag = targetVersion == null ? null : 'v${_normalizeVersion(targetVersion)}';
  for (final tag in tags) {
    if (tag == targetTag) continue;
    return tag;
  }
  return null;
}

List<CommitEntry> _readCommitsSince(String? fromTag, String toRef) {
  final range = fromTag == null ? toRef : '$fromTag..$toRef';
  final format = '%h%x1f%s%x1e';
  final raw = _runGit(<String>['log', '--no-merges', '--format=$format', range]);
  if (raw.isEmpty) return const <CommitEntry>[];

  final entries = <CommitEntry>[];
  for (final record in raw.split('\x1e')) {
    final trimmed = record.trim();
    if (trimmed.isEmpty) continue;
    final parts = trimmed.split('\x1f');
    if (parts.length < 2) continue;
    entries.add(CommitEntry(sha: parts[0].trim(), subject: parts[1].trim()));
  }
  return entries;
}

bool _tagExists(String tag) {
  final result = Process.runSync('git', <String>['rev-parse', '-q', '--verify', 'refs/tags/$tag']);
  return result.exitCode == 0;
}

void main(List<String> args) {
  String? version;
  String? extractVersion;
  String? date;
  var filePath = defaultChangelogPath;
  var force = false;

  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--version':
        if (i + 1 >= args.length) _fail('--version requires a value');
        version = args[++i];
      case '--extract':
        if (i + 1 >= args.length) _fail('--extract requires a value');
        extractVersion = args[++i];
      case '--date':
        if (i + 1 >= args.length) _fail('--date requires a value');
        date = args[++i];
      case '--file':
        if (i + 1 >= args.length) _fail('--file requires a value');
        filePath = args[++i];
      case '--force':
        force = true;
      case '--help':
      case '-h':
        stdout.writeln(
          'Usage: dart run tool/update_changelog.dart [options]\n'
          '  --version <x.y.z>  Write a release section (default: updates Unreleased)\n'
          '  --extract <x.y.z>  Print release notes for a version to stdout\n'
          '  --date YYYY-MM-DD  Override release date (default: today UTC)\n'
          '  --file <path>      Changelog path (default: $defaultChangelogPath)\n'
          '  --force            Overwrite an existing version section',
        );
        return;
      default:
        _fail('Unknown option: ${args[i]}');
    }
  }

  final file = File(filePath);
  if (!file.existsSync()) {
    _fail('Changelog file not found: $filePath');
  }

  final current = file.readAsStringSync();

  if (extractVersion != null) {
    final section = extractSection(current, extractVersion);
    if (section == null || section.isEmpty) {
      exitCode = 1;
      stderr.writeln('Section [$extractVersion] not found or empty in $filePath');
      return;
    }
    stdout.writeln(section);
    return;
  }

  final normalizedVersion = version == null ? null : _normalizeVersion(version);
  if (normalizedVersion != null && !force && _hasSection(current, normalizedVersion)) {
    stdout.writeln('Section [$normalizedVersion] already exists in $filePath; keeping it as-is.');
    return;
  }

  final toRef = (normalizedVersion != null && _tagExists('v$normalizedVersion'))
      ? 'v$normalizedVersion'
      : 'HEAD';
  final fromTag = _findPreviousTag(normalizedVersion);
  final commits = _readCommitsSince(fromTag, toRef);

  final updated = updateChangelogContent(
    content: current,
    commits: commits,
    version: normalizedVersion,
    date: date,
    force: force,
  );

  if (updated == current) {
    stdout.writeln('No changelog changes for $filePath.');
    return;
  }

  file.writeAsStringSync(updated);
  final label = normalizedVersion ?? 'Unreleased';
  final rangeDesc = fromTag == null ? toRef : '$fromTag..$toRef';
  stdout.writeln('Updated [$label] in $filePath from ${commits.length} commit(s) ($rangeDesc).');
}

Never _fail(String message) {
  stderr.writeln('Error: $message');
  exit(1);
}
