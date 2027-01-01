import 'package:flutter/material.dart';

import 'editor_element.dart';

/// One canvas page inside a multi-page [Draft]. Page 0 mirrors the draft's
/// top-level `elements` and `background*` fields so existing previews, tests,
/// and saved JSON remain backwards-compatible.
class CanvasPage {
  CanvasPage({
    this.elements = const [],
    this.backgroundColor = const Color(0xFFFFFFFF),
    this.backgroundGradientEnd,
    this.backgroundImagePath,
    this.audioPath,
    this.audioLabel,
    this.audioVolume = 1.0,
  });

  final List<EditorElement> elements;
  final Color backgroundColor;
  final Color? backgroundGradientEnd;
  final String? backgroundImagePath;
  final String? audioPath;
  final String? audioLabel;
  final double audioVolume;

  CanvasPage copy() => CanvasPage(
    elements: elements.map((e) => e.copy()).toList(),
    backgroundColor: backgroundColor,
    backgroundGradientEnd: backgroundGradientEnd,
    backgroundImagePath: backgroundImagePath,
    audioPath: audioPath,
    audioLabel: audioLabel,
    audioVolume: audioVolume,
  );

  factory CanvasPage.fromJson(Map<String, dynamic> json) => CanvasPage(
    elements: decodeElements(json['elements']),
    backgroundColor: json['backgroundColor'] == null
        ? const Color(0xFFFFFFFF)
        : Color(json['backgroundColor'] as int),
    backgroundGradientEnd: json['backgroundGradientEnd'] == null
        ? null
        : Color(json['backgroundGradientEnd'] as int),
    backgroundImagePath: migrateTemplateImagePath(json['backgroundImagePath'] as String?),
    audioPath: json['audioPath'] as String?,
    audioLabel: json['audioLabel'] as String?,
    audioVolume: ((json['audioVolume'] as num?)?.toDouble() ?? 1.0).clamp(
      0.0,
      1.0,
    ),
  );

  Map<String, dynamic> toJson() => {
    'elements': elements.map((e) => e.toJson()).toList(),
    'backgroundColor': backgroundColor.toARGB32(),
    if (backgroundGradientEnd != null)
      'backgroundGradientEnd': backgroundGradientEnd!.toARGB32(),
    if (backgroundImagePath != null) 'backgroundImagePath': backgroundImagePath,
    if (audioPath != null) 'audioPath': audioPath,
    if (audioLabel != null) 'audioLabel': audioLabel,
    if (audioVolume != 1.0) 'audioVolume': audioVolume,
  };
}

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
    this.audioPath,
    this.audioLabel,
    this.audioVolume = 1.0,
    this.extraPages = const [],
    this.starred = false,
  }) : updatedAt = updatedAt ?? createdAt;

  static const String untitledTitle = 'Untitled Design';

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
  final String? audioPath;
  final String? audioLabel;
  final double audioVolume;
  final List<CanvasPage> extraPages;
  final bool starred;

  String get sizeLabel => '$width × $height';

  int get pageCount => 1 + extraPages.length;

  List<CanvasPage> get pages => [
    CanvasPage(
      elements: elements,
      backgroundColor: backgroundColor,
      backgroundGradientEnd: backgroundGradientEnd,
      backgroundImagePath: backgroundImagePath,
      audioPath: audioPath,
      audioLabel: audioLabel,
      audioVolume: audioVolume,
    ),
    ...extraPages,
  ];

  /// Returns a copy of [base] whose page 0 mirrors top-level fields and
  /// remaining pages live in [extraPages].
  static Draft fromPages(
    Draft base,
    List<CanvasPage> pages, {
    DateTime? updatedAt,
  }) {
    final first = pages.isEmpty ? CanvasPage() : pages.first;
    final rest = pages.length > 1
        ? pages.sublist(1).map((p) => p.copy()).toList()
        : const <CanvasPage>[];
    return base.copyWith(
      updatedAt: updatedAt,
      elements: first.elements.map((e) => e.copy()).toList(),
      backgroundColor: first.backgroundColor,
      backgroundGradientEnd: first.backgroundGradientEnd,
      clearBackgroundGradient: first.backgroundGradientEnd == null,
      backgroundImagePath: first.backgroundImagePath,
      clearBackgroundImage: first.backgroundImagePath == null,
      audioPath: first.audioPath,
      audioLabel: first.audioLabel,
      audioVolume: first.audioVolume,
      clearAudio: first.audioPath == null,
      extraPages: rest,
    );
  }

  /// Returns an independent deep copy with a fresh id and timestamps.
  Draft duplicate({String? id, String? title, DateTime? now}) {
    final stamp = now ?? DateTime.now();
    return Draft(
      id: id ?? stamp.microsecondsSinceEpoch.toString(),
      title: title ?? this.title,
      width: width,
      height: height,
      category: category,
      createdAt: stamp,
      updatedAt: stamp,
      backgroundColor: backgroundColor,
      backgroundGradientEnd: backgroundGradientEnd,
      backgroundImagePath: backgroundImagePath,
      elements: elements.map((e) => e.copy()).toList(),
      extraPages: extraPages.map((p) => p.copy()).toList(),
    );
  }

  Draft copyWith({
    String? title,
    int? width,
    int? height,
    DateTime? updatedAt,
    String? category,
    List<EditorElement>? elements,
    Color? backgroundColor,
    Color? backgroundGradientEnd,
    bool clearBackgroundGradient = false,
    String? backgroundImagePath,
    bool clearBackgroundImage = false,
    String? audioPath,
    String? audioLabel,
    double? audioVolume,
    bool clearAudio = false,
    List<CanvasPage>? extraPages,
    bool? starred,
  }) => Draft(
    id: id,
    title: title ?? this.title,
    width: width ?? this.width,
    height: height ?? this.height,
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
    audioPath: clearAudio ? null : audioPath ?? this.audioPath,
    audioLabel: clearAudio ? null : audioLabel ?? this.audioLabel,
    audioVolume: clearAudio ? 1.0 : audioVolume ?? this.audioVolume,
    extraPages: extraPages ?? this.extraPages,
    starred: starred ?? this.starred,
  );

  factory Draft.fromJson(Map<String, dynamic> json) {
    final createdAt =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now();
    final rawExtra = json['extraPages'];
    final extraPages = rawExtra is List
        ? rawExtra
              .whereType<Map>()
              .map((m) => CanvasPage.fromJson(Map<String, dynamic>.from(m)))
              .toList()
        : const <CanvasPage>[];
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
      backgroundImagePath: migrateTemplateImagePath(json['backgroundImagePath'] as String?),
      audioPath: json['audioPath'] as String?,
      audioLabel: json['audioLabel'] as String?,
      audioVolume: ((json['audioVolume'] as num?)?.toDouble() ?? 1.0).clamp(
        0.0,
        1.0,
      ),
      extraPages: extraPages,
      starred: json['starred'] as bool? ?? false,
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
    if (audioPath != null) 'audioPath': audioPath,
    if (audioLabel != null) 'audioLabel': audioLabel,
    if (audioVolume != 1.0) 'audioVolume': audioVolume,
    if (extraPages.isNotEmpty)
      'extraPages': extraPages.map((p) => p.toJson()).toList(),
    if (starred) 'starred': true,
  };
}
