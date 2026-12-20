import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
import '../models/editor_element.dart';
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

  IconData get icon => switch (category) {
    'News' => PhosphorIconsRegular.article,
    'Sports' => PhosphorIconsRegular.squaresFour,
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

/// Template categories shown in Home and Templates.
const templateCategories = <String>['News', 'Sports'];

/// Starter templates (populated from exact user-provided layouts).
final templates = <TemplateItem>[...newsTemplates];
