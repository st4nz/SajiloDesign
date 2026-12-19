import 'package:flutter/material.dart';

import 'editor_element.dart';

class Draft {
  const Draft({
    required this.id,
    required this.title,
    required this.width,
    required this.height,
    required this.createdAt,
    this.elements = const [],
    this.backgroundColor = const Color(0xFFFFFFFF),
  });

  final String id;
  final String title;
  final int width;
  final int height;
  final DateTime createdAt;
  final List<EditorElement> elements;
  final Color backgroundColor;

  String get sizeLabel => '$width × $height';

  Draft copyWith({
    String? title,
    List<EditorElement>? elements,
    Color? backgroundColor,
  }) =>
      Draft(
        id: id,
        title: title ?? this.title,
        width: width,
        height: height,
        createdAt: createdAt,
        elements: elements ?? this.elements,
        backgroundColor: backgroundColor ?? this.backgroundColor,
      );

  factory Draft.fromJson(Map<String, dynamic> json) {
    return Draft(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? 'Untitled design',
      width: (json['width'] as num?)?.toInt() ?? 1080,
      height: (json['height'] as num?)?.toInt() ?? 1080,
      createdAt:
          DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      elements: decodeElements(json['elements']),
      backgroundColor: json['backgroundColor'] == null
          ? const Color(0xFFFFFFFF)
          : Color(json['backgroundColor'] as int),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'width': width,
    'height': height,
    'createdAt': createdAt.toIso8601String(),
    'elements': elements.map((e) => e.toJson()).toList(),
    'backgroundColor': backgroundColor.toARGB32(),
  };
}
