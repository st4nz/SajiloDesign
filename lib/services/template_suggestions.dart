import 'dart:math' as math;

import '../data/catalog.dart';
import '../models/draft.dart';
import 'template_interaction_store.dart';

/// A Nepali or global festival window used for calendar-aware ranking.
class FestivalEvent {
  const FestivalEvent({
    required this.id,
    required this.label,
    required this.keywords,
    required this.peakWeight,
    required this.daysBefore,
    required this.daysAfter,
    required this.daysUntil,
  });

  final String id;
  final String label;
  final List<String> keywords;
  final double peakWeight;
  final int daysBefore;
  final int daysAfter;

  /// Signed days from `now` until the festival date (`0` = today, `1` = tomorrow,
  /// `-1` = yesterday).
  final int daysUntil;

  /// Smooth urgency score peaking right on and just before the festival day.
  double get urgencyScore {
    if (daysUntil > daysBefore || daysUntil < -daysAfter) return 0;
    final double factor;
    if (daysUntil == 0) {
      factor = 1.0;
    } else if (daysUntil == 1) {
      factor = 0.94;
    } else if (daysUntil == 2) {
      factor = 0.80;
    } else if (daysUntil == 3) {
      factor = 0.72;
    } else if (daysUntil > 3) {
      final span = math.max(1, daysBefore - 3);
      final progress = (daysUntil - 3) / span;
      factor = 0.62 - (0.44 * progress);
    } else if (daysUntil == -1) {
      factor = 0.55;
    } else {
      factor = 0.28;
    }
    return peakWeight * factor;
  }

  bool matches(TemplateItem template) {
    final nameLower = template.name.toLowerCase();
    final kwLower = template.keywords.map((k) => k.toLowerCase()).toSet();
    final catLower = template.category.toLowerCase();
    for (final term in keywords) {
      final t = term.toLowerCase();
      if (nameLower.contains(t) || kwLower.any((k) => k.contains(t)) || catLower.contains(t)) {
        return true;
      }
    }
    return false;
  }

  String get countdownText {
    if (daysUntil == 0) return '$label is today';
    if (daysUntil == 1) return '$label is tomorrow';
    if (daysUntil > 1) return '$label in $daysUntil days';
    return '$label picks';
  }
}

class _AnnualFestivalDef {
  const _AnnualFestivalDef({
    required this.id,
    required this.label,
    required this.month,
    required this.day,
    required this.keywords,
    this.peakWeight = 100,
    this.daysBefore = 8,
    this.daysAfter = 2,
  });

  final String id;
  final String label;
  final int month;
  final int day;
  final List<String> keywords;
  final double peakWeight;
  final int daysBefore;
  final int daysAfter;
}

class _FixedDateFestivalDef {
  const _FixedDateFestivalDef({
    required this.id,
    required this.label,
    required this.dates,
    required this.keywords,
    this.peakWeight = 100,
    this.daysBefore = 8,
    this.daysAfter = 2,
  });

  final String id;
  final String label;
  final List<DateTime> dates;
  final List<String> keywords;
  final double peakWeight;
  final int daysBefore;
  final int daysAfter;
}

/// Local-only ranking and copy helpers for the dynamic Home screen.
class TemplateSuggestions {
  static const List<_AnnualFestivalDef> _annualFestivals = [
    _AnnualFestivalDef(
      id: 'tamu_lhosar',
      label: 'Tamu Lhosar',
      month: 12,
      day: 30,
      keywords: ['tamu', 'lhosar', 'tamu lhosar', 'ल्होसार'],
      peakWeight: 120,
      daysBefore: 9,
      daysAfter: 2,
    ),
    _AnnualFestivalDef(
      id: 'new_year',
      label: 'New Year',
      month: 1,
      day: 1,
      keywords: ['new year', 'happy new year', 'naya barsha', 'नयाँ वर्ष'],
      peakWeight: 115,
      daysBefore: 12,
      daysAfter: 5,
    ),
    _AnnualFestivalDef(
      id: 'maghe_sankranti',
      label: 'Maghe Sankranti',
      month: 1,
      day: 14,
      keywords: ['maghe', 'sankranti', 'माघे'],
      peakWeight: 92,
      daysBefore: 6,
      daysAfter: 1,
    ),
    _AnnualFestivalDef(
      id: 'nepali_new_year',
      label: 'Nepali New Year',
      month: 4,
      day: 14,
      keywords: ['new year', 'baisakh', 'naya barsha', 'नयाँ वर्ष'],
      peakWeight: 115,
      daysBefore: 10,
      daysAfter: 3,
    ),
    _AnnualFestivalDef(
      id: 'christmas',
      label: 'Christmas',
      month: 12,
      day: 25,
      keywords: ['christmas', 'xmas'],
      peakWeight: 85,
      daysBefore: 10,
      daysAfter: 1,
    ),
  ];

  // Approximate Gregorian dates for major Nepali lunar festivals (2026-2028).
  static final List<_FixedDateFestivalDef> _lunarFestivals = [
    _FixedDateFestivalDef(
      id: 'sonam_lhosar',
      label: 'Sonam Lhosar',
      dates: [
        DateTime(2026, 1, 19),
        DateTime(2027, 2, 7),
        DateTime(2028, 1, 27),
      ],
      keywords: ['sonam', 'lhosar', 'ल्होसार'],
      peakWeight: 105,
      daysBefore: 7,
      daysAfter: 2,
    ),
    _FixedDateFestivalDef(
      id: 'shivaratri',
      label: 'Maha Shivaratri',
      dates: [
        DateTime(2026, 2, 15),
        DateTime(2027, 3, 6),
        DateTime(2028, 2, 23),
      ],
      keywords: ['shivaratri', 'shiva', 'शिवरात्रि'],
      peakWeight: 98,
    ),
    _FixedDateFestivalDef(
      id: 'holi',
      label: 'Holi',
      dates: [
        DateTime(2026, 3, 3),
        DateTime(2027, 3, 22),
        DateTime(2028, 3, 11),
      ],
      keywords: ['holi', 'fagu', 'फागु', 'होली'],
      peakWeight: 110,
    ),
    _FixedDateFestivalDef(
      id: 'teej',
      label: 'Teej',
      dates: [
        DateTime(2026, 9, 14),
        DateTime(2027, 9, 3),
        DateTime(2028, 8, 23),
      ],
      keywords: ['teej', 'तीज'],
      peakWeight: 105,
    ),
    _FixedDateFestivalDef(
      id: 'dashain',
      label: 'Dashain',
      dates: [
        DateTime(2026, 10, 20),
        DateTime(2027, 10, 10),
        DateTime(2028, 9, 28),
      ],
      keywords: ['dashain', 'vijaya', 'दशैं', 'दशै'],
      peakWeight: 120,
      daysBefore: 12,
      daysAfter: 4,
    ),
    _FixedDateFestivalDef(
      id: 'tihar',
      label: 'Tihar',
      dates: [
        DateTime(2026, 11, 8),
        DateTime(2027, 10, 29),
        DateTime(2028, 10, 17),
      ],
      keywords: ['tihar', 'diwali', 'deepawali', 'तिहार'],
      peakWeight: 120,
      daysBefore: 10,
      daysAfter: 3,
    ),
    _FixedDateFestivalDef(
      id: 'chhath',
      label: 'Chhath',
      dates: [
        DateTime(2026, 11, 15),
        DateTime(2027, 11, 5),
        DateTime(2028, 10, 24),
      ],
      keywords: ['chhath', 'छठ'],
      peakWeight: 95,
    ),
  ];

  /// Returns active festivals sorted from highest urgency to lowest.
  static List<FestivalEvent> activeFestivals(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final events = <FestivalEvent>[];

    for (final def in _annualFestivals) {
      FestivalEvent? best;
      for (final year in [now.year - 1, now.year, now.year + 1]) {
        final target = DateTime(year, def.month, def.day);
        final diff = target.difference(today).inDays;
        if (diff <= def.daysBefore && diff >= -def.daysAfter) {
          final event = FestivalEvent(
            id: def.id,
            label: def.label,
            keywords: def.keywords,
            peakWeight: def.peakWeight,
            daysBefore: def.daysBefore,
            daysAfter: def.daysAfter,
            daysUntil: diff,
          );
          if (best == null || event.urgencyScore > best.urgencyScore) {
            best = event;
          }
        }
      }
      if (best != null) events.add(best);
    }

    for (final def in _lunarFestivals) {
      FestivalEvent? best;
      for (final target in def.dates) {
        final diff = target.difference(today).inDays;
        if (diff <= def.daysBefore && diff >= -def.daysAfter) {
          final event = FestivalEvent(
            id: def.id,
            label: def.label,
            keywords: def.keywords,
            peakWeight: def.peakWeight,
            daysBefore: def.daysBefore,
            daysAfter: def.daysAfter,
            daysUntil: diff,
          );
          if (best == null || event.urgencyScore > best.urgencyScore) {
            best = event;
          }
        }
      }
      if (best != null) events.add(best);
    }

    events.sort((a, b) => b.urgencyScore.compareTo(a.urgencyScore));
    return events;
  }

  /// Ranks [templates] using:
  /// 1. Calendar-aware Nepali & global festival urgency (Dec 29 puts Tamu
  ///    Lhosar first, followed immediately by New Year; on Dec 31–Jan 1 New
  ///    Year takes the lead).
  /// 2. User interaction signals (favorites, recency-decayed template uses,
  ///    category affinity, recent search intent, and canvas size affinity).
  /// 3. Freshness / novelty bonus + daily tie-breaker + festival interleaving
  ///    so consecutive cards stay varied.
  static List<TemplateItem> ranked(
    List<TemplateItem> templates,
    List<Draft> drafts, {
    DateTime? now,
    Set<String> favoriteKeys = const {},
    TemplateInteractions interactions = TemplateInteractions.empty,
    List<String> recentSearches = const [],
  }) {
    if (templates.length <= 1) return List.of(templates);
    final clock = now ?? DateTime.now();
    final festivals = activeFestivals(clock);
    final recent = [...drafts]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    final topDrafts = recent.take(5).toList();
    final usedNames = drafts.map((d) => d.title).toSet();
    final daySeed =
        clock.difference(DateTime(clock.year)).inDays % templates.length;
    final cleanSearches = recentSearches
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.length >= 2)
        .take(5)
        .toList();

    final scored = <(
      TemplateItem item,
      double score,
      int rotatedIndex,
      String? festivalId,
    )>[];

    for (var i = 0; i < templates.length; i++) {
      final t = templates[i];
      var score = 0.0;
      String? matchedFestivalId;
      var bestFestivalScore = 0.0;

      // 1. Festival urgency boost (highest matching festival wins; no double-count).
      for (final f in festivals) {
        if (f.matches(t) && f.urgencyScore > bestFestivalScore) {
          bestFestivalScore = f.urgencyScore;
          matchedFestivalId = f.id;
        }
      }
      score += bestFestivalScore;

      // 2. Explicit favorite / star signal.
      if (favoriteKeys.contains(t.key)) {
        score += 24;
      }

      // 3. Recency-decayed template use signal (half-life ~14 days).
      final uses = interactions.usesFor(t.key);
      if (uses > 0) {
        final decay = _recencyDecay(interactions.lastUsedFor(t.key), clock, 14);
        score += math.min(18.0, (uses * 4.5)) * decay;
      }

      // 4. Recency-decayed category interaction signal.
      final catUses = interactions.categoryUsesFor(t.category);
      if (catUses > 0) {
        final decay = _recencyDecay(
          interactions.categoryLastUsedFor(t.category),
          clock,
          21,
        );
        score += math.min(14.0, (catUses * 2.5)) * decay;
      }

      // 5. Recent drafts affinity (category + exact size / close aspect ratio).
      for (var dIdx = 0; dIdx < topDrafts.length; dIdx++) {
        final d = topDrafts[dIdx];
        if (d.category != null && d.category == t.category) {
          score += dIdx == 0 ? 10 : 4;
        }
        if (d.width == t.width && d.height == t.height) {
          score += dIdx == 0 ? 6 : 2;
        } else if (d.width > 0 && d.height > 0 && t.width > 0 && t.height > 0) {
          final dAspect = d.width / d.height;
          final tAspect = t.width / t.height;
          if ((dAspect - tAspect).abs() < 0.15) {
            score += 3;
          }
        }
      }

      // 6. Recent search intent boost (strongest for most recent searches).
      for (var sIdx = 0; sIdx < cleanSearches.length; sIdx++) {
        if (t.searchScore(cleanSearches[sIdx]) > 0) {
          score += math.max(6.0, 16.0 - (sIdx * 3.0));
          break;
        }
      }

      // 7. Gentle novelty bonus for templates the user hasn't drafted yet.
      if (!usedNames.contains(t.name)) {
        score += 3;
      }

      final rotatedIndex = (i - daySeed + templates.length) % templates.length;
      scored.add((t, score, rotatedIndex, matchedFestivalId));
    }

    scored.sort((a, b) {
      final byScore = b.$2.compareTo(a.$2);
      if (byScore != 0) return byScore;
      return a.$3.compareTo(b.$3);
    });

    // Smart interleaving when 2+ festivals compete: lead with up to 2 picks
    // from the highest-urgency festival, then rotate in the next festival so
    // both Tamu Lhosar and New Year appear right on the first screen.
    if (festivals.length >= 2) {
      final byFestival = <String, List<TemplateItem>>{};
      final rest = <TemplateItem>[];
      for (final entry in scored) {
        final fid = entry.$4;
        if (fid != null && entry.$2 >= 20) {
          byFestival.putIfAbsent(fid, () => []).add(entry.$1);
        } else {
          rest.add(entry.$1);
        }
      }
      if (byFestival.length >= 2) {
        final out = <TemplateItem>[];
        final order = [
          for (final f in festivals)
            if (byFestival.containsKey(f.id)) f.id,
        ];
        final cursors = {for (final id in order) id: 0};
        var madeProgress = true;
        while (madeProgress) {
          madeProgress = false;
          for (final id in order) {
            final bucket = byFestival[id]!;
            final start = cursors[id]!;
            if (start < bucket.length) {
              // Show 2 back-to-back per festival round for visual clarity.
              final take = math.min(2, bucket.length - start);
              out.addAll(bucket.sublist(start, start + take));
              cursors[id] = start + take;
              madeProgress = true;
            }
          }
        }
        out.addAll(rest);
        return out;
      }
    }

    return [for (final entry in scored) entry.$1];
  }

  static double _recencyDecay(
    DateTime? lastTime,
    DateTime now,
    double halfLifeDays,
  ) {
    if (lastTime == null) return 0.5;
    final days = math.max(0.0, now.difference(lastTime).inMinutes / 1440.0);
    return math.pow(0.5, days / halfLifeDays).toDouble().clamp(0.2, 1.0);
  }

  /// Short subtitle explaining why templates are suggested right now.
  static String reason(List<Draft> drafts, {DateTime? now}) {
    final festivals = activeFestivals(now ?? DateTime.now());
    if (festivals.isNotEmpty) {
      final top = festivals.first;
      if (festivals.length >= 2) {
        return '${top.countdownText} · ${festivals[1].countdownText}';
      }
      return top.countdownText;
    }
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
