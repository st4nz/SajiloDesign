import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../widgets/camera_roll_sheet.dart';
import '../../widgets/color_picker_sheet.dart';
import '../../widgets/editor_slider.dart';
import '../../widgets/element_image.dart';
import '../../widgets/glass_surface.dart';
import 'tools_strip.dart';

/// Local-only persistence for saved signature PNG paths.
class _SavedSignaturesStore {
  static const _key = 'saved_signatures_v1';

  static Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_key) ?? const [];
    if (kIsWeb) return saved;
    final alive = <String>[];
    for (final p in saved) {
      if (await File(p).exists()) alive.add(p);
    }
    return alive;
  }

  static Future<void> add(String path) async {
    if (path.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = prefs.getStringList(_key) ?? const [];
      final cap = kIsWeb ? 6 : 12;
      final next = [path, ...current.where((p) => p != path)].take(cap).toList();
      await prefs.setStringList(_key, next);
    } catch (_) {
      // Best-effort persistence: never block inserting a signature if web
      // localStorage quota is full.
    }
  }

  static Future<void> remove(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_key) ?? const [];
    await prefs.setStringList(_key, current.where((p) => p != path).toList());
  }
}

/// Curated script & expressive fonts already bundled in `pubspec.yaml`.
const _signatureFonts = <(String family, String label)>[
  ('GreatVibes', 'Great Vibes'),
  ('DancingScript', 'Dancing Script'),
  ('Caveat', 'Caveat'),
  ('Pacifico', 'Pacifico'),
  ('Lobster', 'Lobster'),
  ('Kalam', 'Kalam'),
  ('PlayfairDisplay', 'Playfair Display'),
];

/// Opens the Canva-style 3-tab Create signature modal (`Text`, `Draw`,
/// `Upload`) with color picker, weight slider, and local signature saving.
/// Returns the inserted local image path, or null when dismissed.
Future<String?> showCreateSignatureSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: false,
    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(kAppSheetTopRadius),
      ),
    ),
    builder: (_) => const _CreateSignatureSheet(),
  );
}

class _CreateSignatureSheet extends StatefulWidget {
  const _CreateSignatureSheet();

  @override
  State<_CreateSignatureSheet> createState() => _CreateSignatureSheetState();
}

class _CreateSignatureSheetState extends State<_CreateSignatureSheet> {
  int _tab = 0; // 0 = Text, 1 = Draw, 2 = Upload
  final _nameCtrl = TextEditingController(text: '');
  String _fontFamily = _signatureFonts.first.$1;
  Color _color = const Color(0xFF111214);
  double _weight = 6.0;
  bool _saveSignature = true;
  bool _saving = false;
  String? _errorMessage;
  String? _uploadedPath;
  List<String> _savedPaths = const [];

  final List<CanvasDrawStroke> _strokes = [];
  CanvasDrawStroke? _activeStroke;
  final ValueNotifier<int> _drawTick = ValueNotifier<int>(0);
  int _drawVersion = 0;

  @override
  void initState() {
    super.initState();
    _loadSaved();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _drawTick.dispose();
    super.dispose();
  }

  Future<void> _loadSaved() async {
    final list = await _SavedSignaturesStore.load();
    if (mounted) setState(() => _savedPaths = list);
  }

  Future<String?> _renderTextSignaturePng() async {
    final text = _nameCtrl.text.trim();
    if (text.isEmpty) return null;
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: _fontFamily,
          fontSize: 132,
          color: _color,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    const padX = 48.0;
    const padY = 28.0;
    final outW = (tp.width + padX * 2).ceil().clamp(64, 2400);
    final outH = (tp.height + padY * 2).ceil().clamp(48, 800);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    tp.paint(canvas, const Offset(padX, padY));
    final picture = recorder.endRecording();
    final image = await picture.toImage(outW, outH);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return null;
      final bytes = data.buffer.asUint8List();
      if (kIsWeb) {
        return 'data:image/png;base64,${base64Encode(bytes)}';
      }
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/uploads');
      if (!await dir.exists()) await dir.create(recursive: true);
      final file = File(
        '${dir.path}/sig_text_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(bytes, flush: true);
      return file.path;
    } finally {
      picture.dispose();
      image.dispose();
    }
  }

  Future<void> _pickColor() async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: _color,
      allowGradient: false,
      title: 'Signature color',
    );
    if (picked != null && mounted) setState(() => _color = picked.color);
  }

  Future<void> _pickUpload() async {
    final picked = await CameraRollSheet.show(context);
    if (picked != null && mounted) {
      setState(() => _uploadedPath = picked.path);
    }
  }

  bool get _canSubmit => switch (_tab) {
    0 => _nameCtrl.text.trim().isNotEmpty,
    1 => _strokes.isNotEmpty,
    _ => _uploadedPath != null && _uploadedPath!.isNotEmpty,
  };

  Future<void> _submit() async {
    if (!_canSubmit || _saving) return;
    setState(() {
      _saving = true;
      _errorMessage = null;
    });
    try {
      final String? path = switch (_tab) {
        0 => await _renderTextSignaturePng(),
        1 => (await exportDrawStrokesToPng(
            strokes: _strokes,
            designWidth: 1200,
            designHeight: 620,
            prefix: 'sig',
          ))?.path,
        _ => _uploadedPath,
      };
      if (path == null) {
        if (mounted) {
          setState(() => _errorMessage = 'Could not create signature. Try again.');
        }
        return;
      }
      if (!mounted) return;
      if (_saveSignature) await _SavedSignaturesStore.add(path);
      if (mounted) Navigator.of(context).pop(path);
    } catch (_) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not create signature. Try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _colorRow(ColorScheme scheme) => Row(
    children: [
      GestureDetector(
        key: const ValueKey('sig-color-active'),
        onTap: _pickColor,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: _color,
            shape: BoxShape.circle,
            border: Border.all(color: scheme.primary, width: 2.5),
          ),
        ),
      ),
      const SizedBox(width: 12),
      Tooltip(
        message: 'Pick signature color',
        child: GestureDetector(
          key: const ValueKey('sig-color-picker'),
          onTap: _pickColor,
          child: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: kRainbowSwatchGradient,
            ),
            child: const Icon(TablerIcons.plus, size: 20, color: Colors.white),
          ),
        ),
      ),
    ],
  );

  Widget _saveToggle(ColorScheme scheme) => Row(
    children: [
      Switch.adaptive(
        value: _saveSignature,
        activeTrackColor: scheme.primary,
        onChanged: (v) => setState(() => _saveSignature = v),
      ),
      const SizedBox(width: 6),
      Text(
        'Save signature',
        style: TextStyle(fontSize: 14.5, color: scheme.onSurface),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final fieldBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 4, 16, 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      TablerIcons.arrowLeft,
                      size: 22,
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    'Create signature',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            // 3-tab underline bar matching IMG_0731–0733.jpg.
            Row(
              children: [
                for (final (idx, label) in const [
                  (0, 'Text'),
                  (1, 'Draw'),
                  (2, 'Upload'),
                ])
                  Expanded(
                    child: InkWell(
                      key: ValueKey('sig-tab-${label.toLowerCase()}'),
                      onTap: () => setState(() {
                        _tab = idx;
                        _errorMessage = null;
                      }),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: _tab == idx
                                  ? scheme.primary
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                        ),
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: _tab == idx
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: _tab == idx
                                ? scheme.onSurface
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_savedPaths.isNotEmpty) ...[
                      Text(
                        'Saved signatures',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 56,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _savedPaths.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) {
                            final p = _savedPaths[i];
                            return Stack(
                              clipBehavior: Clip.none,
                              children: [
                                InkWell(
                                  borderRadius: BorderRadius.circular(10),
                                  onTap: () => Navigator.of(context).pop(p),
                                  child: Container(
                                    width: 104,
                                    height: 56,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: scheme.outlineVariant,
                                      ),
                                    ),
                                    child: ElementImage(
                                      path: p,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: -5,
                                  top: -5,
                                  child: GestureDetector(
                                    onTap: () async {
                                      await _SavedSignaturesStore.remove(p);
                                      await _loadSaved();
                                    },
                                    child: Container(
                                      width: 18,
                                      height: 18,
                                      decoration: BoxDecoration(
                                        color: scheme.onSurface,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        TablerIcons.x,
                                        size: 11,
                                        color: scheme.surface,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 170),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        child: _tab == 0
                            ? Column(
                                key: const ValueKey('sig-panel-text'),
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                      // Text signature preview card.
                      Container(
                        height: 170,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _nameCtrl.text.trim().isEmpty
                                ? 'Your signature'
                                : _nameCtrl.text.trim(),
                            style: TextStyle(
                              fontFamily: _fontFamily,
                              fontSize: 54,
                              color: _nameCtrl.text.trim().isEmpty
                                  ? const Color(0xFF94A3B8)
                                  : _color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Full name',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        key: const ValueKey('sig-name-field'),
                        controller: _nameCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Enter your name',
                          filled: true,
                          fillColor: isDark
                              ? const Color(0xFF202229)
                              : scheme.surfaceContainerHighest,
                          border: fieldBorder,
                          enabledBorder: fieldBorder,
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: scheme.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Font',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        key: const ValueKey('sig-font-dropdown'),
                        initialValue: _fontFamily,
                        dropdownColor: scheme.surfaceContainer,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: isDark
                              ? const Color(0xFF202229)
                              : scheme.surfaceContainerHighest,
                          border: fieldBorder,
                          enabledBorder: fieldBorder,
                          focusedBorder: fieldBorder,
                        ),
                        items: [
                          for (final (family, label) in _signatureFonts)
                            DropdownMenuItem(
                              value: family,
                              child: Text(
                                label,
                                style: TextStyle(
                                  fontFamily: family,
                                  fontSize: 18,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _fontFamily = v);
                        },
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Color',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _colorRow(scheme),
                      const SizedBox(height: 14),
                      _saveToggle(scheme),
                                ],
                              )
                            : _tab == 1
                            ? Column(
                                key: const ValueKey('sig-panel-draw'),
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                      // Draw signature box.
                      AspectRatio(
                        aspectRatio: 1200 / 620,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: scheme.outlineVariant),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: CanvasDrawOverlay(
                              strokes: _strokes,
                              version: _drawVersion,
                              repaintListenable: _drawTick,
                              color: _color,
                              widthRatio: _weight / 420.0,
                              onStrokeStart: (pt) {
                                final wasEmpty = _strokes.isEmpty;
                                _activeStroke = CanvasDrawStroke(
                                  color: _color,
                                  widthRatio: _weight / 420.0,
                                  first: pt,
                                );
                                _strokes.add(_activeStroke!);
                                _drawVersion++;
                                _drawTick.value++;
                                if (wasEmpty) setState(() {});
                              },
                              onStrokeUpdate: (pt) {
                                _activeStroke?.points.add(pt);
                                _drawVersion++;
                                _drawTick.value++;
                              },
                              onStrokeEnd: () => _activeStroke = null,
                              onStrokeCancel: () => _activeStroke = null,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _strokes.isEmpty
                                  ? null
                                  : () => setState(() {
                                      _strokes.removeLast();
                                      _drawVersion++;
                                      _drawTick.value++;
                                    }),
                              child: const Text('Undo'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _strokes.isEmpty
                                  ? null
                                  : () => setState(() {
                                      _strokes.clear();
                                      _drawVersion++;
                                      _drawTick.value++;
                                    }),
                              child: const Text('Clear Signature'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      EditorSlider(
                        label: 'Weight',
                        valueText: '${_weight.round()}',
                        value: _weight,
                        min: 1,
                        max: 20,
                        onChanged: (v) => setState(() => _weight = v),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Color',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _colorRow(scheme),
                      const SizedBox(height: 14),
                      _saveToggle(scheme),
                                ],
                              )
                            : Column(
                                key: const ValueKey('sig-panel-upload'),
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                      // Upload signature box.
                      InkWell(
                        key: const ValueKey('sig-upload-box'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: _pickUpload,
                        child: Container(
                          height: 185,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: _uploadedPath != null
                                ? Colors.white
                                : (isDark
                                      ? const Color(0xFF282A33)
                                      : scheme.surfaceContainerHighest),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: scheme.outlineVariant,
                              width: 1.2,
                            ),
                          ),
                          child: _uploadedPath != null
                              ? ElementImage(
                                  path: _uploadedPath!,
                                  fit: BoxFit.contain,
                                )
                              : Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      TablerIcons.upload,
                                      size: 32,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Upload a signature image',
                                      style: TextStyle(
                                        fontSize: 15,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _saveToggle(scheme),
                                ],
                              ),
                      ),
                    ),
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        key: const ValueKey('sig-add-button'),
                        onPressed: (_canSubmit && !_saving) ? _submit : null,
                        child: Text(
                          _saving ? 'Saving…' : 'Add signature',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
