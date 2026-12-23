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
import '../widgets/element_style_helpers.dart';
import '../widgets/elements_sheet.dart';
import '../widgets/glass_surface.dart';
import '../widgets/shape_painter.dart';
import '../widgets/snap_helper.dart';
import '../widgets/template_preview.dart';
import 'editor/editor_bottom_bar.dart';
import 'editor/bar_action_icons.dart';
import 'editor/color_swatch_strip.dart';
import 'editor/corners_sheet.dart';
import 'editor/element_action_pill.dart';
import 'editor/effects_sheet.dart';
import 'editor/export_sheet.dart';
import 'editor/selection_more_sheet.dart';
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

  /// Persists the current draft. Writes are queued so a fast gesture-end save
  /// can never be overwritten by an earlier, slower one.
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
        .catchError((Object _) {});
  }

  void _mutate(void Function() fn, {bool history = true, bool persist = true}) {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const Spacer(),
            Text(valueText, style: const TextStyle(fontSize: 12)),
          ],
        ),
        Slider(value: value, min: min, max: max, onChanged: onChanged),
      ],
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
      final files =
          folder
              .listSync()
              .whereType<File>()
              .where((f) => !f.path.endsWith('.tmp'))
              .toList()
            ..sort((a, b) => b.path.compareTo(a.path));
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
    final dest = File('${folder.path}/${_newId()}.$ext');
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

  /// Labeled actions for the single selected element (the pill's '…' sheet).
  List<MoreAction> _singleSelectionActions(
    EditorElement el,
    BuildContext sheetContext,
  ) {
    return [
      MoreAction(
        icon: PhosphorIconsRegular.paintBrush,
        label: 'Color',
        onTap: () {
          Navigator.of(sheetContext).pop();
          _pickColor(el);
        },
      ),
      if (el.type == ElementType.text) ...[
        MoreAction(
          icon: PhosphorIconsRegular.textAa,
          label: 'Font',
          onTap: () {
            Navigator.of(sheetContext).pop();
            _pickFont(el);
          },
        ),
        MoreAction(
          icon: PhosphorIconsRegular.textAlignLeft,
          label: 'Text align',
          onTap: _cycleTextAlign,
        ),
        MoreAction(
          icon: Icons.tune_rounded,
          label: 'Text style',
          onTap: () {
            Navigator.of(sheetContext).pop();
            _openTextStyleSheet(el);
          },
        ),
      ],
      if (el.type == ElementType.image) ...[
        MoreAction(
          icon: PhosphorIconsRegular.image,
          label: 'Replace',
          onTap: () {
            Navigator.of(sheetContext).pop();
            _replaceImage(el);
          },
        ),
        MoreAction(
          icon: Icons.crop,
          label: 'Crop',
          onTap: () {
            Navigator.of(sheetContext).pop();
            setState(() {
              _cropId = _cropId == el.id ? null : el.id;
            });
          },
        ),
        MoreAction(
          icon: PhosphorIconsRegular.arrowsOutSimple,
          label: el.imageFit == 'cover' ? 'Fill' : 'Fit',
          onTap: () => _mutate(() {
            el.imageFit = el.imageFit == 'cover' ? 'contain' : 'cover';
          }),
        ),
        if (el.imagePath != null && el.imagePath!.isNotEmpty)
          MoreAction(
            icon: PhosphorIconsRegular.sparkle,
            label: 'Remove BG',
            onTap: _removingBg ? () {} : () => _removeBackground(el),
          ),
      ],
      if (el.type == ElementType.shape)
        MoreAction(
          icon: Icons.line_style,
          label: 'Style',
          onTap: () {
            Navigator.of(sheetContext).pop();
            _openEffectsSheet(el);
          },
        ),
      if (el.type == ElementType.shape)
        MoreAction(
          icon: Icons.rounded_corner,
          label: 'Corners',
          onTap: () {
            Navigator.of(sheetContext).pop();
            _openCornersSheet(el);
          },
        ),
      if (el.type == ElementType.image)
        MoreAction(
          icon: Icons.tune_rounded,
          label: 'Effects',
          onTap: () {
            Navigator.of(sheetContext).pop();
            _openEffectsSheet(el);
          },
        ),
      MoreAction(
        icon: PhosphorIconsRegular.lockSimple,
        label: el.lockAspect ? 'Unlock size' : 'Lock size',
        onTap: () => _mutate(() {
          el.lockAspect = !el.lockAspect;
        }),
      ),
      MoreAction(
        icon: PhosphorIconsRegular.selectionForeground,
        label: 'Bring front',
        onTap: _bringFront,
      ),
      MoreAction(
        icon: PhosphorIconsRegular.selectionBackground,
        label: 'Send back',
        onTap: _sendBack,
      ),
      MoreAction(
        icon: PhosphorIconsRegular.copy,
        label: 'Duplicate',
        onTap: () {
          Navigator.of(sheetContext).pop();
          _duplicateSelected();
        },
      ),
      MoreAction(
        icon: PhosphorIconsRegular.trash,
        label: 'Delete',
        onTap: () {
          Navigator.of(sheetContext).pop();
          _deleteSelected();
        },
      ),
    ];
  }

  /// Labeled actions for a multi-selection (the pill's '…' sheet).
  List<MoreAction> _multiSelectionActions(BuildContext sheetContext) {
    return [
      MoreAction(
        icon: PhosphorIconsRegular.squaresFour,
        label: 'Group',
        onTap: _groupSelection,
      ),
      MoreAction(
        icon: Icons.merge_type,
        label: 'Ungroup',
        onTap: _ungroupSelection,
      ),
      MoreAction(
        icon: PhosphorIconsRegular.selectionForeground,
        label: 'Bring front',
        onTap: _bringFront,
      ),
      MoreAction(
        icon: PhosphorIconsRegular.selectionBackground,
        label: 'Send back',
        onTap: _sendBack,
      ),
      MoreAction(
        icon: PhosphorIconsRegular.copy,
        label: 'Duplicate',
        onTap: () {
          Navigator.of(sheetContext).pop();
          _duplicateSelected();
        },
      ),
      MoreAction(
        icon: PhosphorIconsRegular.trash,
        label: 'Delete',
        onTap: () {
          Navigator.of(sheetContext).pop();
          _deleteSelected();
        },
      ),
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
            final theme = Theme.of(context);
            final pct = transparencyOf(el.opacity);
            void step(int delta) {
              _mutate(() {
                el.opacity = opacityFor(pct + delta);
              });
              setSheet(() {});
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Transparency',
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      Container(
                        width: 56,
                        height: 38,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFE5E7EB)),
                        ),
                        child: Text('$pct%', style: theme.textTheme.titleSmall),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      _StepButton(
                        icon: Icons.remove,
                        tooltip: 'Less transparent',
                        onTap: pct <= 0 ? null : () => step(-1),
                      ),
                      Expanded(
                        child: Slider(
                          key: const ValueKey('transparency-slider'),
                          value: pct.toDouble(),
                          min: 0,
                          max: 100,
                          divisions: 100,
                          label: '$pct%',
                          onChangeStart: (_) => _startGesture(),
                          onChanged: (v) {
                            el.opacity = opacityFor(v.round());
                            _updateElementLive(el);
                            setSheet(() {});
                          },
                          onChangeEnd: (_) => _endGesture(),
                        ),
                      ),
                      _StepButton(
                        icon: Icons.add,
                        tooltip: 'More transparent',
                        onTap: pct >= 100 ? null : () => step(1),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// 'More' sheet from the selection pill: a labeled action grid.
  Future<void> _showSelectionMoreSheet() {
    final single = _selected;
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) => SelectionMoreSheet(
        actions: single != null
            ? _singleSelectionActions(single, sheetContext)
            : _multiSelectionActions(sheetContext),
      ),
    );
  }

  /// Bottom-bar actions for the current selection (Canva-style); null shows
  /// the normal tool row.
  List<EditorBarAction>? _selectionBarItems() {
    if (_selectedIds.isEmpty) return null;
    if (_selectedIds.length > 1) {
      return [
        EditorBarAction(
          icon: PhosphorIconsRegular.squaresFour,
          label: 'Group',
          onTap: _groupSelection,
        ),
        EditorBarAction(
          icon: Icons.merge_type,
          label: 'Ungroup',
          onTap: _ungroupSelection,
        ),
        EditorBarAction(
          icon: PhosphorIconsRegular.cornersOut,
          label: 'Align',
          onTap: _showMultiAlignSheet,
        ),
        EditorBarAction(
          icon: PhosphorIconsRegular.stack,
          label: 'Layers',
          onTap: _showLayersSheet,
        ),
        EditorBarAction(
          icon: Icons.check,
          label: 'Done',
          highlight: true,
          onTap: _clearSelection,
        ),
      ];
    }
    final el = _selected!;
    return [
      EditorBarAction(
        icon: PhosphorIconsRegular.paintBrush,
        label: 'Color',
        swatchColor: el.color,
        onTap: _openColorStrip,
      ),
      if (el.type == ElementType.shape)
        EditorBarAction(
          icon: Icons.border_color,
          label: 'Stroke color',
          glyph: StrokeColorGlyph(
            color: el.strokeColor,
            visible: el.strokeStyle != StrokeStyle.none && el.strokeWidth > 0,
          ),
          onTap: _openStrokeColorStrip,
        ),
      if (el.type == ElementType.text)
        EditorBarAction(
          icon: PhosphorIconsRegular.textAa,
          label: 'Font',
          onTap: () => _pickFont(el),
        ),
      if (el.type == ElementType.text)
        EditorBarAction(
          icon: Icons.tune_rounded,
          label: 'Style',
          onTap: () => _openTextStyleSheet(el),
        ),
      if (el.type == ElementType.image) ...[
        EditorBarAction(
          icon: PhosphorIconsRegular.image,
          label: 'Replace',
          onTap: () => _replaceImage(el),
        ),
        EditorBarAction(
          icon: Icons.crop,
          label: 'Crop',
          onTap: () => setState(() {
            _cropId = _cropId == el.id ? null : el.id;
          }),
        ),
        if (el.imagePath != null && el.imagePath!.isNotEmpty)
          EditorBarAction(
            icon: PhosphorIconsRegular.sparkle,
            label: 'Remove BG',
            onTap: _removingBg ? () {} : () => _removeBackground(el),
          ),
      ],
      if (el.type == ElementType.shape)
        EditorBarAction(
          icon: Icons.line_style,
          label: 'Style',
          onTap: () => _openEffectsSheet(el),
        ),
      if (el.type == ElementType.shape)
        EditorBarAction(
          icon: Icons.rounded_corner,
          label: 'Corners',
          onTap: () => _openCornersSheet(el),
        ),
      if (el.type == ElementType.image)
        EditorBarAction(
          icon: Icons.tune_rounded,
          label: 'Effects',
          onTap: () => _openEffectsSheet(el),
        ),
      EditorBarAction(
        icon: Icons.opacity,
        label: 'Transparency',
        glyph: const TransparencyGlyph(),
        onTap: () => _showTransparencySheet(el),
      ),
      EditorBarAction(
        icon: Icons.open_with,
        label: 'Position',
        onTap: () => _showAlignSheet(el),
      ),
      EditorBarAction(
        icon: PhosphorIconsRegular.stack,
        label: 'Layers',
        onTap: _showLayersSheet,
      ),
      EditorBarAction(
        icon: Icons.check,
        label: 'Done',
        highlight: true,
        onTap: _clearSelection,
      ),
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

  Future<void> _pickStrokeColor(EditorElement el) async {
    if (_strokeColorStripVisible) {
      setState(() => _strokeColorStripVisible = false);
    }
    final prevColor = el.strokeColor;
    final prevWidth = el.strokeWidth;
    final prevStyle = el.strokeStyle;
    final undoDepth = _undo.length;

    final picked = await ColorPickerSheet.show(
      context,
      initial: el.strokeColor ?? const Color(0xFF111214),
      allowGradient: false,
      title: 'Stroke color',
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onColorChanged: (sel) {
        _applyStrokeColor(el, sel.color);
        _updateElementLive(el);
      },
    );
    if (_gestureOpen) _endGesture();
    if (!mounted) return;
    if (picked == null) {
      // Cancelled: revert the live preview and drop the session's undo steps.
      setState(() {
        el.strokeColor = prevColor;
        el.strokeWidth = prevWidth;
        el.strokeStyle = prevStyle;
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
      _mutate(() => _applyStrokeColor(el, picked.color));
    } else {
      setState(() => _applyStrokeColor(el, picked.color));
      _save();
    }
  }

  Future<void> _pickColor(EditorElement el) async {
    if (_colorStripVisible) setState(() => _colorStripVisible = false);
    final allowGradient = el.type != ElementType.image;
    final prevColor = el.color;
    final prevEnd = el.gradientEndColor;
    final prevStyle = el.gradientStyle;
    final undoDepth = _undo.length;

    void apply(ColorSelection sel) {
      el.color = sel.color;
      if (allowGradient) {
        el.gradientEndColor = sel.gradientEnd;
        el.gradientStyle = sel.style ?? el.gradientStyle;
      }
    }

    final picked = await ColorPickerSheet.show(
      context,
      initial: el.color,
      initialGradientEnd: allowGradient ? el.gradientEndColor : null,
      initialStyle: allowGradient ? el.gradientStyle : null,
      allowGradient: allowGradient,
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
        el.color = prevColor;
        if (allowGradient) {
          el.gradientEndColor = prevEnd;
          el.gradientStyle = prevStyle;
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
                              el.fontFamily = null;
                              _updateElement(el);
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
      el.fontFamily = picked.isEmpty ? null : picked;
      _updateElement(el);
    }
  }

  void _updateElement(EditorElement el) {
    _mutate(() {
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
            child: _AlignSheetBody(
              element: el,
              designWidth: _draft.width.toDouble(),
              designHeight: _draft.height.toDouble(),
              mutate: _mutate,
            ),
          ),
        ),
      ),
    );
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
        builder: (context, setModal) => SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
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
              Expanded(
                child: ReorderableListView(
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
                                e.visible = !e.visible;
                                _updateElement(e);
                                setModal(() {});
                              },
                            ),
                            IconButton(
                              isSelected: e.locked,
                              icon: const Icon(PhosphorIconsRegular.lockSimple),
                              tooltip: e.locked ? 'Unlock' : 'Lock',
                              onPressed: () {
                                e.locked = !e.locked;
                                _updateElement(e);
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
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: Column(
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
            Expanded(
              child: versions.isEmpty
                  ? const Center(child: Text('No saved versions yet.'))
                  : ListView(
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
        await _showCameraRollSheet();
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
      builder: (context) => _TemplatesSheet(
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

  Future<void> _showCameraRollSheet() async {
    await showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorIconsRegular.camera),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(context);
                _addImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.images),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _addImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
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
    await _loadUploads();
    if (!mounted) return;
    await showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Uploads',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: _uploads.isEmpty
                  ? const Center(child: Text('No uploads yet'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: _uploads.length,
                      itemBuilder: (context, i) => GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          _addImagePath(_uploads[i].path);
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ElementImage(
                            path: _uploads[i].path,
                            fit: BoxFit.cover,
                            checkFileExists: true,
                            cacheWidth: 300,
                          ),
                        ),
                      ),
                    ),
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
                                                        _ElementView(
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
                                                          snapTargets: [
                                                            for (final other
                                                                in _elements)
                                                              if (other.id !=
                                                                      e.id &&
                                                                  other.visible)
                                                                Rect.fromLTWH(
                                                                  other.x,
                                                                  other.y,
                                                                  other.width,
                                                                  other.height,
                                                                ),
                                                          ],
                                                          onGuides: (guides) =>
                                                              setState(
                                                                () => _guides =
                                                                    guides,
                                                              ),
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
                                                        _CanvasOverlayPainter(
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

/// Position & size sheet content. Owns its text controllers so they are
/// disposed when the sheet content unmounts (after the exit animation) rather
/// than when show()'s future completes, which happens while the sheet is
/// still animating out and may rebuild once more.
class _AlignSheetBody extends StatefulWidget {
  const _AlignSheetBody({
    required this.element,
    required this.designWidth,
    required this.designHeight,
    required this.mutate,
  });

  final EditorElement element;
  final double designWidth;
  final double designHeight;
  final void Function(void Function()) mutate;

  @override
  State<_AlignSheetBody> createState() => _AlignSheetBodyState();
}

class _AlignSheetBodyState extends State<_AlignSheetBody> {
  late final EditorElement el = widget.element;
  late final TextEditingController xCtrl = TextEditingController(
    text: el.x.toStringAsFixed(0),
  );
  late final TextEditingController yCtrl = TextEditingController(
    text: el.y.toStringAsFixed(0),
  );
  late final TextEditingController wCtrl = TextEditingController(
    text: el.width.toStringAsFixed(0),
  );
  late final TextEditingController hCtrl = TextEditingController(
    text: el.height.toStringAsFixed(0),
  );
  late final TextEditingController rotCtrl = TextEditingController(
    text: (el.rotation * 180 / math.pi).toStringAsFixed(1),
  );

  double? read(TextEditingController c) => double.tryParse(c.text.trim());

  void applyFields() {
    final x = read(xCtrl);
    final y = read(yCtrl);
    final w = read(wCtrl);
    final h = read(hCtrl);
    final rot = read(rotCtrl);
    widget.mutate(() {
      if (x != null) el.x = x;
      if (y != null) el.y = y;
      if (w != null) el.width = w.clamp(20.0, 10000.0);
      if (h != null) el.height = h.clamp(20.0, 10000.0);
      if (rot != null) el.rotation = rot * math.pi / 180;
    });
  }

  Widget numberField(String label, TextEditingController c) => Expanded(
    child: TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
  );

  @override
  void dispose() {
    xCtrl.dispose();
    yCtrl.dispose();
    wCtrl.dispose();
    hCtrl.dispose();
    rotCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = widget.designWidth;
    final height = widget.designHeight;
    final options = <(String, double?, double?)>[
      ('Left', 0, null),
      ('Center', (width - el.width) / 2, null),
      ('Right', width - el.width, null),
      ('Top', null, 0),
      ('Middle', null, (height - el.height) / 2),
      ('Bottom', null, height - el.height),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Position & size', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Row(
          children: [
            numberField('X', xCtrl),
            const SizedBox(width: 8),
            numberField('Y', yCtrl),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            numberField('W', wCtrl),
            const SizedBox(width: 8),
            numberField('H', hCtrl),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            numberField('Rotation °', rotCtrl),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () {
                widget.mutate(() => el.rotation -= math.pi / 2);
                rotCtrl.text = (el.rotation * 180 / math.pi).toStringAsFixed(1);
                setState(() {});
              },
              child: const Text('−90°'),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: () {
                widget.mutate(() => el.rotation += math.pi / 2);
                rotCtrl.text = (el.rotation * 180 / math.pi).toStringAsFixed(1);
                setState(() {});
              },
              child: const Text('+90°'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: applyFields,
            child: const Text('Apply'),
          ),
        ),
        const Divider(height: 24),
        Text('Align to canvas', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, x, y) in options)
              OutlinedButton(
                onPressed: () {
                  widget.mutate(() {
                    if (x != null) el.x = x;
                    if (y != null) el.y = y;
                  });
                  xCtrl.text = el.x.toStringAsFixed(0);
                  yCtrl.text = el.y.toStringAsFixed(0);
                  setState(() {});
                },
                child: Text(label),
              ),
          ],
        ),
        const SizedBox(height: 14),
        Text('Nudge', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final (label, dx, dy) in const [
              ('← 1', -1.0, 0.0),
              ('→ 1', 1.0, 0.0),
              ('↑ 1', 0.0, -1.0),
              ('↓ 1', 0.0, 1.0),
              ('← 10', -10.0, 0.0),
              ('→ 10', 10.0, 0.0),
              ('↑ 10', 0.0, -10.0),
              ('↓ 10', 0.0, 10.0),
            ])
              ActionChip(
                label: Text(label),
                onPressed: () {
                  widget.mutate(() {
                    el.x += dx;
                    el.y += dy;
                  });
                  xCtrl.text = el.x.toStringAsFixed(0);
                  yCtrl.text = el.y.toStringAsFixed(0);
                  setState(() {});
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _ElementView extends StatefulWidget {
  const _ElementView({
    super.key,
    required this.element,
    required this.scale,
    required this.selected,
    required this.showHandles,
    required this.cropping,
    required this.selectionCount,
    required this.canvasSize,
    required this.onSelect,
    required this.onLongPress,
    required this.onMoveSelection,
    required this.onChanged,
    required this.onGestureStart,
    required this.onGestureEnd,
    required this.onEdit,
    required this.designSize,
    required this.snapTargets,
    required this.onGuides,
  });

  final EditorElement element;
  final double scale;
  final bool selected;
  final bool showHandles;
  final bool cropping;
  final int selectionCount;
  final Size canvasSize;
  final VoidCallback onSelect;
  final VoidCallback onLongPress;
  final ValueChanged<Offset> onMoveSelection;
  final ValueChanged<EditorElement> onChanged;
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;
  final VoidCallback onEdit;
  final Size designSize;
  final List<Rect> snapTargets;
  final ValueChanged<List<({bool vertical, double position})>> onGuides;

  @override
  State<_ElementView> createState() => _ElementViewState();
}

class _ElementViewState extends State<_ElementView> {
  double _startAngle = 0;
  double _startRotation = 0;
  double _startWidth = 0;
  double _startHeight = 0;
  double _lastScale = 1;
  double _lastRotation = 0;
  bool _rotationSnapped = false;
  bool _sizing = false;
  bool _editing = false;
  TextEditingController? _textController;
  FocusNode? _focusNode;

  void _releaseEditorControllers({required bool deferDispose}) {
    final controller = _textController;
    final focus = _focusNode;
    _textController = null;
    _focusNode = null;
    focus?.removeListener(_handleFocusChange);
    void disposeAll() {
      controller?.dispose();
      focus?.dispose();
    }

    if (deferDispose) {
      WidgetsBinding.instance.addPostFrameCallback((_) => disposeAll());
    } else {
      disposeAll();
    }
  }

  @override
  void dispose() {
    if (_editing) {
      _editing = false;
      widget.onGestureEnd();
    }
    _releaseEditorControllers(deferDispose: false);
    super.dispose();
  }

  /// Canva-style inline editing: the text layer becomes a field in place,
  /// and every keystroke updates the element (one undo step per session).
  void _beginEdit() {
    final e = widget.element;
    widget.onSelect();
    widget.onGestureStart();
    final controller = TextEditingController(text: e.text);
    controller.addListener(() {
      if (!_editing || !mounted) return;
      e.text = controller.text;
      widget.onChanged(e);
    });
    final focus = FocusNode()..addListener(_handleFocusChange);
    setState(() {
      _editing = true;
      _textController = controller;
      _focusNode = focus;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focusNode == focus) focus.requestFocus();
    });
  }

  void _handleFocusChange() {
    if (_editing && _focusNode?.hasFocus == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _editing) _finishEdit();
      });
    }
  }

  void _finishEdit() {
    if (!_editing) return;
    _editing = false;
    widget.onGestureEnd();
    _releaseEditorControllers(deferDispose: true);
    if (mounted) setState(() {});
  }

  Offset? _elementCenter() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  void _rotateStart(DragStartDetails details) {
    widget.onSelect();
    widget.onGestureStart();
    _rotationSnapped = false;
    final center = _elementCenter();
    if (center == null) return;
    final vector = details.globalPosition - center;
    _startAngle = math.atan2(vector.dy, vector.dx);
    _startRotation = widget.element.rotation;
  }

  void _rotateUpdate(DragUpdateDetails details) {
    final e = widget.element;
    if (e.locked) return;
    final center = _elementCenter();
    if (center == null) return;
    final vector = details.globalPosition - center;
    final angle = math.atan2(vector.dy, vector.dx);
    var rotation = _startRotation + (angle - _startAngle);
    // Soft-snap to 15° steps with a light tick when engaging.
    const step = math.pi / 12;
    final snapped = (rotation / step).round() * step;
    if ((rotation - snapped).abs() < 0.06) {
      rotation = snapped;
      if (!_rotationSnapped) {
        _rotationSnapped = true;
        HapticFeedback.selectionClick();
      }
    } else {
      _rotationSnapped = false;
    }
    e.rotation = rotation;
    widget.onChanged(e);
  }

  void _scaleStart(ScaleStartDetails details) {
    widget.onSelect();
    widget.onGestureStart();
    _lastScale = 1;
    _lastRotation = 0;
    _snappedX = false;
    _snappedY = false;
  }

  /// One finger moves the element; two fingers pinch-zoom and rotate it in
  /// place, like Canva. Text also scales its font so it zooms instead of
  /// reflowing. Scale is applied incrementally because Flutter re-baselines
  /// it whenever a finger is added or lifted.
  void _scaleUpdate(ScaleUpdateDetails details) {
    final e = widget.element;
    if (e.locked) return;
    final s = widget.scale;
    if (widget.cropping) {
      _sizing = false;
      if (details.pointerCount < 2) {
        final dx = details.focalPointDelta.dx / s;
        final dy = details.focalPointDelta.dy / s;
        final zoom = e.imageZoom.clamp(1.0, 4.0);
        if (zoom > 1.01) {
          e.imageOffsetX = (e.imageOffsetX - 2 * dx / (e.width * (zoom - 1)))
              .clamp(-1.0, 1.0);
          e.imageOffsetY = (e.imageOffsetY - 2 * dy / (e.height * (zoom - 1)))
              .clamp(-1.0, 1.0);
          widget.onChanged(e);
        }
        return;
      }
      final ratio = _lastScale == 0 ? 1.0 : details.scale / _lastScale;
      _lastScale = details.scale;
      e.imageZoom = (e.imageZoom * ratio).clamp(1.0, 4.0);
      widget.onChanged(e);
      return;
    }
    if (details.pointerCount < 2) {
      _sizing = false;
      if (widget.selectionCount > 1) {
        widget.onMoveSelection(
          Offset(
            details.focalPointDelta.dx / s,
            details.focalPointDelta.dy / s,
          ),
        );
        return;
      }
      e.x += details.focalPointDelta.dx / s;
      e.y += details.focalPointDelta.dy / s;
      _snap(e, s);
      widget.onChanged(e);
      return;
    }
    _sizing = true;
    if (widget.selectionCount > 1) return;
    final ratio = _lastScale == 0 ? 1.0 : details.scale / _lastScale;
    _lastScale = details.scale;
    final center = Offset(e.x + e.width / 2, e.y + e.height / 2);
    final w = (e.width * ratio).clamp(20.0, 10000.0);
    final h = (e.height * ratio).clamp(20.0, 10000.0);
    e.width = w;
    e.height = h;
    e.x = center.dx - w / 2;
    e.y = center.dy - h / 2;
    e.rotation += details.rotation - _lastRotation;
    _lastRotation = details.rotation;
    if (e.type == ElementType.text) {
      e.fontSize = (e.fontSize * ratio).clamp(4.0, 400.0);
    }
    widget.onChanged(e);
  }

  void _scaleEnd(ScaleEndDetails details) {
    if (_sizing) setState(() => _sizing = false);
    widget.onGuides(const []);
    widget.onGestureEnd();
  }

  bool _snappedX = false;
  bool _snappedY = false;

  /// Soft-snaps to canvas edges/centre and sibling elements while dragging,
  /// with a light haptic tick when engaging a snap guide.
  void _snap(EditorElement e, double s) {
    final result = computeSnap(
      Rect.fromLTWH(e.x, e.y, e.width, e.height),
      targets: widget.snapTargets,
      canvas: widget.designSize,
      threshold: 8 / s,
    );
    e.x += result.dx;
    e.y += result.dy;

    final hitX = result.guideX != null;
    final hitY = result.guideY != null;
    if ((hitX && !_snappedX) || (hitY && !_snappedY)) {
      HapticFeedback.selectionClick();
    }
    _snappedX = hitX;
    _snappedY = hitY;

    widget.onGuides([
      if (result.guideX != null) (vertical: true, position: result.guideX!),
      if (result.guideY != null) (vertical: false, position: result.guideY!),
    ]);
  }

  static const _pad = 36.0;

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final s = widget.scale;
    final left = e.x * s;
    final top = e.y * s;
    final w = e.width * s;
    final h = e.height * s;
    final passThrough =
        e.locked &&
        e.type == ElementType.shape &&
        (e.gradientEndColor != null || e.color.a == 0);
    final showFrame = !_editing && widget.selected && !e.locked;
    // Handles sit half outside the element, so the whole view is padded to
    // keep their hit boxes inside this Stack (a Stack only hit-tests its
    // own bounds, even with clipBehavior none).
    return Positioned(
      left: left - _pad,
      top: top - _pad,
      child: IgnorePointer(
        ignoring: passThrough,
        child: Transform.rotate(
          angle: e.rotation,
          child: SizedBox(
            width: w + _pad * 2,
            height: h + _pad * 2,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: _pad,
                  top: _pad,
                  width: w,
                  height: h,
                  child: GestureDetector(
                    onTap: widget.onSelect,
                    onLongPress: _editing ? null : widget.onLongPress,
                    onDoubleTap: _editing
                        ? null
                        : () {
                            if (e.type == ElementType.text) {
                              _beginEdit();
                            } else if (e.type == ElementType.image) {
                              widget.onEdit();
                            }
                          },
                    onScaleStart: _editing ? null : _scaleStart,
                    onScaleUpdate: _editing ? null : _scaleUpdate,
                    onScaleEnd: _editing ? null : _scaleEnd,
                    child: Opacity(
                      opacity: e.opacity,
                      child: _editing
                          ? _buildTextEditor(e, w, h)
                          : _render(e, w, h),
                    ),
                  ),
                ),
                if (showFrame) ...[
                  Positioned(
                    left: _pad,
                    top: _pad,
                    width: w,
                    height: h,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: widget.cropping ? Colors.green : Colors.blue,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (widget.showHandles) ...[
                    _handle(Alignment.topLeft, s, 'topLeft', w, h),
                    _handle(Alignment.topRight, s, 'topRight', w, h),
                    _handle(Alignment.bottomLeft, s, 'bottomLeft', w, h),
                    _handle(Alignment.bottomRight, s, 'bottomRight', w, h),
                    _handle(Alignment.topCenter, s, 'topCenter', w, h),
                    _handle(Alignment.bottomCenter, s, 'bottomCenter', w, h),
                    _handle(Alignment.centerLeft, s, 'centerLeft', w, h),
                    _handle(Alignment.centerRight, s, 'centerRight', w, h),
                    _rotateHandle(w),
                  ],
                  if (_sizing) _sizeBadge(e),
                  if (widget.cropping) _cropBadge(e),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sizeBadge(EditorElement e) {
    return Positioned(
      left: 0,
      right: 0,
      top: _pad + e.height * widget.scale + 6,
      child: IgnorePointer(
        child: Center(
          child: Transform.rotate(
            angle: -e.rotation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .72),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'h: ${e.height.round()}  w: ${e.width.round()}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _handle(Alignment align, double s, String id, double w, double h) {
    final isCorner = align.x != 0 && align.y != 0;
    // Edge handles keep a smaller hit box so they don't swallow taps on the
    // body of short elements.
    final hit = isCorner ? 36.0 : 24.0;
    final half = hit / 2;
    final isVertical = align.x == 0;
    return Positioned(
      left: align.x < 0
          ? _pad - half
          : (align.x == 0 ? _pad + w / 2 - half : null),
      right: align.x > 0 ? _pad - half : null,
      top: align.y < 0
          ? _pad - half
          : (align.y == 0 ? _pad + h / 2 - half : null),
      bottom: align.y > 0 ? _pad - half : null,
      child: GestureDetector(
        key: ValueKey('element-resize-$id'),
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) {
          _startWidth = widget.element.width;
          _startHeight = widget.element.height;
          widget.onGestureStart();
          setState(() => _sizing = true);
        },
        onPanUpdate: (d) {
          final e = widget.element;
          if (e.locked) return;
          final dx = d.delta.dx / s;
          final dy = d.delta.dy / s;
          if (align == Alignment.topLeft) {
            e.width = (e.width - dx).clamp(20.0, 10000.0);
            e.height = (e.height - dy).clamp(20.0, 10000.0);
            e.x += dx;
            e.y += dy;
          } else if (align == Alignment.topRight) {
            e.width = (e.width + dx).clamp(20.0, 10000.0);
            e.height = (e.height - dy).clamp(20.0, 10000.0);
            e.y += dy;
          } else if (align == Alignment.bottomLeft) {
            e.width = (e.width - dx).clamp(20.0, 10000.0);
            e.height = (e.height + dy).clamp(20.0, 10000.0);
            e.x += dx;
          } else if (align == Alignment.topCenter) {
            e.height = (e.height - dy).clamp(20.0, 10000.0);
            e.y += dy;
          } else if (align == Alignment.bottomCenter) {
            e.height = (e.height + dy).clamp(20.0, 10000.0);
          } else if (align == Alignment.centerLeft) {
            e.width = (e.width - dx).clamp(20.0, 10000.0);
            e.x += dx;
          } else if (align == Alignment.centerRight) {
            e.width = (e.width + dx).clamp(20.0, 10000.0);
          } else {
            e.width = (e.width + dx).clamp(20.0, 10000.0);
            e.height = (e.height + dy).clamp(20.0, 10000.0);
          }
          if (isCorner && e.lockAspect && _startHeight > 0 && _startWidth > 0) {
            final height = (e.width * (_startHeight / _startWidth)).clamp(
              20.0,
              10000.0,
            );
            if (align.y < 0) e.y += e.height - height;
            e.height = height;
          }
          widget.onChanged(e);
        },
        onPanEnd: (_) {
          setState(() => _sizing = false);
          widget.onGestureEnd();
        },
        onPanCancel: () {
          setState(() => _sizing = false);
          widget.onGestureEnd();
        },
        child: SizedBox(
          width: hit,
          height: hit,
          child: Center(
            child: Container(
              width: isCorner ? 14 : (isVertical ? 22 : 8),
              height: isCorner ? 14 : (isVertical ? 8 : 22),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.blue),
                shape: isCorner ? BoxShape.circle : BoxShape.rectangle,
                borderRadius: isCorner ? null : BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rotateHandle(double w) {
    return Positioned(
      left: _pad + w / 2 - 17,
      top: 0,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: _rotateStart,
        onPanUpdate: _rotateUpdate,
        onPanEnd: (_) => widget.onGestureEnd(),
        onPanCancel: widget.onGestureEnd,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.blue),
              ),
              child: const Icon(
                PhosphorIconsRegular.arrowClockwise,
                size: 13,
                color: Colors.blue,
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Decode photos near their on-screen size instead of full resolution,
  /// which keeps large camera images from janking or running out of memory.
  int _decodeWidth(double w) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (w * dpr).round().clamp(64, 2048);
  }

  /// Photo drawn at [EditorElement.imageZoom] inside the frame, panned by
  /// the offset fields (Alignment -1..1).
  Widget _imageContent(EditorElement e, double w, double h) {
    final zoom = e.imageZoom.clamp(1.0, 4.0);
    final iw = w * zoom;
    final ih = h * zoom;
    final photo = ElementImage(
      path: e.imagePath,
      width: iw,
      height: ih,
      fit: e.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
      cacheWidth: _decodeWidth(iw),
      fallbackColor: e.color,
    );
    if (zoom <= 1.001) return photo;
    return ClipRect(
      child: OverflowBox(
        maxWidth: iw,
        maxHeight: ih,
        alignment: Alignment(e.imageOffsetX, e.imageOffsetY),
        child: photo,
      ),
    );
  }

  Widget _cropBadge(EditorElement e) {
    return Positioned(
      left: 0,
      right: 0,
      top: _pad + e.height * widget.scale + 6,
      child: IgnorePointer(
        child: Center(
          child: Transform.rotate(
            angle: -e.rotation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Crop · drag to move · pinch to zoom',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextEditor(EditorElement e, double w, double h) {
    return SizedBox(
      width: w,
      height: h,
      child: TextField(
        controller: _textController,
        focusNode: _focusNode,
        expands: true,
        maxLines: null,
        textAlign: switch (e.textAlign) {
          'left' => TextAlign.left,
          'right' => TextAlign.right,
          _ => TextAlign.center,
        },
        textAlignVertical: switch (e.textVerticalAlign) {
          'top' => TextAlignVertical.top,
          'bottom' => TextAlignVertical.bottom,
          _ => TextAlignVertical.center,
        },
        cursorColor: e.color,
        onTapOutside: (_) => _focusNode?.unfocus(),
        style: buildElementTextStyle(e, widget.scale),
        decoration: const InputDecoration(
          isDense: true,
          filled: false,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _render(EditorElement e, double w, double h) {
    switch (e.type) {
      case ElementType.text:
        final align = switch (e.textAlign) {
          'left' => TextAlign.left,
          'right' => TextAlign.right,
          _ => TextAlign.center,
        };
        final boxAlign = Alignment(
          switch (e.textAlign) {
            'left' => -1.0,
            'right' => 1.0,
            _ => 0.0,
          },
          switch (e.textVerticalAlign) {
            'top' => -1.0,
            'bottom' => 1.0,
            _ => 0.0,
          },
        );
        final text = Text(
          displayElementText(e),
          textAlign: align,
          style: buildElementTextStyle(e, widget.scale),
        );
        return Container(
          width: w,
          height: h,
          alignment: boxAlign,
          // Gradient text: mask the glyphs with the element's gradient.
          child: e.gradientEndColor == null
              ? text
              : ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) => buildElementGradient(
                    e.color,
                    e.gradientEndColor!,
                    e.gradientStyle,
                    bounds,
                  ),
                  child: text,
                ),
        );
      case ElementType.shape:
        final painted = CustomPaint(
          size: Size(w, h),
          painter: EditorShapePainter(e, widget.scale),
        );
        final shown = !e.flipX && !e.flipY
            ? painted
            : Transform.scale(
                scaleX: e.flipX ? -1.0 : 1.0,
                scaleY: e.flipY ? -1.0 : 1.0,
                child: painted,
              );
        return applyElementShadow(shown, e, widget.scale);
      case ElementType.image:
        final isCircle = e.shape == ShapeType.circle;
        final scaledStroke = e.strokeWidth * widget.scale;
        final content = e.imagePath == null
            ? Container(
                width: w,
                height: h,
                color: e.color,
                alignment: (!isCircle && h > w * 0.9)
                    ? const Alignment(0, -0.58)
                    : Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsRegular.image,
                      size: (math.min(w, h) * (isCircle ? 0.28 : 0.14)).clamp(
                        16.0,
                        44.0,
                      ),
                      color: const Color(0xFF171513).withValues(alpha: .55),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      e.text.isEmpty ? 'Add photo' : e.text,
                      style: TextStyle(
                        fontSize: (math.min(w, h) * (isCircle ? 0.1 : 0.042))
                            .clamp(9.0, 14.0),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF171513).withValues(alpha: .65),
                      ),
                    ),
                  ],
                ),
              )
            : _imageContent(e, w, h);
        final clipped = applyElementImageEffects(
          SizedBox(width: w, height: h, child: content),
          e,
          widget.scale,
          isCircle: isCircle,
        );
        if (scaledStroke <= 0 ||
            e.strokeColor == null ||
            e.strokeStyle == StrokeStyle.none) {
          return applyElementShadow(clipped, e, widget.scale);
        }
        return Stack(
          children: [
            applyElementShadow(clipped, e, widget.scale),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                    borderRadius: !isCircle && e.borderRadius > 0.1
                        ? BorderRadius.circular(e.borderRadius * widget.scale)
                        : null,
                    border: Border.all(
                      color: e.strokeColor!,
                      width: scaledStroke,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
    }
  }
}

/// Non-exported canvas aids: grid, margin guides and rulers.
class _CanvasOverlayPainter extends CustomPainter {
  _CanvasOverlayPainter({
    required this.scale,
    required this.designSize,
    required this.grid,
    required this.margins,
    required this.rulers,
  });

  final double scale;
  final Size designSize;
  final bool grid;
  final bool margins;
  final bool rulers;

  @override
  void paint(Canvas canvas, Size size) {
    if (grid) {
      final paint = Paint()
        ..color = Colors.black.withValues(alpha: .08)
        ..strokeWidth = 1;
      const step = 100.0;
      for (var x = step; x < designSize.width; x += step) {
        canvas.drawLine(
          Offset(x * scale, 0),
          Offset(x * scale, size.height),
          paint,
        );
      }
      for (var y = step; y < designSize.height; y += step) {
        canvas.drawLine(
          Offset(0, y * scale),
          Offset(size.width, y * scale),
          paint,
        );
      }
    }
    if (margins) {
      final rect = Rect.fromLTWH(
        size.width * .05,
        size.height * .05,
        size.width * .9,
        size.height * .9,
      );
      final paint = Paint()
        ..color = const Color(0xFFE11D48).withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1;
      _dashedRect(canvas, rect, paint);
    }
    if (rulers) {
      const thickness = 16.0;
      final bg = Paint()..color = Colors.white.withValues(alpha: .85);
      canvas.drawRect(Rect.fromLTWH(0, 0, size.width, thickness), bg);
      canvas.drawRect(Rect.fromLTWH(0, 0, thickness, size.height), bg);
      final tick = Paint()
        ..color = Colors.black54
        ..strokeWidth = 1;
      const step = 50.0;
      for (var x = 0.0; x <= designSize.width; x += step) {
        final px = x * scale;
        final major = x % 200 == 0;
        canvas.drawLine(Offset(px, thickness), Offset(px, major ? 3 : 9), tick);
        if (major) _label(canvas, x.round().toString(), Offset(px + 2, 3));
      }
      for (var y = 0.0; y <= designSize.height; y += step) {
        final py = y * scale;
        final major = y % 200 == 0;
        canvas.drawLine(Offset(thickness, py), Offset(major ? 3 : 9, py), tick);
        if (major) {
          canvas.save();
          canvas.translate(3, py + 2);
          canvas.rotate(-math.pi / 2);
          _label(canvas, y.round().toString(), Offset.zero);
          canvas.restore();
        }
      }
    }
  }

  void _label(Canvas canvas, String text, Offset at) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(fontSize: 7, color: Colors.black54),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  void _dashedRect(Canvas canvas, Rect rect, Paint paint) {
    const dash = 6.0;
    const gap = 4.0;
    void dashedLine(Offset a, Offset b) {
      final total = (b - a).distance;
      if (total == 0) return;
      final dir = (b - a) / total;
      var t = 0.0;
      while (t < total) {
        final end = math.min(t + dash, total);
        canvas.drawLine(a + dir * t, a + dir * end, paint);
        t = end + gap;
      }
    }

    dashedLine(rect.topLeft, rect.topRight);
    dashedLine(rect.topRight, rect.bottomRight);
    dashedLine(rect.bottomRight, rect.bottomLeft);
    dashedLine(rect.bottomLeft, rect.topLeft);
  }

  @override
  bool shouldRepaint(covariant _CanvasOverlayPainter old) =>
      old.scale != scale ||
      old.grid != grid ||
      old.margins != margins ||
      old.rulers != rulers ||
      old.designSize != designSize;
}

/// Template picker sheet body. Owns its search controller so the TextField
/// never outlives it during the pop animation.
class _TemplatesSheet extends StatefulWidget {
  const _TemplatesSheet({required this.onApply});

  final void Function(TemplateItem template, bool keepExisting) onApply;

  @override
  State<_TemplatesSheet> createState() => _TemplatesSheetState();
}

class _TemplatesSheetState extends State<_TemplatesSheet> {
  final TextEditingController _query = TextEditingController();
  String? _category;
  bool _keepExisting = false;

  late final List<String> _categories = {
    for (final t in templates)
      if (t.category.isNotEmpty) t.category,
  }.toList()..sort();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.text.trim().toLowerCase();
    final filtered = templates
        .where(
          (t) =>
              (q.isEmpty ||
                  t.name.toLowerCase().contains(q) ||
                  t.category.toLowerCase().contains(q)) &&
              (_category == null || t.category == _category),
        )
        .toList();
    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.68,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Templates',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Text(
                  '${filtered.length}',
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _query,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Search templates…',
                prefixIcon: const Icon(
                  PhosphorIconsRegular.magnifyingGlass,
                  size: 18,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final c in _categories) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(c),
                    selected: _category == c,
                    onSelected: (_) => setState(() => _category = c),
                  ),
                ],
              ],
            ),
          ),
          SwitchListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: const Text('Keep existing elements'),
            value: _keepExisting,
            onChanged: (v) => setState(() => _keepExisting = v),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      'No templates match.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView(
                    children: [
                      for (final t in filtered)
                        ListTile(
                          leading: SizedBox(
                            width: 44,
                            height: 54,
                            child: TemplatePreview(
                              template: t,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                          title: Text(t.name),
                          subtitle: Text('${t.category} · ${t.sizeLabel}'),
                          onTap: () {
                            Navigator.pop(context);
                            widget.onApply(t, _keepExisting);
                          },
                        ),
                    ],
                  ),
          ),
        ],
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
