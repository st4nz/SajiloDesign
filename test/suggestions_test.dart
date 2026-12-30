import 'package:design_maker/data/catalog.dart';
import 'package:design_maker/models/draft.dart';
import 'package:design_maker/services/template_interaction_store.dart';
import 'package:design_maker/services/template_suggestions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final sampleTemplates = [
    const TemplateItem(
      name: 'News A',
      category: 'News',
      width: 1080,
      height: 1350,
      color: Color(0xFFD62828),
    ),
    const TemplateItem(
      name: 'Sports B',
      category: 'Sports',
      width: 1080,
      height: 1080,
      color: Color(0xFF1D4ED8),
    ),
    const TemplateItem(
      name: 'Sports C',
      category: 'Sports',
      width: 1080,
      height: 1080,
      color: Color(0xFF1D4ED8),
    ),
  ];

  test('ranks templates by category affinity and freshness', () {
    final drafts = [
      Draft(
        id: '1',
        title: 'Sports B',
        category: 'Sports',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2026, 12, 19, 12),
      ),
    ];

    final ranked = TemplateSuggestions.ranked(
      sampleTemplates,
      drafts,
      now: DateTime(2026, 12, 19, 13),
    );

    expect(ranked.first.name, 'Sports C');
    expect(ranked[1].name, 'Sports B');
    expect(ranked.last.name, 'News A');
    expect(
      TemplateSuggestions.reason(drafts, now: DateTime(2026, 6, 15)),
      'Based on your recent Sports designs',
    );
  });

  test('uses canvas size reason when drafts have no category', () {
    final drafts = [
      Draft(
        id: '1',
        title: 'Instagram post',
        width: 1080,
        height: 1080,
        createdAt: DateTime(2026, 12, 19, 12),
      ),
    ];

    final ranked = TemplateSuggestions.ranked(
      sampleTemplates,
      drafts,
      now: DateTime(2026, 12, 19, 13),
    );

    expect(
      ranked.take(2).every((t) => t.width == 1080 && t.height == 1080),
      isTrue,
    );
    expect(
      TemplateSuggestions.reason(drafts, now: DateTime(2026, 6, 15)),
      'Matched to your 1080 × 1080 canvas',
    );
  });

  test('formats relative timestamps compactly', () {
    final now = DateTime(2026, 12, 19, 12, 0);
    expect(TemplateSuggestions.relativeTime(now, now: now), 'Just now');
    expect(
      TemplateSuggestions.relativeTime(
        now.subtract(const Duration(minutes: 5)),
        now: now,
      ),
      '5m ago',
    );
    expect(
      TemplateSuggestions.relativeTime(
        now.subtract(const Duration(hours: 3)),
        now: now,
      ),
      '3h ago',
    );
    expect(
      TemplateSuggestions.relativeTime(
        now.subtract(const Duration(days: 1)),
        now: now,
      ),
      'Yesterday',
    );
    expect(
      TemplateSuggestions.relativeTime(
        now.subtract(const Duration(days: 4)),
        now: now,
      ),
      '4d ago',
    );
  });

  test('formats edited labels using days then weeks', () {
    final now = DateTime(2026, 12, 19, 12, 0);
    expect(TemplateSuggestions.editedLabel(now, now: now), 'Edited just now');
    expect(
      TemplateSuggestions.editedLabel(
        now.subtract(const Duration(minutes: 12)),
        now: now,
      ),
      'Edited 12m ago',
    );
    expect(
      TemplateSuggestions.editedLabel(
        now.subtract(const Duration(hours: 2)),
        now: now,
      ),
      'Edited 2h ago',
    );
    expect(
      TemplateSuggestions.editedLabel(
        now.subtract(const Duration(days: 1)),
        now: now,
      ),
      'Edited 1 day ago',
    );
    expect(
      TemplateSuggestions.editedLabel(
        now.subtract(const Duration(days: 5)),
        now: now,
      ),
      'Edited 5 days ago',
    );
    expect(
      TemplateSuggestions.editedLabel(
        now.subtract(const Duration(days: 7)),
        now: now,
      ),
      'Edited 1 week ago',
    );
    expect(
      TemplateSuggestions.editedLabel(
        now.subtract(const Duration(days: 22)),
        now: now,
      ),
      'Edited 3 weeks ago',
    );
  });

  test('template search matches descriptive names, hidden colors, and keeps keys stable', () {
    final crimson = templates.firstWhere(
      (t) => t.key == 'News::News Template 1',
    );
    expect(crimson.name, 'Crimson Portrait News Headline');
    expect(crimson.matchesQuery('yellow news'), isTrue);
    expect(crimson.matchesQuery('lavender news'), isFalse);

    final lavender = templates.firstWhere(
      (t) => t.key == 'News::News Template 6',
    );
    expect(lavender.matchesQuery('lavender'), isTrue);
    expect(lavender.matchesQuery('orange banner'), isTrue);

    final wedding = templates.firstWhere(
      (t) => t.key == 'Marriage Invitation::Marriage Invitation 2',
    );
    expect(wedding.matchesQuery('gold maroon'), isTrue);
    expect(wedding.matchesQuery('blue wedding'), isFalse);

    final resume = templates.firstWhere((t) => t.category == 'Resume');
    expect(resume.matchesQuery('monochrome'), isTrue);
    expect(resume.matchesQuery('gray a4'), isTrue);

    final landscape = searchTemplates(templates, 'landscape');
    expect(landscape.length, greaterThanOrEqualTo(2));
    expect(landscape.every((t) => t.width > t.height), isTrue);

    final sized = searchTemplates(templates, '1200x634');
    expect(sized.single.key, 'News::News Template 6');

    final newsRanked = searchTemplates(templates, 'news');
    // Name matches rank ahead of category-only matches.
    expect(newsRanked.first.name.toLowerCase(), contains('news'));

    // Nepali & Romanized synonyms.
    expect(searchTemplates(templates, 'vivah').length, 3);
    expect(searchTemplates(templates, 'विवाह').length, 3);
    expect(searchTemplates(templates, 'samachar').length, 8);
    expect(searchTemplates(templates, 'biodata').length, 2);
    expect(searchTemplates(templates, 'shatak').single.key, 'News::News Template 8');
    expect(searchTemplates(templates, 'hoax').single.key, 'News::News Template 5');

    // Typo tolerance.
    expect(searchTemplates(templates, 'marrage').length, 3);
    expect(searchTemplates(templates, 'lavendar').single.key, 'News::News Template 6');
    expect(searchTemplates(templates, 'crcket').single.key, 'News::News Template 8');

    // Shared draft / element fuzzy matcher.
    expect(fuzzyTextScore('Janakpur Bolts', 'janakpr'), greaterThan(0));
    expect(fuzzyTextScore('Cricket Match Poster', 'sports poster', extraTerms: ['Sports']), greaterThan(0));
  });

  test('smart ranking prioritizes Tamu Lhosar tomorrow then New Year, and uses interactions off-season', () async {
    SharedPreferences.setMockInitialValues({});
    final drafts = [
      Draft(
        id: 'd_news',
        title: 'My News Post',
        category: 'News',
        width: 1080,
        height: 1350,
        createdAt: DateTime(2026, 12, 28),
        updatedAt: DateTime(2026, 12, 28),
      ),
    ];

    // Dec 29: Tamu Lhosar is tomorrow (Dec 30), New Year in 3 days (Jan 1).
    final dec29 = TemplateSuggestions.ranked(
      templates,
      drafts,
      now: DateTime(2026, 12, 29),
    );
    expect(dec29[0].name.toLowerCase(), contains('lhosar'));
    expect(dec29[1].name.toLowerCase(), contains('lhosar'));
    expect(dec29[2].name.toLowerCase(), contains('new year'));
    expect(dec29[3].name.toLowerCase(), contains('new year'));
    expect(
      TemplateSuggestions.reason(drafts, now: DateTime(2026, 12, 29)),
      'Tamu Lhosar is tomorrow · New Year in 3 days',
    );

    // Dec 31: New Year is tomorrow and overtakes Tamu Lhosar (yesterday).
    final dec31 = TemplateSuggestions.ranked(
      templates,
      drafts,
      now: DateTime(2026, 12, 31),
    );
    expect(dec31[0].name.toLowerCase(), contains('new year'));
    expect(dec31[1].name.toLowerCase(), contains('new year'));

    // Jan 1: New Year is today.
    final jan1 = TemplateSuggestions.ranked(
      templates,
      drafts,
      now: DateTime(2027, 1, 1),
    );
    expect(jan1.first.name.toLowerCase(), contains('new year'));

    // Off-season (Jun 15): favorites, uses, and search intent drive ranking.
    final target = templates.firstWhere((t) => t.category == 'Resume');
    final recorded = await TemplateInteractionStore.recordUse(
      target,
      now: DateTime(2027, 6, 14),
    );
    expect(recorded.usesFor(target.key), 1);
    expect(recorded.categoryUsesFor('Resume'), 1);

    final offSeason = TemplateSuggestions.ranked(
      templates,
      drafts,
      now: DateTime(2027, 6, 15),
      favoriteKeys: {target.key},
      interactions: recorded,
      recentSearches: const ['biodata'],
    );
    expect(offSeason.first.key, target.key);
  });
}
