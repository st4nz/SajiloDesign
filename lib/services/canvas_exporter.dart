import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data' show BytesBuilder;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

enum ExportFormat { png, jpg, pdf, svg, mp4 }

enum VideoQuality {
  p480(480, '480p'),
  p720(720, '720p'),
  p1080(1080, '1080p');

  const VideoQuality(this.shortSide, this.label);
  final int shortSide;
  final String label;
}

class ExportOptions {
  const ExportOptions({
    this.format = ExportFormat.png,
    this.scale = 1.0,
    this.quality = 90,
    this.transparentBackground = false,
    this.cropMarks = false,
    this.videoQuality = VideoQuality.p1080,
    this.pageIndices,
  });

  final ExportFormat format;
  final double scale;
  final int quality;
  final bool transparentBackground;

  /// Adds a print bleed margin and hairline corner crop marks to PDF pages.
  final bool cropMarks;

  /// Target short-side resolution for [ExportFormat.mp4] exports.
  final VideoQuality videoQuality;

  /// Zero-based pages to export. Null exports only the currently open page.
  final List<int>? pageIndices;

  String get extension => switch (format) {
    ExportFormat.png => 'png',
    ExportFormat.jpg => 'jpg',
    ExportFormat.pdf => 'pdf',
    ExportFormat.svg => 'svg',
    ExportFormat.mp4 => 'mp4',
  };
  String get mimeType => switch (format) {
    ExportFormat.png => 'image/png',
    ExportFormat.jpg => 'image/jpeg',
    ExportFormat.pdf => 'application/pdf',
    ExportFormat.svg => 'image/svg+xml',
    ExportFormat.mp4 => 'video/mp4',
  };

  int _even(double v) => math.max(2, (v / 2).round() * 2);

  ({int width, int height}) _videoSize(int designWidth, int designHeight) {
    final w = math.max(1, designWidth);
    final h = math.max(1, designHeight);
    final short = videoQuality.shortSide.toDouble();
    if (w <= h) {
      return (width: _even(short), height: _even(short * h / w));
    }
    return (width: _even(short * w / h), height: _even(short));
  }

  int outputWidth(int designWidth, [int? designHeight]) {
    if (format == ExportFormat.mp4 && designHeight != null) {
      return _videoSize(designWidth, designHeight).width;
    }
    return (designWidth * scale).round();
  }

  int outputHeight(int designHeight, [int? designWidth]) {
    if (format == ExportFormat.mp4 && designWidth != null) {
      return _videoSize(designWidth, designHeight).height;
    }
    return (designHeight * scale).round();
  }

  String sizeLabel(int designWidth, int designHeight) =>
      '${outputWidth(designWidth, designHeight)} × ${outputHeight(designHeight, designWidth)} px';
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

  /// Ceiling for one export so a 4000 px design at 3× cannot exhaust memory on
  /// a phone: ~24 MP RGBA (96 MB) and the usual GPU texture limit per side.
  static const _maxOutputPixels = 24000000;
  static const _maxOutputSide = 8192;

  static Future<ui.Image> _captureImage({
    required RenderRepaintBoundary boundary,
    required int designWidth,
    required ExportOptions options,
  }) {
    final targetWidth = options.outputWidth(designWidth).toDouble();
    final size = boundary.size;
    if (size.width <= 0 || size.height <= 0) {
      throw StateError('Canvas has no size to export.');
    }
    var pixelRatio = targetWidth / size.width;
    pixelRatio = math.min(
      pixelRatio,
      math.min(
        math.sqrt(_maxOutputPixels / (size.width * size.height)),
        _maxOutputSide / math.max(size.width, size.height),
      ),
    );
    if (pixelRatio < 0.25) pixelRatio = 0.25;
    return boundary.toImage(pixelRatio: pixelRatio);
  }

  static Future<Uint8List> _encodeImageToJpeg(
    ui.Image image,
    ExportOptions options,
  ) async {
    final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rgba == null) throw StateError('Failed to read image pixels.');
    // Pure-Dart JPEG encoding takes seconds on a large canvas; run it on a
    // worker isolate so the editor keeps responding.
    return compute(
      _encodeJpeg,
      _JpegJob(
        bytes: rgba.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes),
        width: image.width,
        height: image.height,
        quality: options.quality.clamp(1, 100),
      ),
    );
  }

  /// Captures [boundary] at exact [designWidth] * [options.scale] resolution,
  /// limited only by what the device can actually allocate.
  static Future<Uint8List> encodeBoundary({
    required RenderRepaintBoundary boundary,
    required int designWidth,
    required ExportOptions options,
  }) async {
    final image = await _captureImage(
      boundary: boundary,
      designWidth: designWidth,
      options: options,
    );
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
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    final jpegBytes = await _encodeImageToJpeg(image, options);
    if (options.format == ExportFormat.pdf) {
      return buildSinglePagePdf(
        jpegBytes,
        image.width,
        image.height,
        cropMarks: options.cropMarks,
      );
    }
    return jpegBytes;
  }

  /// Captures [boundary] at exact [designWidth] * [options.scale] resolution
  /// and encodes it as JPEG bytes + pixel dimensions (for multi-page PDF).
  static Future<({Uint8List jpegBytes, int widthPx, int heightPx})>
  encodeBoundaryJpeg({
    required RenderRepaintBoundary boundary,
    required int designWidth,
    required ExportOptions options,
  }) async {
    final image = await _captureImage(
      boundary: boundary,
      designWidth: designWidth,
      options: options,
    );
    try {
      final jpegBytes = await _encodeImageToJpeg(image, options);
      return (jpegBytes: jpegBytes, widthPx: image.width, heightPx: image.height);
    } finally {
      image.dispose();
    }
  }

  /// Wraps a JPEG image stream inside a valid single-page PDF 1.4 document so
  /// designs (e.g. Marriage Invitations) can be printed/shared without extra
  /// PDF packages.
  static Uint8List buildSinglePagePdf(
    Uint8List jpegBytes,
    int widthPx,
    int heightPx, {
    bool cropMarks = false,
  }) => buildMultiPagePdf([
    (jpegBytes: jpegBytes, widthPx: widthPx, heightPx: heightPx),
  ], cropMarks: cropMarks);

  /// Builds a valid multi-page PDF 1.4 document from encoded JPEG pages.
  /// When [cropMarks] is true, adds a 18pt outer margin with hairline corner
  /// trim marks for professional print cutting.
  static Uint8List buildMultiPagePdf(
    List<({Uint8List jpegBytes, int widthPx, int heightPx})> pages, {
    bool cropMarks = false,
  }) {
    if (pages.isEmpty) {
      throw ArgumentError('At least one page is required to build a PDF.');
    }
    final out = BytesBuilder(copy: false);
    final offsets = <int>[0];
    void writeStr(String s) => out.add(latin1.encode(s));

    writeStr('%PDF-1.4\n%\xE2\xE3\xCF\xD3\n');

    // Object 1: Catalog, Object 2: Pages tree.
    offsets.add(out.length);
    writeStr('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

    final kidsRefs = <String>[];
    for (var i = 0; i < pages.length; i++) {
      kidsRefs.add('${3 + i * 3} 0 R');
    }
    offsets.add(out.length);
    writeStr(
      '2 0 obj\n<< /Type /Pages /Kids [${kidsRefs.join(' ')}] '
      '/Count ${pages.length} >>\nendobj\n',
    );

    for (var i = 0; i < pages.length; i++) {
      final page = pages[i];
      final pageObj = 3 + i * 3;
      final imgObj = pageObj + 1;
      final contentObj = pageObj + 2;
      // 150 DPI default print mapping so 1080×1350 renders as ~7.2 × 9 inches.
      final artW = page.widthPx * 72.0 / 150.0;
      final artH = page.heightPx * 72.0 / 150.0;
      final margin = cropMarks ? 18.0 : 0.0;
      final pageW = (artW + margin * 2).toStringAsFixed(2);
      final pageH = (artH + margin * 2).toStringAsFixed(2);
      final aw = artW.toStringAsFixed(2);
      final ah = artH.toStringAsFixed(2);
      final m = margin.toStringAsFixed(2);
      final contentBuf = StringBuffer()
        ..write('q\n$aw 0 0 $ah $m $m cm\n/Im0 Do\nQ\n');
      if (cropMarks) {
        final markLen = 10.0;
        final gap = 3.0;
        final x0 = margin;
        final y0 = margin;
        final x1 = margin + artW;
        final y1 = margin + artH;
        String f(double v) => v.toStringAsFixed(2);
        contentBuf.write(
          'q\n0.5 w\n0 0 0 RG\n'
          // Bottom-left
          '${f(x0 - gap - markLen)} ${f(y0)} m ${f(x0 - gap)} ${f(y0)} l S\n'
          '${f(x0)} ${f(y0 - gap - markLen)} m ${f(x0)} ${f(y0 - gap)} l S\n'
          // Bottom-right
          '${f(x1 + gap)} ${f(y0)} m ${f(x1 + gap + markLen)} ${f(y0)} l S\n'
          '${f(x1)} ${f(y0 - gap - markLen)} m ${f(x1)} ${f(y0 - gap)} l S\n'
          // Top-left
          '${f(x0 - gap - markLen)} ${f(y1)} m ${f(x0 - gap)} ${f(y1)} l S\n'
          '${f(x0)} ${f(y1 + gap)} m ${f(x0)} ${f(y1 + gap + markLen)} l S\n'
          // Top-right
          '${f(x1 + gap)} ${f(y1)} m ${f(x1 + gap + markLen)} ${f(y1)} l S\n'
          '${f(x1)} ${f(y1 + gap)} m ${f(x1)} ${f(y1 + gap + markLen)} l S\n'
          'Q\n',
        );
      }
      final contentBytes = latin1.encode(contentBuf.toString());

      offsets.add(out.length);
      writeStr(
        '$pageObj 0 obj\n<< /Type /Page /Parent 2 0 R '
        '/MediaBox [0 0 $pageW $pageH] '
        '/Resources << /XObject << /Im0 $imgObj 0 R >> >> '
        '/Contents $contentObj 0 R >>\nendobj\n',
      );

      offsets.add(out.length);
      writeStr(
        '$imgObj 0 obj\n<< /Type /XObject /Subtype /Image '
        '/Width ${page.widthPx} /Height ${page.heightPx} '
        '/ColorSpace /DeviceRGB /BitsPerComponent 8 '
        '/Filter /DCTDecode /Length ${page.jpegBytes.length} >>\nstream\n',
      );
      out.add(page.jpegBytes);
      writeStr('\nendstream\nendobj\n');

      offsets.add(out.length);
      writeStr(
        '$contentObj 0 obj\n<< /Length ${contentBytes.length} >>\nstream\n',
      );
      out.add(contentBytes);
      writeStr('endstream\nendobj\n');
    }

    final xrefPos = out.length;
    writeStr('xref\n0 ${offsets.length}\n');
    writeStr('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      writeStr('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    writeStr(
      'trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\n'
      'startxref\n$xrefPos\n%%EOF\n',
    );
    return out.takeBytes();
  }

  /// Saves the encoded image into the device gallery so it shows up in
  /// Gallery apps (and photo pickers) right away. No-op on platforms without
  /// a gallery plugin (web/desktop previews).
  static Future<void> saveToGallery({
    required String title,
    required Uint8List bytes,
    required ExportOptions options,
  }) async {
    final hasGallery =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (!hasGallery) return;
    final name = buildFileName(title, options).split('.').first;
    try {
      await Gal.putImageBytes(bytes, name: name);
    } on MissingPluginException {
      // Preview harnesses don't always register the `gal` plugin.
    }
  }

  static const _shareChannel = MethodChannel('com.sajilodesign.app/share');

  /// Returns the subset of [packages] installed on this Android device.
  /// Returns null on non-Android platforms (where package visibility isn't
  /// available, such as browsers).
  static Future<Set<String>?> installedAndroidApps(
    List<String> packages,
  ) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final result = await _shareChannel
          .invokeMethod<List<Object?>>('installedApps', {'packages': packages})
          .timeout(const Duration(milliseconds: 800));
      return result?.whereType<String>().toSet();
    } catch (_) {
      return null;
    }
  }

  /// Writes [bytes] to a temporary file and opens Android's share sheet, or
  /// targets [androidPackage] directly when provided and available.
  static Future<void> shareBytes({
    required String title,
    required Uint8List bytes,
    required ExportOptions options,
    String? androidPackage,
  }) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${buildFileName(title, options)}');
    await file.writeAsBytes(bytes, flush: true);
    if (androidPackage != null &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
      try {
        final opened =
            await _shareChannel.invokeMethod<bool>('shareToPackage', {
              'path': file.path,
              'mimeType': options.mimeType,
              'packageName': androidPackage,
            }) ??
            false;
        if (opened) return;
      } catch (_) {
        // Fall through to the system share sheet.
      }
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: options.mimeType)],
        text: title,
      ),
    );
  }

  /// Saves an exported MP4 file into the device gallery (`SajiloDesign` album).
  static Future<void> saveVideoToGallery(String videoPath) async {
    await Gal.putVideo(videoPath, album: 'SajiloDesign');
  }

  /// Opens the system share sheet for an exported MP4 file.
  static Future<void> shareVideoFile({
    required String title,
    required String videoPath,
  }) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(videoPath, mimeType: 'video/mp4')],
        text: title,
      ),
    );
  }
}

/// Raw pixels handed to the worker isolate for JPEG encoding.
class _JpegJob {
  const _JpegJob({
    required this.bytes,
    required this.width,
    required this.height,
    required this.quality,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final int quality;
}

Uint8List _encodeJpeg(_JpegJob job) {
  final decoded = img.Image.fromBytes(
    width: job.width,
    height: job.height,
    bytes: job.bytes.buffer,
    bytesOffset: job.bytes.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(img.encodeJpg(decoded, quality: job.quality));
}
