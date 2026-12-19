import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';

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
  });

  final String name;
  final String category;
  final int width;
  final int height;
  final Color color;

  String get sizeLabel => '$width × $height';

  IconData get icon => switch (category) {
    'Story' => PhosphorIconsRegular.deviceMobile,
    'Poster' => PhosphorIconsRegular.article,
    'Presentation' => PhosphorIconsRegular.presentation,
    'Menu' => PhosphorIconsRegular.forkKnife,
    'Video' => PhosphorIconsFill.playCircle,
    _ => PhosphorIconsRegular.square,
  };
}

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
];

const canvasPresets = <CanvasPreset>[
  CanvasPreset('Instagram post', 1080, 1080),
  CanvasPreset('Story / Reel', 1080, 1920),
  CanvasPreset('Poster (A4)', 1240, 1754),
  CanvasPreset('Presentation', 1920, 1080),
  CanvasPreset('Video thumbnail', 1280, 720),
];

const templates = <TemplateItem>[
  TemplateItem(
    name: 'Bakery Sale Post',
    category: 'Social post',
    width: 1080,
    height: 1080,
    color: Color(0xFFE8833A),
  ),
  TemplateItem(
    name: 'Summer Story',
    category: 'Story',
    width: 1080,
    height: 1920,
    color: Color(0xFFEC5F8F),
  ),
  TemplateItem(
    name: 'Music Event Poster',
    category: 'Poster',
    width: 1240,
    height: 1754,
    color: Color(0xFF6C3CE9),
  ),
  TemplateItem(
    name: 'Portfolio Cover',
    category: 'Presentation',
    width: 1920,
    height: 1080,
    color: Color(0xFF2F6FED),
  ),
  TemplateItem(
    name: 'Coffee Shop Menu',
    category: 'Menu',
    width: 1240,
    height: 1754,
    color: Color(0xFF8A5A2B),
  ),
  TemplateItem(
    name: 'New Arrival Post',
    category: 'Social post',
    width: 1080,
    height: 1080,
    color: Color(0xFF0FA3A3),
  ),
  TemplateItem(
    name: 'Fitness Class Story',
    category: 'Story',
    width: 1080,
    height: 1920,
    color: Color(0xFF43AA8B),
  ),
  TemplateItem(
    name: 'Workshop Thumbnail',
    category: 'Video',
    width: 1280,
    height: 720,
    color: Color(0xFFEF476F),
  ),
];
