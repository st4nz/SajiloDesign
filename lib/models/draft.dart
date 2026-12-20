import 'package:flutter/material.dart';

import 'editor_element.dart';

class Draft {
  Draft({
    required this.id,
    required this.title,
    required this.width,
    required this.height,
    required this.createdAt,
    DateTime? updatedAt,
    this.category,
    this.elements = const [],
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.backgroundGradientEnd,
    this.backgroundImagePath,
  }) : updatedAt = updatedAt ?? createdAt;

  final String id;
  final String title;
  final int width;
  final int height;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? category;
  final List<EditorElement> elements;
  final Color backgroundColor;
  final Color? backgroundGradientEnd;
  final String? backgroundImagePath;

  String get sizeLabel => '$width × $height';

  Draft copyWith({
    String? title,
    DateTime? updatedAt,
    String? category,
    List<EditorElement>? elements,
    Color? backgroundColor,
    Color? backgroundGradientEnd,
    bool clearBackgroundGradient = false,
    String? backgroundImagePath,
    bool clearBackgroundImage = false,
  }) => Draft(
    id: id,
    title: title ?? this.title,
    width: width,
    height: height,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    category: category ?? this.category,
    elements: elements ?? this.elements,
    backgroundColor: backgroundColor ?? this.backgroundColor,
    backgroundGradientEnd: clearBackgroundGradient
        ? null
        : backgroundGradientEnd ?? this.backgroundGradientEnd,
    backgroundImagePath: clearBackgroundImage
        ? null
        : backgroundImagePath ?? this.backgroundImagePath,
  );

  factory Draft.fromJson(Map<String, dynamic> json) {
    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now();
    return Draft(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled design',
      width: (json['width'] as num?)?.toInt() ?? 1080,
      height: (json['height'] as num?)?.toInt() ?? 1080,
      createdAt: createdAt,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? createdAt,
      category: json['category'] as String?,
      elements: decodeElements(json['elements']),
      backgroundColor: json['backgroundColor'] == null
          ? const Color(0xFFFFFFFF)
          : Color(json['backgroundColor'] as int),
      backgroundGradientEnd: json['backgroundGradientEnd'] == null
          ? null
          : Color(json['backgroundGradientEnd'] as int),
      backgroundImagePath: json['backgroundImagePath'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'width': width,
    'height': height,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    if (category != null) 'category': category,
    'elements': elements.map((e) => e.toJson()).toList(),
    'backgroundColor': backgroundColor.toARGB32(),
    if (backgroundGradientEnd != null)
      'backgroundGradientEnd': backgroundGradientEnd!.toARGB32(),
    if (backgroundImagePath != null) 'backgroundImagePath': backgroundImagePath,
  };
}
