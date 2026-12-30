import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../checkerboard.dart';
import '../editor_slider.dart';

class _EraserStroke {
  _EraserStroke({required this.erase, required this.radius, Offset? first}) {
    if (first != null) points.add(first);
  }

  final bool erase;
  final double radius;
  final List<Offset> points = [];
}

/// Full-screen reusable Pixel Eraser editor: Erase / Restore brush modes,
/// bottom brush-size [SajiloSlider], Undo/Redo/Reset, and real transparent PNG
/// export into the app's local `uploads/` directory.
class PixelEraserScreen extends StatefulWidget {
  const PixelEraserScreen({super.key, required this.imagePath});

  final String imagePath;

  static Future<String?> open(BuildContext context, {required String path}) {
    return Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => PixelEraserScreen(imagePath: path)),
    );
  }

  @override
  State<PixelEraserScreen> createState() => _PixelEraserScreenState();
}

class _PixelEraserScreenState extends State<PixelEraserScreen> {
  ui.Image? _image;
  String? _loadError;
  bool _eraseMode = true;
  double _brushSize = 36;
  bool _saving = false;
  final List<_EraserStroke> _strokes = [];
  final List<_EraserStroke> _redo = [];
  _EraserStroke? _activeStroke;
  int _strokeVersion = 0;
  Size _canvasSize = Size.zero;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    try {
      if (kIsWeb) {
        setState(() {
          _loadError = 'Pixel eraser works on the Android app.';
        });
        return;
      }
      final file = File(widget.imagePath);
      if (!await file.exists()) {
        if (mounted) setState(() => _loadError = 'Image file not found.');
        return;
      }
      final bytes = await file.readAsBytes();
      final codec = await ui.instantiateImageCodec(bytes);
      try {
        final frame = await codec.getNextFrame();
        if (!mounted) {
          frame.image.dispose();
          return;
        }
        setState(() => _image = frame.image);
      } finally {
        codec.dispose();
      }
    } catch (e) {
      if (mounted) setState(() => _loadError = 'Could not load image: $e');
    }
  }

  void _startStroke(Offset localPos) {
    if (_image == null || _canvasSize.isEmpty) return;
    final norm = Offset(
      localPos.dx / _canvasSize.width,
      localPos.dy / _canvasSize.height,
    );
    final normRadius = _brushSize / math.min(_canvasSize.width, _canvasSize.height) / 2;
    setState(() {
      _redo.clear();
      _activeStroke = _EraserStroke(
        erase: _eraseMode,
        radius: normRadius,
        first: norm,
      );
      _strokes.add(_activeStroke!);
      _strokeVersion++;
    });
  }

  void _updateStroke(Offset localPos) {
    final s = _activeStroke;
    if (s == null || _canvasSize.isEmpty) return;
    setState(() {
      s.points.add(
        Offset(
          localPos.dx / _canvasSize.width,
          localPos.dy / _canvasSize.height,
        ),
      );
      _strokeVersion++;
    });
  }

  void _endStroke() => _activeStroke = null;

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() {
      _redo.add(_strokes.removeLast());
      _strokeVersion++;
    });
  }

  void _redoStroke() {
    if (_redo.isEmpty) return;
    setState(() {
      _strokes.add(_redo.removeLast());
      _strokeVersion++;
    });
  }

  void _reset() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.clear();
      _redo.clear();
      _strokeVersion++;
    });
  }

  Future<void> _save() async {
    final img = _image;
    if (img == null || _saving) return;
    if (_strokes.isEmpty) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _saving = true);
    try {
      final w = img.width.toDouble();
      final h = img.height.toDouble();
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      _paintErased(canvas, Size(w, h), img, _strokes);
      final picture = recorder.endRecording();
      ui.Image? rendered;
      ByteData? data;
      try {
        rendered = await picture.toImage(img.width, img.height);
        data = await rendered.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        picture.dispose();
        rendered?.dispose();
      }
      if (data == null) throw StateError('PNG encoding failed');
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/uploads');
      if (!await dir.exists()) await dir.create(recursive: true);
      final id = DateTime.now().microsecondsSinceEpoch;
      final out = File('${dir.path}/${id}_erased.png');
      await out.writeAsBytes(data.buffer.asUint8List(), flush: true);
      if (mounted) Navigator.of(context).pop(out.path);
    } catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Save failed',
        message: '$e',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final img = _image;
    return Scaffold(
      backgroundColor: const Color(0xFFF1F2F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFFD62828),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(TablerIcons.x),
        ),
        title: const Text(
          'Pixel eraser',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
        ),
        actions: [
          if (_strokes.isNotEmpty)
            IconButton(
              tooltip: 'Undo',
              onPressed: _undo,
              icon: const Icon(TablerIcons.arrowBackUp),
            ),
          if (_redo.isNotEmpty)
            IconButton(
              tooltip: 'Redo',
              onPressed: _redoStroke,
              icon: const Icon(TablerIcons.arrowForwardUp),
            ),
          if (_strokes.isNotEmpty)
            TextButton(
              onPressed: _reset,
              child: const Text('Reset', style: TextStyle(color: Colors.white)),
            ),
          IconButton(
            tooltip: 'Done',
            onPressed: _saving ? null : _save,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(TablerIcons.check),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: _loadError != null
                    ? Text(
                        _loadError!,
                        style: const TextStyle(color: Color(0xFF4B5563)),
                        textAlign: TextAlign.center,
                      )
                    : img == null
                    ? const CircularProgressIndicator(color: Color(0xFFD62828))
                    : AspectRatio(
                        aspectRatio: img.width / img.height,
                        child: LayoutBuilder(
                          builder: (context, c) {
                            _canvasSize = Size(c.maxWidth, c.maxHeight);
                            return GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onPanStart: (d) => _startStroke(d.localPosition),
                              onPanUpdate: (d) =>
                                  _updateStroke(d.localPosition),
                              onPanEnd: (_) => _endStroke(),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    const RepaintBoundary(
                                      child: CustomPaint(
                                        painter: _CheckerboardBgPainter(),
                                      ),
                                    ),
                                    CustomPaint(
                                      painter: _EraserPreviewPainter(
                                        image: img,
                                        strokes: _strokes,
                                        version: _strokeVersion,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ),
          ),
          Container(
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _ModePill(
                          key: const ValueKey('eraser-mode-erase'),
                          icon: TablerIcons.eraser,
                          label: 'Erase',
                          selected: _eraseMode,
                          onTap: () => setState(() => _eraseMode = true),
                        ),
                        const SizedBox(width: 10),
                        _ModePill(
                          key: const ValueKey('eraser-mode-restore'),
                          icon: TablerIcons.brush,
                          label: 'Restore',
                          selected: !_eraseMode,
                          onTap: () => setState(() => _eraseMode = false),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    EditorSlider(
                      label: 'Size',
                      valueText: '${_brushSize.round()}',
                      sliderKey: const ValueKey('eraser-size-slider'),
                      value: _brushSize,
                      min: 8,
                      max: 120,
                      onChanged: (v) => setState(() => _brushSize = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ModePill extends StatelessWidget {
  const _ModePill({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final fg = selected ? Colors.white : scheme.onSurface;
    return Expanded(
      child: Material(
        color: selected ? scheme.primary : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void _paintErased(
  Canvas canvas,
  Size size,
  ui.Image image,
  List<_EraserStroke> strokes,
) {
  final dst = Offset.zero & size;
  final src = Rect.fromLTWH(
    0,
    0,
    image.width.toDouble(),
    image.height.toDouble(),
  );
  final minDim = math.min(size.width, size.height);
  canvas.saveLayer(dst, Paint());
  canvas.drawImageRect(image, src, dst, Paint());

  for (final s in strokes) {
    if (s.points.isEmpty) continue;
    final radius = s.radius * minDim;
    final strokePaint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = radius * 2
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(s.points.first.dx * size.width, s.points.first.dy * size.height);
    for (final p in s.points.skip(1)) {
      path.lineTo(p.dx * size.width, p.dy * size.height);
    }

    if (s.erase) {
      strokePaint.blendMode = BlendMode.clear;
      if (s.points.length == 1) {
        canvas.drawCircle(
          Offset(s.points.first.dx * size.width, s.points.first.dy * size.height),
          radius,
          Paint()..blendMode = BlendMode.clear,
        );
      } else {
        canvas.drawPath(path, strokePaint);
      }
    } else {
      // Restore by painting the original image through the stroke mask.
      canvas.saveLayer(dst, Paint());
      if (s.points.length == 1) {
        canvas.drawCircle(
          Offset(s.points.first.dx * size.width, s.points.first.dy * size.height),
          radius,
          Paint()..color = Colors.black,
        );
      } else {
        canvas.drawPath(path, strokePaint..color = Colors.black);
      }
      canvas.drawImageRect(
        image,
        src,
        dst,
        Paint()..blendMode = BlendMode.srcIn,
      );
      canvas.restore();
    }
  }
  canvas.restore();
}

class _CheckerboardBgPainter extends CustomPainter {
  const _CheckerboardBgPainter();

  @override
  void paint(Canvas canvas, Size size) => paintCheckerboard(
    canvas,
    size,
    cell: 12,
    light: const Color(0xFFFFFFFF),
    dark: const Color(0xFFE5E7EB),
  );

  @override
  bool shouldRepaint(covariant _CheckerboardBgPainter oldDelegate) => false;
}

class _EraserPreviewPainter extends CustomPainter {
  const _EraserPreviewPainter({
    required this.image,
    required this.strokes,
    required this.version,
  });

  final ui.Image image;
  final List<_EraserStroke> strokes;
  final int version;

  @override
  void paint(Canvas canvas, Size size) =>
      _paintErased(canvas, size, image, strokes);

  @override
  bool shouldRepaint(covariant _EraserPreviewPainter oldDelegate) =>
      oldDelegate.image != image || oldDelegate.version != version;
}
