import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local-only brand kit: saved name, palette colors, default fonts, and logo
/// file paths stored in `shared_preferences`.
class BrandKit {
  const BrandKit({
    this.name = 'My Brand',
    this.colors = const [],
    this.headingFont,
    this.bodyFont,
    this.logoPaths = const [],
  });

  final String name;
  final List<Color> colors;
  final String? headingFont;
  final String? bodyFont;
  final List<String> logoPaths;

  bool get isEmpty =>
      colors.isEmpty &&
      headingFont == null &&
      bodyFont == null &&
      logoPaths.isEmpty;

  BrandKit copyWith({
    String? name,
    List<Color>? colors,
    String? headingFont,
    bool clearHeadingFont = false,
    String? bodyFont,
    bool clearBodyFont = false,
    List<String>? logoPaths,
  }) => BrandKit(
    name: name ?? this.name,
    colors: colors ?? this.colors,
    headingFont: clearHeadingFont ? null : headingFont ?? this.headingFont,
    bodyFont: clearBodyFont ? null : bodyFont ?? this.bodyFont,
    logoPaths: logoPaths ?? this.logoPaths,
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'colors': [for (final c in colors) c.toARGB32()],
    if (headingFont != null) 'headingFont': headingFont,
    if (bodyFont != null) 'bodyFont': bodyFont,
    if (logoPaths.isNotEmpty) 'logoPaths': logoPaths,
  };

  factory BrandKit.fromJson(Map<String, dynamic> json) => BrandKit(
    name: (json['name'] as String?)?.trim().isNotEmpty == true
        ? (json['name'] as String).trim()
        : 'My Brand',
    colors: json['colors'] is List
        ? [
            for (final v in json['colors'] as List)
              if (v is int) Color(v),
          ]
        : const [],
    headingFont: json['headingFont'] as String?,
    bodyFont: json['bodyFont'] as String?,
    logoPaths: json['logoPaths'] is List
        ? [
            for (final p in json['logoPaths'] as List)
              if (p is String && p.isNotEmpty) p,
          ]
        : const [],
  );
}

class BrandKitStore {
  static const _key = 'brand_kit_v1';

  static final ValueNotifier<BrandKit> notifier = ValueNotifier<BrandKit>(
    const BrandKit(),
  );

  static BrandKit get current => notifier.value;

  static Future<BrandKit> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      notifier.value = const BrandKit();
      return notifier.value;
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        notifier.value = BrandKit.fromJson(decoded);
      }
    } catch (_) {
      notifier.value = const BrandKit();
    }
    return notifier.value;
  }

  static Future<void> save(BrandKit kit) async {
    notifier.value = kit;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(kit.toJson()));
  }

  static Future<void> addColor(Color color) async {
    final argb = color.toARGB32();
    if (current.colors.any((c) => c.toARGB32() == argb)) return;
    await save(current.copyWith(colors: [...current.colors, color]));
  }

  static Future<void> removeColor(Color color) async {
    final argb = color.toARGB32();
    await save(
      current.copyWith(
        colors: current.colors.where((c) => c.toARGB32() != argb).toList(),
      ),
    );
  }

  static Future<void> addLogo(String path) async {
    if (path.isEmpty || current.logoPaths.contains(path)) return;
    await save(current.copyWith(logoPaths: [...current.logoPaths, path]));
  }

  static Future<void> removeLogo(String path) async {
    await save(
      current.copyWith(
        logoPaths: current.logoPaths.where((p) => p != path).toList(),
      ),
    );
  }

  static Future<void> reset() => save(const BrandKit());
}
