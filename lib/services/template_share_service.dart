import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color, Rect;

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/draft.dart';
import '../models/editor_element.dart';

/// Portable JSON export/import for user-created designs and templates.
///
/// Format (`sajilo_template` v1): stores canvas dimensions, backgrounds, all
/// pages/elements, and embeds local image files as base64 so shared files work
/// offline on any device. Bundled `asset:` paths stay as lightweight references.
class TemplateShareService {
  static const String format = 'sajilo_template';
  static const int version = 1;
  static const String fileSuffix = '.sajilo.json';
  static const String _embeddedPrefix = 'embedded:';

  /// Turns an arbitrary title into a clean filename stem.
  static String safeFilename(String title) {
    final cleaned = title
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'template' : cleaned;
  }

  /// Encodes [draft] into a portable JSON string, embedding any local image
  /// files referenced by elements or page backgrounds.
  static Future<String> encodeTemplate(
    Draft draft, {
    String? name,
    String? category,
  }) async {
    final assets = <String, Map<String, String>>{};
    final pathToKey = <String, String>{};
    var nextAssetIndex = 0;

    Future<String?> rewritePath(String? path) async {
      if (path == null || path.isEmpty) return path;
      if (path.startsWith('asset:') ||
          path.startsWith('http://') ||
          path.startsWith('https://') ||
          path.startsWith(_embeddedPrefix)) {
        return path;
      }
      final existing = pathToKey[path];
      if (existing != null) return existing;

      final file = File(path);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      final key = 'img_${nextAssetIndex++}';
      final dot = path.lastIndexOf('.');
      final ext = (dot > 0 && path.length - dot <= 5)
          ? path.substring(dot).toLowerCase()
          : '.png';
      assets[key] = {
        'ext': ext,
        'data': base64Encode(bytes),
      };
      final token = '$_embeddedPrefix$key';
      pathToKey[path] = token;
      return token;
    }

    Future<Map<String, dynamic>> encodePage(CanvasPage page) async {
      final encodedElements = <Map<String, dynamic>>[];
      for (final element in page.elements) {
        final json = element.toJson();
        if (json['imagePath'] is String) {
          final rewritten = await rewritePath(json['imagePath'] as String);
          if (rewritten == null) {
            json.remove('imagePath');
          } else {
            json['imagePath'] = rewritten;
          }
        }
        encodedElements.add(json);
      }
      final bgImage = await rewritePath(page.backgroundImagePath);
      return {
        'elements': encodedElements,
        'backgroundColor': page.backgroundColor.toARGB32(),
        if (page.backgroundGradientEnd != null)
          'backgroundGradientEnd': page.backgroundGradientEnd!.toARGB32(),
        'backgroundImagePath': ?bgImage,
      };
    }

    final allPages = draft.pages;
    final firstPage = await encodePage(allPages.first);
    final extraPages = <Map<String, dynamic>>[];
    for (var i = 1; i < allPages.length; i++) {
      extraPages.add(await encodePage(allPages[i]));
    }

    final payload = <String, dynamic>{
      'format': format,
      'version': version,
      'name': (name ?? draft.title).trim().isEmpty
          ? Draft.untitledTitle
          : (name ?? draft.title).trim(),
      if ((category ?? draft.category)?.isNotEmpty ?? false)
        'category': category ?? draft.category,
      'width': draft.width,
      'height': draft.height,
      'backgroundColor': firstPage['backgroundColor'],
      if (firstPage['backgroundGradientEnd'] != null)
        'backgroundGradientEnd': firstPage['backgroundGradientEnd'],
      if (firstPage['backgroundImagePath'] != null)
        'backgroundImagePath': firstPage['backgroundImagePath'],
      'elements': firstPage['elements'],
      if (extraPages.isNotEmpty) 'extraPages': extraPages,
      if (assets.isNotEmpty) 'assets': assets,
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Decodes a portable template JSON string back into a ready-to-edit [Draft],
  /// writing any embedded images into [uploadsDir] (defaults to app `uploads/`).
  static Future<Draft> decodeTemplate(
    String rawJson, {
    Directory? uploadsDir,
    String? newId,
    DateTime? now,
  }) async {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Template file must be a JSON object.');
    }
    if (decoded['format'] != format) {
      throw const FormatException('Not a valid SajiloDesign template file.');
    }
    const maxSide = 8192;
    const maxTotalAssetBytes = 25 * 1024 * 1024;
    final width = (decoded['width'] as num?)?.toInt() ?? 0;
    final height = (decoded['height'] as num?)?.toInt() ?? 0;
    if (width <= 0 || height <= 0 || width > maxSide || height > maxSide) {
      throw const FormatException('Template has invalid canvas dimensions.');
    }

    final restoredPaths = <String, String>{};
    final rawAssets = decoded['assets'];
    if (rawAssets is Map<String, dynamic> && rawAssets.isNotEmpty) {
      final targetDir = uploadsDir ?? await _defaultUploadsDir();
      await targetDir.create(recursive: true);
      final stamp = (now ?? DateTime.now()).microsecondsSinceEpoch;
      var restoredIndex = 0;
      var totalBytes = 0;
      for (final entry in rawAssets.entries) {
        final assetMap = entry.value;
        if (assetMap is! Map<String, dynamic>) continue;
        final data = assetMap['data'];
        if (data is! String || data.isEmpty) continue;
        final decodedBytes = base64Decode(data);
        totalBytes += decodedBytes.length;
        if (totalBytes > maxTotalAssetBytes) {
          throw const FormatException('Template embedded images are too large.');
        }
        final rawExt = (assetMap['ext'] as String?) ?? '.png';
        final ext = RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(rawExt.toLowerCase())
            ? rawExt.toLowerCase()
            : '.png';
        final outFile = File(
          '${targetDir.path}/tpl_${stamp}_img_${restoredIndex++}$ext',
        );
        await outFile.writeAsBytes(decodedBytes, flush: true);
        restoredPaths['$_embeddedPrefix${entry.key}'] = outFile.path;
      }
    }

    String? restorePath(Object? value) {
      if (value is! String || value.isEmpty) return null;
      if (value.startsWith(_embeddedPrefix)) {
        return restoredPaths[value];
      }
      if (value.startsWith('asset:')) {
        return value;
      }
      // Drop arbitrary local paths and remote URLs from untrusted templates.
      return null;
    }

    List<EditorElement> restoreElements(Object? raw) {
      final list = decodeElements(raw);
      for (final el in list) {
        if (el.imagePath != null) {
          el.imagePath = restorePath(el.imagePath);
        }
      }
      return list;
    }

    final rawExtra = decoded['extraPages'];
    final extraPages = <CanvasPage>[];
    if (rawExtra is List) {
      for (final entry in rawExtra) {
        if (entry is! Map<String, dynamic>) continue;
        extraPages.add(
          CanvasPage(
            elements: restoreElements(entry['elements']),
            backgroundColor: entry['backgroundColor'] == null
                ? const Color(0xFFFFFFFF)
                : Color((entry['backgroundColor'] as num).toInt()),
            backgroundGradientEnd: entry['backgroundGradientEnd'] == null
                ? null
                : Color((entry['backgroundGradientEnd'] as num).toInt()),
            backgroundImagePath: restorePath(entry['backgroundImagePath']),
          ),
        );
      }
    }

    final timestamp = now ?? DateTime.now();
    final title = (decoded['name'] as String?)?.trim();
    return Draft(
      id: newId ?? timestamp.microsecondsSinceEpoch.toString(),
      title: (title == null || title.isEmpty) ? Draft.untitledTitle : title,
      category: decoded['category'] as String?,
      width: width,
      height: height,
      createdAt: timestamp,
      updatedAt: timestamp,
      elements: restoreElements(decoded['elements']),
      backgroundColor: decoded['backgroundColor'] == null
          ? const Color(0xFFFFFFFF)
          : Color((decoded['backgroundColor'] as num).toInt()),
      backgroundGradientEnd: decoded['backgroundGradientEnd'] == null
          ? null
          : Color((decoded['backgroundGradientEnd'] as num).toInt()),
      backgroundImagePath: restorePath(decoded['backgroundImagePath']),
      extraPages: extraPages,
    );
  }

  /// Writes [draft] as `<name>.sajilo.json` and opens the OS share sheet.
  static Future<void> shareTemplate(
    Draft draft, {
    Rect? sharePositionOrigin,
  }) async {
    final jsonText = await encodeTemplate(draft);
    final tempDir = await getTemporaryDirectory();
    final fileName = '${safeFilename(draft.title)}$fileSuffix';
    final file = File('${tempDir.path}/$fileName');
    await file.writeAsString(jsonText, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: draft.title,
        text: 'SajiloDesign template: ${draft.title}',
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  /// Picks a `.json` / `.sajilo.json` template file and decodes it into a [Draft].
  /// Returns `null` if the user cancels the picker.
  static Future<Draft?> importFromPicker() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Import template (.json)',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked == null) return null;
    final bytes = await picked.xFile.readAsBytes();
    final raw = utf8.decode(bytes);
    return decodeTemplate(raw);
  }

  static Future<Directory> _defaultUploadsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    return Directory('${docs.path}/uploads');
  }
}
