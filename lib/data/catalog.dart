import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';
import '../models/editor_element.dart';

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
final templates = <TemplateItem>[
  TemplateItem(
    name: 'News Template 1',
    category: 'News',
    width: 1080,
    height: 1350,
    color: const Color(0xFFC40D1E),
    backgroundColor: const Color(0xFFC40D1E),
    buildElements: (w, h, id) => [
      // Main background photo slot (full height so no seam below gradient).
      EditorElement(
        id: id(),
        type: ElementType.image,
        shape: ShapeType.rectangle,
        x: 0,
        y: 0,
        width: w,
        height: h,
        zIndex: 0,
        color: const Color(0xFFD9DEE3),
        imagePath: 'asset:assets/templates/images/news_1_bg.jpg',
        text: 'Add photo',
      ),
      // Bottom crimson fade overlay (locked so taps reach the photo slot).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: 0,
        y: h * 0.34,
        width: w,
        height: h * 0.66,
        zIndex: 1,
        locked: true,
        color: const Color(0x00C40D1E),
        gradientEndColor: const Color(0xFFC40D1E),
      ),
      // Inset circular photo slot on the left.
      EditorElement(
        id: id(),
        type: ElementType.image,
        shape: ShapeType.circle,
        x: w * 0.095,
        y: h * 0.305,
        width: w * 0.33,
        height: w * 0.33,
        zIndex: 2,
        color: const Color(0xFFF6C644),
        imagePath: 'asset:assets/templates/images/news_1_inset.png',
        strokeColor: Colors.white,
        strokeWidth: w * 0.014,
        text: 'Add photo',
      ),
      // Vertical white accent line.
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.105,
        y: h * 0.625,
        width: w * 0.006,
        height: h * 0.245,
        zIndex: 3,
        color: Colors.white,
      ),
      // Accent dot at top of line.
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.circle,
        x: w * 0.097,
        y: h * 0.617,
        width: w * 0.022,
        height: w * 0.022,
        zIndex: 4,
        color: Colors.white,
      ),
      // Headline.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.145,
        y: h * 0.60,
        width: w * 0.79,
        height: h * 0.165,
        zIndex: 5,
        text: 'तपाईंको मुख्य समाचार\nशीर्षक यहाँ लेख्नुहोस्',
        fontFamily: 'Mukta',
        fontSize: w * 0.072,
        bold: true,
        color: Colors.white,
        textAlign: 'left',
        lineHeight: 1.15,
      ),
      // Summary line.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.145,
        y: h * 0.768,
        width: w * 0.79,
        height: h * 0.115,
        zIndex: 6,
        text: 'छोटो विवरण र महत्त्वपूर्ण जानकारी\nयहाँ राख्नुहोस् — सम्पादन गर्न डबल-ट्याप गर्नुहोस्',
        fontFamily: 'Mukta',
        fontSize: w * 0.039,
        color: Colors.white,
        textAlign: 'left',
        lineHeight: 1.32,
      ),
    ],
  ),
  TemplateItem(
    name: 'News Template 2',
    category: 'News',
    width: 1080,
    height: 1350,
    color: const Color(0xFF111111),
    backgroundColor: const Color(0xFF000000),
    buildElements: (w, h, id) => [
      // Full-bleed background photo slot (no seam below gradient).
      EditorElement(
        id: id(),
        type: ElementType.image,
        shape: ShapeType.rectangle,
        x: 0,
        y: 0,
        width: w,
        height: h,
        zIndex: 0,
        color: const Color(0xFFD9DEE3),
        imagePath: 'asset:assets/templates/images/news_2_bg.jpeg',
        text: 'Add photo',
      ),
      // Smooth bottom black fade overlay (locked so taps reach the photo slot).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: 0,
        y: h * 0.56,
        width: w,
        height: h * 0.44,
        zIndex: 1,
        locked: true,
        color: const Color(0x00000000),
        gradientEndColor: const Color(0xFF000000),
      ),
      // Centered red horizontal accent bar.
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.365,
        y: h * 0.768,
        width: w * 0.27,
        height: h * 0.008,
        zIndex: 2,
        color: const Color(0xFFE01E26),
      ),
      // Centered bold white headline.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.07,
        y: h * 0.795,
        width: w * 0.86,
        height: h * 0.12,
        zIndex: 3,
        text: 'तपाईंको मुख्य समाचार\nशीर्षक यहाँ लेख्नुहोस् ।',
        fontFamily: 'Mukta',
        fontSize: w * 0.062,
        bold: true,
        color: Colors.white,
        textAlign: 'center',
        lineHeight: 1.22,
      ),
      // Centered brand name watermark.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.25,
        y: h * 0.922,
        width: w * 0.5,
        height: h * 0.045,
        zIndex: 4,
        text: 'Brand Name',
        fontFamily: 'Poppins',
        fontSize: w * 0.024,
        color: const Color(0xFFB3B3B3),
        textAlign: 'center',
      ),
    ],
  ),
  TemplateItem(
    name: 'News Template 3',
    category: 'News',
    width: 1080,
    height: 1350,
    color: const Color(0xFFE7B67B),
    backgroundColor: const Color(0xFFFFFFFF),
    buildElements: (w, h, id) => [
      // Full-bleed background photo slot.
      EditorElement(
        id: id(),
        type: ElementType.image,
        shape: ShapeType.rectangle,
        x: 0,
        y: 0,
        width: w,
        height: h,
        zIndex: 0,
        color: const Color(0xFFD9DEE3),
        imagePath: 'asset:assets/templates/images/news_3_bg.webp',
        text: 'Add photo',
      ),
      // Smooth bottom white fade overlay (locked so taps reach the photo slot).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: 0,
        y: h * 0.44,
        width: w,
        height: h * 0.56,
        zIndex: 1,
        locked: true,
        color: const Color(0x00FFFFFF),
        gradientEndColor: const Color(0xFFFFFFFF),
      ),
      // Thin warm editorial border frame (locked transparent pass-through).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.045,
        y: h * 0.04,
        width: w * 0.91,
        height: h * 0.92,
        zIndex: 2,
        locked: true,
        color: Colors.transparent,
        strokeColor: const Color(0xFFE7B67B),
        strokeWidth: w * 0.0055,
      ),
      // Top-right red date badge.
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.65,
        y: h * 0.072,
        width: w * 0.255,
        height: h * 0.056,
        zIndex: 3,
        color: const Color(0xFFE63930),
      ),
      // Editable Nepali date label inside badge.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.65,
        y: h * 0.072,
        width: w * 0.255,
        height: h * 0.056,
        zIndex: 4,
        text: '१६ भाद्र, २०८३',
        fontFamily: 'Mukta',
        fontSize: w * 0.036,
        bold: true,
        color: Colors.white,
        textAlign: 'center',
      ),
      // Centered dark editorial headline.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.08,
        y: h * 0.545,
        width: w * 0.84,
        height: h * 0.29,
        zIndex: 5,
        text: 'तपाईंको मुख्य समाचार\nशीर्षक यहाँ लेख्नुहोस्\nछोटो विवरण सहित',
        fontFamily: 'NotoSerifDevanagari',
        fontSize: w * 0.084,
        color: const Color(0xFF141414),
        textAlign: 'center',
        lineHeight: 1.2,
      ),
      // Footer CTA left text.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.14,
        y: h * 0.862,
        width: w * 0.42,
        height: h * 0.05,
        zIndex: 6,
        text: 'समाचारको लिंक  →',
        fontFamily: 'Mukta',
        fontSize: w * 0.042,
        color: const Color(0xFF1E1E1E),
        textAlign: 'right',
      ),
      // Footer CTA accent text.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.575,
        y: h * 0.862,
        width: w * 0.26,
        height: h * 0.05,
        zIndex: 7,
        text: 'कमेन्टमा',
        fontFamily: 'Mukta',
        fontSize: w * 0.042,
        bold: true,
        color: const Color(0xFFD62839),
        textAlign: 'left',
      ),
    ],
  ),
  TemplateItem(
    name: 'News Template 4',
    category: 'News',
    width: 1080,
    height: 1350,
    color: const Color(0xFFF03A24),
    backgroundColor: const Color(0xFF000000),
    buildElements: (w, h, id) => [
      // Full-bleed background photo slot.
      EditorElement(
        id: id(),
        type: ElementType.image,
        shape: ShapeType.rectangle,
        x: 0,
        y: 0,
        width: w,
        height: h,
        zIndex: 0,
        color: const Color(0xFF7A6D63),
        imagePath: 'asset:assets/templates/images/news_4_bg.jpg',
        text: 'Add photo',
      ),
      // Smooth bottom black fade overlay (locked so taps reach the photo slot).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: 0,
        y: h * 0.44,
        width: w,
        height: h * 0.56,
        zIndex: 1,
        locked: true,
        color: const Color(0x00000000),
        gradientEndColor: const Color(0xFF000000),
      ),
      // Bold red-orange opening quotation mark.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.30,
        y: h * 0.515,
        width: w * 0.40,
        height: h * 0.145,
        zIndex: 2,
        text: '“',
        fontFamily: 'Poppins',
        fontSize: w * 0.24,
        bold: true,
        color: const Color(0xFFF03A24),
        textAlign: 'center',
        lineHeight: 0.9,
      ),
      // Centered quote headline.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.08,
        y: h * 0.66,
        width: w * 0.84,
        height: h * 0.15,
        zIndex: 3,
        text: 'तपाईंको मुख्य भनाइ वा उद्धरण\nयहाँ दुई लाइनमा लेख्नुहोस्',
        fontFamily: 'Mukta',
        fontSize: w * 0.064,
        color: Colors.white,
        textAlign: 'center',
        lineHeight: 1.22,
      ),
      // Two-tone accent bar (red segment).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.31,
        y: h * 0.835,
        width: w * 0.12,
        height: h * 0.008,
        zIndex: 4,
        color: const Color(0xFFF03A24),
      ),
      // Two-tone accent bar (yellow segment).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.43,
        y: h * 0.835,
        width: w * 0.26,
        height: h * 0.008,
        zIndex: 5,
        color: const Color(0xFFF5B700),
      ),
      // Speaker name.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.15,
        y: h * 0.858,
        width: w * 0.70,
        height: h * 0.05,
        zIndex: 6,
        text: 'वक्ताको नाम',
        fontFamily: 'Mukta',
        fontSize: w * 0.044,
        bold: true,
        color: Colors.white,
        textAlign: 'center',
      ),
      // Speaker role / title.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.20,
        y: h * 0.908,
        width: w * 0.60,
        height: h * 0.04,
        zIndex: 7,
        text: 'पद वा परिचय',
        fontFamily: 'Mukta',
        fontSize: w * 0.028,
        color: const Color(0xFFCCCCCC),
        textAlign: 'center',
      ),
    ],
  ),
  TemplateItem(
    name: 'News Template 5',
    category: 'News',
    width: 1080,
    height: 1350,
    color: const Color(0xFFFF0D0D),
    backgroundColor: const Color(0xFF000000),
    buildElements: (w, h, id) => [
      // Full-bleed background photo slot.
      EditorElement(
        id: id(),
        type: ElementType.image,
        shape: ShapeType.rectangle,
        x: 0,
        y: 0,
        width: w,
        height: h,
        zIndex: 0,
        color: const Color(0xFF4A4E44),
        imagePath: 'asset:assets/templates/images/news_5_bg.webp',
        text: 'Add photo',
      ),
      // Smooth bottom black fade overlay (locked so taps reach the photo slot).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: 0,
        y: h * 0.45,
        width: w,
        height: h * 0.55,
        zIndex: 1,
        locked: true,
        color: const Color(0x00000000),
        gradientEndColor: const Color(0xFF000000),
      ),
      // Centered red tag badge.
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.315,
        y: h * 0.595,
        width: w * 0.37,
        height: h * 0.068,
        zIndex: 2,
        color: const Color(0xFFFF0D0D),
      ),
      // Editable tag label inside badge.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.315,
        y: h * 0.595,
        width: w * 0.37,
        height: h * 0.068,
        zIndex: 3,
        text: 'Fake News',
        fontFamily: 'Poppins',
        fontSize: w * 0.048,
        bold: true,
        color: Colors.white,
        textAlign: 'center',
      ),
      // Centered 3-line fact-check headline.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.075,
        y: h * 0.695,
        width: w * 0.85,
        height: h * 0.22,
        zIndex: 4,
        text: 'सामाजिक सञ्जालमा भाइरल भएको\nयो तस्बिर र दाबी सत्य नभएको\nतथ्य जाँचबाट पुष्टि भएको छ।',
        fontFamily: 'Mukta',
        fontSize: w * 0.056,
        bold: true,
        color: Colors.white,
        textAlign: 'center',
        lineHeight: 1.3,
      ),
    ],
  ),
  TemplateItem(
    name: 'News Template 6',
    category: 'News',
    width: 1200,
    height: 634,
    color: const Color(0xFFD51335),
    backgroundColor: const Color(0xFFF1EEF5),
    buildElements: (w, h, id) => [
      // Top vertical crimson ribbon behind the portrait.
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.1435,
        y: 0,
        width: w * 0.1365,
        height: h * 0.42,
        zIndex: 0,
        locked: true,
        color: const Color(0xFFD51335),
      ),
      // Bottom vertical amber ribbon below the frame.
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.1435,
        y: h * 0.82,
        width: w * 0.1365,
        height: h * 0.18,
        zIndex: 1,
        locked: true,
        color: const Color(0xFFFF9800),
      ),
      // Top frame border (crimson segment, left of opening quote mark).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.015,
        y: h * 0.115,
        width: w * 0.630,
        height: h * 0.010,
        zIndex: 2,
        locked: true,
        color: const Color(0xFFD51335),
      ),
      // Top frame border (amber segment, right of opening quote mark).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.728,
        y: h * 0.115,
        width: w * 0.214,
        height: h * 0.010,
        zIndex: 3,
        locked: true,
        color: const Color(0xFFFF9800),
      ),
      // Right frame border (amber).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.9365,
        y: h * 0.115,
        width: w * 0.0055,
        height: h * 0.715,
        zIndex: 4,
        locked: true,
        color: const Color(0xFFFF9800),
      ),
      // Bottom frame border (amber).
      EditorElement(
        id: id(),
        type: ElementType.shape,
        shape: ShapeType.rectangle,
        x: w * 0.015,
        y: h * 0.820,
        width: w * 0.927,
        height: h * 0.010,
        zIndex: 5,
        locked: true,
        color: const Color(0xFFFF9800),
      ),
      // Circular portrait photo slot with crimson ring.
      EditorElement(
        id: id(),
        type: ElementType.image,
        shape: ShapeType.circle,
        x: w * 0.10225,
        y: h * 0.215,
        width: w * 0.219,
        height: w * 0.219,
        zIndex: 6,
        color: const Color(0xFFD9DEE3),
        imagePath: 'asset:assets/templates/images/news_6_portrait.png',
        strokeColor: const Color(0xFFD51335),
        strokeWidth: w * 0.0085,
        text: 'Add photo',
      ),
      // Bold opening double-quote mark sitting in the top border gap.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.635,
        y: h * 0.04,
        width: w * 0.103,
        height: h * 0.175,
        zIndex: 7,
        text: '“',
        fontFamily: 'Poppins',
        fontSize: w * 0.115,
        bold: true,
        color: const Color(0xFF111111),
        textAlign: 'center',
        lineHeight: 0.9,
      ),
      // Speaker name centered below the circular portrait.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.03,
        y: h * 0.648,
        width: w * 0.3635,
        height: h * 0.11,
        zIndex: 8,
        text: 'इन्जिनियर रस्मिता कँडेल',
        fontFamily: 'Mukta',
        fontSize: w * 0.032,
        color: const Color(0xFF1A1A1A),
        textAlign: 'center',
      ),
      // Multi-line centered quote body.
      EditorElement(
        id: id(),
        type: ElementType.text,
        x: w * 0.37,
        y: h * 0.21,
        width: w * 0.525,
        height: h * 0.54,
        zIndex: 9,
        text: 'सुरक्षा परीक्षणको नतिजा स्पष्ट छ,\nहामीले आजै काम रोकेर जग\nबलियो बनाउनुपर्छ, नत्र पहिलो\nमनसुनसँगै जनतालाई जवाफ\nदिनुपर्ने अवस्था आउनेछ ।',
        fontFamily: 'Mukta',
        fontSize: w * 0.036,
        color: const Color(0xFF1A1A1A),
        textAlign: 'center',
        lineHeight: 1.42,
      ),
    ],
  ),
];
