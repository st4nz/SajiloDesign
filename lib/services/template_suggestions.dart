import '../data/catalog.dart';
import '../models/draft.dart';

/// Local-only ranking and copy helpers for the dynamic Home screen.
class TemplateSuggestions {
  static bool _isNewYearSeason(DateTime date) =>
      (date.month == 12 && date.day >= 20) ||
      (date.month == 1 && date.day <= 15);

  static bool _isNewYearTemplate(TemplateItem t) =>
      t.name.toLowerCase().contains('new year') ||
      t.keywords.any((k) => k.toLowerCase() == 'new year');

  /// Ranks [templates] from the user's recent [drafts] with a daily tiebreaker
  /// and a seasonal boost for New Year templates (Dec 20 – Jan 15).
  static List<TemplateItem> ranked(
    List<TemplateItem> templates,
    List<Draft> drafts, {
    DateTime? now,
  }) {
    if (templates.length <= 1) return List.of(templates);
    final clock = now ?? DateTime.now();
    final isNewYear = _isNewYearSeason(clock);
    final recent = [...drafts]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final top = recent.take(5).toList();
    final usedNames = drafts.map((d) => d.title).toSet();
    final daySeed =
        clock.difference(DateTime(clock.year)).inDays % templates.length;

    final scored = <(TemplateItem item, int score, int rotatedIndex)>[];
    for (var i = 0; i < templates.length; i++) {
      final t = templates[i];
      var score = 0;

      if (isNewYear && _isNewYearTemplate(t)) {
        score += 30;
      }

      for (var dIdx = 0; dIdx < top.length; dIdx++) {
        final d = top[dIdx];
        if (d.category != null && d.category == t.category) {
          score += dIdx == 0 ? 6 : 3;
        }
        if (d.width == t.width && d.height == t.height) {
          score += dIdx == 0 ? 3 : 1;
        } else {
          final dAspect = d.width / d.height;
          final tAspect = t.width / t.height;
          if ((dAspect - tAspect).abs() < 0.15) {
            score += 2;
          }
        }
      }

      if (!usedNames.contains(t.name)) {
        score += 2;
      }

      final rotatedIndex = (i - daySeed + templates.length) % templates.length;
      scored.add((t, score, rotatedIndex));
    }

    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      if (byScore != 0) return byScore;
      return a.$3.compareTo(b.$3);
    });
    return [for (final entry in scored) entry.$1];
  }

  /// Short subtitle explaining why templates are suggested right now.
  static String reason(List<Draft> drafts) {
    if (drafts.isEmpty) return 'Fresh picks for today';
    final recent = [...drafts]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final counts = <String, int>{};
    for (final d in recent.take(5)) {
      final cat = d.category;
      if (cat != null && cat.isNotEmpty) {
        counts[cat] = (counts[cat] ?? 0) + 1;
      }
    }
    if (counts.isNotEmpty) {
      final topCat = counts.entries
          .reduce((a, b) => b.value > a.value ? b : a)
          .key;
      return 'Based on your recent $topCat designs';
    }
    final latest = recent.first;
    return 'Matched to your ${latest.width} × ${latest.height} canvas';
  }

  /// Compact relative timestamp for "Continue designing" cards.
  static String relativeTime(DateTime date, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(date);
    if (diff.isNegative || diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${date.day}/${date.month}';
  }

  /// Human-friendly edit label for recent draft cards (days then weeks).
  static String editedLabel(DateTime date, {DateTime? now}) {
    final diff = (now ?? DateTime.now()).difference(date);
    if (diff.isNegative || diff.inMinutes < 1) return 'Edited just now';
    if (diff.inMinutes < 60) return 'Edited ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Edited ${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Edited 1 day ago';
    if (diff.inDays < 7) return 'Edited ${diff.inDays} days ago';
    final weeks = diff.inDays ~/ 7;
    return weeks == 1 ? 'Edited 1 week ago' : 'Edited $weeks weeks ago';
  }
}
