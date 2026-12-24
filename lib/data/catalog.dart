import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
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
    required this.name,
    required this.category,
    required this.width,
    required this.height,
    required this.color,
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.buildElements,
  });

  final String name;
  final String category;
  final int width;
  final int height;
  final Color color;
  final Color backgroundColor;
  final List<EditorElement> Function(double w, double h, String Function() id)?
  buildElements;

  String get sizeLabel => '$width × $height';

  IconData get icon => categoryIcon(category);
}

IconData categoryIcon(String category) => switch (category) {
  'News' => PhosphorIconsRegular.article,
  'Sports' => PhosphorIconsRegular.squaresFour,
  'Marriage Invitation' => PhosphorIconsRegular.sparkle,
  'Birthdays' => PhosphorIconsRegular.sticker,
  'Resume' => PhosphorIconsRegular.layout,
  _ => PhosphorIconsRegular.square,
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
  });

  final String label;
  final String? family;
  final bool variableWeight;
}

/// Bundled open-licensed Devanagari + Latin fonts (see THIRD_PARTY_NOTICES.md).
const editorFonts = <FontOption>[
  FontOption(label: 'System', family: null),
  FontOption(label: 'Mukta', family: 'Mukta'),
  FontOption(label: 'Poppins', family: 'Poppins'),
  FontOption(
    label: 'Noto Sans Devanagari',
    family: 'NotoSansDevanagari',
    variableWeight: true,
  ),
  FontOption(
    label: 'Noto Serif Devanagari',
    family: 'NotoSerifDevanagari',
    variableWeight: true,
  ),
  FontOption(label: 'Yatra One', family: 'YatraOne'),
  FontOption(label: 'Khand', family: 'Khand'),
  FontOption(label: 'Rozha One', family: 'RozhaOne'),
  FontOption(label: 'Kalam', family: 'Kalam'),
  FontOption(label: 'Hind', family: 'Hind'),
  FontOption(label: 'Martel', family: 'Martel'),
  FontOption(label: 'Baloo 2', family: 'Baloo2', variableWeight: true),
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
