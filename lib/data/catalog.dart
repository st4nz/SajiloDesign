import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/editor_element.dart';
import 'templates/marriage_templates.dart';
import 'templates/resume_templates.dart';
import 'templates/news_templates.dart';

class CanvasPreset {
  const CanvasPreset(this.name, this.width, this.height);

  final String name;
  final int width;
  final int height;

  String get sizeLabel => '$width × $height';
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

  /// Relevance score (> 0 means match). Matches every whitespace-separated
  /// token against name, category, orientation, size, and hidden color tags.
  int searchScore(String rawQuery) {
    final normalized = rawQuery.trim().toLowerCase();
    if (normalized.isEmpty) return 1;
    final tokens = normalized
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return 1;

    final nameLower = name.toLowerCase();
    final nameWords = nameLower.split(RegExp(r'[^a-z0-9]+'));
    final categoryLower = category.toLowerCase();
    final sizeCompact = '${width}x$height';
    final colorsLower = colors.map((c) => c.toLowerCase()).toSet();
    final formatTerms = <String>[
      if (height > width) ...['portrait', 'vertical', 'tall'],
      if (width > height) ...['landscape', 'horizontal', 'wide', 'banner'],
      if (width == height) 'square',
      if (width == 1240 && height == 1754) 'a4',
    ];

    var total = 0;
    for (final token in tokens) {
      final tokenCompact = token.replaceAll('×', 'x');
      final aliases = _colorAliases[token] ?? const [];
      var score = 0;
      if (nameWords.any((w) => w == token)) {
        score = 10;
      } else if (nameWords.any((w) => w.startsWith(token))) {
        score = 8;
      } else if (nameLower.contains(token)) {
        score = 6;
      } else if (categoryLower.contains(token)) {
        score = 5;
      } else if (formatTerms.any((f) => f.startsWith(token))) {
        score = 4;
      } else if (colorsLower.any((c) => c == token)) {
        score = 4;
      } else if (colorsLower.any((c) => c.startsWith(token))) {
        score = 3;
      } else if (aliases.any((a) => colorsLower.contains(a))) {
        score = 2;
      } else if (sizeCompact.contains(tokenCompact) ||
          sizeLabel.contains(token)) {
        score = 3;
      }
      if (score == 0) return 0;
      total += score;
    }
    return total;
  }

  /// Matches every whitespace-separated token against name, category,
  /// orientation, size, and hidden color keywords.
  bool matchesQuery(String rawQuery) => searchScore(rawQuery) > 0;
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
  'News' => LucideIcons.newspaper,
  'Sports' => LucideIcons.layoutGrid,
  'Marriage Invitation' => LucideIcons.sparkles,
  'Birthdays' => LucideIcons.sticker,
  'Resume' => LucideIcons.layoutTemplate,
  _ => LucideIcons.square,
};

Color categoryTint(String category) => switch (category) {
  'News' => const Color(0xFFD62828),
  'Sports' => const Color(0xFF1D4ED8),
  'Marriage Invitation' => const Color(0xFFBE185D),
  'Birthdays' => const Color(0xFFEA580C),
  'Resume' => const Color(0xFF0F766E),
  _ => const Color(0xFF4B5563),
};

String? categoryImage(String category) => switch (category) {
  'News' => 'assets/categories/news.jpg',
  'Sports' => 'assets/categories/sports.jpg',
  'Marriage Invitation' => 'assets/categories/marriage.jpg',
  'Birthdays' => 'assets/categories/birthdays.jpg',
  'Resume' => 'assets/categories/resume.jpg',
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
  CanvasPreset('Instagram post', 1080, 1080),
  CanvasPreset('Story / Reel', 1080, 1920),
  CanvasPreset('Poster (A4)', 1240, 1754),
  CanvasPreset('Presentation', 1920, 1080),
  CanvasPreset('Video thumbnail', 1280, 720),
];

/// Template categories shown in Home and Templates.
const templateCategories = <String>[
  'News',
  'Sports',
  'Marriage Invitation',
  'Birthdays',
  'Resume',
];

/// Starter templates (populated from exact user-provided layouts).
final templates = <TemplateItem>[
  ...newsTemplates,
  ...marriageTemplates,
  ...resumeTemplates,
];
