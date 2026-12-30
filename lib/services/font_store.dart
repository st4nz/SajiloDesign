import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CustomFont {
  const CustomFont({
    required this.family,
    required this.label,
    required this.path,
  });

  final String family;
  final String label;
  final String path;

  Map<String, dynamic> toJson() => {
    'family': family,
    'label': label,
    'path': path,
  };

  factory CustomFont.fromJson(Map<String, dynamic> json) => CustomFont(
    family: json['family'] as String? ?? '',
    label: json['label'] as String? ?? 'Custom font',
    path: json['path'] as String? ?? '',
  );
}

/// Local-only custom font storage and engine registration via [FontLoader].
class FontStore {
  static const _key = 'custom_fonts_v1';
  static List<CustomFont> _fonts = [];
  static final Set<String> _loadedFamilies = {};
  static bool _loaded = false;

  static List<CustomFont> get fonts => List.unmodifiable(_fonts);

  static Future<Directory> _fontsDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/fonts');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<void> _register(String family, Uint8List bytes) async {
    if (_loadedFamilies.contains(family)) return;
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
    _loadedFamilies.add(family);
  }

  static Future<List<CustomFont>> _readSaved() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(CustomFont.fromJson)
          .where((f) => f.family.isNotEmpty && f.path.isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> _writeSaved(List<CustomFont> fonts) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(fonts.map((f) => f.toJson()).toList()),
    );
  }

  static Future<void>? _loadInFlight;

  /// Loads previously imported fonts from local storage into Flutter.
  /// Concurrent calls share one pass so a second load cannot overwrite a font
  /// imported while the first was still running. Subsequent calls after the
  /// initial load are no-ops unless [force] is true.
  static Future<void> loadAll({bool force = false}) {
    if (_loaded && !force) return Future<void>.value();
    return _loadInFlight ??= _loadAll().whenComplete(() {
      _loadInFlight = null;
    });
  }

  static Future<void> _loadAll() async {
    final saved = await _readSaved();
    final valid = <CustomFont>[];
    for (final font in saved) {
      final file = File(font.path);
      if (!await file.exists()) continue;
      try {
        await _register(font.family, await file.readAsBytes());
        valid.add(font);
      } catch (_) {
        // Skip unreadable or corrupt font files.
      }
    }
    // Keep fonts imported while this pass was in flight.
    final savedFamilies = {for (final font in saved) font.family};
    valid.addAll(_fonts.where((f) => !savedFamilies.contains(f.family)));
    _fonts = valid;
    _loaded = true;
    if (valid.length != saved.length) {
      await _writeSaved(valid);
    }
  }

  /// Opens the native file picker and imports a `.ttf` or `.otf` font locally.
  static Future<CustomFont?> importFromPicker() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Import font (.ttf or .otf)',
      type: FileType.custom,
      allowedExtensions: ['ttf', 'otf'],
    );
    if (picked == null) return null;
    final bytes = await picked.xFile.readAsBytes();
    return importBytes(fileName: picked.name, bytes: bytes);
  }

  /// Saves [bytes] under the app's local `fonts/` directory and registers it.
  static Future<CustomFont> importBytes({
    required String fileName,
    required Uint8List bytes,
    Directory? directoryOverride,
  }) async {
    final dot = fileName.lastIndexOf('.');
    final ext = dot >= 0 ? fileName.substring(dot + 1).toLowerCase() : '';
    if (ext != 'ttf' && ext != 'otf') {
      throw const FormatException(
        'Only .ttf and .otf font files are supported.',
      );
    }
    if (bytes.length < 12) {
      throw const FormatException('Font file is empty or invalid.');
    }

    final baseName = (dot > 0 ? fileName.substring(0, dot) : fileName).trim();
    final label = baseName.isEmpty
        ? 'Custom font'
        : baseName.replaceAll(RegExp(r'[_-]+'), ' ');
    final slug = label
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final family =
        'custom_${slug.isEmpty ? 'font' : slug}_${DateTime.now().microsecondsSinceEpoch}';

    await _register(family, bytes);

    final dir = directoryOverride ?? await _fontsDir();
    final dest = File('${dir.path}/$family.$ext');
    await dest.writeAsBytes(bytes, flush: true);

    final font = CustomFont(family: family, label: label, path: dest.path);
    _fonts = [..._fonts, font];
    await _writeSaved(_fonts);
    return font;
  }

  static Future<void> remove(CustomFont font) async {
    final file = File(font.path);
    if (await file.exists()) {
      await file.delete();
    }
    _fonts = _fonts.where((f) => f.family != font.family).toList();
    await _writeSaved(_fonts);
  }
}
