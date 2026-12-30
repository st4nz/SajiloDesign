import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_litert/flutter_litert.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

class BgRemovalException implements Exception {
  const BgRemovalException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Offline background removal powered by the bundled U²-Net-P LiteRT model
/// (`assets/models/u2netp.tflite`, Apache-2.0).
///
/// Exact preprocessing matches the official U²-Net-P / rembg pipeline:
/// resize to 320×320 RGB, divide by brightest channel value, and normalize
/// with ImageNet mean/std. Output mask `1959` is min-max normalized,
/// bilinearly resized back to original dimensions, and applied as the alpha
/// channel of a lossless PNG saved in `uploads/`.
class BgRemovalService {
  BgRemovalService._();

  static const modelAsset = 'assets/models/u2netp.tflite';
  static const inputSize = 320;
  static const _fusedOutputKey = '1959';
  static const _imagenetMean = <double>[0.485, 0.456, 0.406];
  static const _imagenetStd = <double>[0.229, 0.224, 0.225];

  static Interpreter? _interpreter;
  static bool _runtimeReady = false;
  static bool _busy = false;

  /// Removes the background of the image referenced by [imagePath]
  /// (`asset:...`, local file path, or `http(s)://...`) and returns the path
  /// to the saved transparent PNG in `uploads/`.
  static Future<String> removeBackground(String imagePath) async {
    if (kIsWeb) {
      throw const BgRemovalException(
        'Background removal runs on the Android app.',
      );
    }
    if (_busy) {
      throw const BgRemovalException('Already removing a background…');
    }
    _busy = true;
    try {
      final rawBytes = await _loadImageBytes(imagePath);
      final prepared = await compute(_decodeAndPreprocess, rawBytes);
      final interpreter = await _ensureInterpreter();
      final rawMask = _runInference(interpreter, prepared.inputTensor);
      final pngBytes = await compute(
        _applyMaskAndEncode,
        _PostProcessInput(
          rgbaBytes: prepared.rgbaBytes,
          imageWidth: prepared.imageWidth,
          imageHeight: prepared.imageHeight,
          rawMask: rawMask,
          width: inputSize,
          height: inputSize,
        ),
      );
      return await _savePngToUploads(pngBytes);
    } on BgRemovalException {
      rethrow;
    } catch (e) {
      throw BgRemovalException('Could not remove background: $e');
    } finally {
      _busy = false;
    }
  }

  /// Releases the cached LiteRT interpreter.
  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }

  static Future<Interpreter> _ensureInterpreter() async {
    final existing = _interpreter;
    if (existing != null) return existing;
    if (!_runtimeReady) {
      try {
        final status = await initializeAndroidRuntime(enableGpu: false);
        if (!status.isReady) {
          throw const BgRemovalException(
            'Background removal requires Google Play services on this device.',
          );
        }
        _runtimeReady = true;
      } on LiteRtRuntimeUnavailableException {
        throw const BgRemovalException(
          'Background removal requires Google Play services on this device.',
        );
      }
    }
    final options = InterpreterOptions()..threads = 4;
    final created = await Interpreter.fromAsset(modelAsset, options: options);
    _interpreter = created;
    return created;
  }

  static Float32List _runInference(
    Interpreter interpreter,
    Float32List inputFlat,
  ) {
    final signatures = interpreter.signatureKeys;

    if (signatures.contains('serving_default')) {
      final runner = interpreter.getSignatureRunner('serving_default');
      try {
        final inputKey = runner.inputNames.contains('input.1')
            ? 'input.1'
            : runner.inputNames.first;
        final outputs = <String, Object>{};
        for (final name in runner.outputNames) {
          final tensor = runner.getOutputTensor(name);
          outputs[name] = _allocateTensorBuffer(tensor.shape);
        }
        runner.run({inputKey: inputFlat}, outputs);
        final targetKey = outputs.containsKey(_fusedOutputKey)
            ? _fusedOutputKey
            : outputs.keys.first;
        return _flattenOutput(outputs[targetKey]!);
      } finally {
        runner.close();
      }
    }

    final outTensors = interpreter.getOutputTensors();
    final outputs = <int, Object>{};
    var fusedIndex = 0;
    for (var i = 0; i < outTensors.length; i++) {
      outputs[i] = _allocateTensorBuffer(outTensors[i].shape);
      if (outTensors[i].name.contains(_fusedOutputKey)) {
        fusedIndex = i;
      }
    }
    interpreter.runForMultipleInputs([inputFlat], outputs);
    return _flattenOutput(outputs[fusedIndex]!);
  }

  static Float32List _allocateTensorBuffer(List<int> shape) {
    final count = shape.fold<int>(1, (a, b) => a * b);
    return Float32List(count);
  }

  static Float32List _flattenOutput(Object buffer) {
    if (buffer is Float32List) return buffer;
    final flat = <double>[];
    void visit(Object node) {
      if (node is num) {
        flat.add(node.toDouble());
      } else if (node is List) {
        for (final item in node) {
          visit(item as Object);
        }
      }
    }

    visit(buffer);
    return Float32List.fromList(flat);
  }

  static Future<Uint8List> _loadImageBytes(String path) async {
    if (path.startsWith('asset:')) {
      final data = await rootBundle.load(path.substring(6));
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    if (path.startsWith('http://') || path.startsWith('https://')) {
      final res = await http
          .get(Uri.parse(path))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
        throw const BgRemovalException('Could not download source image.');
      }
      return res.bodyBytes;
    }
    final file = File(path);
    if (!await file.exists()) {
      throw const BgRemovalException('Image file not found on device.');
    }
    return file.readAsBytes();
  }

  static Future<String> _savePngToUploads(Uint8List pngBytes) async {
    final docs = await getApplicationDocumentsDirectory();
    final folder = Directory('${docs.path}/uploads');
    await folder.create(recursive: true);
    final file = File(
      '${folder.path}/nobg_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(pngBytes, flush: true);
    return file.path;
  }

  /// Resizes [image] to [size]×[size] RGB, divides by the image's brightest
  /// channel value, and applies ImageNet mean/std normalization.
  static Float32List preprocessImage(img.Image image, {int size = inputSize}) {
    final resized = img.copyResize(
      image,
      width: size,
      height: size,
      interpolation: img.Interpolation.linear,
    );

    var maxChannel = 0.0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final p = resized.getPixel(x, y);
        final peak = math.max(
          p.r.toDouble(),
          math.max(p.g.toDouble(), p.b.toDouble()),
        );
        if (peak > maxChannel) maxChannel = peak;
      }
    }
    final denom = maxChannel > 0 ? maxChannel : 255.0;

    final out = Float32List(size * size * 3);
    var i = 0;
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < size; x++) {
        final p = resized.getPixel(x, y);
        out[i++] =
            (p.r.toDouble() / denom - _imagenetMean[0]) / _imagenetStd[0];
        out[i++] =
            (p.g.toDouble() / denom - _imagenetMean[1]) / _imagenetStd[1];
        out[i++] =
            (p.b.toDouble() / denom - _imagenetMean[2]) / _imagenetStd[2];
      }
    }
    return out;
  }

  /// Min-max normalizes a raw saliency mask into `[0.0, 1.0]`.
  static Float32List normalizeMask(List<double> raw) {
    if (raw.isEmpty) return Float32List(0);
    var minVal = double.infinity;
    var maxVal = double.negativeInfinity;
    for (final v in raw) {
      if (v < minVal) minVal = v;
      if (v > maxVal) maxVal = v;
    }
    final span = maxVal - minVal;
    final out = Float32List(raw.length);
    if (span <= 1e-6) return out;
    for (var i = 0; i < raw.length; i++) {
      out[i] = ((raw[i] - minVal) / span).clamp(0.0, 1.0);
    }
    return out;
  }

  /// Applies a `[maskW × maskH]` normalized alpha mask to [original] using
  /// bilinear interpolation so full-resolution edges stay smooth.
  static img.Image applyAlphaMask(
    img.Image original,
    List<double> normalizedMask, {
    int maskWidth = inputSize,
    int maskHeight = inputSize,
  }) {
    final result = original.convert(numChannels: 4);
    final w = result.width;
    final h = result.height;
    final scaleX = maskWidth / w;
    final scaleY = maskHeight / h;

    for (var y = 0; y < h; y++) {
      final fy = ((y + 0.5) * scaleY - 0.5).clamp(0.0, maskHeight - 1.0);
      final y0 = fy.floor();
      final y1 = math.min(y0 + 1, maskHeight - 1);
      final wy = fy - y0;
      for (var x = 0; x < w; x++) {
        final fx = ((x + 0.5) * scaleX - 0.5).clamp(0.0, maskWidth - 1.0);
        final x0 = fx.floor();
        final x1 = math.min(x0 + 1, maskWidth - 1);
        final wx = fx - x0;

        final m00 = normalizedMask[y0 * maskWidth + x0];
        final m10 = normalizedMask[y0 * maskWidth + x1];
        final m01 = normalizedMask[y1 * maskWidth + x0];
        final m11 = normalizedMask[y1 * maskWidth + x1];
        final top = m00 + (m10 - m00) * wx;
        final bot = m01 + (m11 - m01) * wx;
        final alpha = (top + (bot - top) * wy).clamp(0.0, 1.0);

        final p = result.getPixel(x, y);
        p.a = (p.a.toDouble() * alpha).round().clamp(0, 255);
      }
    }
    return result;
  }
}

class _PreparedInput {
  const _PreparedInput({
    required this.inputTensor,
    required this.rgbaBytes,
    required this.imageWidth,
    required this.imageHeight,
  });

  final Float32List inputTensor;
  final Uint8List rgbaBytes;
  final int imageWidth;
  final int imageHeight;
}

class _PostProcessInput {
  const _PostProcessInput({
    required this.rgbaBytes,
    required this.imageWidth,
    required this.imageHeight,
    required this.rawMask,
    required this.width,
    required this.height,
  });

  final Uint8List rgbaBytes;
  final int imageWidth;
  final int imageHeight;
  final Float32List rawMask;
  final int width;
  final int height;
}

_PreparedInput _decodeAndPreprocess(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) {
    throw const BgRemovalException('Unsupported or corrupted image.');
  }
  // Re-encoding drops EXIF, so apply its rotation once and reuse the upright
  // RGBA buffer for both preprocessing and final masking.
  final upright = img.bakeOrientation(decoded).convert(numChannels: 4);
  return _PreparedInput(
    inputTensor: BgRemovalService.preprocessImage(upright),
    rgbaBytes: Uint8List.fromList(upright.toUint8List()),
    imageWidth: upright.width,
    imageHeight: upright.height,
  );
}

Uint8List _applyMaskAndEncode(_PostProcessInput args) {
  final upright = img.Image.fromBytes(
    width: args.imageWidth,
    height: args.imageHeight,
    bytes: args.rgbaBytes.buffer,
    bytesOffset: args.rgbaBytes.offsetInBytes,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  final normalized = BgRemovalService.normalizeMask(args.rawMask);
  final masked = BgRemovalService.applyAlphaMask(
    upright,
    normalized,
    maskWidth: args.width,
    maskHeight: args.height,
  );
  return Uint8List.fromList(img.encodePng(masked));
}
