import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import '../data/element_catalog.dart';
import '../data/frames.dart';
import '../data/mockups.dart';
import '../models/draft.dart';
import '../models/editor_element.dart';
import '../services/bg_removal_service.dart';
import '../services/canvas_exporter.dart';
import '../services/design_resizer.dart';
import '../services/draft_store.dart';
import '../services/svg_exporter.dart';
import '../services/brand_kit_store.dart';
import '../services/brand_style_applier.dart';
import '../services/font_store.dart';
import '../services/image_palette_service.dart';
import '../services/recent_elements_store.dart';
import '../services/trash_store.dart';
import '../services/version_store.dart';
import '../widgets/camera_roll_sheet.dart';
import '../widgets/canvas_popup.dart';
import '../widgets/chart_editor_sheet.dart';
import '../widgets/color_picker_sheet.dart';
import '../widgets/download_complete_sheet.dart';
import '../widgets/downloading_sheet.dart';
import '../widgets/elements_sheet.dart';
import '../widgets/glass_surface.dart';
import '../widgets/image_tools/image_adjust_sheet.dart';
import '../widgets/image_tools/image_colors_sheet.dart';
import '../widgets/image_tools/image_filters_sheet.dart';
import '../widgets/image_tools/image_flip_sheet.dart';
import '../widgets/image_tools/image_shadow_sheet.dart';
import '../widgets/image_tools/pixel_eraser_screen.dart';
import '../widgets/pages_overview_sheet.dart';
import '../widgets/resize_design_sheet.dart';
import '../widgets/shape_painter.dart';
import '../widgets/share_sheet.dart';
import '../widgets/table_painter.dart';
import '../widgets/template_preview.dart';
import 'editor/editor_bottom_bar.dart';
import 'editor/bar_action_icons.dart';
import 'editor/brand_sheet.dart';
import 'editor/canvas_controller.dart';
import 'editor/canvas_eyedropper.dart';
import 'editor/canvas_grid_helpers.dart';
import 'editor/canvas_overlay_painter.dart';
import 'editor/canvas_style_copy.dart';
import 'editor/canvas_widgets.dart';
import 'editor/color_swatch_strip.dart';
import 'editor/font_swatch_strip.dart';
import 'editor/inline_slider_panel.dart';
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
import 'editor/text_context_sheets.dart';
import 'editor/signature_sheet.dart';
import 'editor/text_sheet.dart';
import 'package:file_picker/file_picker.dart';
import '../widgets/video_element_view.dart';
import 'editor/tools_strip.dart';
import 'editor/video_timeline_panel.dart';
import 'editor/uploads_sheet.dart';
import 'editor/version_history_sheet.dart';

part 'editor/canvas_actions.dart';
part 'editor/canvas_export_options.dart';
part 'editor/canvas_pages.dart';
part 'editor/canvas_selection.dart';
part 'editor/canvas_tool_sheets.dart';
part 'editor/canvas_video.dart';

class CanvasScreen extends StatefulWidget {
  const CanvasScreen({super.key, required this.draft});

  final Draft draft;

  @override
  State<CanvasScreen> createState() => _CanvasScreenState();
}

class _SheetInsetEntry {
  _SheetInsetEntry(this.fraction);
  final double fraction;
}

class _StagePopupObserver extends NavigatorObserver {
  _StagePopupObserver(this.onChanged);

  final VoidCallback onChanged;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) onChanged();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    onChanged();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    onChanged();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    onChanged();
  }
}

class _CanvasScreenState extends State<CanvasScreen>
    with TickerProviderStateMixin {
  static const double _elementsInitialExtent = kCanvasPopupExtent;
  static const Duration _elementsSlideDuration = Duration(milliseconds: 260);
  static const double _sheetInsetCompact = kCanvasPopupExtent;
  static const double _sheetInsetMedium = kCanvasPopupExtent;
  static const double _sheetInsetTall = kCanvasPopupExtent;
  // Critically damped spring (zeta ≈ 1.0): fastest glide with zero overshoot,
  // matched to GlassModalSheet's feel (mass 1, stiffness 220, damping 30).
  static const SpringDescription _sheetSpring = SpringDescription(
    mass: 1.0,
    stiffness: 240.0,
    damping: 31.0,
  );
  static const Tolerance _sheetSpringTolerance = Tolerance(
    distance: 0.0005,
    velocity: 0.001,
  );

  void _applyState(VoidCallback fn) => setState(fn);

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
  final CanvasHistoryController _history = CanvasHistoryController();
  bool _gestureOpen = false;
  bool _gestureDirty = false;
  bool _elementTransforming = false;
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
  bool _viewingMode = false;
  bool _quickDownloading = false;
  bool _exportTransparent = false;
  bool _removingBg = false;
  bool _removingBgRevealing = false;
  String? _removingBgId;
  int _editTextToken = 0;
  String? _editTextId;
  bool _colorStripVisible = false;
  bool _strokeColorStripVisible = false;
  bool _fontStripVisible = false;
  bool _toolsStripVisible = false;
  bool _toolsShapesQuickOpen = false;
  bool _toolsLinesOpen = false;
  bool _toolsStickyOpen = false;
  bool _drawMode = false;
  DrawBrush _activeBrush = DrawBrush.marker;
  bool _drawMenuOpen = false;
  Color _drawColor = const Color(0xFFEF4444);
  double _drawWidth = 10.0;
  final List<CanvasDrawStroke> _drawStrokes = [];
  CanvasDrawStroke? _activeDrawStroke;
  final ValueNotifier<int> _drawTick = ValueNotifier<int>(0);
  int _drawVersion = 0;
  final ValueNotifier<bool> _videoPlaying = ValueNotifier<bool>(false);
  final ValueNotifier<int> _videoPlayheadMs = ValueNotifier<int>(0);
  bool _videoTimelineCollapsed = false;
  Ticker? _videoTicker;
  int _videoStartPlayheadMs = 0;
  final Map<String, List<String>> _videoThumbs = {};

  void _resetToolsFlags({bool visible = false}) {
    _toolsStripVisible = visible;
    _toolsShapesQuickOpen = false;
    _toolsLinesOpen = false;
    _toolsStickyOpen = false;
  }
  _InlineSliderPanel? _inlineSlider;
  EditorElement? _copiedStyle;
  DraggableScrollableController? _elementsSheetController;
  late final AnimationController _sheetInsetAnim;
  double _sheetInsetTo = 0;
  bool _elementsMounted = false;
  bool _elementsSheetSliding = false;
  String? _editingTextId;
  VoidCallback? _pendingAfterTextEdit;
  double _elementsSheetSlideFrom = _elementsInitialExtent;
  final List<_SheetInsetEntry> _sheetInsetStack = [];
  final ValueNotifier<double> _sheetInsetFraction = ValueNotifier<double>(0);
  final GlobalKey<NavigatorState> _popupNavKey = GlobalKey<NavigatorState>();
  final ValueNotifier<bool> _hasPopup = ValueNotifier<bool>(false);
  late final _StagePopupObserver _popupObserver;

  /// Sheet fraction below which the elements panel counts as dismissed;
  /// recomputed from the available canvas height on each build.
  double _elementsMinExtent = 0.4;

  @override
  void initState() {
    super.initState();
    _popupObserver = _StagePopupObserver(_syncHasPopup);
    CanvasPopupMetrics.attachNavigator(this, _popupNavKey);
    _sheetInsetAnim = AnimationController.unbounded(vsync: this)
      ..addListener(() {
        _sheetInsetFraction.value = _sheetInsetAnim.value
            .clamp(0.0, _elementsInitialExtent)
            .toDouble();
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          if (_elementsSheetSliding) {
            _elementsSheetSliding = false;
            if (_activeTool != EditorTool.elements &&
                _sheetInsetTo <= 0.001 &&
                _elementsMounted &&
                mounted) {
              setState(() => _elementsMounted = false);
            }
          }
        }
      });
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

  List<Color> get _documentColors => collectDocumentColors(
    background: _background,
    backgroundGradientEnd: _backgroundGradientEnd,
    elements: _elements,
  );

  Future<Color?> _sampleColorFromCanvas() =>
      sampleColorFromCanvas(context, _canvasKey);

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

  void _syncHasPopup() {
    void update() {
      if (!mounted) return;
      final open = _popupNavKey.currentState?.canPop() ?? false;
      if (_hasPopup.value != open) _hasPopup.value = open;
      if (!open &&
          _activeTool != null &&
          _activeTool != EditorTool.elements &&
          _activeTool != EditorTool.tools &&
          _sheetInsetStack.isEmpty) {
        setState(() => _activeTool = null);
      }
    }

    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => update());
    } else {
      update();
    }
  }

  @override
  void dispose() {
    CanvasPopupMetrics.unregister(this);
    // Safety net: persist a gesture that was interrupted by leaving.
    if (_gestureOpen && _gestureDirty) _save();
    _pageSwipeAnim.dispose();
    _zoom.dispose();
    _canvasTick.dispose();
    _drawTick.dispose();
    _videoTicker?.dispose();
    _videoPlaying.dispose();
    _videoPlayheadMs.dispose();
    _pageSwipeDx.dispose();
    _sheetInsetAnim.dispose();
    _sheetInsetFraction.dispose();
    _hasPopup.dispose();
    _elementsSheetController?.dispose();
    super.dispose();
  }

  void _animateSheetInset(double target, {Duration? duration}) {
    final clamped = target.clamp(0.0, _elementsInitialExtent).toDouble();
    final current = _sheetInsetFraction.value;
    _sheetInsetTo = clamped;
    if ((current - clamped).abs() < 0.001 && !_sheetInsetAnim.isAnimating) {
      _sheetInsetAnim.stop();
      _sheetInsetAnim.value = clamped;
      _sheetInsetFraction.value = clamped;
      if (_activeTool != EditorTool.elements &&
          clamped <= 0.001 &&
          _elementsMounted &&
          mounted) {
        _elementsSheetSliding = false;
        setState(() => _elementsMounted = false);
      }
      return;
    }
    if (duration != null) {
      _sheetInsetAnim.animateTo(
        clamped,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
      return;
    }
    final velocity = _sheetInsetAnim.isAnimating
        ? _sheetInsetAnim.velocity
        : 0.0;
    final sim = SpringSimulation(
      _sheetSpring,
      current,
      clamped,
      velocity,
      tolerance: _sheetSpringTolerance,
    );
    _sheetInsetAnim.animateWith(sim);
  }

  /// Keeps the full artboard fitted above modal editor sheets (Canva-style)
  /// and restores cleanly even when sheets overlap or replace each other.
  Future<T?> _withSheetCanvasInset<T>(
    double fraction,
    Future<T?> Function() show, {
    bool docked = false,
  }) async {
    if (_colorStripVisible ||
        _strokeColorStripVisible ||
        _fontStripVisible ||
        _inlineSlider != null) {
      setState(() {
        _colorStripVisible = false;
        _strokeColorStripVisible = false;
        _fontStripVisible = false;
        _inlineSlider = null;
      });
    }
    final entry = _SheetInsetEntry(fraction);
    _sheetInsetStack.add(entry);
    if (!docked) CanvasPopupMetrics.popAll();
    _animateSheetInset(fraction);
    try {
      return await show();
    } finally {
      _sheetInsetStack.remove(entry);
      if (mounted) {
        final fallback = _activeTool == EditorTool.elements
            ? _elementsInitialExtent
            : 0.0;
        _animateSheetInset(
          _sheetInsetStack.isNotEmpty
              ? _sheetInsetStack.last.fraction
              : fallback,
        );
      }
    }
  }

  void _openElementsPanel() {
    // Reuse the controller if the sheet is still sliding out mid-close; only
    // dispose once it is completely off-stage to avoid assertion errors.
    if (!_elementsMounted) {
      _elementsSheetController?.dispose();
      _elementsSheetController = DraggableScrollableController()
        ..addListener(_onElementsSheetExtent);
    }
    _elementsSheetSlideFrom = _elementsInitialExtent;
    _elementsSheetSliding = true;
    setState(() {
      _activeTool = EditorTool.elements;
      _elementsMounted = true;
    });
    _animateSheetInset(
      _elementsInitialExtent,
      duration: _elementsSlideDuration,
    );
  }

  /// Tap on empty canvas (Canva behavior): close the elements panel and
  /// deselect, which returns the tool row to the bottom bar.
  /// Clears selection (Done in the contextual bar) and closes the color strip.
  void _clearSelection() {
    CanvasPopupMetrics.popAll();
    setState(() {
      _selectedIds.clear();
      _wholeGridId = null;
      _cropId = null;
      _canvasSelected = false;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _fontStripVisible = false;
      _inlineSlider = null;
    });
    _canvasTick.value++;
  }

  void _setViewingMode(bool viewing) {
    if (_viewingMode == viewing) return;
    if (viewing) {
      CanvasPopupMetrics.popAll();
      _closeElementsPanel();
    }
    setState(() {
      _viewingMode = viewing;
      if (viewing) {
        _selectedIds.clear();
        _wholeGridId = null;
        _cropId = null;
        _editTextId = null;
        _canvasSelected = false;
        _colorStripVisible = false;
        _strokeColorStripVisible = false;
        _fontStripVisible = false;
        _inlineSlider = null;
        _activeTool = null;
      }
    });
    _canvasTick.value++;
  }

  /// Tap on empty space inside the artboard selects the whole canvas page
  /// (Canva-style), exposing page-level background and page actions.
  void _onArtboardTap() {
    if (_viewingMode || _drawMode) return;
    CanvasPopupMetrics.popAll();
    _closeElementsPanel();
    setState(() {
      _selectedIds.clear();
      _wholeGridId = null;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _fontStripVisible = false;
      _inlineSlider = null;
      if (_toolsStripVisible) {
        _resetToolsFlags();
        if (_activeTool == EditorTool.tools) _activeTool = null;
      }
      _canvasSelected = true;
    });
    _canvasTick.value++;
  }

  void _onCanvasBackgroundTap() {
    if (_drawMode) return;
    CanvasPopupMetrics.popAll();
    _closeElementsPanel();
    _colorStripVisible = false;
    _strokeColorStripVisible = false;
    _fontStripVisible = false;
    _inlineSlider = null;
    if (_selectedIds.isEmpty &&
        _cropId == null &&
        !_canvasSelected &&
        !_toolsStripVisible) {
      return;
    }
    setState(() {
      _selectedIds.clear();
      _wholeGridId = null;
      _cropId = null;
      _canvasSelected = false;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _fontStripVisible = false;
      _inlineSlider = null;
      if (_toolsStripVisible) {
        _resetToolsFlags();
        if (_activeTool == EditorTool.tools) _activeTool = null;
      }
    });
    _canvasTick.value++;
  }

  void _closeElementsPanel() {
    if (_activeTool != EditorTool.elements) return;
    // Keep the sheet mounted until the slide finishes; the status listener
    // unmounts it once the panel has fully moved off-stage.
    final currentSize = _elementsSheetController?.isAttached == true
        ? _elementsSheetController!.size
        : _sheetInsetFraction.value;
    _elementsSheetSlideFrom = currentSize
        .clamp(0.0, _elementsInitialExtent)
        .toDouble();
    _elementsSheetSliding = true;
    setState(() => _activeTool = null);
    _animateSheetInset(0, duration: _elementsSlideDuration);
  }

  /// Collapse the panel once the user drags it below the open threshold
  /// (Canva-style swipe-to-dismiss); drags released higher snap back open.
  void _onElementsSheetExtent() {
    final controller = _elementsSheetController;
    if (controller == null || !controller.isAttached || !mounted) return;
    final size = controller.size;
    if (size <= _elementsMinExtent + 0.02) {
      _closeElementsPanel();
      return;
    }
    // Track drags below the resting detent so the canvas smoothly expands back;
    // dragging upward toward full height slides over the scaled-down canvas.
    final clamped = size.clamp(0.0, _elementsInitialExtent).toDouble();
    if (_elementsSheetSliding && _sheetInsetAnim.isAnimating) {
      if (_sheetInsetTo > 0 && clamped < _sheetInsetTo - 0.02) {
        _elementsSheetSliding = false;
        _sheetInsetAnim.stop();
        _sheetInsetAnim.value = clamped;
        _sheetInsetFraction.value = clamped;
      }
      return;
    }
    if (_sheetInsetAnim.isAnimating) _sheetInsetAnim.stop();
    _sheetInsetAnim.value = clamped;
    _sheetInsetFraction.value = clamped;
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

  EditorSnapshot _snapshot() {
    _syncActivePage();
    return EditorSnapshot(
      _pages.map((p) => p.copy()).toList(),
      _pageIndex,
      width: _draft.width,
      height: _draft.height,
    );
  }

  void _pushHistory() => _history.push(_snapshot());

  Future<void> _saveQueue = Future<void>.value();
  int _saveInFlight = 0;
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
    final snapshotJson = snapshot.toJson();
    _saveInFlight++;
    _saveQueue = _saveQueue
        .then((_) => DraftStore.upsert(snapshot, encodedJson: snapshotJson))
        .then((_) => VersionStore.record(snapshot, encodedJson: snapshotJson))
        .then((_) {
          _saveFailed = false;
        })
        .catchError((Object _) {
          _reportSaveFailure();
        })
        .whenComplete(() {
          _saveInFlight--;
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
    final wasEmpty = _history.isEmpty;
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
      } else {
        _history.discardLast(); // no-op gesture: don't leave a dead undo step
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

  void _restore(EditorSnapshot snapshot) {
    setState(() {
      if (snapshot.width != null && snapshot.height != null) {
        _draft = _draft.copyWith(
          width: snapshot.width!,
          height: snapshot.height!,
        );
      }
      _pages = snapshot.pages.map((p) => p.copy()).toList();
      if (_pages.isEmpty) _pages = [CanvasPage()];
      _loadPageIntoActive(snapshot.pageIndex.clamp(0, _pages.length - 1));
    });
    _canvasTick.value++;
    _save();
  }

  void _undoAction() {
    final target = _history.undo(_snapshot());
    if (target != null) _restore(target);
  }

  void _redoAction() {
    final target = _history.redo(_snapshot());
    if (target != null) _restore(target);
  }

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  Future<void> _handleTool(EditorTool tool) async {
    if (tool == EditorTool.tools) {
      CanvasPopupMetrics.popAll();
      if (_activeTool == EditorTool.elements) {
        _closeElementsPanel();
      }
      final nextOpen = !_toolsStripVisible;
      if (!nextOpen && _drawMode) {
        unawaited(_finishDrawMode());
        return;
      }
      setState(() {
        _resetToolsFlags(visible: nextOpen);
        _colorStripVisible = false;
        _strokeColorStripVisible = false;
        _fontStripVisible = false;
        _inlineSlider = null;
        _activeTool = nextOpen ? EditorTool.tools : null;
      });
      return;
    }
    if (_drawMode) {
      await _finishDrawMode();
    }
    if (_toolsStripVisible) {
      setState(() => _resetToolsFlags());
    }
    if (tool == EditorTool.elements) {
      CanvasPopupMetrics.popAll();
      if (_activeTool == EditorTool.elements) {
        _closeElementsPanel();
      } else {
        _openElementsPanel();
      }
      return;
    }
    if (_activeTool == tool && CanvasPopupMetrics.hasActivePopup) {
      CanvasPopupMetrics.popAll();
      setState(() => _activeTool = null);
      return;
    }
    final opensDocked =
        tool == EditorTool.templates ||
        tool == EditorTool.text ||
        tool == EditorTool.brand ||
        tool == EditorTool.uploads ||
        tool == EditorTool.layers;
    if (!opensDocked) CanvasPopupMetrics.popAll();
    if (_activeTool == EditorTool.elements) {
      final opensModal =
          tool == EditorTool.templates ||
          tool == EditorTool.text ||
          tool == EditorTool.brand ||
          tool == EditorTool.uploads ||
          tool == EditorTool.layers ||
          tool == EditorTool.cameraRoll;
      if (opensModal) {
        _elementsMounted = false;
        _elementsSheetSliding = false;
      } else {
        _elementsSheetSlideFrom = _sheetInsetFraction.value
            .clamp(0.0, _elementsInitialExtent)
            .toDouble();
        _elementsSheetSliding = true;
        _animateSheetInset(0, duration: _elementsSlideDuration);
      }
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
        await _showTextSheet();
        break;
      case EditorTool.brand:
        await _showBrandSheet();
        break;
      case EditorTool.cameraRoll:
        final path = await _pickPhoto();
        if (path != null && mounted) _addImagePath(path);
        break;
      case EditorTool.uploads:
        await _showUploadsSheet();
        break;
      case EditorTool.tools:
        break;
      case EditorTool.layers:
        _showLayersSheet(docked: true);
        break;
    }
  }

  Future<void> _finishDrawMode({bool keepToolsOpen = false}) async {
    final strokes = List<CanvasDrawStroke>.from(_drawStrokes);
    setState(() {
      _drawMode = false;
      _drawMenuOpen = false;
      _activeDrawStroke = null;
      _drawStrokes.clear();
      _drawVersion++;
      if (!keepToolsOpen) {
        _toolsStripVisible = false;
        if (_activeTool == EditorTool.tools) _activeTool = null;
      }
    });
    _canvasTick.value++;
    if (strokes.isEmpty) return;
    final exported = await exportDrawStrokesToPng(
      strokes: strokes,
      designWidth: _draft.width.toDouble(),
      designHeight: _draft.height.toDouble(),
    );
    if (exported == null || !mounted) return;
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.image,
        x: exported.rect.left,
        y: exported.rect.top,
        width: exported.rect.width,
        height: exported.rect.height,
        imagePath: exported.path,
        imageRole: 'drawing',
        imageFit: 'contain',
      ),
    );
    unawaited(_loadUploads());
  }

  Future<void> _openSignatureTool() async {
    setState(() {
      _resetToolsFlags();
      _activeTool = null;
    });
    final path = await showCreateSignatureSheet(context);
    if (path == null || !mounted) return;
    _addImagePath(path, imageFit: 'contain', imageRole: 'signature');
    unawaited(_loadUploads());
  }

  Future<void> _openTableTool() async {
    setState(() {
      _resetToolsFlags();
      _activeTool = null;
    });
    final config = await showTableEditorSheet(context);
    if (config == null || !mounted) return;
    final cw = _draft.width * 0.72;
    final ch = (cw * (config.rows / config.cols) * 0.42).clamp(
      120.0,
      _draft.height * 0.68,
    );
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.table,
        x: (_draft.width - cw) / 2,
        y: (_draft.height - ch) / 2,
        width: cw,
        height: ch,
        color: const Color(0xFF111214),
        strokeColor: config.borderColor,
        strokeWidth: config.borderWidth,
        tableRows: config.rows,
        tableCols: config.cols,
        tableHeaderRow: config.headerRow,
        tableHeaderColor: config.headerColor,
        tableCellColor: config.cellColor,
        tableCells: config.cells,
      ),
    );
  }

  Future<void> _openTableEditor(EditorElement el) async {
    _pushHistory();
    var changed = false;
    await showTableEditorSheet(
      context,
      element: el,
      onChanged: () {
        changed = true;
        _canvasTick.value++;
        _applyState(() {});
      },
    );
    if (!changed) {
      _history.discardLast();
      return;
    }
    if (mounted) _save();
  }

  Widget _buildActiveInlineStrip() {
    if (_toolsStripVisible) {
      return KeyedSubtree(
        key: const ValueKey('canvas-tools-strip'),
        child: ToolsStrip(
          selectActive:
              !_drawMode &&
              !_toolsShapesQuickOpen &&
              !_toolsLinesOpen &&
              !_toolsStickyOpen,
          drawActive: _drawMode,
          shapesOpen: _toolsShapesQuickOpen,
          linesOpen: _toolsLinesOpen,
          stickyOpen: _toolsStickyOpen,
          activeBrush: _activeBrush,
          brushMenuOpen: _drawMenuOpen,
          drawColor: _drawColor,
          drawWidth: _drawWidth,
          canUndoDraw: _drawStrokes.isNotEmpty,
          onSelect: () {
            if (_drawMode) {
              unawaited(_finishDrawMode(keepToolsOpen: true));
            } else {
              setState(() {
                _toolsShapesQuickOpen = false;
                _toolsLinesOpen = false;
                _toolsStickyOpen = false;
              });
            }
          },
          onToggleDraw: () {
            if (_drawMode) {
              unawaited(_finishDrawMode(keepToolsOpen: true));
            } else {
              setState(() {
                _drawMode = true;
                _drawMenuOpen = false;
                _toolsShapesQuickOpen = false;
                _toolsLinesOpen = false;
                _toolsStickyOpen = false;
                _selectedIds.clear();
                _canvasSelected = false;
              });
              _canvasTick.value++;
            }
          },
          onBrushSelected: (brush) => setState(() {
            _activeBrush = brush;
            _drawWidth = brush.defaultWidth;
            if (!brush.isEraser) _drawColor = brush.defaultColor;
          }),
          onToggleBrushMenu: () =>
              setState(() => _drawMenuOpen = !_drawMenuOpen),
          onToggleShapes: () {
            if (_drawMode) unawaited(_finishDrawMode(keepToolsOpen: true));
            setState(() {
              _toolsShapesQuickOpen = !_toolsShapesQuickOpen;
              _toolsLinesOpen = false;
              _toolsStickyOpen = false;
            });
          },
          onToggleLines: () {
            if (_drawMode) unawaited(_finishDrawMode(keepToolsOpen: true));
            setState(() {
              _toolsLinesOpen = !_toolsLinesOpen;
              _toolsShapesQuickOpen = false;
              _toolsStickyOpen = false;
            });
          },
          onToggleSticky: () {
            if (_drawMode) unawaited(_finishDrawMode(keepToolsOpen: true));
            setState(() {
              _toolsStickyOpen = !_toolsStickyOpen;
              _toolsShapesQuickOpen = false;
              _toolsLinesOpen = false;
            });
          },
          onAddShape: (shape) {
            setState(() {
              _resetToolsFlags();
              _activeTool = null;
            });
            _addShape(shape);
          },
          onAddStickyNote: _addStickyNote,
          onAddText: () {
            setState(() {
              _resetToolsFlags();
              _activeTool = null;
            });
            _addText();
          },
          onOpenSignature: () => unawaited(_openSignatureTool()),
          onOpenTable: () => unawaited(_openTableTool()),
          onDrawColorChanged: (c) => setState(() => _drawColor = c),
          onDrawWidthChanged: (w) => setState(() => _drawWidth = w),
          onUndoDraw: () {
            if (_drawStrokes.isEmpty) return;
            setState(() {
              _drawStrokes.removeLast();
              _drawVersion++;
              _drawTick.value++;
            });
          },
          onClearDraw: () {
            setState(() {
              _drawStrokes.clear();
              _drawVersion++;
              _drawTick.value++;
            });
          },
          onFinishDraw: () => unawaited(_finishDrawMode()),
        ),
      );
    }
    if (_colorStripVisible && _selectedIds.isEmpty && _canvasSelected) {
      return KeyedSubtree(
        key: const ValueKey('bg-color-swatch-strip'),
        child: ColorSwatchStrip(
          current: _background,
          documentColors: _documentColors,
          suggestedColors: _canvasPhotoColors,
          onPick: (c) => _mutate(() {
            _background = c;
            _backgroundGradientEnd = null;
          }),
          onTransparent: () => _mutate(() {
            _background = _background.withValues(alpha: 0);
            _backgroundGradientEnd = null;
          }),
          onExpand: _pickBackgroundColor,
        ),
      );
    }
    if (_colorStripVisible && _selectedIds.length == 1 && _selected != null) {
      return KeyedSubtree(
        key: const ValueKey('color-swatch-strip'),
        child: ColorSwatchStrip(
          current: _selected!.color,
          documentColors: _documentColors,
          suggestedColors: _canvasPhotoColors,
          onPick: (c) => _mutate(() {
            _selected!.color = c;
            _selected!.gradientEndColor = null;
          }),
          onTransparent: () => _mutate(() {
            _selected!.color = _selected!.color.withValues(alpha: 0);
            _selected!.gradientEndColor = null;
          }),
          onExpand: () => _pickColor(_selected!),
        ),
      );
    }
    if (_strokeColorStripVisible &&
        _selectedIds.length == 1 &&
        _selected != null &&
        _selected!.type == ElementType.shape) {
      return KeyedSubtree(
        key: const ValueKey('stroke-color-swatch-strip'),
        child: ColorSwatchStrip(
          current: _selected!.strokeColor ?? const Color(0xFF111214),
          documentColors: _documentColors,
          suggestedColors: _canvasPhotoColors,
          onPick: (c) => _mutate(() => _applyStrokeColor(_selected!, c)),
          onTransparent: () => _mutate(() {
            _selected!.strokeStyle = StrokeStyle.none;
            _selected!.strokeWidth = 0;
          }),
          onExpand: () => _pickStrokeColor(_selected!),
        ),
      );
    }
    if (_fontStripVisible &&
        _selectedIds.length == 1 &&
        _selected != null &&
        _selected!.type == ElementType.text) {
      return KeyedSubtree(
        key: const ValueKey('font-swatch-strip'),
        child: FontSwatchStrip(
          currentFamily: _selected!.fontFamily,
          onPick: (fam) {
            if (fam != null && fam.isNotEmpty) {
              unawaited(recordRecentFont(fam));
            }
            _updateElement(_selected!, () => _selected!.fontFamily = fam);
          },
          onExpand: () => _pickFont(_selected!),
        ),
      );
    }
    if (_inlineSlider == _InlineSliderPanel.flip &&
        _selectedIds.length == 1 &&
        _selected != null) {
      return KeyedSubtree(
        key: const ValueKey('inline-flip-panel'),
        child: ImageFlipSheet(
          inline: true,
          element: _selected!,
          onToggle: (fn) => _mutate(fn),
        ),
      );
    }
    if (_inlineSlider == _InlineSliderPanel.nudge &&
        _selectedIds.length == 1 &&
        _selected != null) {
      return KeyedSubtree(
        key: const ValueKey('inline-nudge-panel'),
        child: NudgeSheet(
          inline: true,
          onStart: _startGesture,
          onStep: (dx, dy) {
            final el = _selected;
            if (el == null || el.locked) return;
            el.x += dx * NudgeSheet.step;
            el.y += dy * NudgeSheet.step;
            _updateElementLive(el);
          },
          onEnd: _endGesture,
        ),
      );
    }
    if (_inlineSlider != null) {
      return KeyedSubtree(
        key: ValueKey('inline-slider-panel-${_inlineSlider!.name}'),
        child: KeyedSubtree(
          key: const ValueKey('inline-slider-panel'),
          child: ListenableBuilder(
            listenable: _canvasTick,
            builder: (context, _) {
              final specs = _buildInlineSliderSpecs();
              if (specs == null) return const SizedBox.shrink();
              return InlineSliderPanel(sliders: specs);
            },
          ),
        ),
      );
    }
    return const SizedBox.shrink(key: ValueKey('inline-panel-empty'));
  }

  Widget _buildElementsPanel({ScrollController? scrollController}) {
    return ElementsSheet(
      closeOnSelect: false,
      scrollController: scrollController,
      onAddShape: _addShape,
      onAddGrid: _addGrid,
      onAddText: _addText,
      onAddEmoji: _addEmoji,
      onSelectMockup: _startMockup,
      onAddFrame: _addFrame,
      onAddGradient: _addGradient,
      onAddChart: _addChart,
      onAddPhotoPath: (path) {
        final sel = _selected;
        if (sel != null && sel.type == ElementType.image && !sel.locked) {
          _mutate(() => sel.imagePath = path);
        } else {
          _addImagePath(path);
        }
        _loadUploads();
      },
      onAddLogoPath: (path) =>
          _addImagePath(path, imageFit: 'contain', square: true),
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
          : DecorationImage(
              image: forExport
                  ? FileImage(File(image)) as ImageProvider
                  : ResizeImage.resizeIfNeeded(
                      _draft.width.clamp(256, 1440),
                      null,
                      FileImage(File(image)),
                    ),
              fit: BoxFit.cover,
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Built once per frame; each element view excludes itself while snapping.
    // During active gestures _cachedSnapTargets is used instead.
    final snapRects = _gestureOpen
        ? const <Rect>[]
        : [
            for (final e in _elements)
              if (e.visible) Rect.fromLTWH(e.x, e.y, e.width, e.height),
          ];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ValueListenableBuilder<bool>(
        valueListenable: _hasPopup,
        builder: (context, hasPopup, child) => PopScope(
          canPop: !hasPopup && _saveInFlight == 0,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            if (hasPopup) {
              _popupNavKey.currentState?.maybePop();
              return;
            }
            // Wait for any pending write so Library always loads the latest save.
            unawaited(
              _saveQueue.whenComplete(() {
                if (context.mounted) Navigator.of(context).pop();
              }),
            );
          },
          child: child!,
        ),
        child: Scaffold(
          backgroundColor: theme.brightness == Brightness.dark
              ? const Color(0xFF0D0E12)
              : const Color(0xFFECEEF2),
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
                    Color(0xFFB91C1C),
                    Color(0xFFD62828),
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
                            TablerIcons.chevronLeft,
                            color: Colors.white,
                            size: 22,
                          ),
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                        if (!_history.isEmpty && !_viewingMode) ...[
                          IconButton(
                            tooltip: 'Undo',
                            icon: Icon(
                              TablerIcons.arrowBackUp,
                              size: 22,
                              color: !_history.canUndo
                                  ? Colors.white.withValues(alpha: 0.45)
                                  : Colors.white,
                            ),
                            onPressed: !_history.canUndo ? null : _undoAction,
                          ),
                          IconButton(
                            tooltip: 'Redo',
                            icon: Icon(
                              TablerIcons.arrowForwardUp,
                              size: 22,
                              color: !_history.canRedo
                                  ? Colors.white.withValues(alpha: 0.45)
                                  : Colors.white,
                            ),
                            onPressed: !_history.canRedo ? null : _redoAction,
                          ),
                        ],
                        const Spacer(),
                        IconButton(
                          key: _moreButtonKey,
                          tooltip: 'View options',
                          icon: const Icon(
                            TablerIcons.dots,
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
                                  TablerIcons.download,
                                  color: Colors.white,
                                  size: 22,
                                ),
                          onPressed: _quickDownloading ? null : _quickDownload,
                        ),
                        IconButton(
                          tooltip: 'Export',
                          icon: const Icon(
                            TablerIcons.share,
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
              child: Builder(
                builder: (context) {
                  // Match Canva (IMG_0756): when inline-editing text directly
                  // on the canvas, lift the toolbar above the keyboard and
                  // shrink the stage so even bottom-edge text stays visible.
                  // Ignore keyboards owned by modal sheets or docked popups.
                  final isTopRoute = ModalRoute.of(context)?.isCurrent ?? true;
                  final keyboardInset = (isTopRoute &&
                          !_hasPopup.value &&
                          !_elementsMounted &&
                          !_viewingMode)
                      ? MediaQuery.viewInsetsOf(context).bottom
                      : 0.0;
                  final keyboardOpen = keyboardInset > 0;
                  return Padding(
                    padding: EdgeInsets.only(bottom: keyboardInset),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final maxWidth = constraints.maxWidth - 36;
                        final maxHeight = math.max(
                          100.0,
                          constraints.maxHeight - (keyboardOpen ? 88 : 160),
                        );
                        final aspect = _draft.width / _draft.height;
                        final closedCanvasWidth = math.min(
                          maxWidth,
                          maxHeight * aspect,
                        );
                        final canvasWidth = closedCanvasWidth;
                        final canvasHeight = canvasWidth / aspect;
                        final scale = canvasWidth / _draft.width;
                        return Column(
                          children: [
                            Expanded(
                              child: ClipRect(
                                child: LayoutBuilder(
                                  builder: (context, outer) {
                                    if (!keyboardOpen &&
                                        ((_selectedIds.isEmpty &&
                                                !_canvasSelected &&
                                                _wholeGridId == null) ||
                                            !CanvasPopupMetrics.hasHeightFor(
                                              this,
                                            ))) {
                                      CanvasPopupMetrics.register(
                                        this,
                                        outer.maxHeight *
                                            _elementsInitialExtent,
                                        bottomBarHeight: math.max(
                                          0.0,
                                          constraints.maxHeight -
                                              outer.maxHeight,
                                        ),
                                      );
                                    }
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
                                  Positioned.fill(
                                    child: ValueListenableBuilder<double>(
                                      valueListenable: _sheetInsetFraction,
                                      builder: (context, insetFraction, child) {
                                        // GPU-composited transform: the canvas
                                        // subtree never rebuilds, relayouts, or
                                        // remounts during sheet transitions.
                                        final Matrix4 matrix;
                                        if (insetFraction <= 0.0005) {
                                          matrix = Matrix4.identity();
                                        } else {
                                          final visibleHeight =
                                              outer.maxHeight *
                                              (1 - insetFraction);
                                          final fitMaxHeight = math.max(
                                            40.0,
                                            visibleHeight - 28,
                                          );
                                          final fitCanvasWidth = math.min(
                                            maxWidth,
                                            fitMaxHeight * aspect,
                                          );
                                          final scaleFactor =
                                              (fitCanvasWidth /
                                                      closedCanvasWidth)
                                                  .clamp(0.05, 1.0);
                                          final dy =
                                              (visibleHeight -
                                                  outer.maxHeight) /
                                              2;
                                          final cx = outer.maxWidth / 2;
                                          final cy = outer.maxHeight / 2;
                                          matrix = Matrix4.identity()
                                            ..translateByDouble(
                                              cx,
                                              cy + dy,
                                              0,
                                              1,
                                            )
                                            ..scaleByDouble(
                                              scaleFactor,
                                              scaleFactor,
                                              1,
                                              1,
                                            )
                                            ..translateByDouble(-cx, -cy, 0, 1);
                                        }
                                        return Transform(
                                          transform: matrix,
                                          child: child,
                                        );
                                      },
                                      child: RepaintBoundary(
                                        child: Stack(
                                          children: [
                                            InteractiveViewer(
                                    transformationController: _zoom,
                                    minScale: 0.6,
                                    maxScale: 4,
                                    panEnabled: _isZoomedIn && !_drawMode,
                                    scaleEnabled: !_drawMode,
                                    onInteractionUpdate: (details) {
                                      if (!_drawMode &&
                                          !_pagesOverviewOpen &&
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
                                                        ? PagePeekCard(
                                                            page: nextPage,
                                                            width: _draft.width
                                                                .toDouble(),
                                                            height: _draft
                                                                .height
                                                                .toDouble(),
                                                          )
                                                        : NewPagePeekCard(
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
                                                    child: PagePeekCard(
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
                                            final rawElements = _elements;
                                            var needsSort = false;
                                            for (
                                              var i = 1;
                                              i < rawElements.length;
                                              i++
                                            ) {
                                              if (rawElements[i].zIndex <
                                                  rawElements[i - 1].zIndex) {
                                                needsSort = true;
                                                break;
                                              }
                                            }
                                            final sortedElements = needsSort
                                                ? ([...rawElements]..sort(
                                                    (a, b) => a.zIndex
                                                        .compareTo(b.zIndex),
                                                  ))
                                                : rawElements;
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
                                                        (_isZoomedIn ||
                                                            _drawMode)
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
                                                        (_isZoomedIn ||
                                                            _drawMode)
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
                                                        (_isZoomedIn ||
                                                            _drawMode)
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
                                                                          0.08,
                                                                    ),
                                                                blurRadius: 24,
                                                                offset:
                                                                    const Offset(
                                                                      0,
                                                                      8,
                                                                    ),
                                                              ),
                                                              BoxShadow(
                                                                color: Colors
                                                                    .black
                                                                    .withValues(
                                                                      alpha:
                                                                          0.06,
                                                                    ),
                                                                blurRadius: 4,
                                                                offset:
                                                                    const Offset(
                                                                      0,
                                                                      1,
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
                                                            width: 1.8,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                // Live elements live in the full-stage Stack so they
                                                // can move freely outside the frame and stay grabbable.
                                                // Set touchSlop once here so drags feel immediate without
                                                // wrapping a MediaQuery inside every ElementView.
                                                Positioned.fill(
                                                  child: MediaQuery(
                                                    data: MediaQuery.of(context)
                                                        .copyWith(
                                                          gestureSettings:
                                                              const DeviceGestureSettings(
                                                                touchSlop: 4,
                                                              ),
                                                        ),
                                                    child: IgnorePointer(
                                                      ignoring: _viewingMode,
                                                      child: Stack(
                                                      clipBehavior: Clip.none,
                                                      children: [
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
                                                      onTransforming: (active) {
                                                        if (_elementTransforming ==
                                                            active) {
                                                          return;
                                                        }
                                                        _elementTransforming =
                                                            active;
                                                        _canvasTick.value++;
                                                      },
                                                      onEditingChanged: (active) {
                                                        final next = active
                                                            ? e.id
                                                            : (_editingTextId ==
                                                                      e.id
                                                                  ? null
                                                                  : _editingTextId);
                                                        final pending = !active
                                                            ? _pendingAfterTextEdit
                                                            : null;
                                                        if (!active) {
                                                          _pendingAfterTextEdit =
                                                              null;
                                                        }
                                                        if (_editingTextId ==
                                                                next &&
                                                            pending == null) {
                                                          return;
                                                        }
                                                        if (!mounted) return;
                                                        setState(() {
                                                          _editingTextId = next;
                                                          if (pending != null) {
                                                            _selectedIds
                                                              ..clear()
                                                              ..add(e.id);
                                                          }
                                                        });
                                                        pending?.call();
                                                      },
                                                      selected: !_viewingMode &&
                                                          _selectedIds
                                                              .contains(e.id),
                                                      showHandles:
                                                          !_viewingMode &&
                                                          _selectedIds.length ==
                                                              1 &&
                                                          _cropId == null &&
                                                          e.gridId == null,
                                                      cropping: _cropId == e.id,
                                                      removingBg:
                                                          _removingBg &&
                                                          _removingBgId == e.id,
                                                      revealingBg:
                                                          _removingBgRevealing &&
                                                          _removingBgId == e.id,
                                                      editToken:
                                                          _editTextId == e.id
                                                          ? _editTextToken
                                                          : 0,
                                                      videoPlayingListenable:
                                                          _videoPlaying,
                                                      videoPlayheadListenable:
                                                          _videoPlayheadMs,
                                                      videoActivePredicate:
                                                          e.isTimelineClip
                                                          ? (ms) =>
                                                                VideoTimelineMath.isClipActiveAt(
                                                                  e,
                                                                  ms,
                                                                  _videoClips,
                                                                )
                                                          : null,
                                                      onVideoMetadata:
                                                          e.type ==
                                                              ElementType.video
                                                          ? (d, w, h) =>
                                                              _syncVideoMetadata(
                                                                e,
                                                                d,
                                                                w,
                                                                h,
                                                              )
                                                          : null,
                                                      selectionCount:
                                                          _selectedIds.length,
                                                      canvasSize: Size(
                                                        canvasWidth,
                                                        canvasHeight,
                                                      ),
                                                      onSelect: () {
                                                        _selectElement(e);
                                                        if (!e.locked &&
                                                            e.mockupAsset !=
                                                                null &&
                                                            (e.imagePath ==
                                                                    null ||
                                                                e.imagePath!
                                                                    .isEmpty)) {
                                                          unawaited(
                                                            _replaceImage(e),
                                                          );
                                                        }
                                                      },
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
                                              ],
                                                    ),
                                                    ),
                                                  ),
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
                                                    return GridResizeOverlay(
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
                                                      child: IgnorePointer(
                                                        child: ColoredBox(
                                                          color:
                                                              theme.brightness ==
                                                                  Brightness.dark
                                                              ? const Color(
                                                                  0x990D0E12,
                                                                )
                                                              : const Color(
                                                                  0x6BECEEF2,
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
                                                      child: IgnorePointer(
                                                        child: ColoredBox(
                                                          color:
                                                              theme.brightness ==
                                                                  Brightness.dark
                                                              ? const Color(
                                                                  0x990D0E12,
                                                                )
                                                              : const Color(
                                                                  0x6BECEEF2,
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
                                                      child: IgnorePointer(
                                                        child: ColoredBox(
                                                          color:
                                                              theme.brightness ==
                                                                  Brightness.dark
                                                              ? const Color(
                                                                  0x990D0E12,
                                                                )
                                                              : const Color(
                                                                  0x6BECEEF2,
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
                                                      child: IgnorePointer(
                                                        child: ColoredBox(
                                                          color:
                                                              theme.brightness ==
                                                                  Brightness.dark
                                                              ? const Color(
                                                                  0x990D0E12,
                                                                )
                                                              : const Color(
                                                                  0x6BECEEF2,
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
                                                      child: CustomPaint(
                                                        size: Size(
                                                          guide.vertical
                                                              ? 1.5
                                                              : canvasWidth,
                                                          guide.vertical
                                                              ? canvasHeight
                                                              : 1.5,
                                                        ),
                                                        painter:
                                                            _DashedGuidePainter(
                                                              vertical: guide
                                                                  .vertical,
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
                                                                      exporting:
                                                                          true,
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
                                                if (_drawMode)
                                                  Positioned(
                                                    left: canvasLeft,
                                                    top: canvasTop,
                                                    width: canvasWidth,
                                                    height: canvasHeight,
                                                    child: CanvasDrawOverlay(
                                                      strokes: _drawStrokes,
                                                      version: _drawVersion,
                                                      repaintListenable:
                                                          _drawTick,
                                                      color: _drawColor,
                                                      widthRatio:
                                                          _drawWidth /
                                                          math.max(
                                                            1.0,
                                                            math.min(
                                                              canvasWidth,
                                                              canvasHeight,
                                                            ),
                                                          ),
                                                      onStrokeStart: (pt) {
                                                        final wasEmpty =
                                                            _drawStrokes
                                                                .isEmpty;
                                                        final ratio =
                                                            _drawWidth /
                                                            math.max(
                                                              1.0,
                                                              math.min(
                                                                canvasWidth,
                                                                canvasHeight,
                                                              ),
                                                            );
                                                        _activeDrawStroke =
                                                            CanvasDrawStroke(
                                                              color: _drawColor,
                                                              widthRatio: ratio,
                                                              opacity: _activeBrush
                                                                  .opacity,
                                                              isEraser:
                                                                  _activeBrush
                                                                      .isEraser,
                                                              cap: _activeBrush
                                                                  .strokeCap,
                                                              first: pt,
                                                            );
                                                        _drawStrokes.add(
                                                          _activeDrawStroke!,
                                                        );
                                                        _drawVersion++;
                                                        _drawTick.value++;
                                                        if (wasEmpty) {
                                                          setState(() {});
                                                        }
                                                      },
                                                      onStrokeUpdate: (pt) {
                                                        _activeDrawStroke
                                                            ?.points
                                                            .add(pt);
                                                        _drawVersion++;
                                                        _drawTick.value++;
                                                      },
                                                      onStrokeEnd: () =>
                                                          _activeDrawStroke =
                                                              null,
                                                      onStrokeCancel: () =>
                                                          _activeDrawStroke =
                                                              null,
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
                                  ListenableBuilder(
                                    key: const ValueKey('selection-pill-slot'),
                                    listenable: Listenable.merge([
                                      _canvasTick,
                                      _sheetInsetFraction,
                                    ]),
                                    builder: (context, _) {
                                      final pillRect = _selectionPillRect(
                                        scale,
                                        canvasWidth,
                                      );
                                      // Hidden while transforming or while the
                                      // canvas is scaled for a sheet, so it
                                      // never chases the finger or floats out
                                      // of alignment.
                                      if (pillRect == null ||
                                          _elementTransforming ||
                                          _editingTextId != null ||
                                          _sheetInsetFraction.value > 0.0005) {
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
                                        child: TweenAnimationBuilder<double>(
                                          key: ValueKey(
                                            'selection-pill-${_selectedIds.join(',')}',
                                          ),
                                          tween: Tween(begin: 0.0, end: 1.0),
                                          duration: const Duration(
                                            milliseconds: 180,
                                          ),
                                          curve: Curves.easeOutCubic,
                                          builder: (context, t, child) =>
                                              Opacity(
                                                opacity: t,
                                                child: Transform.scale(
                                                  scale: 0.92 + 0.08 * t,
                                                  child: child,
                                                ),
                                              ),
                                          child: RepaintBoundary(
                                            child: ElementActionPill(
                                              onDuplicate: _duplicateSelected,
                                              onDelete: _deleteSelected,
                                              onMore: _showSelectionMoreSheet,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  // Canva-style page dots + count floating below the
                                  // canvas behind open panels (no layout height cost).
                                  if (_editingTextId == null)
                                    Positioned(
                                      key: const ValueKey('page-indicator-slot'),
                                      left: 0,
                                      right: 0,
                                      bottom: 4,
                                      child: PageIndicatorBar(
                                        pageCount: _pages.length,
                                        currentIndex: _pageIndex,
                                        onTap: _openPagesOverview,
                                      ),
                                    ),
                                  // Floating contextual inline panels (color,
                                  // stroke color, font, nudge, 1–2 sliders):
                                  // share one SmoothTabView so switching tabs
                                  // cross-fades and resizes with no gap.
                                  Positioned(
                                    left: 0,
                                    right: 0,
                                    bottom: 0,
                                    child: SmoothTabView(
                                      alignment: Alignment.bottomCenter,
                                      duration: const Duration(
                                        milliseconds: 160,
                                      ),
                                      child: _buildActiveInlineStrip(),
                                    ),
                                  ),
                                  if (_elementsMounted)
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
                                          final sheet = DraggableScrollableSheet(
                                            controller:
                                                _elementsSheetController,
                                            initialChildSize:
                                                _elementsInitialExtent,
                                            minChildSize: _elementsMinExtent,
                                            maxChildSize: 1,
                                            snap: true,
                                            snapSizes: const [
                                              _elementsInitialExtent,
                                            ],
                                            builder: (context, scrollController) => Container(
                                              decoration: BoxDecoration(
                                                color: theme
                                                    .colorScheme
                                                    .surfaceContainer,
                                                borderRadius:
                                                    const BorderRadius.vertical(
                                                      top: Radius.circular(
                                                        kAppSheetTopRadius,
                                                      ),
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
                                                          _elementsInitialExtent,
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
                                                          controller.animateTo(
                                                            nearest,
                                                            duration:
                                                                const Duration(
                                                                  milliseconds:
                                                                      220,
                                                                ),
                                                            curve: Curves
                                                                .easeOutCubic,
                                                          );
                                                        }
                                                      }
                                                    },
                                                    child: SizedBox(
                                                      key: const Key(
                                                        'elements_drag_handle',
                                                      ),
                                                      height:
                                                          kCanvasPopupHandleHeight,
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
                                          return ValueListenableBuilder<double>(
                                            valueListenable:
                                                _sheetInsetFraction,
                                            builder: (context, inset, child) {
                                              double offsetY = 0;
                                              if (_elementsSheetSliding) {
                                                offsetY =
                                                    (_elementsSheetSlideFrom -
                                                            inset)
                                                        .clamp(0.0, 1.0) *
                                                    slot.maxHeight;
                                              }
                                              return Transform.translate(
                                                offset: Offset(0, offsetY),
                                                child: child,
                                              );
                                            },
                                            child: RepaintBoundary(
                                              child: sheet,
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  Positioned.fill(
                                    key: const ValueKey('canvas-popup-host'),
                                    child: ValueListenableBuilder<bool>(
                                      valueListenable: _hasPopup,
                                      builder: (context, hasPopup, child) =>
                                          IgnorePointer(
                                            ignoring: !hasPopup,
                                            child: child,
                                          ),
                                      child: Navigator(
                                        key: _popupNavKey,
                                        observers: [_popupObserver],
                                        onGenerateRoute: (_) =>
                                            PageRouteBuilder<void>(
                                              opaque: false,
                                              transitionDuration: Duration.zero,
                                              reverseTransitionDuration:
                                                  Duration.zero,
                                              pageBuilder: (_, _, _) =>
                                                  const SizedBox.shrink(),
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
                      if (!_viewingMode &&
                          !_elementsMounted &&
                          _elements.any((e) => e.isTimelineClip))
                        ValueListenableBuilder<bool>(
                          valueListenable: _hasPopup,
                          builder: (context, hasPopup, _) => hasPopup
                              ? const SizedBox.shrink()
                              : _buildVideoTimelinePanel(),
                        ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 170),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, 0.14),
                              end: Offset.zero,
                            ).animate(animation),
                            child: RepaintBoundary(child: child),
                          ),
                        ),
                        child: _viewingMode
                            ? SafeArea(
                                key: const ValueKey('viewing-pill'),
                                top: false,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 18, top: 8),
                                  child: Center(
                                    child: Material(
                                      color: theme.colorScheme.surfaceContainer,
                                      elevation: 4,
                                      shadowColor: Colors.black.withValues(
                                        alpha: 0.2,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              TablerIcons.eye,
                                              size: 17,
                                              color:
                                                  theme.colorScheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Viewing',
                                              style: TextStyle(
                                                fontFamily: 'Poppins',
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            SizedBox(
                                              width: 1,
                                              height: 16,
                                              child: ColoredBox(
                                                color:
                                                    theme.colorScheme.outlineVariant,
                                              ),
                                            ),
                                            const SizedBox(width: 10),
                                            GestureDetector(
                                              onTap: () => _setViewingMode(false),
                                              behavior: HitTestBehavior.opaque,
                                              child: Text(
                                                'Edit',
                                                style: TextStyle(
                                                  fontFamily: 'Poppins',
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: theme.colorScheme.onSurface,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            : _editingTextId != null
                            ? () {
                                final el = _elements
                                    .where((item) => item.id == _editingTextId)
                                    .firstOrNull;
                                if (el == null) {
                                  return const SizedBox.shrink(
                                    key: ValueKey('editing-hidden-bar'),
                                  );
                                }
                                void toggle(VoidCallback apply) {
                                  apply();
                                  _canvasTick.value++;
                                  _save();
                                  setState(() {});
                                }

                                void openSheet(VoidCallback open) {
                                  _pendingAfterTextEdit = open;
                                  FocusManager.instance.primaryFocus?.unfocus();
                                }

                                return MediaQuery.removePadding(
                                  key: const ValueKey('inline-text-edit-bar'),
                                  context: context,
                                  removeBottom: true,
                                  child: InlineTextEditBar(
                                    fontSize: el.fontSize,
                                    bold: el.bold,
                                    italic: el.italic,
                                    underline: el.textUnderline,
                                    strikethrough: el.textStrikethrough,
                                    onColor: () => openSheet(_openColorStrip),
                                    onFont: () => openSheet(
                                      () => _openQuickFontStrip(el),
                                    ),
                                    onFontSize: () => openSheet(
                                      () => _openFontSizeSheet(el),
                                    ),
                                    onToggleBold: () =>
                                        toggle(() => el.bold = !el.bold),
                                    onToggleItalic: () =>
                                        toggle(() => el.italic = !el.italic),
                                    onToggleUnderline: () => toggle(
                                      () => el.textUnderline = !el.textUnderline,
                                    ),
                                    onToggleStrikethrough: () => toggle(
                                      () => el.textStrikethrough =
                                          !el.textStrikethrough,
                                    ),
                                    onDone: () => FocusManager
                                        .instance
                                        .primaryFocus
                                        ?.unfocus(),
                                  ),
                                );
                              }()
                            : MediaQuery.removePadding(
                                context: context,
                                removeBottom: keyboardOpen,
                                child: Builder(
                                  key: ValueKey(
                                    (_selectedIds.isEmpty && !_canvasSelected)
                                        ? 'editor-main-bar'
                                        : 'editor-selection-bar',
                                  ),
                                  builder: (_) => EditorBottomBar(
                                    activeTool:
                                        _selectedIds.isEmpty && !_canvasSelected
                                        ? _activeTool
                                        : null,
                                    actions: _selectionBarItems(),
                                    onTool: (tool) => _handleTool(tool),
                                  ),
                                ),
                              ),
                      ),
                    ],
                  );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _DashedGuidePainter extends CustomPainter {
  const _DashedGuidePainter({required this.vertical});

  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE11D48)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    const dash = 5.0;
    const gap = 3.5;
    final length = vertical ? size.height : size.width;
    var t = 0.0;
    while (t < length) {
      final end = math.min(t + dash, length);
      if (vertical) {
        canvas.drawLine(
          Offset(size.width / 2, t),
          Offset(size.width / 2, end),
          paint,
        );
      } else {
        canvas.drawLine(
          Offset(t, size.height / 2),
          Offset(end, size.height / 2),
          paint,
        );
      }
      t = end + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedGuidePainter oldDelegate) =>
      oldDelegate.vertical != vertical;
}

