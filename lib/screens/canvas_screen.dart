import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../data/catalog.dart';
import '../data/element_catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../models/editor_element.dart';
import '../services/bg_removal_service.dart';
import '../services/canvas_exporter.dart';
import '../services/draft_store.dart';
import '../services/font_store.dart';
import '../services/recent_elements_store.dart';
import '../services/version_store.dart';
import '../widgets/color_picker_sheet.dart';
import '../widgets/element_image.dart';
import '../widgets/editor_slider.dart';
import '../widgets/elements_sheet.dart';
import '../widgets/glass_surface.dart';
import '../widgets/shape_painter.dart';
import 'editor/editor_bottom_bar.dart';
import 'editor/bar_action_icons.dart';
import 'editor/canvas_overlay_painter.dart';
import 'editor/color_swatch_strip.dart';
import 'editor/element_view.dart';
import 'editor/corners_sheet.dart';
import 'editor/element_action_pill.dart';
import 'editor/effects_sheet.dart';
import 'editor/export_sheet.dart';
import 'editor/nudge_sheet.dart';
import 'editor/position_sheet.dart';
import 'editor/selection_more_sheet.dart';
import 'editor/templates_sheet.dart';
import 'editor/text_style_sheet.dart';

/// What undo/redo restores: elements plus the canvas background.
class _EditorSnapshot {
  _EditorSnapshot(
    this.elements,
    this.background,
    this.backgroundGradientEnd,
    this.backgroundImagePath,
  );

  final List<EditorElement> elements;
  final Color background;
  final Color? backgroundGradientEnd;
  final String? backgroundImagePath;
}

/// One action a selection offers; the bar and the 'More' sheet each render a
/// filtered subset, so availability is decided in one place.
enum _SelKind {
  color,
  stroke,
  font,
  textAlign,
  textStyle,
  replace,
  crop,
  imageFit,
  removeBg,
  shapeStyle,
  corners,
  effects,
  transparency,
  position,
  nudge,
  layers,
  lockSize,
  front,
  back,
  duplicate,
  delete,
  done,
  group,
  ungroup,
  alignMulti,
}

class CanvasScreen extends StatefulWidget {
  const CanvasScreen({super.key, required this.draft});

  final Draft draft;

  @override
  State<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends State<CanvasScreen> {
  late Draft _draft;
  final Set<String> _selectedIds = {};
  String? _cropId;
  final List<_EditorSnapshot> _undo = [];
  final List<_EditorSnapshot> _redo = [];
  bool _gestureOpen = false;
  bool _gestureDirty = false;
  Color _background = const Color(0xFFFFFFFF);
  Color? _backgroundGradientEnd;
  String? _backgroundImagePath;
  List<({bool vertical, double position})> _guides = const [];
  bool _showGrid = false;
  bool _showMargins = false;
  bool _showRulers = false;
  final ImagePicker _picker = ImagePicker();
  EditorTool? _activeTool;
  List<File> _uploads = const [];
  int _idCounter = 0;
  final GlobalKey _canvasKey = GlobalKey();
  final TransformationController _zoom = TransformationController();
  bool _exportTransparent = false;
  bool _removingBg = false;
  bool _colorStripVisible = false;
  bool _strokeColorStripVisible = false;
  DraggableScrollableController? _elementsSheetController;

  /// Sheet fraction below which the elements panel counts as dismissed;
  /// recomputed from the available canvas height on each build.
  double _elementsMinExtent = 0.4;

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _background = _draft.backgroundColor;
    _backgroundGradientEnd = _draft.backgroundGradientEnd;
    _backgroundImagePath = _draft.backgroundImagePath;
    // Snapshot the design as opened so its original state is restorable.
    _saveQueue = _saveQueue.then((_) => VersionStore.record(_draft));
    _loadUploads();
  }

  @override
  void dispose() {
    // Safety net: persist a gesture that was interrupted by leaving.
    if (_gestureOpen && _gestureDirty) _save();
    _zoom.dispose();
    _elementsSheetController?.dispose();
    super.dispose();
  }

  void _openElementsPanel() {
    // Dispose the previous session's controller only now that its sheet is
    // fully off-stage; disposing during a drag notification would assert.
    _elementsSheetController?.dispose();
    _elementsSheetController = DraggableScrollableController()
      ..addListener(_onElementsSheetExtent);
    setState(() => _activeTool = EditorTool.elements);
  }

  /// Tap on empty canvas (Canva behavior): close the elements panel and
  /// deselect, which returns the tool row to the bottom bar.
  /// Clears selection (Done in the contextual bar) and closes the color strip.
  void _clearSelection() {
    setState(() {
      _selectedIds.clear();
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
    });
  }

  void _onCanvasBackgroundTap() {
    _closeElementsPanel();
    _colorStripVisible = false;
    _strokeColorStripVisible = false;
    if (_selectedIds.isEmpty && _cropId == null) return;
    setState(() {
      _selectedIds.clear();
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
    });
  }

  void _closeElementsPanel() {
    if (_activeTool != EditorTool.elements) return;
    // Leave the controller for _openElementsPanel/dispose to clean up:
    // the sheet is still attached while this unwind is in progress.
    setState(() => _activeTool = null);
  }

  /// Collapse the panel once the user drags it below the open threshold
  /// (Canva-style swipe-to-dismiss); drags released higher snap back open.
  void _onElementsSheetExtent() {
    final controller = _elementsSheetController;
    if (controller != null &&
        controller.size <= _elementsMinExtent + 0.02 &&
        mounted) {
      _closeElementsPanel();
    }
  }

  List<EditorElement> get _elements => _draft.elements;

  /// Guide records compare by value: a drag that keeps the same guide lines
  /// must not rebuild the editor on every pointer move.
  static bool _sameGuides(
    List<({bool vertical, double position})> a,
    List<({bool vertical, double position})> b,
  ) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].vertical != b[i].vertical || a[i].position != b[i].position) {
        return false;
      }
    }
    return true;
  }

  List<EditorElement> get _selectionList => [
    for (final e in _elements)
      if (_selectedIds.contains(e.id)) e,
  ];

  /// The single selected element, or null while zero or many are selected.
  EditorElement? get _selected {
    if (_selectedIds.length != 1) return null;
    final id = _selectedIds.first;
    for (final e in _elements) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Group members select and move together.
  Set<String> _groupMembers(EditorElement e) {
    final groupId = e.groupId;
    if (groupId == null) return {e.id};
    return {
      for (final other in _elements)
        if (other.groupId == groupId) other.id,
    };
  }

  void _selectElement(EditorElement e, {bool toggle = false}) {
    final ids = _groupMembers(e);
    setState(() {
      if (toggle) {
        if (_selectedIds.containsAll(ids)) {
          _selectedIds.removeAll(ids);
        } else {
          _selectedIds.addAll(ids);
        }
      } else {
        _selectedIds
          ..clear()
          ..addAll(ids);
      }
      if (_cropId != null && !ids.contains(_cropId)) _cropId = null;
    });
  }

  void _selectOnly(String? id) {
    _selectedIds.clear();
    if (id != null) _selectedIds.add(id);
    if (_cropId != null && _cropId != id) _cropId = null;
  }

  _EditorSnapshot _snapshot() => _EditorSnapshot(
    _elements.map((e) => e.copy()).toList(),
    _background,
    _backgroundGradientEnd,
    _backgroundImagePath,
  );

  void _pushHistory() {
    _undo.add(_snapshot());
    if (_undo.length > 50) _undo.removeAt(0);
    _redo.clear();
  }

  Future<void> _saveQueue = Future<void>.value();
  bool _saveFailed = false;

  /// Persists the current draft. Writes are queued so a fast gesture-end save
  /// can never be overwritten by an earlier, slower one, and each one touches
  /// only this draft's key.
  void _save() {
    final now = DateTime.now();
    final snapshot = _draft.copyWith(
      updatedAt: now,
      elements: _elements.map((e) => e.copy()).toList(),
      backgroundColor: _background,
      backgroundGradientEnd: _backgroundGradientEnd,
      clearBackgroundGradient: _backgroundGradientEnd == null,
      backgroundImagePath: _backgroundImagePath,
      clearBackgroundImage: _backgroundImagePath == null,
    );
    _draft = _draft.copyWith(
      updatedAt: now,
      backgroundColor: _background,
      backgroundGradientEnd: _backgroundGradientEnd,
      clearBackgroundGradient: _backgroundGradientEnd == null,
      backgroundImagePath: _backgroundImagePath,
      clearBackgroundImage: _backgroundImagePath == null,
    );
    _saveQueue = _saveQueue
        .then((_) => DraftStore.upsert(snapshot))
        .then((_) => VersionStore.record(snapshot))
        .then((_) {
          _saveFailed = false;
        })
        .catchError((Object _) {
          _reportSaveFailure();
        });
  }

  /// Tells the user once when writes start failing (disk full, bad store)
  /// instead of losing edits silently.
  void _reportSaveFailure() {
    if (_saveFailed || !mounted) return;
    _saveFailed = true;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Could not save your changes.')),
    );
  }

  void _mutate(void Function() fn, {bool history = true, bool persist = true}) {
    if (!mounted) return;
    if (history) _pushHistory();
    setState(fn);
    if (persist) _save();
  }

  /// Starts a continuous interaction (drag, resize, rotate, slider). History
  /// is captured here because the element is mutated before the callback.
  void _startGesture() {
    if (_gestureOpen) return;
    _gestureOpen = true;
    _gestureDirty = false;
    _pushHistory();
  }

  /// Updates during a gesture: no history entry and no disk write per frame.
  void _updateGesture(void Function() fn) {
    if (!_gestureOpen) _startGesture();
    _gestureDirty = true;
    setState(fn);
  }

  /// Ends a gesture: persist once if anything changed.
  void _endGesture() {
    if (_gestureOpen) {
      if (_gestureDirty) {
        _save();
      } else if (_undo.isNotEmpty) {
        _undo.removeLast(); // no-op gesture: don't leave a dead undo step
      }
    }
    _gestureOpen = false;
    _gestureDirty = false;
  }

  void _restore(_EditorSnapshot snapshot) {
    setState(() {
      _draft = _draft.copyWith(
        elements: snapshot.elements.map((e) => e.copy()).toList(),
      );
      _background = snapshot.background;
      _backgroundGradientEnd = snapshot.backgroundGradientEnd;
      _backgroundImagePath = snapshot.backgroundImagePath;
      if (_selectedIds.isNotEmpty) {
        _selectedIds.removeWhere(
          (id) => !_draft.elements.any((e) => e.id == id),
        );
      }
      if (_cropId != null && !_draft.elements.any((e) => e.id == _cropId)) {
        _cropId = null;
      }
    });
    _save();
  }

  void _undoAction() {
    if (_undo.isEmpty) return;
    _redo.add(_snapshot());
    _restore(_undo.removeLast());
  }

  void _redoAction() {
    if (_redo.isEmpty) return;
    _undo.add(_snapshot());
    _restore(_redo.removeLast());
  }

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  void _addElement(EditorElement el) {
    _mutate(() {
      el.zIndex = _elements.isEmpty
          ? 0
          : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      _draft = _draft.copyWith(elements: [..._elements, el]);
      _selectOnly(el.id);
    });
  }

  void _addText() {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: w * 0.25,
        y: h * 0.4,
        width: w * 0.5,
        height: 80,
        text: 'Double-tap to edit',
      ),
    );
  }

  void _addShape(ShapeType shape) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final base = math.min(w, h);
    final isLine =
        shape == ShapeType.line ||
        shape == ShapeType.dashedLine ||
        shape == ShapeType.arrowLine;
    final isWide =
        shape == ShapeType.arrowRight ||
        shape == ShapeType.arrowLeft ||
        shape == ShapeType.doubleArrow;
    final ew = isLine ? w * 0.55 : (isWide ? base * 0.42 : base * 0.34);
    final eh = isLine
        ? math.max(base * 0.05, 36.0)
        : (isWide ? base * 0.24 : base * 0.34);
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.shape,
        x: (w - ew) / 2,
        y: (h - eh) / 2,
        width: ew,
        height: eh,
        shape: shape,
        color: const Color(0xFFD62828),
      ),
    );
  }

  Future<void> _addGrid(GridDefinition grid) async {
    var gapRatio = 0.012;
    var radius = 0.0;
    final insert = await showModalBottomSheet<bool>(
      barrierColor: Colors.transparent,
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${grid.label} grid',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                _gridSlider(
                  label: 'Spacing',
                  value: gapRatio,
                  min: 0,
                  max: 0.06,
                  valueText: '${(gapRatio * 100).round()}%',
                  onChanged: (v) => setModal(() => gapRatio = v),
                ),
                _gridSlider(
                  label: 'Corner radius',
                  value: radius,
                  min: 0,
                  max: 60,
                  valueText: '${radius.round()} px',
                  onChanged: (v) => setModal(() => radius = v),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Add grid'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (insert != true) return;
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final cells = grid.buildElements(w, h, _newId, gapRatio: gapRatio);
    for (final cell in cells) {
      cell.borderRadius = radius;
    }
    _mutate(() {
      var nextZ = _elements.isEmpty
          ? 0
          : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      for (final cell in cells) {
        cell.zIndex = nextZ++;
      }
      _draft = _draft.copyWith(elements: [..._elements, ...cells]);
      _selectOnly(cells.isEmpty ? null : cells.first.id);
    });
  }

  Widget _gridSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required String valueText,
    required ValueChanged<double> onChanged,
  }) {
    return EditorSlider(
      label: label,
      valueText: valueText,
      value: value,
      min: min,
      max: max,
      onChanged: onChanged,
    );
  }

  Future<Directory> _uploadsDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/uploads');
    await folder.create(recursive: true);
    return folder;
  }

  Future<void> _loadUploads() async {
    try {
      final folder = await _uploadsDir();
      // Async listing keeps directory IO off the UI thread.
      final files = <File>[];
      await for (final entity in folder.list()) {
        if (entity is File && !entity.path.endsWith('.tmp')) files.add(entity);
      }
      files.sort((a, b) => b.path.compareTo(a.path));
      if (!mounted) return;
      setState(() => _uploads = files);
    } catch (_) {
      // Uploads are best-effort outside a real device (e.g. widget tests).
    }
  }

  Future<String?> _pickAndStoreImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return null;
    if (kIsWeb) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Adding device photos is supported on the Android app.',
            ),
          ),
        );
      }
      return null;
    }
    final bytes = await picked.readAsBytes();
    final folder = await _uploadsDir();
    final name = picked.name.isNotEmpty ? picked.name : picked.path;
    final dot = name.lastIndexOf('.');
    final rawExt = dot >= 0 ? name.substring(dot + 1).toLowerCase() : '';
    final ext = const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(rawExt)
        ? rawExt
        : 'png';
    // Keep the original file name (after the unique id) so Uploads search
    // can find a photo by what the user knows it as.
    final base = (dot >= 0 ? name.substring(0, dot) : name)
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final suffix = base.isEmpty
        ? 'photo'
        : base.substring(0, math.min(base.length, 40));
    final dest = File('${folder.path}/${_newId()}_$suffix.$ext');
    await dest.writeAsBytes(bytes, flush: true);
    await _loadUploads();
    return dest.path;
  }

  Future<void> _addImage(ImageSource source) async {
    final path = await _pickAndStoreImage(source);
    if (path != null) _addImagePath(path);
  }

  Future<void> _replaceImage(EditorElement el) async {
    final source = await showModalBottomSheet<ImageSource>(
      barrierColor: Colors.transparent,
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorIconsRegular.camera),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.images),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final path = await _pickAndStoreImage(source);
    if (path == null || !mounted) return;
    _mutate(() {
      el.imagePath = path;
    });
  }

  Future<void> _removeBackground(EditorElement el) async {
    final path = el.imagePath;
    if (path == null || path.isEmpty || _removingBg) return;
    setState(() => _removingBg = true);
    try {
      final resultPath = await BgRemovalService.removeBackground(path);
      if (!mounted) return;
      _mutate(() {
        el.imagePath = resultPath;
      });
      await _loadUploads();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Background removed'),
          action: SnackBarAction(label: 'Undo', onPressed: _undoAction),
        ),
      );
    } on BgRemovalException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } finally {
      if (mounted) setState(() => _removingBg = false);
    }
  }

  void _addImagePath(String path) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.image,
        x: w * 0.2,
        y: h * 0.2,
        width: w * 0.6,
        height: h * 0.4,
        imagePath: path,
      ),
    );
  }

  void _applyTemplate(TemplateItem template, {bool keepExisting = false}) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final built =
        template.buildElements?.call(w, h, _newId) ?? <EditorElement>[];
    _mutate(() {
      var nextZ = keepExisting && _elements.isNotEmpty
          ? _elements.map((e) => e.zIndex).reduce(math.max) + 1
          : 0;
      for (final e in built) {
        e.zIndex = nextZ++;
      }
      _draft = _draft.copyWith(
        elements: keepExisting ? [..._elements, ...built] : built,
        backgroundColor: keepExisting ? _background : template.backgroundColor,
      );
      if (!keepExisting) {
        _background = template.backgroundColor;
        _backgroundGradientEnd = null;
        _backgroundImagePath = null;
      }
      _selectOnly(built.isEmpty ? null : built.first.id);
    });
  }

  void _addEmoji(String emoji) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: w * 0.35,
        y: h * 0.35,
        width: w * 0.3,
        height: w * 0.3,
        text: emoji,
        fontSize: w * 0.2,
        color: Colors.black,
      ),
    );
  }

  void _deleteSelected() {
    if (_selectedIds.isEmpty) return;
    _mutate(() {
      _draft = _draft.copyWith(
        elements: _elements.where((e) => !_selectedIds.contains(e.id)).toList(),
      );
      _selectedIds.clear();
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
    });
  }

  /// Everything the current selection can do, in display order. The bar and
  /// the 'More' sheet both render from this list (filtered by [_barKinds] and
  /// [_sheetKinds]), so the two can never disagree about what applies.
  List<_SelKind> _selectionKinds() {
    if (_selectedIds.length > 1) {
      return const [
        _SelKind.group,
        _SelKind.ungroup,
        _SelKind.alignMulti,
        _SelKind.layers,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    final el = _selected;
    if (el == null) return const [];
    final isImage = el.type == ElementType.image;
    return [
      _SelKind.color,
      if (el.type == ElementType.shape) _SelKind.stroke,
      if (el.type == ElementType.text) ...[
        _SelKind.font,
        _SelKind.textAlign,
        _SelKind.textStyle,
      ],
      if (isImage) ...[_SelKind.replace, _SelKind.crop, _SelKind.imageFit],
      if (isImage && el.imagePath != null && el.imagePath!.isNotEmpty)
        _SelKind.removeBg,
      if (el.type == ElementType.shape) ...[
        _SelKind.shapeStyle,
        _SelKind.corners,
      ],
      if (isImage) _SelKind.effects,
      _SelKind.transparency,
      _SelKind.position,
      _SelKind.nudge,
      _SelKind.layers,
      _SelKind.lockSize,
      _SelKind.front,
      _SelKind.back,
      _SelKind.duplicate,
      _SelKind.delete,
      _SelKind.done,
    ];
  }

  /// Kinds the contextual bottom bar shows; the rest live in the 'More' sheet.
  static const _barKinds = {
    _SelKind.color,
    _SelKind.stroke,
    _SelKind.font,
    _SelKind.textStyle,
    _SelKind.replace,
    _SelKind.crop,
    _SelKind.removeBg,
    _SelKind.shapeStyle,
    _SelKind.corners,
    _SelKind.effects,
    _SelKind.transparency,
    _SelKind.position,
    _SelKind.nudge,
    _SelKind.layers,
    _SelKind.group,
    _SelKind.ungroup,
    _SelKind.alignMulti,
    _SelKind.done,
  };

  static const _sheetKinds = {
    _SelKind.color,
    _SelKind.font,
    _SelKind.textAlign,
    _SelKind.textStyle,
    _SelKind.replace,
    _SelKind.crop,
    _SelKind.imageFit,
    _SelKind.removeBg,
    _SelKind.shapeStyle,
    _SelKind.corners,
    _SelKind.nudge,
    _SelKind.effects,
    _SelKind.lockSize,
    _SelKind.front,
    _SelKind.back,
    _SelKind.duplicate,
    _SelKind.delete,
    _SelKind.group,
    _SelKind.ungroup,
  };

  /// Bottom-bar actions for the current selection (Canva-style); null shows
  /// the normal tool row.
  List<EditorBarAction>? _selectionBarItems() {
    final el = _selected;
    final kinds = _selectionKinds().where(_barKinds.contains).toList();
    if (kinds.isEmpty) return null;
    return [
      for (final kind in kinds)
        switch (kind) {
          _SelKind.color => EditorBarAction(
            icon: PhosphorIconsRegular.paintBrush,
            label: 'Color',
            swatchColor: el!.color,
            onTap: _openColorStrip,
          ),
          _SelKind.stroke => EditorBarAction(
            icon: Icons.border_color,
            label: 'Stroke color',
            glyph: StrokeColorGlyph(
              color: el!.strokeColor,
              visible: el.strokeStyle != StrokeStyle.none && el.strokeWidth > 0,
            ),
            onTap: _openStrokeColorStrip,
          ),
          _SelKind.font => EditorBarAction(
            icon: PhosphorIconsRegular.textAa,
            label: 'Font',
            onTap: () => _pickFont(el!),
          ),
          _SelKind.textStyle => EditorBarAction(
            icon: Icons.tune_rounded,
            label: 'Style',
            onTap: () => _openTextStyleSheet(el!),
          ),
          _SelKind.replace => EditorBarAction(
            icon: PhosphorIconsRegular.image,
            label: 'Replace',
            onTap: () => _replaceImage(el!),
          ),
          _SelKind.crop => EditorBarAction(
            icon: Icons.crop,
            label: 'Crop',
            onTap: () => setState(() {
              _cropId = _cropId == el!.id ? null : el.id;
            }),
          ),
          _SelKind.removeBg => EditorBarAction(
            icon: PhosphorIconsRegular.sparkle,
            label: 'Remove BG',
            onTap: _removingBg ? () {} : () => _removeBackground(el!),
          ),
          _SelKind.shapeStyle => EditorBarAction(
            icon: Icons.line_style,
            label: 'Style',
            onTap: () => _openEffectsSheet(el!),
          ),
          _SelKind.corners => EditorBarAction(
            icon: Icons.rounded_corner,
            label: 'Corners',
            onTap: () => _openCornersSheet(el!),
          ),
          _SelKind.effects => EditorBarAction(
            icon: Icons.tune_rounded,
            label: 'Effects',
            onTap: () => _openEffectsSheet(el!),
          ),
          _SelKind.transparency => EditorBarAction(
            icon: Icons.opacity,
            label: 'Transparency',
            glyph: const TransparencyGlyph(),
            onTap: () => _showTransparencySheet(el!),
          ),
          _SelKind.position => EditorBarAction(
            icon: Icons.open_with,
            label: 'Position',
            onTap: () => _showAlignSheet(el!),
          ),
          _SelKind.nudge => EditorBarAction(
            icon: Icons.control_camera,
            label: 'Nudge',
            onTap: () => _openNudgeSheet(el!),
          ),
          _SelKind.layers => EditorBarAction(
            icon: PhosphorIconsRegular.stack,
            label: 'Layers',
            onTap: _showLayersSheet,
          ),
          _SelKind.group => EditorBarAction(
            icon: PhosphorIconsRegular.squaresFour,
            label: 'Group',
            onTap: _groupSelection,
          ),
          _SelKind.ungroup => EditorBarAction(
            icon: Icons.merge_type,
            label: 'Ungroup',
            onTap: _ungroupSelection,
          ),
          _SelKind.alignMulti => EditorBarAction(
            icon: PhosphorIconsRegular.cornersOut,
            label: 'Align',
            onTap: _showMultiAlignSheet,
          ),
          _SelKind.done => EditorBarAction(
            icon: Icons.check,
            label: 'Done',
            highlight: true,
            onTap: _clearSelection,
          ),
          _ => throw StateError('$kind is not a bar action'),
        },
    ];
  }

  /// Canva-style transparency sheet for the selected element. The scale runs
  /// 0 (opaque) to 100 (invisible) with minus/plus steppers either side.
  Future<void> _showTransparencySheet(EditorElement el) {
    double opacityFor(int transparency) =>
        (1 - transparency.clamp(0, 100) / 100).clamp(0.0, 1.0);
    int transparencyOf(double opacity) =>
        ((1 - opacity.clamp(0.0, 1.0)) * 100).round();

    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) => Material(
        type: MaterialType.transparency,
        child: StatefulBuilder(
          builder: (context, setSheet) {
            final pct = transparencyOf(el.opacity);
            void step(int delta) {
              _mutate(() {
                el.opacity = opacityFor(pct + delta);
              });
              setSheet(() {});
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: EditorSlider(
                label: 'Transparency',
                valueText: '$pct%',
                sliderKey: const ValueKey('transparency-slider'),
                value: pct.toDouble(),
                min: 0,
                max: 100,
                divisions: 100,
                leading: _StepButton(
                  icon: Icons.remove,
                  tooltip: 'Less transparent',
                  onTap: pct <= 0 ? null : () => step(-1),
                ),
                trailing: _StepButton(
                  icon: Icons.add,
                  tooltip: 'More transparent',
                  onTap: pct >= 100 ? null : () => step(1),
                ),
                onChangeStart: (_) => _startGesture(),
                onChanged: (v) {
                  el.opacity = opacityFor(v.round());
                  _updateElementLive(el);
                  setSheet(() {});
                },
                onChangeEnd: (_) => _endGesture(),
              ),
            );
          },
        ),
      ),
    );
  }

  /// 'More' sheet from the selection pill: a labeled action grid.
  Future<void> _showSelectionMoreSheet() {
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) => SelectionMoreSheet(
        actions: _selectionSheetActions(sheetContext),
      ),
    );
  }

  /// Sheet actions for the current selection, from the same [kinds] list the
  /// bar uses. Actions that open another sheet close this one first.
  List<MoreAction> _selectionSheetActions(BuildContext sheetContext) {
    final el = _selected;
    void close() {
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
    }

    return [
      for (final kind in _selectionKinds())
        if (_sheetKinds.contains(kind))
          switch (kind) {
            _SelKind.color => MoreAction(
              icon: PhosphorIconsRegular.paintBrush,
              label: 'Color',
              onTap: () {
                close();
                _pickColor(el!);
              },
            ),
            _SelKind.font => MoreAction(
              icon: PhosphorIconsRegular.textAa,
              label: 'Font',
              onTap: () {
                close();
                _pickFont(el!);
              },
            ),
            _SelKind.textAlign => MoreAction(
              icon: PhosphorIconsRegular.textAlignLeft,
              label: 'Text align',
              onTap: _cycleTextAlign,
            ),
            _SelKind.textStyle => MoreAction(
              icon: Icons.tune_rounded,
              label: 'Text style',
              onTap: () {
                close();
                _openTextStyleSheet(el!);
              },
            ),
            _SelKind.replace => MoreAction(
              icon: PhosphorIconsRegular.image,
              label: 'Replace',
              onTap: () {
                close();
                _replaceImage(el!);
              },
            ),
            _SelKind.crop => MoreAction(
              icon: Icons.crop,
              label: 'Crop',
              onTap: () {
                close();
                setState(() {
                  _cropId = _cropId == el!.id ? null : el.id;
                });
              },
            ),
            _SelKind.imageFit => MoreAction(
              icon: PhosphorIconsRegular.arrowsOutSimple,
              label: el!.imageFit == 'cover' ? 'Fill' : 'Fit',
              onTap: () => _mutate(() {
                el.imageFit = el.imageFit == 'cover' ? 'contain' : 'cover';
              }),
            ),
            _SelKind.removeBg => MoreAction(
              icon: PhosphorIconsRegular.sparkle,
              label: 'Remove BG',
              onTap: _removingBg ? () {} : () => _removeBackground(el!),
            ),
            _SelKind.shapeStyle => MoreAction(
              icon: Icons.line_style,
              label: 'Style',
              onTap: () {
                close();
                _openEffectsSheet(el!);
              },
            ),
            _SelKind.corners => MoreAction(
              icon: Icons.rounded_corner,
              label: 'Corners',
              onTap: () {
                close();
                _openCornersSheet(el!);
              },
            ),
            _SelKind.nudge => MoreAction(
              icon: Icons.control_camera,
              label: 'Nudge',
              onTap: () {
                close();
                _openNudgeSheet(el!);
              },
            ),
            _SelKind.effects => MoreAction(
              icon: Icons.tune_rounded,
              label: 'Effects',
              onTap: () {
                close();
                _openEffectsSheet(el!);
              },
            ),
            _SelKind.lockSize => MoreAction(
              icon: PhosphorIconsRegular.lockSimple,
              label: el!.lockAspect ? 'Unlock size' : 'Lock size',
              onTap: () => _mutate(() {
                el.lockAspect = !el.lockAspect;
              }),
            ),
            _SelKind.front => MoreAction(
              icon: PhosphorIconsRegular.selectionForeground,
              label: 'Bring front',
              onTap: _bringFront,
            ),
            _SelKind.back => MoreAction(
              icon: PhosphorIconsRegular.selectionBackground,
              label: 'Send back',
              onTap: _sendBack,
            ),
            _SelKind.duplicate => MoreAction(
              icon: PhosphorIconsRegular.copy,
              label: 'Duplicate',
              onTap: () {
                close();
                _duplicateSelected();
              },
            ),
            _SelKind.delete => MoreAction(
              icon: PhosphorIconsRegular.trash,
              label: 'Delete',
              onTap: () {
                close();
                _deleteSelected();
              },
            ),
            _SelKind.group => MoreAction(
              icon: PhosphorIconsRegular.squaresFour,
              label: 'Group',
              onTap: _groupSelection,
            ),
            _SelKind.ungroup => MoreAction(
              icon: Icons.merge_type,
              label: 'Ungroup',
              onTap: _ungroupSelection,
            ),
            _ => throw StateError('$kind is not a sheet action'),
          },
    ];
  }

  /// Screen-space rect (in canvas coordinates) for the floating pill above
  /// the current selection, or null when nothing is selected or cropping.
  Rect? _selectionPillRect(double scale, double canvasWidth) {
    if (_selectedIds.isEmpty || _cropId != null) return null;
    Rect? bounds;
    for (final e in _elements) {
      if (!_selectedIds.contains(e.id)) continue;
      final r = Rect.fromLTWH(
        e.x * scale,
        e.y * scale,
        e.width * scale,
        e.height * scale,
      );
      bounds = bounds == null ? r : bounds.expandToInclude(r);
    }
    if (bounds == null) return null;
    const pillWidth = 150.0;
    const pillHeight = 44.0;
    var top = bounds.top - pillHeight - 8;
    if (top < 4) top = bounds.bottom + 8;
    final left = (bounds.center.dx - pillWidth / 2)
        .clamp(4.0, math.max(4.0, canvasWidth - pillWidth - 4))
        .toDouble();
    return Rect.fromLTWH(left, top, pillWidth, pillHeight);
  }

  void _duplicateElement(EditorElement sel) {
    final copy = sel.copy(id: _newId())
      ..x += 20
      ..y += 20;
    _addElement(copy);
  }

  void _duplicateSelected() {
    final sel = _selectionList;
    if (sel.isEmpty) return;
    if (sel.length == 1) {
      _duplicateElement(sel.single);
      return;
    }
    _mutate(() {
      var nextZ = _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      final groupIds = <String, String>{};
      final copies = <EditorElement>[];
      for (final e in sel) {
        final copy = e.copy(id: _newId())
          ..x += 20
          ..y += 20
          ..zIndex = nextZ++;
        final group = copy.groupId;
        if (group != null) {
          copy.groupId = groupIds.putIfAbsent(group, _newId);
        }
        copies.add(copy);
      }
      _draft = _draft.copyWith(elements: [..._elements, ...copies]);
      _selectedIds
        ..clear()
        ..addAll(copies.map((c) => c.id));
    });
  }

  void _bringFront() {
    final sel = _selectionList;
    if (sel.isEmpty) return;
    _mutate(() {
      var z = _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      for (final e in sel) {
        e.zIndex = z++;
      }
    });
  }

  void _sendBack() {
    final sel = _selectionList;
    if (sel.isEmpty) return;
    _mutate(() {
      var z = _elements.map((e) => e.zIndex).reduce(math.min) - sel.length;
      for (final e in sel) {
        e.zIndex = z++;
      }
    });
  }

  void _groupSelection() {
    if (_selectedIds.length < 2) return;
    final groupId = _newId();
    _mutate(() {
      for (final e in _elements) {
        if (_selectedIds.contains(e.id)) e.groupId = groupId;
      }
    });
  }

  void _ungroupSelection() {
    _mutate(() {
      for (final e in _elements) {
        if (_selectedIds.contains(e.id)) e.groupId = null;
      }
    });
  }

  void _moveSelection(Offset delta) {
    _updateGesture(() {
      for (final e in _elements) {
        if (_selectedIds.contains(e.id)) {
          e.x += delta.dx;
          e.y += delta.dy;
        }
      }
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  /// Opens the text style panel, keeping the selection visible above it.
  void _openTextStyleSheet(EditorElement el) {
    TextStyleSheet.show(
      context,
      element: el,
      onLiveUpdate: () => _updateElementLive(el),
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onToggle: (fn) => _mutate(fn),
    );
  }

  /// Opens the effects panel, keeping the selection visible above it.
  void _openEffectsSheet(EditorElement el) {
    EffectsSheet.show(
      context,
      element: el,
      onLiveUpdate: () => _updateElementLive(el),
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onToggle: (fn) => _mutate(fn),
    );
  }

  void _openCornersSheet(EditorElement el) {
    CornersSheet.show(
      context,
      element: el,
      onLiveUpdate: () => _updateElementLive(el),
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
    );
  }

  void _openNudgeSheet(EditorElement el) {
    NudgeSheet.show(
      context,
      onStart: _startGesture,
      onStep: (dx, dy) {
        if (el.locked) return;
        el.x += dx * NudgeSheet.step;
        el.y += dy * NudgeSheet.step;
        _updateElementLive(el);
      },
      onEnd: _endGesture,
    );
  }

  /// Canva flow: Color first shows a quick swatch strip above the bar; the
  /// full picker opens from the strip's rainbow + / arrow.
  void _openColorStrip() {
    setState(() {
      _colorStripVisible = true;
      _strokeColorStripVisible = false;
    });
  }

  /// Same swatch-strip flow as Color, but for the shape's stroke color.
  void _openStrokeColorStrip() {
    setState(() {
      _strokeColorStripVisible = true;
      _colorStripVisible = false;
    });
  }

  /// Makes a picked stroke visible: a zero weight or "No stroke" pattern would
  /// otherwise hide the new color.
  void _applyStrokeColor(EditorElement el, Color color) {
    el.strokeColor = color;
    if (el.strokeWidth == 0) el.strokeWidth = 6;
    if (el.strokeStyle == StrokeStyle.none) {
      el.strokeStyle = StrokeStyle.solid;
    }
  }

  Future<void> _pickStrokeColor(EditorElement el) =>
      _pickColorFor(el, stroke: true);

  Future<void> _pickColor(EditorElement el) =>
      _pickColorFor(el, stroke: false);

  /// Shared picker flow for fill and stroke color: live-previews on the canvas,
  /// reverts and drops the session's undo steps on cancel, and records Done as
  /// one undo step when nothing was dragged.
  Future<void> _pickColorFor(EditorElement el, {required bool stroke}) async {
    if (stroke) {
      if (_strokeColorStripVisible) {
        setState(() => _strokeColorStripVisible = false);
      }
    } else if (_colorStripVisible) {
      setState(() => _colorStripVisible = false);
    }
    final allowGradient = !stroke && el.type != ElementType.image;
    final prevColor = stroke ? el.strokeColor : el.color;
    final prevEnd = el.gradientEndColor;
    final prevStyle = el.gradientStyle;
    final prevWidth = el.strokeWidth;
    final prevStrokeStyle = el.strokeStyle;
    final undoDepth = _undo.length;

    void apply(ColorSelection sel) {
      if (stroke) {
        _applyStrokeColor(el, sel.color);
      } else {
        el.color = sel.color;
        if (allowGradient) {
          el.gradientEndColor = sel.gradientEnd;
          el.gradientStyle = sel.style ?? el.gradientStyle;
        }
      }
    }

    final picked = await ColorPickerSheet.show(
      context,
      initial: stroke ? (el.strokeColor ?? const Color(0xFF111214)) : el.color,
      initialGradientEnd: allowGradient ? el.gradientEndColor : null,
      initialStyle: allowGradient ? el.gradientStyle : null,
      allowGradient: allowGradient,
      title: stroke ? 'Stroke color' : null,
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onColorChanged: (sel) {
        apply(sel);
        _updateElementLive(el);
      },
    );
    if (_gestureOpen) _endGesture();
    if (!mounted) return;
    if (picked == null) {
      // Cancelled: revert the live preview and drop the session's undo steps.
      setState(() {
        if (stroke) {
          el.strokeColor = prevColor;
          el.strokeWidth = prevWidth;
          el.strokeStyle = prevStrokeStyle;
        } else {
          el.color = prevColor!;
          if (allowGradient) {
            el.gradientEndColor = prevEnd;
            el.gradientStyle = prevStyle;
          }
        }
        _draft = _draft.copyWith(elements: [..._elements]);
      });
      while (_undo.length > undoDepth) {
        _undo.removeLast();
      }
      _redo.clear();
      _save();
      return;
    }
    if (_undo.length == undoDepth) {
      // No live interaction happened: record Done as a single undo step.
      _mutate(() => apply(picked));
    } else {
      setState(() => apply(picked));
      _save();
    }
  }

  Future<void> _pickFont(EditorElement el) async {
    await FontStore.loadAll();
    if (!mounted) return;
    final picked = await showModalBottomSheet<String?>(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) {
          final customFonts = FontStore.fonts;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Font',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () async {
                            try {
                              final imported =
                                  await FontStore.importFromPicker();
                              if (imported == null || !context.mounted) return;
                              Navigator.pop(context, imported.family);
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Could not import font: $e'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(
                            PhosphorIconsRegular.uploadSimple,
                            size: 16,
                          ),
                          label: const Text('Import .ttf'),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      'Have a custom font like Preeti? Import its .ttf or .otf file from your phone.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (customFonts.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        'Imported',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ),
                    for (final font in customFonts)
                      ListTile(
                        title: Text(
                          font.label,
                          style: TextStyle(fontFamily: font.family),
                        ),
                        subtitle: Text(
                          'नमस्ते · SajiloDesign',
                          style: TextStyle(
                            fontFamily: font.family,
                            fontSize: 16,
                          ),
                        ),
                        selected: el.fontFamily == font.family,
                        trailing: IconButton(
                          icon: const Icon(
                            PhosphorIconsRegular.trash,
                            size: 18,
                          ),
                          tooltip: 'Remove font',
                          onPressed: () async {
                            await FontStore.remove(font);
                            if (!context.mounted) return;
                            if (el.fontFamily == font.family) {
                              _updateElement(el, () => el.fontFamily = null);
                            }
                            setModal(() {});
                          },
                        ),
                        onTap: () => Navigator.pop(context, font.family),
                      ),
                    const Divider(),
                  ],
                  for (final font in editorFonts)
                    ListTile(
                      title: Text(
                        font.label,
                        style: TextStyle(
                          fontFamily: font.family,
                          fontVariations: font.variableWeight
                              ? const [FontVariation('wght', 500)]
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        'नमस्ते · SajiloDesign',
                        style: TextStyle(
                          fontFamily: font.family,
                          fontSize: 16,
                          fontVariations: font.variableWeight
                              ? const [FontVariation('wght', 400)]
                              : null,
                        ),
                      ),
                      selected: el.fontFamily == font.family,
                      trailing: el.fontFamily == font.family
                          ? Icon(
                              PhosphorIconsRegular.caretRight,
                              size: 16,
                              color: Theme.of(context).colorScheme.onSurface,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, font.family ?? ''),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (picked != null) {
      _updateElement(el, () => el.fontFamily = picked.isEmpty ? null : picked);
    }
  }

  /// Applies [change] to [el] as one undoable step. The change runs inside the
  /// history capture, so undo restores the value from before it.
  void _updateElement(EditorElement el, void Function() change) {
    _mutate(() {
      change();
      final idx = _elements.indexWhere((e) => e.id == el.id);
      if (idx >= 0) _elements[idx] = el;
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  /// Same as [_updateElement] but coalesced into the active gesture.
  void _updateElementLive(EditorElement el) {
    _updateGesture(() {
      final idx = _elements.indexWhere((e) => e.id == el.id);
      if (idx >= 0) _elements[idx] = el;
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  Future<void> _pickBackground() async {
    await showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorIconsRegular.palette),
              title: const Text('Color & gradient'),
              trailing: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: _backgroundGradientEnd == null ? _background : null,
                  gradient: _backgroundGradientEnd == null
                      ? null
                      : LinearGradient(
                          colors: [_background, _backgroundGradientEnd!],
                        ),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black26),
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _pickBackgroundColor();
              },
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.image),
              title: Text(
                _backgroundImagePath == null
                    ? 'Background photo'
                    : 'Replace background photo',
              ),
              onTap: () async {
                Navigator.pop(context);
                final path = await _pickAndStoreImage(ImageSource.gallery);
                if (path == null || !mounted) return;
                _mutate(() => _backgroundImagePath = path);
              },
            ),
            if (_backgroundImagePath != null)
              ListTile(
                leading: const Icon(PhosphorIconsRegular.trash),
                title: const Text('Remove background photo'),
                onTap: () {
                  Navigator.pop(context);
                  _mutate(() => _backgroundImagePath = null);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickBackgroundColor() async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: _background,
      initialGradientEnd: _backgroundGradientEnd,
      allowGradientStyle: false,
      title: 'Background',
    );
    if (picked == null || !mounted) return;
    _mutate(() {
      _background = picked.color;
      _backgroundGradientEnd = picked.gradientEnd;
    });
  }

  void _cycleTextAlign() {
    final e = _selected;
    if (e == null) return;
    _mutate(() {
      e.textAlign = switch (e.textAlign) {
        'left' => 'center',
        'center' => 'right',
        _ => 'left',
      };
    });
  }

  Future<void> _showAlignSheet(EditorElement el) async {
    await PositionSheet.show(
      context,
      element: el,
      designWidth: _draft.width.toDouble(),
      designHeight: _draft.height.toDouble(),
      mutate: _mutate,
      onForward: () => _reorderSelected(1),
      onBackward: () => _reorderSelected(-1),
      onToFront: _bringFront,
      onToBack: _sendBack,
    );
  }

  /// Moves the selected element one step up (+1) or down (-1) the layer stack.
  void _reorderSelected(int delta) {
    final e = _selected;
    if (e == null || _elements.length < 2) return;
    _mutate(() {
      final sorted = _elements.toList()
        ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
      final from = sorted.indexWhere((x) => x.id == e.id);
      final to = from + delta;
      if (from < 0 || to < 0 || to >= sorted.length) return;
      sorted
        ..removeAt(from)
        ..insert(to, e);
      for (var i = 0; i < sorted.length; i++) {
        sorted[i].zIndex = i;
      }
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  Future<void> _showMultiAlignSheet() async {
    final list = _selectionList;
    if (list.length < 2) return;

    Rect bounds() => list
        .map((e) => Rect.fromLTWH(e.x, e.y, e.width, e.height))
        .reduce((a, b) => a.expandToInclude(b));

    void apply(void Function(Rect bounds) fn) {
      final r = bounds();
      _mutate(() => fn(r));
    }

    Widget option(String label, void Function(Rect bounds) fn) =>
        OutlinedButton(onPressed: () => apply(fn), child: Text(label));

    await GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Align ${list.length} elements',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    option('Left', (r) {
                      for (final e in list) {
                        e.x = r.left;
                      }
                    }),
                    option('Center', (r) {
                      for (final e in list) {
                        e.x = r.center.dx - e.width / 2;
                      }
                    }),
                    option('Right', (r) {
                      for (final e in list) {
                        e.x = r.right - e.width;
                      }
                    }),
                    option('Top', (r) {
                      for (final e in list) {
                        e.y = r.top;
                      }
                    }),
                    option('Middle', (r) {
                      for (final e in list) {
                        e.y = r.center.dy - e.height / 2;
                      }
                    }),
                    option('Bottom', (r) {
                      for (final e in list) {
                        e.y = r.bottom - e.height;
                      }
                    }),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Space evenly',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('Horizontal'),
                      onPressed: list.length < 3
                          ? null
                          : () {
                              final sorted = [...list]
                                ..sort((a, b) => a.x.compareTo(b.x));
                              final r = bounds();
                              final total = sorted.fold(
                                0.0,
                                (sum, e) => sum + e.width,
                              );
                              final gap =
                                  (r.width - total) / (sorted.length - 1);
                              _mutate(() {
                                var x = r.left;
                                for (final e in sorted) {
                                  e.x = x;
                                  x += e.width + gap;
                                }
                              });
                            },
                    ),
                    ActionChip(
                      label: const Text('Vertical'),
                      onPressed: list.length < 3
                          ? null
                          : () {
                              final sorted = [...list]
                                ..sort((a, b) => a.y.compareTo(b.y));
                              final r = bounds();
                              final total = sorted.fold(
                                0.0,
                                (sum, e) => sum + e.height,
                              );
                              final gap =
                                  (r.height - total) / (sorted.length - 1);
                              _mutate(() {
                                var y = r.top;
                                for (final e in sorted) {
                                  e.y = y;
                                  y += e.height + gap;
                                }
                              });
                            },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showLayersSheet() {
    showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Layers',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Long-press to multi-select · ⋮ to rename.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ReorderableListView(
                  shrinkWrap: true,
                  onReorderItem: (oldIndex, newIndex) {
                    _mutate(() {
                      final display = _elements.reversed.toList();
                      final item = display.removeAt(oldIndex);
                      display.insert(newIndex, item);
                      _elements
                        ..clear()
                        ..addAll(display.reversed);
                      for (int i = 0; i < _elements.length; i++) {
                        _elements[i].zIndex = i;
                      }
                      _draft = _draft.copyWith(elements: [..._elements]);
                    });
                    setModal(() {});
                  },
                  children: [
                    for (final e in _elements.reversed)
                      ListTile(
                        key: ValueKey(e.id),
                        leading: _layerThumb(e),
                        title: Text(_labelFor(e)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                e.visible
                                    ? PhosphorIconsRegular.eye
                                    : PhosphorIconsRegular.eyeSlash,
                              ),
                              onPressed: () {
                                _updateElement(
                                  e,
                                  () => e.visible = !e.visible,
                                );
                                setModal(() {});
                              },
                            ),
                            IconButton(
                              isSelected: e.locked,
                              icon: const Icon(PhosphorIconsRegular.lockSimple),
                              tooltip: e.locked ? 'Unlock' : 'Lock',
                              onPressed: () {
                                _updateElement(e, () => e.locked = !e.locked);
                                setModal(() {});
                              },
                            ),
                            PopupMenuButton<String>(
                              onSelected: (value) {
                                switch (value) {
                                  case 'rename':
                                    _renameElement(e, setModal);
                                  case 'duplicate':
                                    _duplicateElement(e);
                                    setModal(() {});
                                  case 'delete':
                                    _mutate(() {
                                      _draft = _draft.copyWith(
                                        elements: _elements
                                            .where((x) => x.id != e.id)
                                            .toList(),
                                      );
                                      _selectedIds.remove(e.id);
                                    });
                                    setModal(() {});
                                }
                              },
                              itemBuilder: (context) => const [
                                PopupMenuItem(
                                  value: 'rename',
                                  child: Text('Rename'),
                                ),
                                PopupMenuItem(
                                  value: 'duplicate',
                                  child: Text('Duplicate'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                        selected: _selectedIds.contains(e.id),
                        onTap: () {
                          _selectElement(e);
                          setModal(() {});
                        },
                        onLongPress: () {
                          _selectElement(e, toggle: true);
                          setModal(() {});
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatVersionTime(DateTime t) {
    final local = t.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${local.day}/${local.month} · $hh:$mm';
  }

  void _restoreVersion(Draft version) {
    _pushHistory();
    setState(() {
      _draft = version.copyWith(updatedAt: DateTime.now());
      _background = version.backgroundColor;
      _backgroundGradientEnd = version.backgroundGradientEnd;
      _backgroundImagePath = version.backgroundImagePath;
      _selectedIds.clear();
      _cropId = null;
    });
    _save();
  }

  Future<void> _showVersionHistory() async {
    final versions = await VersionStore.load(_draft.id);
    if (!mounted) return;
    await showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.55,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Version history',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  if (versions.isNotEmpty)
                    TextButton(
                      onPressed: () async {
                        await VersionStore.clear(_draft.id);
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Clear'),
                    ),
                ],
              ),
            ),
            Flexible(
              child: versions.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('No saved versions yet.'),
                    )
                  : ListView(
                      shrinkWrap: true,
                      children: [
                        for (final (i, v) in versions.reversed.indexed)
                          ListTile(
                            leading: const Icon(
                              PhosphorIconsRegular.arrowCounterClockwise,
                            ),
                            title: Text(_formatVersionTime(v.savedAt)),
                            subtitle: Text(
                              '${v.draft.elements.length} elements · '
                              '${v.draft.sizeLabel}',
                            ),
                            trailing: i == 0
                                ? const Text('Latest')
                                : const Text('Restore'),
                            onTap: () {
                              Navigator.pop(context);
                              _restoreVersion(v.draft);
                            },
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _labelFor(EditorElement e) {
    final custom = e.name?.trim();
    if (custom != null && custom.isNotEmpty) return custom;
    return switch (e.type) {
      ElementType.text => e.text.isEmpty ? 'Text' : e.text,
      ElementType.image => 'Image',
      ElementType.shape => e.shape?.name ?? 'Shape',
    };
  }

  Widget _layerThumb(EditorElement e) {
    const size = 40.0;
    final Widget child = switch (e.type) {
      ElementType.image => ElementImage(
        path: e.imagePath,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: 120,
      ),
      ElementType.shape => CustomPaint(
        size: const Size(size, size),
        painter: EditorShapePainter(e, 1),
      ),
      ElementType.text => ColoredBox(
        color: Colors.white,
        child: Center(
          child: Text(
            'T',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: e.color,
            ),
          ),
        ),
      ),
    };
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(width: size, height: size, child: child),
    );
  }

  Future<void> _renameElement(
    EditorElement e,
    void Function(void Function()) setModal,
  ) async {
    final name = await showDialog<String>(
      barrierColor: Colors.transparent,
      context: context,
      builder: (context) => _RenameDialog(initial: e.name ?? _labelFor(e)),
    );
    if (name == null || !mounted) return;
    _mutate(() => e.name = name.isEmpty ? null : name);
    setModal(() {});
  }

  Future<void> _handleTool(EditorTool tool) async {
    if (tool == EditorTool.elements) {
      if (_activeTool == EditorTool.elements) {
        _closeElementsPanel();
      } else {
        _openElementsPanel();
      }
      return;
    }
    setState(() => _activeTool = tool);
    switch (tool) {
      case EditorTool.templates:
        await _showTemplatesSheet();
        break;
      case EditorTool.elements:
        // Rendered inline between the canvas and the bottom bar so the
        // toolbar stays reachable (Canva-style panel).
        break;
      case EditorTool.text:
        _addText();
        break;
      case EditorTool.cameraRoll:
        // Straight to the system gallery; the camera lives on the Uploads
        // sheet's first tile (Canva-style).
        await _addImage(ImageSource.gallery);
        break;
      case EditorTool.uploads:
        await _showUploadsSheet();
        break;
      case EditorTool.background:
        await _pickBackground();
        break;
      case EditorTool.layers:
        _showLayersSheet();
        break;
    }
  }

  Future<void> _showTemplatesSheet() async {
    await showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => TemplatesSheet(
        onApply: (t, keepExisting) =>
            _applyTemplate(t, keepExisting: keepExisting),
      ),
    );
  }

  Widget _buildElementsPanel({ScrollController? scrollController}) {
    return ElementsSheet(
      closeOnSelect: false,
      scrollController: scrollController,
      onAddShape: _addShape,
      onAddGrid: _addGrid,
      onAddText: _addText,
      onAddEmoji: _addEmoji,
      onAddPhotoPath: (path) {
        final sel = _selected;
        if (sel != null && sel.type == ElementType.image && !sel.locked) {
          _mutate(() => sel.imagePath = path);
        } else {
          _addImagePath(path);
        }
        _loadUploads();
      },
      onPickGallery: () async {
        final path = await _pickAndStoreImage(ImageSource.gallery);
        if (path == null) return;
        _addImagePath(path);
        RecentElementsStore.record(
          RecentElementEntry(
            kind: RecentElementKind.photo,
            value: path,
            label: 'Photo',
          ),
        );
      },
    );
  }

  Future<Uint8List> _renderExport(ExportOptions options) async {
    final prevSelected = Set<String>.from(_selectedIds);
    final prevTransparent = _exportTransparent;
    setState(() {
      _selectedIds.clear();
      _exportTransparent =
          options.format == ExportFormat.png && options.transparentBackground;
    });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Canvas is not ready to export.');
      }
      return await CanvasExporter.encodeBoundary(
        boundary: boundary,
        designWidth: _draft.width,
        options: options,
      );
    } finally {
      if (mounted) {
        setState(() {
          _selectedIds
            ..clear()
            ..addAll(prevSelected);
          _exportTransparent = prevTransparent;
        });
      }
    }
  }

  Future<void> _showExportSheet() async {
    await GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => Material(
        type: MaterialType.transparency,
        child: ExportSheet(
          draft: _draft,
          onDownload: (options) async {
            final bytes = await _renderExport(options);
            await CanvasExporter.saveToGallery(
              title: _draft.title,
              bytes: bytes,
              options: options,
            );
            if (!mounted) return;
            ScaffoldMessenger.of(this.context).showSnackBar(
              SnackBar(
                content: Text(
                  'Saved ${options.format.name.toUpperCase()} to Gallery '
                  '(${options.sizeLabel(_draft.width, _draft.height)})',
                ),
              ),
            );
          },
          onShare: (options) async {
            final bytes = await _renderExport(options);
            await CanvasExporter.shareBytes(
              title: _draft.title,
              bytes: bytes,
              options: options,
            );
          },
        ),
      ),
    );
  }

  Future<void> _showUploadsSheet() async {
    // The list is kept fresh on import/removal; opening must not wait on IO.
    unawaited(_loadUploads());
    var query = '';
    await showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) {
          final q = query.trim().toLowerCase();
          final uploads = q.isEmpty
              ? _uploads
              : _uploads
                    .where(
                      (f) => f.path.split('/').last.toLowerCase().contains(q),
                    )
                    .toList();
          return ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            child: Padding(
              // Keep the sheet content above the keyboard while searching.
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                    child: TextField(
                      onChanged: (value) => setModal(() => query = value),
                      decoration: const InputDecoration(
                        hintText: 'Search uploads…',
                        isDense: true,
                        prefixIcon: Icon(
                          PhosphorIconsRegular.magnifyingGlass,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () async {
                          final path = await _pickAndStoreImage(
                            ImageSource.gallery,
                          );
                          if (path == null || !mounted) return;
                          setModal(() {});
                        },
                        icon: const Icon(
                          PhosphorIconsRegular.uploadSimple,
                          size: 18,
                        ),
                        label: const Text('Upload files'),
                      ),
                    ),
                  ),
                  Flexible(
                    child: uploads.isEmpty && q.isNotEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text('No uploads match "$query"'),
                          )
                        : Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: GridView.builder(
                                  shrinkWrap: true,
                                  padding: const EdgeInsets.all(16),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 3,
                                        crossAxisSpacing: 8,
                                        mainAxisSpacing: 8,
                                      ),
                                  // Canva-style: the camera is the first tile.
                                  itemCount: uploads.length + (q.isEmpty ? 1 : 0),
                                  itemBuilder: (context, i) {
                                    final index = q.isEmpty ? i - 1 : i;
                                    if (index < 0) return _cameraTile(context);
                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.pop(context);
                                        _addImagePath(uploads[index].path);
                                      },
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: ElementImage(
                                          path: uploads[index].path,
                                          fit: BoxFit.cover,
                                          cacheWidth: 300,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              if (uploads.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.only(bottom: 16),
                                  child: Text('No uploads yet'),
                                ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// First tile of the uploads grid: shoot a photo and drop it on the canvas.
  Widget _cameraTile(BuildContext sheetContext) {
    return GestureDetector(
      onTap: () async {
        final path = await _pickAndStoreImage(ImageSource.camera);
        if (path == null || !mounted) return;
        if (sheetContext.mounted) Navigator.pop(sheetContext);
        _addImagePath(path);
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(PhosphorIconsRegular.camera, size: 24),
            SizedBox(height: 4),
            Text(
              'Camera',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  /// Canvas background as a decoration: solid color, gradient, or photo.
  BoxDecoration _backgroundDecoration({required bool forExport}) {
    final transparent = forExport && _exportTransparent;
    final image = _backgroundImagePath;
    final gradient = _backgroundGradientEnd;
    final hasGradient = !transparent && image == null && gradient != null;
    return BoxDecoration(
      color: transparent
          ? Colors.transparent
          : (hasGradient ? null : _background),
      gradient: hasGradient
          ? LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [_background, gradient],
            )
          : null,
      image: transparent || image == null
          ? null
          : DecorationImage(image: FileImage(File(image)), fit: BoxFit.cover),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Built once per frame; each element view excludes itself while snapping.
    final snapRects = [
      for (final e in _elements)
        if (e.visible) Rect.fromLTWH(e.x, e.y, e.width, e.height),
    ];
    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: GlassBackdropGroup(
        child: GlassScaffold(
          background: const GlassBackdrop(),
          extendBody: false,
          appBarHeight: 54,
          appBar: GlassAppBar(
            toolbarHeight: 54,
            centerTitle: false,
            leading: GlassIconButton(
              icon: const Icon(PhosphorIconsRegular.caretLeft),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _draft.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                Text(_draft.sizeLabel, style: theme.textTheme.labelSmall),
              ],
            ),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert),
                tooltip: 'View options',
                onSelected: (value) {
                  if (value == 'history') {
                    _showVersionHistory();
                    return;
                  }
                  setState(() {
                    switch (value) {
                      case 'selectAll':
                        _selectedIds
                          ..clear()
                          ..addAll(_elements.map((e) => e.id));
                      case 'deselect':
                        _selectedIds.clear();
                      case 'rulers':
                        _showRulers = !_showRulers;
                      case 'grid':
                        _showGrid = !_showGrid;
                      case 'margins':
                        _showMargins = !_showMargins;
                    }
                  });
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'history',
                    child: Text('Version history'),
                  ),
                  if (_elements.isNotEmpty)
                    const PopupMenuItem(
                      value: 'selectAll',
                      child: Text('Select all'),
                    ),
                  if (_selectedIds.isNotEmpty)
                    const PopupMenuItem(
                      value: 'deselect',
                      child: Text('Deselect'),
                    ),
                  CheckedPopupMenuItem(
                    value: 'rulers',
                    checked: _showRulers,
                    child: const Text('Rulers'),
                  ),
                  CheckedPopupMenuItem(
                    value: 'grid',
                    checked: _showGrid,
                    child: const Text('Grid'),
                  ),
                  CheckedPopupMenuItem(
                    value: 'margins',
                    checked: _showMargins,
                    child: const Text('Margins'),
                  ),
                ],
              ),
              GlassIconButton(
                icon: const Icon(PhosphorIconsRegular.arrowCounterClockwise),
                onPressed: _undoAction,
              ),
              GlassIconButton(
                icon: const Icon(PhosphorIconsRegular.arrowClockwise),
                onPressed: _redoAction,
              ),
              Tooltip(
                message: 'Export',
                child: GlassButton(
                  label: 'Export',
                  icon: const Icon(PhosphorIconsRegular.export, size: 16),
                  style: GlassButtonStyle.prominent,
                  tintColor: theme.colorScheme.primary,
                  onTap: _showExportSheet,
                ),
              ),
            ],
          ),
          body: Material(
            type: MaterialType.transparency,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxWidth = constraints.maxWidth - 36;
                final maxHeight = constraints.maxHeight - 160;
                final aspect = _draft.width / _draft.height;
                final canvasWidth = math.min(maxWidth, maxHeight * aspect);
                final canvasHeight = canvasWidth / aspect;
                final scale = canvasWidth / _draft.width;
                return Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, outer) {
                          final canvasLeft = (outer.maxWidth - canvasWidth) / 2;
                          final canvasTop =
                              (outer.maxHeight - canvasHeight) / 2;
                          return Stack(
                            children: [
                              Center(
                                child: InteractiveViewer(
                                  transformationController: _zoom,
                                  minScale: 0.8,
                                  maxScale: 4,
                                  child: GestureDetector(
                                    onDoubleTap: () =>
                                        _zoom.value = Matrix4.identity(),
                                    onTap: _onCanvasBackgroundTap,
                                    child: Container(
                                      width: canvasWidth,
                                      height: canvasHeight,
                                      decoration:
                                          _backgroundDecoration(
                                            forExport: false,
                                          ).copyWith(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: .06,
                                                ),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                              BoxShadow(
                                                color: Colors.black.withValues(
                                                  alpha: .10,
                                                ),
                                                blurRadius: 28,
                                                offset: const Offset(0, 12),
                                              ),
                                            ],
                                          ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            RepaintBoundary(
                                              key: _canvasKey,
                                              child: DecoratedBox(
                                                decoration:
                                                    _backgroundDecoration(
                                                      forExport: true,
                                                    ),
                                                child: Stack(
                                                  children: [
                                                    for (final e
                                                        in [..._elements]..sort(
                                                          (a, b) => a.zIndex
                                                              .compareTo(
                                                                b.zIndex,
                                                              ),
                                                        ))
                                                      if (e.visible)
                                                        ElementView(
                                                          key: ValueKey(
                                                            'element-${e.id}',
                                                          ),
                                                          element: e,
                                                          scale: scale,
                                                          selected: _selectedIds
                                                              .contains(e.id),
                                                          showHandles:
                                                              _selectedIds
                                                                      .length ==
                                                                  1 &&
                                                              _cropId == null,
                                                          cropping:
                                                              _cropId == e.id,
                                                          selectionCount:
                                                              _selectedIds
                                                                  .length,
                                                          canvasSize: Size(
                                                            canvasWidth,
                                                            canvasHeight,
                                                          ),
                                                          onSelect: () =>
                                                              _selectElement(e),
                                                          onLongPress: () =>
                                                              _selectElement(
                                                                e,
                                                                toggle: true,
                                                              ),
                                                          onMoveSelection:
                                                              _moveSelection,
                                                          onChanged:
                                                              _updateElementLive,
                                                          onGestureStart:
                                                              _startGesture,
                                                          onGestureEnd:
                                                              _endGesture,
                                                          onEdit: () =>
                                                              _replaceImage(e),
                                                          designSize: Size(
                                                            _draft.width
                                                                .toDouble(),
                                                            _draft.height
                                                                .toDouble(),
                                                          ),
                                                          snapTargets:
                                                              snapRects,
                                                          snapExclude: Rect.fromLTWH(
                                                            e.x,
                                                            e.y,
                                                            e.width,
                                                            e.height,
                                                          ),
                                                          onGuides:
                                                              (guides) {
                                                                if (_sameGuides(
                                                                  _guides,
                                                                  guides,
                                                                )) {
                                                                  return;
                                                                }
                                                                setState(
                                                                  () => _guides =
                                                                      guides,
                                                                );
                                                              },
                                                        ),
                                                    for (final guide in _guides)
                                                      Positioned(
                                                        left: guide.vertical
                                                            ? guide.position *
                                                                  scale
                                                            : 0,
                                                        top: guide.vertical
                                                            ? 0
                                                            : guide.position *
                                                                  scale,
                                                        child: IgnorePointer(
                                                          child: Container(
                                                            width:
                                                                guide.vertical
                                                                ? 1
                                                                : canvasWidth,
                                                            height:
                                                                guide.vertical
                                                                ? canvasHeight
                                                                : 1,
                                                            color: const Color(
                                                              0xFFE11D48,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    if (_elements.isEmpty)
                                                      Positioned.fill(
                                                        child: IgnorePointer(
                                                          child: Center(
                                                            child: Padding(
                                                              padding:
                                                                  const EdgeInsets.all(
                                                                    24,
                                                                  ),
                                                              child: Text(
                                                                'Tap Text, Elements or '
                                                                'Templates below to start',
                                                                textAlign:
                                                                    TextAlign
                                                                        .center,
                                                                style:
                                                                    Theme.of(
                                                                      context,
                                                                    ).textTheme.bodyMedium?.copyWith(
                                                                      color: Theme.of(
                                                                        context,
                                                                      ).colorScheme.onSurfaceVariant,
                                                                    ),
                                                              ),
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            if (_showGrid ||
                                                _showMargins ||
                                                _showRulers)
                                              Positioned.fill(
                                                child: IgnorePointer(
                                                  child: CustomPaint(
                                                    painter:
                                                        CanvasOverlayPainter(
                                                          scale: scale,
                                                          designSize: Size(
                                                            _draft.width
                                                                .toDouble(),
                                                            _draft.height
                                                                .toDouble(),
                                                          ),
                                                          grid: _showGrid,
                                                          margins: _showMargins,
                                                          rulers: _showRulers,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              // Keys keep Flutter matching these by identity: the
                              // sheet's controller asserts if a rebuild shifts the
                              // children list and re-creates the sheet state.
                              if (_selectionPillRect(scale, canvasWidth)
                                  case final Rect pillRect)
                                Positioned(
                                  key: const ValueKey('selection-pill'),
                                  left: canvasLeft + pillRect.left,
                                  top: canvasTop + pillRect.top,
                                  child: ElementActionPill(
                                    onDuplicate: _duplicateSelected,
                                    onDelete: _deleteSelected,
                                    onMore: _showSelectionMoreSheet,
                                  ),
                                ),
                              // Quick color swatch strip: floats over the canvas
                              // bottom edge (no layout cost, so the canvas never
                              // rescales when it opens).
                              if (_colorStripVisible &&
                                  _selectedIds.length == 1 &&
                                  _selected != null)
                                Positioned(
                                  key: const ValueKey('color-swatch-strip'),
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: ColorSwatchStrip(
                                    current: _selected!.color,
                                    onPick: (c) => _mutate(() {
                                      _selected!.color = c;
                                      _selected!.gradientEndColor = null;
                                    }),
                                    onTransparent: () => _mutate(() {
                                      _selected!.color = _selected!.color
                                          .withValues(alpha: 0);
                                      _selected!.gradientEndColor = null;
                                    }),
                                    onExpand: () => _pickColor(_selected!),
                                  ),
                                ),
                              if (_strokeColorStripVisible &&
                                  _selectedIds.length == 1 &&
                                  _selected != null &&
                                  _selected!.type == ElementType.shape)
                                Positioned(
                                  key: const ValueKey(
                                    'stroke-color-swatch-strip',
                                  ),
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: ColorSwatchStrip(
                                    current:
                                        _selected!.strokeColor ??
                                        const Color(0xFF111214),
                                    onPick: (c) => _mutate(
                                      () => _applyStrokeColor(_selected!, c),
                                    ),
                                    onTransparent: () => _mutate(() {
                                      _selected!.strokeStyle = StrokeStyle.none;
                                      _selected!.strokeWidth = 0;
                                    }),
                                    onExpand: () =>
                                        _pickStrokeColor(_selected!),
                                  ),
                                ),
                              if (_activeTool == EditorTool.elements)
                                Positioned.fill(
                                  key: const ValueKey('elements-sheet'),
                                  child: LayoutBuilder(
                                    builder: (context, slot) {
                                      // Keep the collapsed sheet above the search bar's
                                      // natural height (~130px) so its Column never
                                      // overflows; the panel closes below this instead.
                                      _elementsMinExtent =
                                          (130 / slot.maxHeight)
                                              .clamp(0.12, 0.5)
                                              .toDouble();
                                      return DraggableScrollableSheet(
                                        controller: _elementsSheetController,
                                        initialChildSize: 0.6,
                                        minChildSize: _elementsMinExtent,
                                        maxChildSize: 1,
                                        snap: true,
                                        snapSizes: const [0.6],
                                        builder: (context, scrollController) => Container(
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                const BorderRadius.vertical(
                                                  top: Radius.circular(18),
                                                ),
                                            border: Border(
                                              top: BorderSide(
                                                color: theme
                                                    .colorScheme
                                                    .outlineVariant,
                                              ),
                                            ),
                                          ),
                                          child: Column(
                                            children: [
                                              // Grab handle: drag up to expand
                                              // the panel, down to dismiss it.
                                              // Drives the sheet controller
                                              // directly so the content ListView
                                              // stays its only scroll position.
                                              GestureDetector(
                                                behavior:
                                                    HitTestBehavior.opaque,
                                                onVerticalDragUpdate: (details) {
                                                  final controller =
                                                      _elementsSheetController;
                                                  if (controller == null ||
                                                      !controller.isAttached) {
                                                    return;
                                                  }
                                                  final target =
                                                      (controller.size -
                                                              details.delta.dy /
                                                                  slot.maxHeight)
                                                          .clamp(
                                                            _elementsMinExtent,
                                                            1.0,
                                                          )
                                                          .toDouble();
                                                  controller.jumpTo(target);
                                                },
                                                onVerticalDragEnd: (details) {
                                                  final controller =
                                                      _elementsSheetController;
                                                  if (controller == null ||
                                                      !controller.isAttached) {
                                                    return;
                                                  }
                                                  final velocity = details
                                                      .velocity
                                                      .pixelsPerSecond
                                                      .dy;
                                                  if (velocity < -500) {
                                                    controller.animateTo(
                                                      1,
                                                      duration: const Duration(
                                                        milliseconds: 250,
                                                      ),
                                                      curve: Curves.easeOut,
                                                    );
                                                  } else if (velocity > 500) {
                                                    _closeElementsPanel();
                                                  } else {
                                                    // Snap to the nearest detent:
                                                    // dismissed, half, or full.
                                                    final detents = [
                                                      _elementsMinExtent,
                                                      0.6,
                                                      1.0,
                                                    ];
                                                    final nearest = detents.reduce(
                                                      (a, b) =>
                                                          (controller.size - a)
                                                                  .abs() <
                                                              (controller.size -
                                                                      b)
                                                                  .abs()
                                                          ? a
                                                          : b,
                                                    );
                                                    if (nearest ==
                                                        _elementsMinExtent) {
                                                      _closeElementsPanel();
                                                    } else {
                                                      controller.jumpTo(
                                                        nearest,
                                                      );
                                                    }
                                                  }
                                                },
                                                child: SizedBox(
                                                  key: const Key(
                                                    'elements_drag_handle',
                                                  ),
                                                  height: 28,
                                                  width: double.infinity,
                                                  child: Center(
                                                    child: Container(
                                                      width: 40,
                                                      height: 4,
                                                      decoration: BoxDecoration(
                                                        color: theme
                                                            .colorScheme
                                                            .outlineVariant,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              2,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              Expanded(
                                                child: MediaQuery.removePadding(
                                                  context: context,
                                                  removeBottom: true,
                                                  child: _buildElementsPanel(
                                                    scrollController:
                                                        scrollController,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                    EditorBottomBar(
                      activeTool: _selectedIds.isEmpty ? _activeTool : null,
                      actions: _selectionBarItems(),
                      onTool: (tool) => _handleTool(tool),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Circular minus/plus stepper used beside sliders in editor sheets.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled ? Colors.black26 : const Color(0xFFE5E7EB),
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: enabled ? Colors.black : Colors.black26,
            ),
          ),
        ),
      ),
    );
  }
}

/// Rename-layer dialog body owning its text controller.
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename layer'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Name'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Rename'),
        ),
      ],
    );
  }
}
