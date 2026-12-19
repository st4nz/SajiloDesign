import 'dart:io';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum ExportFormat { png, jpg }

class ExportOptions {
  const ExportOptions({
    this.format = ExportFormat.png,
    this.scale = 1.0,
    this.quality = 90,
    this.transparentBackground = false,
  });

  final ExportFormat format;
  final double scale;
  final int quality;
  final bool transparentBackground;

  String get extension => format == ExportFormat.png ? 'png' : 'jpg';
  String get mimeType =>
      format == ExportFormat.png ? 'image/png' : 'image/jpeg';

  int outputWidth(int designWidth) => (designWidth * scale).round();
  int outputHeight(int designHeight) => (designHeight * scale).round();

  String sizeLabel(int designWidth, int designHeight) =>
      '${outputWidth(designWidth)} × ${outputHeight(designHeight)} px';
}

/// Off-screen PNG/JPG encoder and local save/share helpers.
class CanvasExporter {
  static String buildFileName(String title, ExportOptions options) {
    final slug = title
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_|_$'), '');
    final base = slug.isEmpty ? 'sajilo_design' : slug;
    return '${base}_${DateTime.now().millisecondsSinceEpoch}.${options.extension}';
  }

  /// Captures [boundary] at exact [designWidth] * [options.scale] resolution.
  static Future<Uint8List> encodeBoundary({
    required RenderRepaintBoundary boundary,
    required int designWidth,
    required ExportOptions options,
  }) async {
    final targetWidth = options.outputWidth(designWidth).toDouble();
    final pixelRatio = (targetWidth / boundary.size.width).clamp(0.25, 6.0);
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    try {
      return await encodeImage(image, options);
    } finally {
      image.dispose();
    }
  }

  /// Encodes a [ui.Image] into PNG or quality-controlled JPEG bytes.
  static Future<Uint8List> encodeImage(
    ui.Image image,
    ExportOptions options,
  ) async {
    if (options.format == ExportFormat.png) {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Failed to encode PNG.');
      return data.buffer.asUint8List();
    }

    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rgba == null) throw StateError('Failed to read image pixels.');
    final decoded = img.Image.fromBytes(
      width: image.width,
      height: image.height,
      bytes: rgba.buffer,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    return Uint8List.fromList(
      img.encodeJpg(decoded, quality: options.quality.clamp(1, 100)),
    );
  }

  /// Opens the native save dialog so the user chooses where to store the file.
  static Future<Uri?> saveToDevice({
    required String title,
    required Uint8List bytes,
    required ExportOptions options,
  }) {
    final fileName = buildFileName(title, options);
    return FilePicker.saveFile(
      dialogTitle: 'Export design',
      fileName: fileName,
      bytes: bytes,
      mimeType: options.mimeType,
    );
  }

  /// Writes [bytes] to a temporary file and opens Android's share sheet.
  static Future<void> shareBytes({
    required String title,
    required Uint8List bytes,
    required ExportOptions options,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${buildFileName(title, options)}');
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: options.mimeType)],
        text: title,
      ),
    );
  }
}
