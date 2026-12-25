import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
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
import '../services/image_palette_service.dart';
import '../services/recent_elements_store.dart';
import '../services/version_store.dart';
import '../widgets/camera_roll_sheet.dart';
import '../widgets/color_picker_sheet.dart';
import '../widgets/download_complete_sheet.dart';
import '../widgets/editor_slider.dart';
import '../widgets/elements_sheet.dart';
import '../widgets/image_tools/image_adjust_sheet.dart';
import '../widgets/image_tools/image_colors_sheet.dart';
import '../widgets/image_tools/image_filters_sheet.dart';
import '../widgets/image_tools/image_flip_sheet.dart';
import '../widgets/image_tools/image_shadow_sheet.dart';
import '../widgets/image_tools/pixel_eraser_screen.dart';
import '../widgets/pages_overview_sheet.dart';
import '../widgets/share_sheet.dart';
import '../widgets/template_preview.dart';
import 'editor/editor_bottom_bar.dart';
import 'editor/bar_action_icons.dart';
import 'editor/canvas_overlay_painter.dart';
import 'editor/color_swatch_strip.dart';
import 'editor/element_view.dart';
import 'editor/corners_sheet.dart';
import 'editor/element_action_pill.dart';
import 'editor/effects_sheet.dart';
import 'editor/layers_sheet.dart';
import 'editor/export_sheet.dart';
import 'editor/font_picker_sheet.dart';
import 'editor/multi_align_sheet.dart';
import 'editor/nudge_sheet.dart';
import 'editor/position_sheet.dart';
import 'editor/selection_more_sheet.dart';
import 'editor/templates_sheet.dart';
import 'editor/text_style_sheet.dart';
import 'editor/transparency_sheet.dart';
import 'editor/version_history_sheet.dart';
import 'editor/uploads_sheet.dart';

/// What undo/redo restores: elements plus the canvas background.
class _EditorSnapshot {
  _EditorSnapshot(this.pages, this.pageIndex);

  final List<CanvasPage> pages;
  final int pageIndex;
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
  photoColors,
  adjust,
  crop,
  imageFit,
  removeBg,
  pixelEraser,
  filters,
  flip,
  shapeStyle,
  corners,
  shadow,
  gridSpacing,
  selectGrid,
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

class _CanvasScreenState extends State<CanvasScreen>
    with SingleTickerProviderStateMixin {
  late Draft _draft;
  late List<CanvasPage> _pages;
  int _pageIndex = 0;
  bool _canvasSelected = false;
  bool _pagesOverviewOpen = false;
  bool _isZoomedIn = false;
  bool _pinchOpenedOverview = false;
  bool _addPageThresholdCrossed = false;
  late final AnimationController _pageSwipeAnim;
  double _pageSwipeFrom = 0;
  double _pageSwipeTo = 0;
  VoidCallback? _pageSwipeOnComplete;
  final ValueNotifier<double> _pageSwipeDx = ValueNotifier<double>(0);
  final Set<String> _selectedIds = {};
  String? _wholeGridId;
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
  EditorTool? _activeTool;
  List<File> _uploads = const [];
  int _idCounter = 0;
  final GlobalKey _canvasKey = GlobalKey();
  final GlobalKey _moreButtonKey = GlobalKey();
  final TransformationController _zoom = TransformationController();
  final ValueNotifier<int> _canvasTick = ValueNotifier<int>(0);
  List<Rect> _cachedSnapTargets = const [];
  bool _exporting = false;
  bool _quickDownloading = false;
  bool _exportTransparent = false;
  bool _removingBg = false;
  String? _removingBgId;
  bool _colorStripVisible = false;
  bool _strokeColorStripVisible = false;
  EditorElement? _copiedStyle;
  DraggableScrollableController? _elementsSheetController;

  /// Sheet fraction below which the elements panel counts as dismissed;
  /// recomputed from the available canvas height on each build.
  double _elementsMinExtent = 0.4;

  @override
  void initState() {
    super.initState();
    _pageSwipeAnim =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
        )..addListener(() {
          final t = _pageSwipeAnim.value;
          _pageSwipeDx.value = ui.lerpDouble(_pageSwipeFrom, _pageSwipeTo, t)!;
        })..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            final cb = _pageSwipeOnComplete;
            _pageSwipeOnComplete = null;
            cb?.call();
          }
        });
    _draft = widget.draft;
    _pages = _draft.pages.map((p) => p.copy()).toList();
    _pageIndex = 0;
    _background = _draft.backgroundColor;
    _backgroundGradientEnd = _draft.backgroundGradientEnd;
    _backgroundImagePath = _draft.backgroundImagePath;
    // Snapshot the design as opened so its original state is restorable.
    _saveQueue = _saveQueue.then((_) => VersionStore.record(_draft));
    _loadUploads();
    unawaited(_syncPhotoColors());
  }

  List<Color> get _canvasPhotoColors {
    final paths = [
      for (final e in _elements)
        if (e.type == ElementType.image &&
            e.imagePath != null &&
            e.imagePath!.isNotEmpty)
          e.imagePath!,
    ];
    return ImagePaletteService.combine(paths);
  }

  /// Unique opaque colors currently used on the active page (background +
  /// elements), ordered so the user sees their design's palette first.
  List<Color> get _documentColors {
    final seen = <int>{};
    final out = <Color>[];
    void add(Color? c) {
      if (c == null || c.a <= 0.01) return;
      final opaque = c.withValues(alpha: 1);
      if (seen.add(opaque.toARGB32())) out.add(opaque);
    }

    add(_background);
    add(_backgroundGradientEnd);
    for (final e in _elements) {
      if (e.type != ElementType.image) add(e.color);
      add(e.gradientEndColor);
      add(e.strokeColor);
      add(e.textBgColor);
      add(e.textStrokeColor);
    }
    return out;
  }

  /// Captures the current artboard once and lets the user tap/drag to sample
  /// an exact pixel color directly from the canvas.
  Future<Color?> _sampleColorFromCanvas() async {
    final boundary =
        _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (boundary == null || overlay == null) return null;

    final boxRect = boundary.localToGlobal(Offset.zero) & boundary.size;
    if (boxRect.isEmpty) return null;

    ui.Image? snapshot;
    ByteData? rgba;
    try {
      snapshot = await boundary.toImage(pixelRatio: 1.0);
      rgba = await snapshot.toByteData(format: ui.ImageByteFormat.rawRgba);
    } catch (_) {
      snapshot?.dispose();
      return null;
    }
    if (rgba == null || !mounted) {
      snapshot.dispose();
      return null;
    }
    final width = snapshot.width;
    final height = snapshot.height;
    final bytes = rgba;

    Color sampleAt(Offset globalPos) {
      final nx = ((globalPos.dx - boxRect.left) / boxRect.width).clamp(
        0.0,
        1.0,
      );
      final ny = ((globalPos.dy - boxRect.top) / boxRect.height).clamp(
        0.0,
        1.0,
      );
      final px = (nx * (width - 1)).round().clamp(0, width - 1);
      final py = (ny * (height - 1)).round().clamp(0, height - 1);
      final i = (py * width + px) * 4;
      return Color.fromARGB(
        255,
        bytes.getUint8(i),
        bytes.getUint8(i + 1),
        bytes.getUint8(i + 2),
      );
    }

    final completer = Completer<Color?>();
    Offset pointer = boxRect.center;
    Color current = sampleAt(pointer);
    late OverlayEntry entry;

    void finish(Color? color) {
      if (!completer.isCompleted) {
        completer.complete(color);
        entry.remove();
        snapshot?.dispose();
      }
    }

    entry = OverlayEntry(
      builder: (_) => StatefulBuilder(
        builder: (ctx, setOverlay) {
          final hex =
              '#${current.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
          final screen = MediaQuery.sizeOf(ctx);
          final badgeLeft = (pointer.dx - 44).clamp(12.0, screen.width - 100);
          final badgeTop = (pointer.dy - 88).clamp(48.0, screen.height - 100);
          return Material(
            color: Colors.transparent,
            child: Stack(
              children: [
                Positioned.fill(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) {
                      current = sampleAt(d.globalPosition);
                      finish(current);
                    },
                    onPanStart: (d) {
                      setOverlay(() {
                        pointer = d.globalPosition;
                        current = sampleAt(pointer);
                      });
                    },
                    onPanUpdate: (d) {
                      setOverlay(() {
                        pointer = d.globalPosition;
                        current = sampleAt(pointer);
                      });
                    },
                    onPanEnd: (_) => finish(current),
                  ),
                ),
                Positioned(
                  left: pointer.dx - 22,
                  top: pointer.dy - 22,
                  child: IgnorePointer(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .35),
                            blurRadius: 8,
                          ),
                        ],
                        color: current,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: badgeLeft,
                  top: badgeTop,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        hex,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(ctx).top + 12,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: ActionChip(
                      backgroundColor: Colors.black87,
                      label: const Text(
                        'Tap or drag canvas · Cancel',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                      onPressed: () => finish(null),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    overlay.insert(entry);
    return completer.future;
  }

  Future<void> _syncPhotoColors() async {
    final paths = <String>{
      for (final e in _elements)
        if (e.type == ElementType.image &&
            e.imagePath != null &&
            e.imagePath!.isNotEmpty)
          e.imagePath!,
      if (_backgroundImagePath != null && _backgroundImagePath!.isNotEmpty)
        _backgroundImagePath!,
    };
    var changed = false;
    for (final p in paths) {
      if (ImagePaletteService.cached(p) == null) {
        await ImagePaletteService.extractFromPath(p);
        changed = true;
      }
    }
    ImagePaletteService.activeCanvasColors = ImagePaletteService.combine(paths);
    if (changed && mounted) setState(() {});
  }

  void _animatePageSwipeTo(
    double target, {
    required Duration duration,
    required Curve curve,
    VoidCallback? onComplete,
  }) {
    _pageSwipeOnComplete = onComplete;
    _pageSwipeFrom = _pageSwipeDx.value;
    _pageSwipeTo = target;
    _pageSwipeAnim
      ..duration = duration
      ..reset()
      ..animateTo(1.0, curve: curve);
  }

  @override
  void dispose() {
    // Safety net: persist a gesture that was interrupted by leaving.
    if (_gestureOpen && _gestureDirty) _save();
    _pageSwipeAnim.dispose();
    _zoom.dispose();
    _canvasTick.dispose();
    _pageSwipeDx.dispose();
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
      _wholeGridId = null;
      _cropId = null;
      _canvasSelected = false;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
    });
    _canvasTick.value++;
  }

  /// Tap on empty space inside the artboard selects the whole canvas page
  /// (Canva-style), exposing page-level background and page actions.
  void _onArtboardTap() {
    _closeElementsPanel();
    setState(() {
      _selectedIds.clear();
      _wholeGridId = null;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _canvasSelected = true;
    });
    _canvasTick.value++;
  }

  void _onCanvasBackgroundTap() {
    _closeElementsPanel();
    _colorStripVisible = false;
    _strokeColorStripVisible = false;
    if (_selectedIds.isEmpty && _cropId == null && !_canvasSelected) return;
    setState(() {
      _selectedIds.clear();
      _wholeGridId = null;
      _cropId = null;
      _canvasSelected = false;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
    });
    _canvasTick.value++;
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

  void _syncActivePage() {
    _pages[_pageIndex] = CanvasPage(
      elements: _elements.map((e) => e.copy()).toList(),
      backgroundColor: _background,
      backgroundGradientEnd: _backgroundGradientEnd,
      backgroundImagePath: _backgroundImagePath,
    );
  }

  void _loadPageIntoActive(int index) {
    final target = index.clamp(0, _pages.length - 1);
    final page = _pages[target];
    _pageIndex = target;
    _draft = _draft.copyWith(
      elements: page.elements.map((e) => e.copy()).toList(),
      backgroundColor: page.backgroundColor,
      backgroundGradientEnd: page.backgroundGradientEnd,
      clearBackgroundGradient: page.backgroundGradientEnd == null,
      backgroundImagePath: page.backgroundImagePath,
      clearBackgroundImage: page.backgroundImagePath == null,
    );
    _background = page.backgroundColor;
    _backgroundGradientEnd = page.backgroundGradientEnd;
    _backgroundImagePath = page.backgroundImagePath;
    _selectedIds.clear();
    _cropId = null;
    _canvasSelected = false;
    _colorStripVisible = false;
    _strokeColorStripVisible = false;
    _guides = const [];
    _zoom.value = Matrix4.identity();
    _isZoomedIn = false;
    unawaited(_syncPhotoColors());
  }

  void _switchToPage(int index) {
    if (index == _pageIndex || index < 0 || index >= _pages.length) return;
    _syncActivePage();
    setState(() => _loadPageIntoActive(index));
    _canvasTick.value++;
  }

  void _addPage({int? afterIndex}) {
    _syncActivePage();
    final insertAt = (afterIndex ?? _pageIndex) + 1;
    _mutate(() {
      _pages.insert(insertAt, CanvasPage());
      _loadPageIntoActive(insertAt);
    });
    _canvasTick.value++;
  }

  void _duplicatePage(int index) {
    _syncActivePage();
    final source = _pages[index.clamp(0, _pages.length - 1)];
    final copy = source.copy();
    final insertAt = index + 1;
    _mutate(() {
      _pages.insert(insertAt, copy);
      _loadPageIntoActive(insertAt);
    });
    _canvasTick.value++;
  }

  void _deletePage(int index) {
    if (_pages.length <= 1) return;
    _syncActivePage();
    _mutate(() {
      _pages.removeAt(index);
      final nextIndex = index.clamp(0, _pages.length - 1);
      _loadPageIntoActive(nextIndex);
    });
    _canvasTick.value++;
  }

  Future<void> _openPagesOverview() async {
    if (_pagesOverviewOpen || !mounted) return;
    _pagesOverviewOpen = true;
    _syncActivePage();
    _zoom.value = Matrix4.identity();
    _isZoomedIn = false;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (routeContext) => StatefulBuilder(
            builder: (context, setModalState) => PagesOverviewScreen(
              pages: _pages,
              currentIndex: _pageIndex,
              designWidth: _draft.width,
              designHeight: _draft.height,
              onSelect: (idx) {
                _switchToPage(idx);
                Navigator.of(routeContext).pop();
              },
              onAdd: () {
                _addPage(afterIndex: _pages.length - 1);
                setModalState(() {});
              },
              onDuplicate: (idx) {
                _duplicatePage(idx);
                setModalState(() {});
              },
              onDelete: (idx) {
                _deletePage(idx);
                setModalState(() {});
              },
              onClose: () => Navigator.of(routeContext).pop(),
            ),
          ),
        ),
      );
    } finally {
      _pagesOverviewOpen = false;
      if (mounted) setState(() {});
    }
  }

  void _selectElement(EditorElement e, {bool toggle = false}) {
    final gid = e.gridId;
    if (!toggle && gid != null) {
      if (_activeWholeGridId == gid || _selected?.gridId == gid) {
        // Second tap on an active whole grid drills into that single slot;
        // tapping another slot while one slot is active switches directly.
        setState(() => _selectOnly(e.id));
        _canvasTick.value++;
        return;
      }
      _selectWholeGrid(gid);
      return;
    }
    final ids = _groupMembers(e);
    setState(() {
      _canvasSelected = false;
      _wholeGridId = null;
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
    _canvasTick.value++;
  }

  void _selectOnly(String? id) {
    _selectedIds.clear();
    _wholeGridId = null;
    if (id != null) {
      _selectedIds.add(id);
      _canvasSelected = false;
    }
    if (_cropId != null && _cropId != id) _cropId = null;
  }

  _EditorSnapshot _snapshot() {
    _syncActivePage();
    return _EditorSnapshot(_pages.map((p) => p.copy()).toList(), _pageIndex);
  }

  void _pushHistory() {
    _undo.add(_snapshot());
    if (_undo.length > 50) _undo.removeAt(0);
    _redo.clear();
  }

  Future<void> _saveQueue = Future<void>.value();
  bool _saveFailed = false;

  /// Persists the current draft (all pages). Writes are queued so a fast
  /// gesture-end save can never be overwritten by an earlier, slower one.
  void _save() {
    _syncActivePage();
    final now = DateTime.now();
    final snapshot = Draft.fromPages(_draft, _pages, updatedAt: now);
    _draft = _draft.copyWith(
      updatedAt: now,
      backgroundColor: _background,
      backgroundGradientEnd: _backgroundGradientEnd,
      clearBackgroundGradient: _backgroundGradientEnd == null,
      backgroundImagePath: _backgroundImagePath,
      clearBackgroundImage: _backgroundImagePath == null,
      extraPages: snapshot.extraPages,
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
    unawaited(
      GlassDialog.show<void>(
        context: context,
        title: 'Could not save',
        message: 'Your latest changes could not be written to device storage.',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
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
    _cachedSnapTargets = [
      for (final e in _elements)
        if (e.visible && !_selectedIds.contains(e.id))
          Rect.fromLTWH(e.x, e.y, e.width, e.height),
    ];
    final wasEmpty = _undo.isEmpty && _redo.isEmpty;
    _pushHistory();
    // Reveal Undo/Redo in the header once history appears without rebuilding
    // the full screen during subsequent drag frames.
    if (wasEmpty && mounted) setState(() {});
  }

  /// Updates during a gesture: no history entry, no disk write, and no
  /// full-screen rebuild per frame.
  void _updateGesture(void Function() fn) {
    if (!_gestureOpen) _startGesture();
    _gestureDirty = true;
    fn();
    _canvasTick.value++;
  }

  /// Ends a gesture: persist once if anything changed.
  void _endGesture() {
    final wasDirty = _gestureDirty;
    if (_gestureOpen) {
      if (wasDirty) {
        _save();
      } else if (_undo.isNotEmpty) {
        _undo.removeLast(); // no-op gesture: don't leave a dead undo step
      }
    }
    _cachedSnapTargets = const [];
    _gestureOpen = false;
    _gestureDirty = false;
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  void _restore(_EditorSnapshot snapshot) {
    setState(() {
      _pages = snapshot.pages.map((p) => p.copy()).toList();
      if (_pages.isEmpty) _pages = [CanvasPage()];
      _loadPageIntoActive(snapshot.pageIndex.clamp(0, _pages.length - 1));
    });
    _canvasTick.value++;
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

  static const double _defaultGridSpacingRatio = 0.014;
  static const double _maxGridSpacingRatio = 0.14;

  /// Adds [grid] directly with default spacing and Canva-style photo slots
  /// (no pre-insert spacing/radius popup).
  void _addGrid(GridDefinition grid) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final gridId = 'grid_${_newId()}';
    final cells = grid.buildElements(
      w,
      h,
      _newId,
      gapRatio: _defaultGridSpacingRatio,
      gridId: gridId,
    );
    _mutate(() {
      var nextZ = _elements.isEmpty
          ? 0
          : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      for (final cell in cells) {
        cell.zIndex = nextZ++;
      }
      _draft = _draft.copyWith(elements: [..._elements, ...cells]);
      _activeTool = null;
      _canvasSelected = false;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _wholeGridId = cells.isEmpty ? null : gridId;
      _selectedIds
        ..clear()
        ..addAll(cells.map((c) => c.id));
    });
    _canvasTick.value++;
  }

  List<EditorElement> _gridMembers(String gridId) => _elements
      .where((e) => e.gridId == gridId && e.gridCell != null)
      .toList();

  /// Returns the active gridId when the whole grid (not a single photo slot)
  /// is selected, supporting both multi-cell and single-cell grids.
  String? get _activeWholeGridId {
    if (_selectedIds.isEmpty || _cropId != null) return null;
    if (_wholeGridId != null) {
      final members = _gridMembers(_wholeGridId!);
      if (members.isNotEmpty &&
          _selectedIds.length == members.length &&
          members.every((e) => _selectedIds.contains(e.id))) {
        return _wholeGridId;
      }
    }
    if (_selectedIds.length > 1) {
      final sel = _selectionList;
      final gid = sel.first.gridId;
      if (gid != null && sel.every((e) => e.gridId == gid)) {
        final members = _gridMembers(gid);
        if (members.length == sel.length) return gid;
      }
    }
    return null;
  }

  Rect? _gridFrameRect(String gridId) {
    final members = _gridMembers(gridId);
    if (members.isEmpty) return null;
    var left = members.first.x;
    var top = members.first.y;
    var right = members.first.x + members.first.width;
    var bottom = members.first.y + members.first.height;
    for (final m in members.skip(1)) {
      if (m.x < left) left = m.x;
      if (m.y < top) top = m.y;
      if (m.x + m.width > right) right = m.x + m.width;
      if (m.y + m.height > bottom) bottom = m.y + m.height;
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }

  void _selectWholeGrid(String gridId) {
    final members = _gridMembers(gridId);
    if (members.isEmpty) return;
    _closeElementsPanel();
    setState(() {
      _canvasSelected = false;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _wholeGridId = gridId;
      _selectedIds
        ..clear()
        ..addAll(members.map((e) => e.id));
    });
    _canvasTick.value++;
  }

  void _layoutGridInBounds(String gridId, Rect bounds, double gapRatio) {
    final members = _gridMembers(gridId);
    if (members.isEmpty) return;
    final clampedW = math.max(60.0, bounds.width);
    final clampedH = math.max(60.0, bounds.height);
    final gap = math.min(clampedW, clampedH) * gapRatio;
    for (final cell in members) {
      final c = cell.gridCell!;
      final left =
          bounds.left + c.left * clampedW + (c.left > 0.001 ? gap / 2 : 0);
      final top = bounds.top + c.top * clampedH + (c.top > 0.001 ? gap / 2 : 0);
      final right =
          bounds.left + c.right * clampedW - (c.right < 0.999 ? gap / 2 : 0);
      final bottom =
          bounds.top + c.bottom * clampedH - (c.bottom < 0.999 ? gap / 2 : 0);
      cell.x = left;
      cell.y = top;
      cell.width = (right - left).clamp(16.0, clampedW);
      cell.height = (bottom - top).clamp(16.0, clampedH);
      cell.gridSpacingRatio = gapRatio;
    }
  }

  void _applyGridSpacing(String gridId, double gapRatio) {
    final bounds = _gridFrameRect(gridId);
    if (bounds == null) return;
    _layoutGridInBounds(gridId, bounds, gapRatio);
  }

  void _resizeGrid(String gridId, Rect newBounds) {
    final members = _gridMembers(gridId);
    if (members.isEmpty) return;
    final gapRatio = members.first.gridSpacingRatio ?? _defaultGridSpacingRatio;
    _updateGesture(() => _layoutGridInBounds(gridId, newBounds, gapRatio));
  }

  Future<void> _openGridSpacingSheet(String gridId) async {
    final members = _gridMembers(gridId);
    if (members.isEmpty) return;
    final currentRatio =
        (members.first.gridSpacingRatio ?? _defaultGridSpacingRatio).clamp(
          0.0,
          _maxGridSpacingRatio,
        );
    var spacing = (currentRatio / _maxGridSpacingRatio) * 100.0;
    _startGesture();
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      barrierColor: Colors.transparent,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1D5DB),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Grid spacing',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF111214),
                    ),
                  ),
                  const SizedBox(height: 8),
                  EditorSlider(
                    label: 'Spacing',
                    valueText: '${spacing.round()}',
                    value: spacing,
                    min: 0,
                    max: 100,
                    defaultValue: 10,
                    onChanged: (v) {
                      setSheetState(() => spacing = v);
                      final ratio = (v / 100.0) * _maxGridSpacingRatio;
                      _updateGesture(() => _applyGridSpacing(gridId, ratio));
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (_gestureOpen) {
      _endGesture();
    }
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

  /// Opens the shared [CameraRollSheet] and refreshes the local uploads cache.
  Future<String?> _pickPhoto() async {
    final picked = await CameraRollSheet.show(context);
    if (picked == null) return null;
    await _loadUploads();
    return picked.path;
  }

  Future<String?> _capturePhoto() async {
    final picked = await CameraRollSheet.pickFromCamera(context);
    if (picked == null) return null;
    await _loadUploads();
    return picked.path;
  }

  Future<void> _replaceImage(EditorElement el) async {
    final path = await _pickPhoto();
    if (path == null || !mounted) return;
    _mutate(() {
      el.imagePath = path;
    });
    unawaited(_syncPhotoColors());
  }

  Future<void> _removeBackground(EditorElement el) async {
    final path = el.imagePath;
    if (path == null || path.isEmpty || _removingBg) return;
    setState(() {
      _removingBg = true;
      _removingBgId = el.id;
    });
    try {
      final resultPath = await BgRemovalService.removeBackground(path);
      if (!mounted) return;
      _mutate(() {
        el.imagePath = resultPath;
      });
      await _loadUploads();
    } on BgRemovalException catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Background removal failed',
        message: e.message,
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) {
        setState(() {
          _removingBg = false;
          _removingBgId = null;
        });
      }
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
    unawaited(_syncPhotoColors());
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
      _wholeGridId = null;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
    });
    unawaited(_syncPhotoColors());
  }

  /// Everything the current selection can do, in display order. The bar and
  /// the 'More' sheet both render from this list (filtered by [_barKinds] and
  /// [_sheetKinds]), so the two can never disagree about what applies.
  List<_SelKind> _selectionKinds() {
    if (_activeWholeGridId != null) {
      return const [
        _SelKind.gridSpacing,
        _SelKind.layers,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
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
    final isGridSlot = el.gridId != null;
    if (isGridSlot) {
      // Single grid slots keep the full image toolkit while staying locked to
      // their grid cell (no individual delete/duplicate/position/nudge).
      final hasImage = el.imagePath != null && el.imagePath!.isNotEmpty;
      return [
        _SelKind.replace,
        if (hasImage) _SelKind.photoColors,
        _SelKind.adjust,
        if (hasImage) ...[_SelKind.removeBg, _SelKind.pixelEraser],
        _SelKind.filters,
        _SelKind.crop,
        _SelKind.flip,
        _SelKind.shapeStyle,
        _SelKind.corners,
        _SelKind.shadow,
        _SelKind.gridSpacing,
        _SelKind.selectGrid,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.done,
      ];
    }
    if (isImage) {
      final hasImage = el.imagePath != null && el.imagePath!.isNotEmpty;
      return [
        _SelKind.replace,
        if (hasImage) _SelKind.photoColors,
        _SelKind.adjust,
        if (hasImage) ...[_SelKind.removeBg, _SelKind.pixelEraser],
        _SelKind.filters,
        _SelKind.crop,
        _SelKind.flip,
        _SelKind.shapeStyle,
        _SelKind.corners,
        _SelKind.shadow,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        if (hasImage) _SelKind.imageFit,
        _SelKind.lockSize,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    return [
      _SelKind.color,
      if (el.type == ElementType.shape) _SelKind.stroke,
      if (el.type == ElementType.text) ...[
        _SelKind.font,
        _SelKind.textAlign,
        _SelKind.textStyle,
      ],
      if (el.type == ElementType.shape) ...[
        _SelKind.shapeStyle,
        _SelKind.corners,
      ],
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
    _SelKind.photoColors,
    _SelKind.adjust,
    _SelKind.crop,
    _SelKind.removeBg,
    _SelKind.pixelEraser,
    _SelKind.filters,
    _SelKind.flip,
    _SelKind.shapeStyle,
    _SelKind.corners,
    _SelKind.shadow,
    _SelKind.gridSpacing,
    _SelKind.selectGrid,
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
    _SelKind.photoColors,
    _SelKind.adjust,
    _SelKind.crop,
    _SelKind.imageFit,
    _SelKind.removeBg,
    _SelKind.pixelEraser,
    _SelKind.filters,
    _SelKind.flip,
    _SelKind.shapeStyle,
    _SelKind.corners,
    _SelKind.shadow,
    _SelKind.gridSpacing,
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
    if (_selectedIds.isEmpty && _canvasSelected) {
      return [
        EditorBarAction(
          icon: PhosphorIconsRegular.paintBrush,
          label: 'Color',
          swatchColor: _background,
          onTap: _pickBackgroundColor,
        ),
        EditorBarAction(
          icon: PhosphorIconsRegular.image,
          label: _backgroundImagePath == null ? 'Photo' : 'Replace',
          onTap: () async {
            final path = await _pickPhoto();
            if (path == null || !mounted) return;
            _mutate(() => _backgroundImagePath = path);
          },
        ),
        if (_backgroundImagePath != null)
          EditorBarAction(
            icon: PhosphorIconsRegular.trash,
            label: 'Clear photo',
            onTap: () => _mutate(() => _backgroundImagePath = null),
          ),
        EditorBarAction(
          icon: PhosphorIconsRegular.plus,
          label: 'Add page',
          onTap: _addPage,
        ),
        EditorBarAction(
          icon: PhosphorIconsRegular.copy,
          label: 'Duplicate',
          onTap: () => _duplicatePage(_pageIndex),
        ),
        if (_pages.length > 1)
          EditorBarAction(
            icon: PhosphorIconsRegular.trash,
            label: 'Delete',
            onTap: () => _deletePage(_pageIndex),
          ),
        if (_elements.isNotEmpty)
          EditorBarAction(
            icon: Icons.select_all_rounded,
            label: 'Select all',
            onTap: () => setState(() {
              _canvasSelected = false;
              _selectedIds
                ..clear()
                ..addAll(_elements.map((e) => e.id));
            }),
          ),
        EditorBarAction(
          icon: Icons.check_rounded,
          label: 'Done',
          highlight: true,
          onTap: _clearSelection,
        ),
      ];
    }
    final el = _selected;
    final kinds = _selectionKinds().where(_barKinds.contains).toList();
    if (kinds.isEmpty) return null;
    return [
      for (final kind in kinds)
        if (kind == _SelKind.photoColors)
          ..._photoColorBarActions(el!)
        else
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
            icon: Icons.photo_library_outlined,
            label: 'Replace',
            onTap: () => _replaceImage(el!),
          ),
          _SelKind.photoColors => throw StateError('Handled separately'),
          _SelKind.adjust => EditorBarAction(
            icon: Icons.tune_rounded,
            label: 'Adjust',
            onTap: () => _openImageAdjustSheet(el!),
          ),
          _SelKind.pixelEraser => EditorBarAction(
            icon: Icons.auto_fix_off_outlined,
            label: 'Eraser',
            glyph: const EraserGlyph(),
            onTap: () => _openPixelEraser(el!),
          ),
          _SelKind.filters => EditorBarAction(
            icon: Icons.photo_filter_rounded,
            label: 'Filters',
            onTap: () => _openImageFiltersSheet(el!),
          ),
          _SelKind.flip => EditorBarAction(
            icon: Icons.flip_rounded,
            label: 'Flip',
            onTap: () => _openImageFlipSheet(el!),
          ),
          _SelKind.shadow => EditorBarAction(
            icon: Icons.blur_on_rounded,
            label: 'Shadow',
            glyph: const ShadowGlyph(),
            onTap: () => _openImageShadowSheet(el!),
          ),
          _SelKind.crop => EditorBarAction(
            icon: Icons.crop_rounded,
            label: 'Crop',
            onTap: () => setState(() {
              _cropId = _cropId == el!.id ? null : el.id;
            }),
          ),
          _SelKind.removeBg => EditorBarAction(
            icon: Icons.auto_fix_high_rounded,
            label: 'BG remover',
            onTap: _removingBg ? () {} : () => _removeBackground(el!),
          ),
          _SelKind.shapeStyle => EditorBarAction(
            icon: Icons.border_style_rounded,
            label: 'Style',
            onTap: () => _openEffectsSheet(el!),
          ),
          _SelKind.corners => EditorBarAction(
            icon: Icons.rounded_corner_rounded,
            label: 'Corners',
            onTap: () => _openCornersSheet(el!),
          ),
          _SelKind.gridSpacing => EditorBarAction(
            icon: PhosphorIconsRegular.squaresFour,
            label: 'Spacing',
            onTap: () {
              final gid = _activeWholeGridId ?? el?.gridId;
              if (gid != null) _openGridSpacingSheet(gid);
            },
          ),
          _SelKind.selectGrid => EditorBarAction(
            icon: PhosphorIconsRegular.selectionForeground,
            label: 'Grid',
            onTap: () {
              final gid = el?.gridId;
              if (gid != null) _selectWholeGrid(gid);
            },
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
  Future<void> _showTransparencySheet(EditorElement el) =>
      showTransparencySheet(
        context,
        element: el,
        mutate: _mutate,
        liveUpdate: _updateElementLive,
        startGesture: _startGesture,
        endGesture: _endGesture,
      );

  /// 'More' sheet from the selection pill: a labeled action grid.
  Future<void> _showSelectionMoreSheet() {
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) =>
          SelectionMoreSheet(actions: _selectionSheetActions(sheetContext)),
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
              icon: Icons.photo_library_outlined,
              label: 'Replace',
              onTap: () {
                close();
                _replaceImage(el!);
              },
            ),
            _SelKind.photoColors => MoreAction(
              icon: Icons.palette_outlined,
              label: 'Colors',
              onTap: () {
                close();
                _openPhotoColorsSheet(el!);
              },
            ),
            _SelKind.adjust => MoreAction(
              icon: Icons.tune_rounded,
              label: 'Adjust',
              onTap: () {
                close();
                _openImageAdjustSheet(el!);
              },
            ),
            _SelKind.pixelEraser => MoreAction(
              icon: Icons.auto_fix_off_outlined,
              label: 'Eraser',
              onTap: () {
                close();
                _openPixelEraser(el!);
              },
            ),
            _SelKind.filters => MoreAction(
              icon: Icons.photo_filter_rounded,
              label: 'Filters',
              onTap: () {
                close();
                _openImageFiltersSheet(el!);
              },
            ),
            _SelKind.flip => MoreAction(
              icon: Icons.flip_rounded,
              label: 'Flip',
              onTap: () {
                close();
                _openImageFlipSheet(el!);
              },
            ),
            _SelKind.shadow => MoreAction(
              icon: Icons.blur_on_rounded,
              label: 'Shadow',
              onTap: () {
                close();
                _openImageShadowSheet(el!);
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
              icon: Icons.auto_fix_high_rounded,
              label: 'BG remover',
              onTap: _removingBg ? () {} : () => _removeBackground(el!),
            ),
            _SelKind.shapeStyle => MoreAction(
              icon: Icons.border_style_rounded,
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
            _SelKind.gridSpacing => MoreAction(
              icon: PhosphorIconsRegular.squaresFour,
              label: 'Spacing',
              onTap: () {
                close();
                final gid = _activeWholeGridId ?? el?.gridId;
                if (gid != null) _openGridSpacingSheet(gid);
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
      if (el != null && _selectedIds.length == 1)
        MoreAction(
          icon: Icons.format_paint_outlined,
          label: 'Copy style',
          onTap: () {
            _copiedStyle = el.copy();
            close();
          },
        ),
      if (el != null &&
          _selectedIds.length == 1 &&
          _copiedStyle != null &&
          _copiedStyle!.type == el.type)
        MoreAction(
          icon: Icons.format_paint_rounded,
          label: 'Paste style',
          onTap: () {
            final src = _copiedStyle!;
            close();
            _mutate(() => _applyStyle(el, src));
          },
        ),
    ];
  }

  void _applyStyle(EditorElement target, EditorElement src) {
    target.opacity = src.opacity;
    target.color = src.color;
    target.gradientEndColor = src.gradientEndColor;
    target.gradientStyle = src.gradientStyle;
    target.strokeColor = src.strokeColor;
    target.strokeWidth = src.strokeWidth;
    target.strokeStyle = src.strokeStyle;
    target.borderRadius = src.borderRadius;
    target.shadowEnabled = src.shadowEnabled;
    target.shadowColor = src.shadowColor;
    target.shadowOffsetX = src.shadowOffsetX;
    target.shadowOffsetY = src.shadowOffsetY;
    target.shadowBlur = src.shadowBlur;
    if (target.type == ElementType.text && src.type == ElementType.text) {
      target.fontFamily = src.fontFamily;
      target.fontSize = src.fontSize;
      target.bold = src.bold;
      target.italic = src.italic;
      target.textAlign = src.textAlign;
      target.lineHeight = src.lineHeight;
      target.letterSpacing = src.letterSpacing;
      target.wordSpacing = src.wordSpacing;
      target.uppercase = src.uppercase;
      target.textBgColor = src.textBgColor;
      target.textShadow = src.textShadow;
      target.textStrokeColor = src.textStrokeColor;
      target.textStrokeWidth = src.textStrokeWidth;
      target.textUnderline = src.textUnderline;
      target.textStrikethrough = src.textStrikethrough;
      target.textVerticalAlign = src.textVerticalAlign;
      target.textListMode = src.textListMode;
    } else if (target.type == ElementType.image &&
        src.type == ElementType.image) {
      target.brightness = src.brightness;
      target.contrast = src.contrast;
      target.blur = src.blur;
      target.saturation = src.saturation;
      target.temperature = src.temperature;
      target.tint = src.tint;
      target.vignette = src.vignette;
      target.highlights = src.highlights;
      target.shadows = src.shadows;
      target.whites = src.whites;
      target.blacks = src.blacks;
      target.vibrance = src.vibrance;
      target.sharpness = src.sharpness;
      target.clarity = src.clarity;
      target.duotoneColor = src.duotoneColor;
      target.flipX = src.flipX;
      target.flipY = src.flipY;
    }
  }

  /// Screen-space rect (in canvas coordinates) for the floating pill above
  /// the current selection, or null when nothing is selected or cropping.
  Rect? _selectionPillRect(double scale, double canvasWidth) {
    if (_selectedIds.isEmpty || _cropId != null) return null;
    // Individual grid slots cannot be deleted or duplicated; selecting the
    // whole grid re-enables the action pill.
    if (_selectedIds.length == 1 &&
        _selected?.gridId != null &&
        _activeWholeGridId == null) {
      return null;
    }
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
      final gridIds = <String, String>{};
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
        final grid = copy.gridId;
        if (grid != null) {
          copy.gridId = gridIds.putIfAbsent(grid, () => 'grid_${_newId()}');
        }
        copies.add(copy);
      }
      _draft = _draft.copyWith(elements: [..._elements, ...copies]);
      _selectedIds
        ..clear()
        ..addAll(copies.map((c) => c.id));
      if (_wholeGridId != null) {
        _wholeGridId = gridIds[_wholeGridId!];
      }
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

  void _openImageAdjustSheet(EditorElement el) {
    ImageAdjustSheet.show(
      context,
      element: el,
      onLiveUpdate: () => _updateElementLive(el),
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onToggle: (fn) => _mutate(fn),
    );
  }

  void _openImageFiltersSheet(EditorElement el) {
    ImageFiltersSheet.show(
      context,
      element: el,
      onToggle: (fn) => _mutate(fn),
    );
  }

  void _openImageFlipSheet(EditorElement el) {
    ImageFlipSheet.show(
      context,
      element: el,
      onToggle: (fn) => _mutate(fn),
    );
  }

  void _openImageShadowSheet(EditorElement el) {
    ImageShadowSheet.show(
      context,
      element: el,
      onLiveUpdate: () => _updateElementLive(el),
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onToggle: (fn) => _mutate(fn),
    );
  }

  List<EditorBarAction> _photoColorBarActions(EditorElement el) {
    final path = el.imagePath;
    if (path == null || path.isEmpty) return const [];
    final colors = ImagePaletteService.cached(path) ?? const [];
    if (colors.isEmpty) return const [];
    return [
      for (var i = 0; i < colors.length; i++)
        EditorBarAction(
          icon: Icons.circle,
          label: 'Color ${i + 1}',
          swatchColor: colors[i],
          onTap: () => _openPhotoColorsSheet(el, initialIndex: i),
        ),
    ];
  }

  Future<void> _openPhotoColorsSheet(
    EditorElement el, {
    int initialIndex = 0,
  }) async {
    final path = el.imagePath;
    if (path == null || path.isEmpty) return;
    final colors = await ImagePaletteService.extractFromPath(path);
    if (!mounted) return;
    await _syncPhotoColors();
    if (!mounted) return;
    await ImageColorsSheet.show(
      context,
      colors: colors,
      initialIndex: initialIndex,
      onSetBackground: (c) => _mutate(() {
        _background = c;
        _backgroundGradientEnd = null;
        _backgroundImagePath = null;
      }),
      onSetBorder: (c) => _mutate(() => _applyStrokeColor(el, c)),
    );
  }

  Future<void> _openPixelEraser(EditorElement el) async {
    final path = el.imagePath;
    if (path == null || path.isEmpty) return;
    final erasedPath = await PixelEraserScreen.open(context, path: path);
    if (erasedPath == null || !mounted) return;
    _mutate(() {
      el.imagePath = erasedPath;
    });
    await _loadUploads();
    unawaited(_syncPhotoColors());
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

  Future<void> _pickColor(EditorElement el) => _pickColorFor(el, stroke: false);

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
      documentColors: _documentColors,
      onPickFromCanvas: _sampleColorFromCanvas,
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

  Future<void> _pickFont(EditorElement el) =>
      showFontPicker(context, element: el, updateElement: _updateElement);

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
    });
  }

  Future<void> _pickBackgroundColor() async {
    final picked = await ColorPickerSheet.show(
      context,
      initial: _background,
      initialGradientEnd: _backgroundGradientEnd,
      allowGradientStyle: false,
      title: 'Background',
      documentColors: _documentColors,
      onPickFromCanvas: _sampleColorFromCanvas,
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
    await showMultiAlignSheet(
      context,
      elements: _selectionList,
      mutate: _mutate,
    );
  }

  void _showLayersSheet() {
    showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => LayersSheet(
        elements: () => _elements,
        selectedIds: _selectedIds,
        onReorder: (oldIndex, newIndex) => _mutate(() {
          final display = _elements.reversed.toList();
          final item = display.removeAt(oldIndex);
          display.insert(newIndex, item);
          _elements
            ..clear()
            ..addAll(display.reversed);
          for (var i = 0; i < _elements.length; i++) {
            _elements[i].zIndex = i;
          }
          _draft = _draft.copyWith(elements: [..._elements]);
        }),
        onSelect: (e, toggle) => _selectElement(e, toggle: toggle),
        onToggleVisible: (e) => _updateElement(e, () => e.visible = !e.visible),
        onToggleLock: (e) => _updateElement(e, () => e.locked = !e.locked),
        onRename: (e, name) =>
            _mutate(() => e.name = name.isEmpty ? null : name),
        onDuplicate: _duplicateElement,
        onDelete: (e) => _mutate(() {
          _draft = _draft.copyWith(
            elements: _elements.where((x) => x.id != e.id).toList(),
          );
          _selectedIds.remove(e.id);
        }),
      ),
    );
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

  Future<void> _showVersionHistory() => showVersionHistorySheet(
    context,
    draftId: _draft.id,
    onRestore: _restoreVersion,
  );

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
        final path = await _pickPhoto();
        if (path != null && mounted) _addImagePath(path);
        break;
      case EditorTool.uploads:
        await _showUploadsSheet();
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
        final path = await _pickPhoto();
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

  static void _noop() {}
  static void _noopOffset(Offset _) {}
  static void _noopElement(EditorElement _) {}
  static void _noopGuides(List<({bool vertical, double position})> _) {}

  double _currentZoomScale() =>
      _zoom.value.getMaxScaleOnAxis().clamp(0.1, 10.0);

  Future<Uint8List> _renderExport(ExportOptions options) async {
    final prevSelected = Set<String>.from(_selectedIds);
    final prevTransparent = _exportTransparent;
    final prevPageIndex = _pageIndex;
    _syncActivePage();
    final requested = options.pageIndices ?? [_pageIndex];
    final targetPages = requested
        .where((i) => i >= 0 && i < _pages.length)
        .toList();
    if (targetPages.isEmpty) targetPages.add(_pageIndex);

    setState(() {
      _selectedIds.clear();
      _exporting = true;
      _exportTransparent =
          options.format == ExportFormat.png && options.transparentBackground;
    });
    try {
      if (options.format == ExportFormat.pdf && targetPages.length > 1) {
        final pdfPages =
            <({Uint8List jpegBytes, int widthPx, int heightPx})>[];
        for (final pageIdx in targetPages) {
          if (_pageIndex != pageIdx) {
            setState(() => _loadPageIntoActive(pageIdx));
          }
          await WidgetsBinding.instance.endOfFrame;
          final boundary =
              _canvasKey.currentContext?.findRenderObject()
                  as RenderRepaintBoundary?;
          if (boundary == null) {
            throw StateError('Canvas is not ready to export.');
          }
          pdfPages.add(
            await CanvasExporter.encodeBoundaryJpeg(
              boundary: boundary,
              designWidth: _draft.width,
              options: options,
            ),
          );
        }
        return CanvasExporter.buildMultiPagePdf(pdfPages);
      }

      final onlyPage = targetPages.first;
      if (_pageIndex != onlyPage) {
        setState(() => _loadPageIntoActive(onlyPage));
      }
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
          if (_pageIndex != prevPageIndex) {
            _loadPageIntoActive(prevPageIndex);
          }
          _selectedIds
            ..clear()
            ..addAll(prevSelected);
          _exporting = false;
          _exportTransparent = prevTransparent;
        });
      }
    }
  }

  Future<void> _quickDownload() async {
    if (_quickDownloading) return;
    setState(() => _quickDownloading = true);
    const options = ExportOptions(format: ExportFormat.png);
    try {
      final bytes = await _renderExport(options);
      await CanvasExporter.saveToGallery(
        title: _draft.title,
        bytes: bytes,
        options: options,
      );
      if (!mounted) return;
      await showDownloadCompleteSheet(
        context,
        title: _draft.title,
        bytes: bytes,
        options: options,
        previewFallback: DraftPreview(draft: _draft),
        onShare: () => CanvasExporter.shareBytes(
          title: _draft.title,
          bytes: bytes,
          options: options,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Download failed',
        message: '$err',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) setState(() => _quickDownloading = false);
    }
  }

  Future<void> _showViewOptionsSheet() async {
    final media = MediaQuery.of(context);
    final box = _moreButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final topOffset = box != null
        ? box.localToGlobal(Offset(0, box.size.height)).dy + 10
        : media.padding.top + 62;
    const rightOffset = 12.0;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close view options',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 160),
      transitionBuilder: (context, anim, _, child) {
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curve),
            alignment: Alignment.topRight,
            child: child,
          ),
        );
      },
      pageBuilder: (dialogContext, _, _) => Stack(
        children: [
          Positioned(
            top: topOffset,
            right: rightOffset,
            width: 248,
            child: StatefulBuilder(
              builder: (context, setMenuState) {
                void toggle(VoidCallback fn) {
                  setState(fn);
                  _canvasTick.value++;
                  setMenuState(() {});
                }

                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 12,
                  shadowColor: Colors.black.withValues(alpha: 0.14),
                  clipBehavior: Clip.antiAlias,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _draft.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF111214),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _draft.sizeLabel,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFF0F1F4)),
                        _OptionActionRow(
                          icon: Icons.history_rounded,
                          label: 'Version history',
                          onTap: () {
                            Navigator.of(dialogContext).pop();
                            _showVersionHistory();
                          },
                        ),
                        if (_elements.isNotEmpty) ...[
                          const Divider(height: 1, color: Color(0xFFF0F1F4)),
                          _OptionActionRow(
                            icon: Icons.select_all_rounded,
                            label: 'Select all',
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              setState(() {
                                _canvasSelected = false;
                                _selectedIds
                                  ..clear()
                                  ..addAll(_elements.map((e) => e.id));
                              });
                              _canvasTick.value++;
                            },
                          ),
                        ],
                        if (_selectedIds.isNotEmpty) ...[
                          const Divider(height: 1, color: Color(0xFFF0F1F4)),
                          _OptionActionRow(
                            icon: Icons.deselect_rounded,
                            label: 'Deselect',
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              _clearSelection();
                            },
                          ),
                        ],
                        const Divider(height: 1, color: Color(0xFFF0F1F4)),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(14, 10, 14, 4),
                          child: Text(
                            'Guides',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.2,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                        _OptionSwitchRow(
                          icon: Icons.straighten_rounded,
                          label: 'Rulers',
                          value: _showRulers,
                          onChanged: (v) => toggle(() => _showRulers = v),
                        ),
                        _OptionSwitchRow(
                          icon: Icons.grid_4x4_rounded,
                          label: 'Grid',
                          value: _showGrid,
                          onChanged: (v) => toggle(() => _showGrid = v),
                        ),
                        _OptionSwitchRow(
                          icon: Icons.crop_free_rounded,
                          label: 'Margins',
                          value: _showMargins,
                          onChanged: (v) => toggle(() => _showMargins = v),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showShareSheet() async {
    await showShareSheet(
      context,
      onShareTarget: (packageName) async {
        const options = ExportOptions(format: ExportFormat.png);
        final bytes = await _renderExport(options);
        await CanvasExporter.shareBytes(
          title: _draft.title,
          bytes: bytes,
          options: options,
          androidPackage: packageName,
        );
      },
      onDownload: _showExportSheet,
    );
  }

  Future<void> _showExportSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ExportSheet(
        draft: _draft,
        pageCount: _pages.length,
        currentPageIndex: _pageIndex,
        onBack: () {
          Navigator.of(sheetContext).pop();
          unawaited(_showShareSheet());
        },
        onDownload: (options) async {
          final bytes = await _renderExport(options);
          await CanvasExporter.saveToGallery(
            title: _draft.title,
            bytes: bytes,
            options: options,
          );
          if (!mounted) return;
          await showDownloadCompleteSheet(
            context,
            title: _draft.title,
            bytes: bytes,
            options: options,
            previewFallback: DraftPreview(draft: _draft),
            onShare: () => CanvasExporter.shareBytes(
              title: _draft.title,
              bytes: bytes,
              options: options,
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
    );
  }

  Future<void> _showUploadsSheet() async {
    // The list is kept fresh on import/removal; opening must not wait on IO.
    unawaited(_loadUploads());
    await showModalBottomSheet(
      barrierColor: Colors.transparent,
      context: context,
      isScrollControlled: true,
      builder: (context) => UploadsSheet(
        uploads: _uploads,
        onAdd: _addImagePath,
        onPickFile: _pickPhoto,
        onTakePhoto: _capturePhoto,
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
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F2F4),
        resizeToAvoidBottomInset: false,
        body: Column(
          children: [
            // Full-bleed brand red gradient header matching the Canva editor layout.
            DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF8F1D1D),
                    Color(0xFFD62828),
                    Color(0xFFEF4444),
                  ],
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: SizedBox(
                  height: 52,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          icon: const Icon(
                            PhosphorIconsRegular.caretLeft,
                            color: Colors.white,
                            size: 22,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        if (_undo.isNotEmpty || _redo.isNotEmpty) ...[
                          IconButton(
                            tooltip: 'Undo',
                            icon: Icon(
                              PhosphorIconsRegular.arrowCounterClockwise,
                              size: 22,
                              color: _undo.isEmpty
                                  ? Colors.white.withValues(alpha: 0.45)
                                  : Colors.white,
                            ),
                            onPressed: _undo.isEmpty ? null : _undoAction,
                          ),
                          IconButton(
                            tooltip: 'Redo',
                            icon: Icon(
                              PhosphorIconsRegular.arrowClockwise,
                              size: 22,
                              color: _redo.isEmpty
                                  ? Colors.white.withValues(alpha: 0.45)
                                  : Colors.white,
                            ),
                            onPressed: _redo.isEmpty ? null : _redoAction,
                          ),
                        ],
                        const Spacer(),
                        IconButton(
                          key: _moreButtonKey,
                          tooltip: 'View options',
                          icon: const Icon(
                            Icons.more_horiz_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                          onPressed: _showViewOptionsSheet,
                        ),
                        IconButton(
                          tooltip: 'Download',
                          icon: _quickDownloading
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(
                                  PhosphorIconsRegular.downloadSimple,
                                  color: Colors.white,
                                  size: 22,
                                ),
                          onPressed: _quickDownloading ? null : _quickDownload,
                        ),
                        IconButton(
                          tooltip: 'Export',
                          icon: const Icon(
                            PhosphorIconsRegular.export,
                            color: Colors.white,
                            size: 22,
                          ),
                          onPressed: _showShareSheet,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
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
                        child: ClipRect(
                          child: LayoutBuilder(
                            builder: (context, outer) {
                              final canvasLeft =
                                  (outer.maxWidth - canvasWidth) / 2;
                              final canvasTop =
                                  (outer.maxHeight - canvasHeight) / 2;
                              final designSize = Size(
                                _draft.width.toDouble(),
                                _draft.height.toDouble(),
                              );
                              final origin = Offset(canvasLeft, canvasTop);
                              return Stack(
                                children: [
                                  InteractiveViewer(
                                    transformationController: _zoom,
                                    minScale: 0.6,
                                    maxScale: 4,
                                    panEnabled: _isZoomedIn,
                                    onInteractionUpdate: (details) {
                                      if (!_pagesOverviewOpen &&
                                          !_pinchOpenedOverview &&
                                          details.pointerCount >= 2 &&
                                          (_currentZoomScale() < 0.88 ||
                                              details.scale < 0.86)) {
                                        _pinchOpenedOverview = true;
                                        unawaited(_openPagesOverview());
                                      }
                                    },
                                    onInteractionEnd: (_) {
                                      _pinchOpenedOverview = false;
                                      final zoomed = _currentZoomScale() > 1.05;
                                      if (zoomed != _isZoomedIn && mounted) {
                                        setState(() => _isZoomedIn = zoomed);
                                      }
                                    },
                                    child: SizedBox(
                                      width: outer.maxWidth,
                                      height: outer.maxHeight,
                                      child: ValueListenableBuilder<double>(
                                        valueListenable: _pageSwipeDx,
                                        builder: (context, swipeDx, child) {
                                          final pageGap = canvasWidth + 24;
                                          final nextPage =
                                              _pageIndex < _pages.length - 1
                                              ? _pages[_pageIndex + 1]
                                              : null;
                                          final prevPage = _pageIndex > 0
                                              ? _pages[_pageIndex - 1]
                                              : null;
                                          return Stack(
                                            clipBehavior: Clip.none,
                                            children: [
                                              if (swipeDx < -2)
                                                Positioned(
                                                  left:
                                                      canvasLeft +
                                                      pageGap +
                                                      swipeDx,
                                                  top: canvasTop,
                                                  width: canvasWidth,
                                                  height: canvasHeight,
                                                  child: IgnorePointer(
                                                    child: nextPage != null
                                                        ? _PagePeekCard(
                                                            page: nextPage,
                                                            width: _draft.width
                                                                .toDouble(),
                                                            height: _draft
                                                                .height
                                                                .toDouble(),
                                                          )
                                                        : _NewPagePeekCard(
                                                            progress:
                                                                ((-swipeDx) /
                                                                        math.max(
                                                                          180.0,
                                                                          canvasWidth *
                                                                              0.55,
                                                                        ))
                                                                    .clamp(
                                                                      0.0,
                                                                      1.0,
                                                                    ),
                                                          ),
                                                  ),
                                                ),
                                              if (swipeDx > 2 &&
                                                  prevPage != null)
                                                Positioned(
                                                  left:
                                                      canvasLeft -
                                                      pageGap +
                                                      swipeDx,
                                                  top: canvasTop,
                                                  width: canvasWidth,
                                                  height: canvasHeight,
                                                  child: IgnorePointer(
                                                    child: _PagePeekCard(
                                                      page: prevPage,
                                                      width: _draft.width
                                                          .toDouble(),
                                                      height: _draft.height
                                                          .toDouble(),
                                                    ),
                                                  ),
                                                ),
                                              Transform.translate(
                                                offset: Offset(swipeDx, 0),
                                                child: child,
                                              ),
                                            ],
                                          );
                                        },
                                        child: ValueListenableBuilder<int>(
                                          valueListenable: _canvasTick,
                                          builder: (context, _, _) {
                                            final sortedElements =
                                                [..._elements]..sort(
                                                  (a, b) => a.zIndex.compareTo(
                                                    b.zIndex,
                                                  ),
                                                );
                                            final activeTargets = _gestureOpen
                                                ? _cachedSnapTargets
                                                : snapRects;
                                            final artboardRect = Rect.fromLTWH(
                                              canvasLeft,
                                              canvasTop,
                                              canvasWidth,
                                              canvasHeight,
                                            );
                                            return Stack(
                                              clipBehavior: Clip.none,
                                              children: [
                                                Positioned.fill(
                                                  child: GestureDetector(
                                                    behavior: HitTestBehavior
                                                        .translucent,
                                                    onDoubleTap: _isZoomedIn
                                                        ? () => _zoom.value =
                                                              Matrix4.identity()
                                                        : null,
                                                    onTapUp: (details) {
                                                      if (artboardRect.contains(
                                                        details.localPosition,
                                                      )) {
                                                        _onArtboardTap();
                                                      } else {
                                                        _onCanvasBackgroundTap();
                                                      }
                                                    },
                                                    onHorizontalDragStart:
                                                        _isZoomedIn
                                                        ? null
                                                        : (_) {
                                                            _pageSwipeAnim
                                                                .stop();
                                                            _pageSwipeOnComplete =
                                                                null;
                                                            _addPageThresholdCrossed =
                                                                false;
                                                          },
                                                    onHorizontalDragUpdate:
                                                        _isZoomedIn
                                                        ? null
                                                        : (details) {
                                                            final threshold =
                                                                math.max(
                                                                  180.0,
                                                                  canvasWidth *
                                                                      0.55,
                                                                );
                                                            final isLastPage =
                                                                _pageIndex ==
                                                                _pages.length -
                                                                    1;
                                                            final rawNext =
                                                                _pageSwipeDx
                                                                    .value +
                                                                details
                                                                    .delta
                                                                    .dx;
                                                            if (_pageIndex ==
                                                                    0 &&
                                                                rawNext > 0) {
                                                              _pageSwipeDx
                                                                  .value =
                                                                  rawNext *
                                                                  0.28;
                                                              return;
                                                            }
                                                            if (isLastPage &&
                                                                rawNext < 0) {
                                                              final crossed =
                                                                  rawNext <=
                                                                  -threshold;
                                                              if (crossed !=
                                                                  _addPageThresholdCrossed) {
                                                                _addPageThresholdCrossed =
                                                                    crossed;
                                                                unawaited(
                                                                  HapticFeedback.selectionClick(),
                                                                );
                                                              }
                                                              // Gentle magnetic resistance past threshold.
                                                              _pageSwipeDx
                                                                  .value = crossed
                                                                  ? -threshold +
                                                                        (rawNext +
                                                                                threshold) *
                                                                            0.38
                                                                  : rawNext;
                                                              return;
                                                            }
                                                            _pageSwipeDx.value =
                                                                rawNext;
                                                          },
                                                    onHorizontalDragEnd:
                                                        _isZoomedIn
                                                        ? null
                                                        : (details) {
                                                            final dx =
                                                                _pageSwipeDx
                                                                    .value;
                                                            final vx =
                                                                details
                                                                    .primaryVelocity ??
                                                                0;
                                                            final isLastPage =
                                                                _pageIndex ==
                                                                _pages.length -
                                                                    1;
                                                            final addThreshold =
                                                                math.max(
                                                                  180.0,
                                                                  canvasWidth *
                                                                      0.55,
                                                                );
                                                            final gap =
                                                                canvasWidth +
                                                                24;
                                                            if (isLastPage &&
                                                                dx < 0) {
                                                              if (dx <=
                                                                  -addThreshold) {
                                                                _animatePageSwipeTo(
                                                                  -gap,
                                                                  duration:
                                                                      const Duration(
                                                                        milliseconds:
                                                                            210,
                                                                      ),
                                                                  curve: Curves
                                                                      .easeOutCubic,
                                                                  onComplete: () {
                                                                    if (!mounted) {
                                                                      return;
                                                                    }
                                                                    _pageSwipeDx
                                                                            .value =
                                                                        0;
                                                                    _addPage();
                                                                  },
                                                                );
                                                              } else {
                                                                // Smooth magnetic snap-back without adding a page.
                                                                _animatePageSwipeTo(
                                                                  0,
                                                                  duration:
                                                                      const Duration(
                                                                        milliseconds:
                                                                            320,
                                                                      ),
                                                                  curve: Curves
                                                                      .easeOutBack,
                                                                );
                                                              }
                                                              return;
                                                            }
                                                            if (!isLastPage &&
                                                                (dx < -72 ||
                                                                    vx <
                                                                        -450)) {
                                                              _animatePageSwipeTo(
                                                                -gap,
                                                                duration:
                                                                    const Duration(
                                                                      milliseconds:
                                                                          190,
                                                                    ),
                                                                curve: Curves
                                                                    .easeOutCubic,
                                                                onComplete: () {
                                                                  if (!mounted) {
                                                                    return;
                                                                  }
                                                                  _pageSwipeDx
                                                                          .value =
                                                                      0;
                                                                  _switchToPage(
                                                                    _pageIndex +
                                                                        1,
                                                                  );
                                                                },
                                                              );
                                                            } else if ((dx >
                                                                        72 ||
                                                                    vx > 450) &&
                                                                _pageIndex >
                                                                    0) {
                                                              _animatePageSwipeTo(
                                                                gap,
                                                                duration:
                                                                    const Duration(
                                                                      milliseconds:
                                                                          190,
                                                                    ),
                                                                curve: Curves
                                                                    .easeOutCubic,
                                                                onComplete: () {
                                                                  if (!mounted) {
                                                                    return;
                                                                  }
                                                                  _pageSwipeDx
                                                                          .value =
                                                                      0;
                                                                  _switchToPage(
                                                                    _pageIndex -
                                                                        1,
                                                                  );
                                                                },
                                                              );
                                                            } else {
                                                              _animatePageSwipeTo(
                                                                0,
                                                                duration:
                                                                    const Duration(
                                                                      milliseconds:
                                                                          280,
                                                                    ),
                                                                curve: Curves
                                                                    .easeOutBack,
                                                              );
                                                            }
                                                          },
                                                    onHorizontalDragCancel: () {
                                                      _animatePageSwipeTo(
                                                        0,
                                                        duration:
                                                            const Duration(
                                                              milliseconds: 280,
                                                            ),
                                                        curve:
                                                            Curves.easeOutBack,
                                                      );
                                                    },
                                                  ),
                                                ),
                                                // Artboard frame (white page + subtle drop shadow).
                                                Positioned(
                                                  left: canvasLeft,
                                                  top: canvasTop,
                                                  width: canvasWidth,
                                                  height: canvasHeight,
                                                  child: IgnorePointer(
                                                    child: DecoratedBox(
                                                      key: const ValueKey(
                                                        'artboard-frame',
                                                      ),
                                                      decoration:
                                                          _backgroundDecoration(
                                                            forExport: false,
                                                          ).copyWith(
                                                            borderRadius:
                                                                BorderRadius
                                                                    .zero,
                                                            boxShadow: [
                                                              BoxShadow(
                                                                color: Colors
                                                                    .black
                                                                    .withValues(
                                                                      alpha:
                                                                          0.06,
                                                                    ),
                                                                blurRadius: 12,
                                                                offset:
                                                                    const Offset(
                                                                      0,
                                                                      4,
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                    ),
                                                  ),
                                                ),
                                                if (_canvasSelected &&
                                                    !_exporting)
                                                  Positioned(
                                                    left: canvasLeft,
                                                    top: canvasTop,
                                                    width: canvasWidth,
                                                    height: canvasHeight,
                                                    child: IgnorePointer(
                                                      child: DecoratedBox(
                                                        key: const ValueKey(
                                                          'artboard-selected-border',
                                                        ),
                                                        decoration: BoxDecoration(
                                                          border: Border.all(
                                                            color: const Color(
                                                              0xFF2563EB,
                                                            ),
                                                            width: 2.5,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                // Live elements live in the full-stage Stack so they
                                                // can move freely outside the frame and stay grabbable.
                                                for (final e in sortedElements)
                                                  if (e.visible)
                                                    ElementView(
                                                      key: ValueKey(
                                                        'element-${e.id}',
                                                      ),
                                                      element: e,
                                                      scale: scale,
                                                      origin: origin,
                                                      getZoomScale:
                                                          _currentZoomScale,
                                                      selected: _selectedIds
                                                          .contains(e.id),
                                                      showHandles:
                                                          _selectedIds.length ==
                                                              1 &&
                                                          _cropId == null &&
                                                          e.gridId == null,
                                                      cropping: _cropId == e.id,
                                                      removingBg:
                                                          _removingBg &&
                                                          _removingBgId == e.id,
                                                      selectionCount:
                                                          _selectedIds.length,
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
                                                      onGestureEnd: _endGesture,
                                                      onEdit: () =>
                                                          _replaceImage(e),
                                                      designSize: designSize,
                                                      snapTargets:
                                                          activeTargets,
                                                      snapExclude:
                                                          Rect.fromLTWH(
                                                            e.x,
                                                            e.y,
                                                            e.width,
                                                            e.height,
                                                          ),
                                                      onGuides: (guides) {
                                                        if (_sameGuides(
                                                          _guides,
                                                          guides,
                                                        )) {
                                                          return;
                                                        }
                                                        _guides = guides;
                                                        _canvasTick.value++;
                                                      },
                                                    ),
                                                // Whole-grid bounding box + resize handles so users can
                                                // shrink or scale every cell of a grid together.
                                                if (!_exporting &&
                                                    _activeWholeGridId != null)
                                                  () {
                                                    final gid =
                                                        _activeWholeGridId!;
                                                    final bounds =
                                                        _gridFrameRect(gid);
                                                    if (bounds == null) {
                                                      return const SizedBox.shrink();
                                                    }
                                                    return _GridResizeOverlay(
                                                      key: ValueKey(
                                                        'grid-overlay-$gid',
                                                      ),
                                                      bounds: bounds,
                                                      scale: scale,
                                                      origin: origin,
                                                      getZoomScale:
                                                          _currentZoomScale,
                                                      onResize: (r) =>
                                                          _resizeGrid(gid, r),
                                                      onGestureStart:
                                                          _startGesture,
                                                      onGestureEnd: _endGesture,
                                                    );
                                                  }(),
                                                // Subtle stage veil outside the artboard so users see
                                                // overhanging elements clearly while knowing the exact crop.
                                                if (!_exporting) ...[
                                                  if (canvasTop > 0)
                                                    Positioned(
                                                      left: 0,
                                                      right: 0,
                                                      top: 0,
                                                      height: canvasTop,
                                                      child:
                                                          const IgnorePointer(
                                                            child: ColoredBox(
                                                              color: Color(
                                                                0x6BF1F2F4,
                                                              ),
                                                            ),
                                                          ),
                                                    ),
                                                  if (canvasTop + canvasHeight <
                                                      outer.maxHeight)
                                                    Positioned(
                                                      left: 0,
                                                      right: 0,
                                                      top:
                                                          canvasTop +
                                                          canvasHeight,
                                                      bottom: 0,
                                                      child:
                                                          const IgnorePointer(
                                                            child: ColoredBox(
                                                              color: Color(
                                                                0x6BF1F2F4,
                                                              ),
                                                            ),
                                                          ),
                                                    ),
                                                  if (canvasLeft > 0)
                                                    Positioned(
                                                      left: 0,
                                                      top: canvasTop,
                                                      width: canvasLeft,
                                                      height: canvasHeight,
                                                      child:
                                                          const IgnorePointer(
                                                            child: ColoredBox(
                                                              color: Color(
                                                                0x6BF1F2F4,
                                                              ),
                                                            ),
                                                          ),
                                                    ),
                                                  if (canvasLeft + canvasWidth <
                                                      outer.maxWidth)
                                                    Positioned(
                                                      left:
                                                          canvasLeft +
                                                          canvasWidth,
                                                      right: 0,
                                                      top: canvasTop,
                                                      height: canvasHeight,
                                                      child:
                                                          const IgnorePointer(
                                                            child: ColoredBox(
                                                              color: Color(
                                                                0x6BF1F2F4,
                                                              ),
                                                            ),
                                                          ),
                                                    ),
                                                ],
                                                for (final guide in _guides)
                                                  Positioned(
                                                    left:
                                                        canvasLeft +
                                                        (guide.vertical
                                                            ? guide.position *
                                                                  scale
                                                            : 0),
                                                    top:
                                                        canvasTop +
                                                        (guide.vertical
                                                            ? 0
                                                            : guide.position *
                                                                  scale),
                                                    child: IgnorePointer(
                                                      child: Container(
                                                        width: guide.vertical
                                                            ? 1
                                                            : canvasWidth,
                                                        height: guide.vertical
                                                            ? canvasHeight
                                                            : 1,
                                                        color: const Color(
                                                          0xFFE11D48,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                if (_showGrid ||
                                                    _showMargins ||
                                                    _showRulers)
                                                  Positioned(
                                                    left: canvasLeft,
                                                    top: canvasTop,
                                                    width: canvasWidth,
                                                    height: canvasHeight,
                                                    child: IgnorePointer(
                                                      child: CustomPaint(
                                                        painter:
                                                            CanvasOverlayPainter(
                                                              scale: scale,
                                                              designSize:
                                                                  designSize,
                                                              grid: _showGrid,
                                                              margins:
                                                                  _showMargins,
                                                              rulers:
                                                                  _showRulers,
                                                            ),
                                                      ),
                                                    ),
                                                  ),
                                                // Export-only clipped boundary: saves strictly what
                                                // lies inside the designed frame with zero UI chrome.
                                                if (_exporting)
                                                  Positioned(
                                                    left: canvasLeft,
                                                    top: canvasTop,
                                                    width: canvasWidth,
                                                    height: canvasHeight,
                                                    child: IgnorePointer(
                                                      child: RepaintBoundary(
                                                        key: _canvasKey,
                                                        child: ClipRect(
                                                          child: DecoratedBox(
                                                            decoration:
                                                                _backgroundDecoration(
                                                                  forExport:
                                                                      true,
                                                                ),
                                                            child: Stack(
                                                              fit: StackFit
                                                                  .expand,
                                                              children: [
                                                                for (final e
                                                                    in sortedElements)
                                                                  if (e.visible)
                                                                    ElementView(
                                                                      key: ValueKey(
                                                                        'export-element-${e.id}',
                                                                      ),
                                                                      element:
                                                                          e,
                                                                      scale:
                                                                          scale,
                                                                      selected:
                                                                          false,
                                                                      showHandles:
                                                                          false,
                                                                      cropping:
                                                                          false,
                                                                      selectionCount:
                                                                          0,
                                                                      canvasSize: Size(
                                                                        canvasWidth,
                                                                        canvasHeight,
                                                                      ),
                                                                      onSelect:
                                                                          _noop,
                                                                      onLongPress:
                                                                          _noop,
                                                                      onMoveSelection:
                                                                          _noopOffset,
                                                                      onChanged:
                                                                          _noopElement,
                                                                      onGestureStart:
                                                                          _noop,
                                                                      onGestureEnd:
                                                                          _noop,
                                                                      onEdit:
                                                                          _noop,
                                                                      designSize:
                                                                          designSize,
                                                                      snapTargets:
                                                                          const [],
                                                                      snapExclude:
                                                                          Rect.zero,
                                                                      onGuides:
                                                                          _noopGuides,
                                                                    ),
                                                              ],
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Keep the floating selection pill synced to live drags
                                  // without rebuilding the header or bottom toolbar.
                                  ValueListenableBuilder<int>(
                                    key: const ValueKey('selection-pill-slot'),
                                    valueListenable: _canvasTick,
                                    builder: (context, _, _) {
                                      final pillRect = _selectionPillRect(
                                        scale,
                                        canvasWidth,
                                      );
                                      if (pillRect == null) {
                                        return const SizedBox.shrink();
                                      }
                                      final top = (canvasTop + pillRect.top)
                                          .clamp(
                                            4.0,
                                            math.max(
                                              4.0,
                                              outer.maxHeight -
                                                  pillRect.height -
                                                  4,
                                            ),
                                          )
                                          .toDouble();
                                      return Positioned(
                                        key: const ValueKey('selection-pill'),
                                        left: canvasLeft + pillRect.left,
                                        top: top,
                                        child: ElementActionPill(
                                          onDuplicate: _duplicateSelected,
                                          onDelete: _deleteSelected,
                                          onMore: _showSelectionMoreSheet,
                                        ),
                                      );
                                    },
                                  ),
                                  // Canva-style page dots + count floating below the
                                  // canvas behind open panels (no layout height cost).
                                  Positioned(
                                    key: const ValueKey('page-indicator-slot'),
                                    left: 0,
                                    right: 0,
                                    bottom: 4,
                                    child: _PageIndicatorBar(
                                      pageCount: _pages.length,
                                      currentIndex: _pageIndex,
                                      onTap: _openPagesOverview,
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
                                        documentColors: _documentColors,
                                        suggestedColors: _canvasPhotoColors,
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
                                        documentColors: _documentColors,
                                        suggestedColors: _canvasPhotoColors,
                                        onPick: (c) => _mutate(
                                          () =>
                                              _applyStrokeColor(_selected!, c),
                                        ),
                                        onTransparent: () => _mutate(() {
                                          _selected!.strokeStyle =
                                              StrokeStyle.none;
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
                                            controller:
                                                _elementsSheetController,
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
                                                          !controller
                                                              .isAttached) {
                                                        return;
                                                      }
                                                      final target =
                                                          (controller.size -
                                                                  details
                                                                          .delta
                                                                          .dy /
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
                                                          !controller
                                                              .isAttached) {
                                                        return;
                                                      }
                                                      final velocity = details
                                                          .velocity
                                                          .pixelsPerSecond
                                                          .dy;
                                                      if (velocity < -500) {
                                                        controller.animateTo(
                                                          1,
                                                          duration:
                                                              const Duration(
                                                                milliseconds:
                                                                    250,
                                                              ),
                                                          curve: Curves.easeOut,
                                                        );
                                                      } else if (velocity >
                                                          500) {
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
                                                              (controller.size -
                                                                          a)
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
                      ),
                      EditorBottomBar(
                        activeTool: _selectedIds.isEmpty && !_canvasSelected
                            ? _activeTool
                            : null,
                        actions: _selectionBarItems(),
                        onTool: (tool) => _handleTool(tool),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionActionRow extends StatelessWidget {
  const _OptionActionRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF111214)),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF111214),
                ),
              ),
            ),
            const Icon(
              PhosphorIconsRegular.caretRight,
              size: 14,
              color: Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionSwitchRow extends StatelessWidget {
  const _OptionSwitchRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: const Color(0xFF111214)),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF111214),
                ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: 38,
              height: 22,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: value ? Colors.black : const Color(0xFFE5E7EB),
                borderRadius: BorderRadius.circular(11),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 3,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PageIndicatorBar extends StatelessWidget {
  const _PageIndicatorBar({
    required this.pageCount,
    required this.currentIndex,
    required this.onTap,
  });

  final int pageCount;
  final int currentIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final visibleDots = math.min(pageCount, 7);
    final activeDot = pageCount <= 7
        ? currentIndex
        : ((currentIndex / (pageCount - 1)) * (visibleDots - 1)).round();
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Tooltip(
          message: 'All pages',
          child: InkWell(
            key: const ValueKey('page-indicator-pill'),
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < visibleDots; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == activeDot ? 16 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: i == activeDot
                            ? const Color(0xFF4B5563)
                            : const Color(0xFFBDC3CC),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    '${currentIndex + 1}/$pageCount',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PagePeekCard extends StatelessWidget {
  const _PagePeekCard({
    required this.page,
    required this.width,
    required this.height,
  });

  final CanvasPage page;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: page.backgroundColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DesignPreview(
        width: width,
        height: height,
        backgroundColor: page.backgroundColor,
        elements: page.elements,
      ),
    );
  }
}

class _NewPagePeekCard extends StatelessWidget {
  const _NewPagePeekCard({this.progress = 0});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final ready = progress >= 0.999;
    final accent = ready ? const Color(0xFF2563EB) : const Color(0xFF111214);
    final iconScale = 0.88 + 0.22 * progress;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ready
            ? const Color(0xFFEFF6FF).withValues(alpha: 0.95)
            : Colors.white.withValues(alpha: 0.72),
        border: Border.all(
          color: ready
              ? const Color(0xFF2563EB)
              : Colors.black.withValues(alpha: 0.16),
          width: ready ? 2.2 : 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.scale(
            scale: iconScale,
            child: Icon(
              ready ? Icons.check_circle_outline : PhosphorIconsRegular.plus,
              size: 32,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            ready ? 'Release to add' : 'Pull to add page',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: accent,
            ),
          ),
        ],
      ),
    );
  }
}

enum _GridHandle {
  topLeft,
  top,
  topRight,
  right,
  bottomRight,
  bottom,
  bottomLeft,
  left,
}

class _GridResizeOverlay extends StatefulWidget {
  const _GridResizeOverlay({
    super.key,
    required this.bounds,
    required this.scale,
    required this.origin,
    required this.getZoomScale,
    required this.onResize,
    required this.onGestureStart,
    required this.onGestureEnd,
  });

  final Rect bounds;
  final double scale;
  final Offset origin;
  final double Function() getZoomScale;
  final ValueChanged<Rect> onResize;
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;

  @override
  State<_GridResizeOverlay> createState() => _GridResizeOverlayState();
}

class _GridResizeOverlayState extends State<_GridResizeOverlay> {
  static const double _pad = 20;
  static const double _hit = 36;
  static const double _minSize = 60;
  static const Color _accent = Color(0xFF2563EB);

  Rect _dragBounds = Rect.zero;
  double _startAspect = 1;

  double get _effScale => widget.scale * widget.getZoomScale();

  void _startResize() {
    _dragBounds = widget.bounds;
    _startAspect = widget.bounds.height <= 0
        ? 1.0
        : widget.bounds.width / widget.bounds.height;
    widget.onGestureStart();
  }

  void _dragHandle(_GridHandle h, DragUpdateDetails details) {
    final dx = details.delta.dx / _effScale;
    final dy = details.delta.dy / _effScale;
    final b = _dragBounds;
    Rect next;
    switch (h) {
      case _GridHandle.topLeft:
        final w = (b.right - (b.left + dx)).clamp(_minSize, 10000.0);
        final ht = (w / _startAspect).clamp(_minSize, 10000.0);
        final rw = ht * _startAspect;
        next = Rect.fromLTRB(b.right - rw, b.bottom - ht, b.right, b.bottom);
      case _GridHandle.topRight:
        final w = ((b.right + dx) - b.left).clamp(_minSize, 10000.0);
        final ht = (w / _startAspect).clamp(_minSize, 10000.0);
        final rw = ht * _startAspect;
        next = Rect.fromLTRB(b.left, b.bottom - ht, b.left + rw, b.bottom);
      case _GridHandle.bottomLeft:
        final w = (b.right - (b.left + dx)).clamp(_minSize, 10000.0);
        final ht = (w / _startAspect).clamp(_minSize, 10000.0);
        final rw = ht * _startAspect;
        next = Rect.fromLTRB(b.right - rw, b.top, b.right, b.top + ht);
      case _GridHandle.bottomRight:
        final w = ((b.right + dx) - b.left).clamp(_minSize, 10000.0);
        final ht = (w / _startAspect).clamp(_minSize, 10000.0);
        final rw = ht * _startAspect;
        next = Rect.fromLTRB(b.left, b.top, b.left + rw, b.top + ht);
      case _GridHandle.top:
        final top = math.min(b.top + dy, b.bottom - _minSize);
        next = Rect.fromLTRB(b.left, top, b.right, b.bottom);
      case _GridHandle.bottom:
        final bottom = math.max(b.bottom + dy, b.top + _minSize);
        next = Rect.fromLTRB(b.left, b.top, b.right, bottom);
      case _GridHandle.left:
        final left = math.min(b.left + dx, b.right - _minSize);
        next = Rect.fromLTRB(left, b.top, b.right, b.bottom);
      case _GridHandle.right:
        final right = math.max(b.right + dx, b.left + _minSize);
        next = Rect.fromLTRB(b.left, b.top, right, b.bottom);
    }
    _dragBounds = next;
    widget.onResize(next);
  }

  Widget _handle(
    _GridHandle h,
    double left,
    double top, {
    bool pill = false,
    bool vertical = false,
  }) {
    final Widget visual = pill
        ? Container(
            width: vertical ? 7 : 22,
            height: vertical ? 22 : 7,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _accent, width: 1.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.16),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          )
        : Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: _accent, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          );

    return Positioned(
      left: left - _hit / 2,
      top: top - _hit / 2,
      width: _hit,
      height: _hit,
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(
          gestureSettings: const DeviceGestureSettings(touchSlop: 4),
        ),
        child: GestureDetector(
          key: ValueKey('grid-resize-${h.name}'),
          behavior: HitTestBehavior.opaque,
          dragStartBehavior: DragStartBehavior.down,
          onPanStart: (_) => _startResize(),
          onPanUpdate: (d) => _dragHandle(h, d),
          onPanEnd: (_) => widget.onGestureEnd(),
          child: Center(child: visual),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.bounds.width * widget.scale;
    final h = widget.bounds.height * widget.scale;
    final left = widget.origin.dx + widget.bounds.left * widget.scale - _pad;
    final top = widget.origin.dy + widget.bounds.top * widget.scale - _pad;
    return Positioned(
      left: left,
      top: top,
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
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: _accent, width: 2),
                ),
              ),
            ),
          ),
          _handle(_GridHandle.topLeft, _pad, _pad),
          _handle(_GridHandle.topRight, _pad + w, _pad),
          _handle(_GridHandle.bottomLeft, _pad, _pad + h),
          _handle(_GridHandle.bottomRight, _pad + w, _pad + h),
          _handle(_GridHandle.top, _pad + w / 2, _pad, pill: true),
          _handle(_GridHandle.bottom, _pad + w / 2, _pad + h, pill: true),
          _handle(
            _GridHandle.left,
            _pad,
            _pad + h / 2,
            pill: true,
            vertical: true,
          ),
          _handle(
            _GridHandle.right,
            _pad + w,
            _pad + h / 2,
            pill: true,
            vertical: true,
          ),
        ],
      ),
    );
  }
}
