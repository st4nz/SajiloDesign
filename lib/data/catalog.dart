import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../models/editor_element.dart';
import 'templates/festival_templates.dart';
import 'templates/marriage_templates.dart';
import 'templates/resume_templates.dart';
import 'templates/news_templates.dart';

class CanvasPreset {
  const CanvasPreset(this.name, this.width, this.height, {this.displaySize});

  final String name;
  final int width;
  final int height;
  final String? displaySize;

  String get sizeLabel => displaySize ?? '$width × $height px';
}

class TemplateItem {
  const TemplateItem({
    this.id,
    required this.name,
    required this.category,
    required this.width,
    required this.height,
    required this.color,
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.colors = const [],
    this.keywords = const [],
    this.buildElements,
  });

  /// Stable persistence key so renaming a template does not break saved favorites.
  final String? id;
  final String name;
  final String category;
  final int width;
  final int height;
  final Color color;
  final Color backgroundColor;

  /// Search-only color tags (never displayed in UI).
  final List<String> colors;

  /// Search-only content & multilingual tags (never displayed in UI).
  final List<String> keywords;
  final List<EditorElement> Function(double w, double h, String Function() id)?
  buildElements;

  String get key => id ?? '$category::$name';

  String get sizeLabel => '$width × $height';

  IconData get icon => categoryIcon(category);

  static const _colorAliases = <String, List<String>>{
    'gray': ['grey'],
    'grey': ['gray'],
    'red': ['crimson', 'maroon'],
    'crimson': ['red'],
    'maroon': ['red'],
    'gold': ['yellow', 'amber'],
    'yellow': ['gold', 'amber'],
    'amber': ['gold', 'yellow'],
    'dark': ['black'],
    'black': ['dark'],
    'beige': ['cream'],
    'cream': ['beige'],
  };

  /// Multilingual (English + Romanized Nepali + Devanagari) search synonyms.
  static const _querySynonyms = <String, List<String>>{
    'vivah': ['marriage', 'wedding', 'invitation'],
    'bihe': ['marriage', 'wedding', 'invitation'],
    'biha': ['marriage', 'wedding', 'invitation'],
    'lagan': ['marriage', 'wedding', 'invitation'],
    'shaadi': ['marriage', 'wedding', 'invitation'],
    'shadi': ['marriage', 'wedding', 'invitation'],
    'nimantrana': ['invitation', 'marriage', 'wedding'],
    'विवाह': ['marriage', 'wedding', 'invitation'],
    'बिहे': ['marriage', 'wedding', 'invitation'],
    'निमन्त्रणा': ['invitation', 'marriage', 'wedding'],
    'शुभ': ['marriage', 'wedding'],
    'samachar': ['news', 'headline'],
    'khabar': ['news', 'headline'],
    'समाचार': ['news', 'headline'],
    'खबर': ['news', 'headline'],
    'शीर्षक': ['headline', 'news'],
    'bhanai': ['quote'],
    'उद्धरण': ['quote'],
    'shatak': ['century', 'cricket'],
    'शतक': ['century', 'cricket'],
    'khel': ['sports', 'cricket'],
    'खेल': ['sports', 'cricket'],
    'biodata': ['resume', 'cv'],
    'bio': ['resume', 'cv'],
    'job': ['resume', 'cv'],
    'curriculum': ['cv', 'resume'],
    'janmadin': ['birthdays'],
    'जन्मदिन': ['birthdays'],
  };

  /// Relevance score (> 0 means match). Matches every whitespace-separated
  /// token against name, category, keywords, orientation, size, and hidden
  /// color tags — with Nepali/Romanized synonyms and typo tolerance.
  int searchScore(String rawQuery) {
    final normalized = rawQuery.trim().toLowerCase();
    if (normalized.isEmpty) return 1;
    final tokens = normalized
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return 1;

    final nameLower = name.toLowerCase();
    final nameWords = _splitWords(nameLower);
    final categoryLower = category.toLowerCase();
    final categoryWords = _splitWords(categoryLower);
    final sizeCompact = '${width}x$height';
    final colorsLower = colors.map((c) => c.toLowerCase()).toSet();
    final keywordsLower = keywords.map((k) => k.toLowerCase()).toSet();
    final formatTerms = <String>[
      if (height > width) ...['portrait', 'vertical', 'tall'],
      if (width > height) ...['landscape', 'horizontal', 'wide', 'banner'],
      if (width == height) 'square',
      if (width == 1240 && height == 1754) 'a4',
    ];

    var total = 0;
    for (final token in tokens) {
      final tokenCompact = token.replaceAll('×', 'x');
      final ratioMatch = RegExp(r'^(\d+)x(\d+)$').firstMatch(tokenCompact);
      final matchesAspectRatio = ratioMatch != null &&
          (() {
            final qw = int.tryParse(ratioMatch.group(1)!) ?? 0;
            final qh = int.tryParse(ratioMatch.group(2)!) ?? 0;
            return qw > 0 &&
                qh > 0 &&
                ((width / height) - (qw / qh)).abs() < 0.02;
          })();
      final colorAliases = _colorAliases[token] ?? const [];
      final synonyms = _querySynonyms[token] ?? const [];
      var score = 0;
      if (nameWords.any((w) => w == token)) {
        score = 10;
      } else if (nameWords.any((w) => w.startsWith(token))) {
        score = 8;
      } else if (nameLower.contains(token)) {
        score = 6;
      } else if (categoryLower.contains(token)) {
        score = 5;
      } else if (keywordsLower.any((k) => k == token || k.startsWith(token))) {
        score = 5;
      } else if (keywordsLower.any((k) => k.contains(token))) {
        score = 4;
      } else if (formatTerms.any((f) => f.startsWith(token))) {
        score = 4;
      } else if (colorsLower.any((c) => c == token)) {
        score = 4;
      } else if (colorsLower.any((c) => c.startsWith(token))) {
        score = 3;
      } else if (synonyms.any(
        (s) =>
            categoryLower.contains(s) ||
            nameLower.contains(s) ||
            keywordsLower.contains(s),
      )) {
        score = 4;
      } else if (colorAliases.any((a) => colorsLower.contains(a))) {
        score = 2;
      } else if (sizeCompact == tokenCompact) {
        score = 6;
      } else if (matchesAspectRatio) {
        score = 4;
      } else if (sizeCompact.contains(tokenCompact) ||
          sizeLabel.contains(token)) {
        score = 3;
      } else if (_matchesAnyFuzzy(token, nameWords)) {
        score = 4;
      } else if (_matchesAnyFuzzy(token, categoryWords) ||
          _matchesAnyFuzzy(token, keywordsLower) ||
          _matchesAnyFuzzy(token, colorsLower) ||
          _matchesAnyFuzzy(token, formatTerms)) {
        score = 2;
      }
      if (score == 0) return 0;
      total += score;
    }
    return total;
  }

  /// Matches every whitespace-separated token against name, category,
  /// keywords, orientation, size, and hidden color keywords.
  bool matchesQuery(String rawQuery) => searchScore(rawQuery) > 0;
}

List<String> _splitWords(String text) => text
    .toLowerCase()
    .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
    .where((w) => w.isNotEmpty)
    .toList();

/// Bounded Levenshtein distance (returns maxDist + 1 early if exceeded).
int _editDistance(String a, String b, int maxDist) {
  if ((a.length - b.length).abs() > maxDist) return maxDist + 1;
  if (a == b) return 0;
  final prev = List<int>.generate(b.length + 1, (i) => i);
  final curr = List<int>.filled(b.length + 1, 0);
  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    var rowMin = curr[0];
    final ca = a.codeUnitAt(i - 1);
    for (var j = 1; j <= b.length; j++) {
      final cost = ca == b.codeUnitAt(j - 1) ? 0 : 1;
      final del = prev[j] + 1;
      final ins = curr[j - 1] + 1;
      final sub = prev[j - 1] + cost;
      var best = del < ins ? del : ins;
      if (sub < best) best = sub;
      curr[j] = best;
      if (best < rowMin) rowMin = best;
    }
    if (rowMin > maxDist) return maxDist + 1;
    for (var j = 0; j <= b.length; j++) {
      prev[j] = curr[j];
    }
  }
  return prev[b.length];
}

bool _matchesAnyFuzzy(String token, Iterable<String> candidates) {
  if (token.length < 4) return false;
  final maxDist = token.length >= 7 ? 2 : 1;
  for (final candidate in candidates) {
    if (candidate.length < 4) continue;
    if (_editDistance(token, candidate, maxDist) <= maxDist) return true;
  }
  return false;
}

/// Shared multi-token + typo-tolerant scorer for drafts and elements.
int fuzzyTextScore(
  String text,
  String rawQuery, {
  Iterable<String> extraTerms = const [],
}) {
  final normalized = rawQuery.trim().toLowerCase();
  if (normalized.isEmpty) return 1;
  final tokens = normalized
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  if (tokens.isEmpty) return 1;

  final textLower = text.toLowerCase();
  final words = _splitWords(textLower);
  final extras = extraTerms
      .expand(_splitWords)
      .where((w) => w.isNotEmpty)
      .toSet();

  var total = 0;
  for (final token in tokens) {
    var score = 0;
    if (words.any((w) => w == token)) {
      score = 10;
    } else if (words.any((w) => w.startsWith(token))) {
      score = 8;
    } else if (textLower.contains(token)) {
      score = 6;
    } else if (extras.any((w) => w == token || w.startsWith(token))) {
      score = 4;
    } else if (_matchesAnyFuzzy(token, words)) {
      score = 3;
    } else if (_matchesAnyFuzzy(token, extras)) {
      score = 2;
    }
    if (score == 0) return 0;
    total += score;
  }
  return total;
}

/// Filters and ranks [source] templates by relevance to [query].
List<TemplateItem> searchTemplates(
  Iterable<TemplateItem> source,
  String query, {
  String? category,
}) {
  final matches = <(TemplateItem item, int score)>[];
  for (final t in source) {
    if (category != null && category != 'All' && t.category != category) {
      continue;
    }
    final score = t.searchScore(query);
    if (score > 0) matches.add((t, score));
  }
  matches.sort((a, b) => b.$2.compareTo(a.$2));
  return [for (final m in matches) m.$1];
}

IconData categoryIcon(String category) => switch (category) {
  'News' => TablerIcons.news,
  'Sports' => TablerIcons.trophy,
  'Marriage Invitation' => TablerIcons.heart,
  'Birthdays' => TablerIcons.cake,
  'Resume' => TablerIcons.fileCv,
  'Festivals' => TablerIcons.sparkles,
  _ => TablerIcons.square,
};

Color categoryTint(String category) => switch (category) {
  'News' => const Color(0xFFD62828),
  'Sports' => const Color(0xFF1D4ED8),
  'Marriage Invitation' => const Color(0xFFBE185D),
  'Birthdays' => const Color(0xFFEA580C),
  'Resume' => const Color(0xFF0F766E),
  'Festivals' => const Color(0xFFB91C1C),
  _ => const Color(0xFF4B5563),
};

String? categoryImage(String category) => switch (category) {
  'News' => 'assets/categories/news.webp',
  'Sports' => 'assets/categories/sports.webp',
  'Marriage Invitation' => 'assets/categories/marriage.webp',
  'Birthdays' => 'assets/categories/birthdays.webp',
  'Resume' => 'assets/categories/resume.webp',
  'Festivals' => 'assets/categories/festivals.webp',
  _ => null,
};

class FontOption {
  const FontOption({
    required this.label,
    required this.family,
    this.variableWeight = false,
    this.category = 'Sans',
  });

  final String label;
  final String? family;
  final bool variableWeight;
  final String category;
}

/// Bundled open-licensed Devanagari + Latin fonts (see THIRD_PARTY_NOTICES.md).
const editorFonts = <FontOption>[
  FontOption(label: 'System', family: null, category: 'Sans'),
  FontOption(label: 'Mukta', family: 'Mukta', category: 'Devanagari'),
  FontOption(label: 'Poppins', family: 'Poppins', category: 'Devanagari'),
  FontOption(
    label: 'Noto Sans Devanagari',
    family: 'NotoSansDevanagari',
    variableWeight: true,
    category: 'Devanagari',
  ),
  FontOption(
    label: 'Noto Serif Devanagari',
    family: 'NotoSerifDevanagari',
    variableWeight: true,
    category: 'Devanagari',
  ),
  FontOption(label: 'Yatra One', family: 'YatraOne', category: 'Devanagari'),
  FontOption(label: 'Khand', family: 'Khand', category: 'Devanagari'),
  FontOption(label: 'Rozha One', family: 'RozhaOne', category: 'Devanagari'),
  FontOption(label: 'Kalam', family: 'Kalam', category: 'Devanagari'),
  FontOption(label: 'Hind', family: 'Hind', category: 'Devanagari'),
  FontOption(label: 'Martel', family: 'Martel', category: 'Devanagari'),
  FontOption(
    label: 'Baloo 2',
    family: 'Baloo2',
    variableWeight: true,
    category: 'Devanagari',
  ),
  // Latin sans-serif (variable weight range, italic files where bundled).
  FontOption(
    label: 'Inter',
    family: 'Inter',
    variableWeight: true,
    category: 'Sans',
  ),
  FontOption(
    label: 'Montserrat',
    family: 'Montserrat',
    variableWeight: true,
    category: 'Sans',
  ),
  FontOption(
    label: 'DM Sans',
    family: 'DMSans',
    variableWeight: true,
    category: 'Sans',
  ),
  FontOption(
    label: 'Oswald',
    family: 'Oswald',
    variableWeight: true,
    category: 'Display',
  ),
  FontOption(
    label: 'Raleway',
    family: 'Raleway',
    variableWeight: true,
    category: 'Sans',
  ),
  FontOption(
    label: 'Nunito',
    family: 'Nunito',
    variableWeight: true,
    category: 'Sans',
  ),
  FontOption(
    label: 'Fredoka',
    family: 'Fredoka',
    variableWeight: true,
    category: 'Display',
  ),
  FontOption(
    label: 'Comfortaa',
    family: 'Comfortaa',
    variableWeight: true,
    category: 'Sans',
  ),
  FontOption(
    label: 'JetBrains Mono',
    family: 'JetBrainsMono',
    variableWeight: true,
    category: 'Sans',
  ),
  // Latin serif.
  FontOption(
    label: 'Playfair Display',
    family: 'PlayfairDisplay',
    variableWeight: true,
    category: 'Serif',
  ),
  FontOption(label: 'Tinos (Times)', family: 'Tinos', category: 'Serif'),
  FontOption(
    label: 'Lora',
    family: 'Lora',
    variableWeight: true,
    category: 'Serif',
  ),
  FontOption(
    label: 'Libre Baskerville',
    family: 'LibreBaskerville',
    variableWeight: true,
    category: 'Serif',
  ),
  // High-impact display.
  FontOption(label: 'Bebas Neue', family: 'BebasNeue', category: 'Display'),
  FontOption(label: 'Anton', family: 'Anton', category: 'Display'),
  FontOption(
    label: 'Abril Fatface',
    family: 'AbrilFatface',
    category: 'Display',
  ),
  FontOption(label: 'Righteous', family: 'Righteous', category: 'Display'),
  // Script / handwriting.
  FontOption(label: 'Great Vibes', family: 'GreatVibes', category: 'Script'),
  FontOption(
    label: 'Dancing Script',
    family: 'DancingScript',
    variableWeight: true,
    category: 'Script',
  ),
  FontOption(
    label: 'Caveat',
    family: 'Caveat',
    variableWeight: true,
    category: 'Script',
  ),
  FontOption(label: 'Pacifico', family: 'Pacifico', category: 'Script'),
  FontOption(label: 'Lobster', family: 'Lobster', category: 'Script'),
];

const canvasPresets = <CanvasPreset>[
  CanvasPreset('Instagram Post', 1080, 1350),
  CanvasPreset('Story / Reel', 1080, 1920),
  CanvasPreset('Poster', 2480, 3508, displaySize: '42 × 59.4 cm'),
  CanvasPreset('Presentation', 1920, 1080),
  CanvasPreset('YouTube Thumbnail', 1280, 720),
];

/// Template categories shown in Home and Templates.
const templateCategories = <String>[
  'News',
  'Sports',
  'Marriage Invitation',
  'Birthdays',
  'Resume',
  'Festivals',
];

/// Starter templates (populated from exact user-provided layouts).
final templates = <TemplateItem>[
  ...festivalTemplates,
  ...newsTemplates,
  ...marriageTemplates,
  ...resumeTemplates,
];
