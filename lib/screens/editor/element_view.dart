import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/frames.dart';
import '../../data/mockups.dart';
import '../../models/editor_element.dart';
import '../../widgets/chart_painter.dart';
import '../../widgets/element_image.dart';
import '../../widgets/element_style_helpers.dart';
import '../../widgets/grid_placeholder_painter.dart';
import '../../widgets/image_tools/bg_removal_overlay.dart';
import '../../widgets/shape_painter.dart';
import '../../widgets/snap_helper.dart';
import '../../widgets/table_painter.dart';
import '../../widgets/video_element_view.dart';

part 'element_view_handles.dart';

class ElementView extends StatefulWidget {
  const ElementView({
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
    required this.snapExclude,
    required this.onGuides,
    this.origin = Offset.zero,
    this.getZoomScale = _defaultZoomScale,
    this.onTransforming,
    this.onEditingChanged,
    this.removingBg = false,
    this.revealingBg = false,
    this.exporting = false,
    this.editToken = 0,
    this.videoPlaying = false,
    this.videoPlayheadMs = 0,
    this.videoPlayingListenable,
    this.videoPlayheadListenable,
    this.videoActivePredicate,
    this.onVideoMetadata,
  });

  static double _defaultZoomScale() => 1.0;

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

  /// This element's own rect, skipped while snapping to siblings.
  final Rect snapExclude;
  final ValueChanged<List<({bool vertical, double position})>> onGuides;

  /// Artboard top-left offset inside the full-stage Stack so elements can move
  /// freely outside the frame while keeping full hit-testing.
  final Offset origin;

  /// Reads the live InteractiveViewer zoom scale so drags and resizes track
  /// the pointer 1:1 at every zoom level.
  final double Function() getZoomScale;

  /// Fires true while dragging, resizing, or rotating (not while inline editing).
  final ValueChanged<bool>? onTransforming;

  /// Fires true when inline text editing begins and false when it ends.
  final ValueChanged<bool>? onEditingChanged;

  /// Shows the animated scanning overlay while background removal runs.
  final bool removingBg;

  /// Plays the one-shot reveal sweep right after the cut-out swaps in.
  final bool revealingBg;

  /// True inside the off-UI export boundary so empty slots omit prompts.
  final bool exporting;

  /// Incremented by the editor to trigger inline text editing from the bar.
  final int editToken;
  final bool videoPlaying;
  final int videoPlayheadMs;
  final ValueListenable<bool>? videoPlayingListenable;
  final ValueListenable<int>? videoPlayheadListenable;
  final bool Function(int playheadMs)? videoActivePredicate;
  final void Function(int durationMs, int width, int height)? onVideoMetadata;

  @override
  State<ElementView> createState() => ElementViewState();
}

class ElementViewState extends State<ElementView> {
  void _applyState(VoidCallback fn) => setState(fn);
  double _startAngle = 0;
  double _startRotation = 0;
  double _startWidth = 0;
  double _startHeight = 0;
  double _startFontSize = 0;
  double _lastScale = 1;
  double _lastRotation = 0;
  double _dragRawX = 0;
  double _dragRawY = 0;
  bool _rotationSnapped = false;
  bool _rotating = false;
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
  void didUpdateWidget(covariant ElementView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.editToken != oldWidget.editToken &&
        widget.editToken > 0 &&
        widget.element.type == ElementType.text &&
        !_editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_editing) _beginEdit();
      });
    }
  }

  @override
  void dispose() {
    if (_editing) {
      _editing = false;
      widget.onGestureEnd();
      final onEditingChanged = widget.onEditingChanged;
      if (onEditingChanged != null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => onEditingChanged(false),
        );
      }
    }
    _releaseEditorControllers(deferDispose: false);
    super.dispose();
  }

  /// Starts inline text editing from outside (e.g. the Edit bar button).
  void beginEdit() => _beginEdit();

  /// Canva-style inline editing: the text layer becomes a field in place,
  /// and every keystroke updates the element (one undo step per session).
  void _beginEdit() {
    final e = widget.element;
    widget.onSelect();
    widget.onGestureStart();
    final controller = TextEditingController(text: e.text);
    // Select all existing text on entry so users can type over it immediately
    // with the blue Canva-style highlight box.
    if (e.text.isNotEmpty) {
      controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: e.text.length,
      );
    }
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
    widget.onEditingChanged?.call(true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _focusNode == focus) focus.requestFocus();
    });
  }

  void _handleFocusChange() {
    final focus = _focusNode;
    if (_editing && focus?.hasFocus == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            _editing &&
            identical(_focusNode, focus) &&
            focus?.hasFocus == false) {
          _finishEdit();
        }
      });
    }
  }

  void _finishEdit() {
    if (!_editing) return;
    _editing = false;
    widget.onGestureEnd();
    widget.onEditingChanged?.call(false);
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
    widget.onTransforming?.call(true);
    _rotationSnapped = false;
    setState(() => _rotating = true);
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
    final e = widget.element;
    // Only auto-select on drag start when unselected so dragging inside a
    // whole-grid or multi-element selection never collapses it.
    if (!widget.selected) widget.onSelect();
    widget.onGestureStart();
    widget.onTransforming?.call(true);
    _lastScale = 1;
    _lastRotation = 0;
    _dragRawX = e.x;
    _dragRawY = e.y;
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
    final zoom = widget.getZoomScale();
    final effScale = widget.scale * (zoom <= 0 ? 1.0 : zoom);
    if (widget.cropping) {
      _sizing = false;
      if (details.pointerCount < 2) {
        final dx = details.focalPointDelta.dx / effScale;
        final dy = details.focalPointDelta.dy / effScale;
        final imageZoom = e.imageZoom.clamp(1.0, 4.0);
        if (imageZoom > 1.01) {
          e.imageOffsetX =
              (e.imageOffsetX - 2 * dx / (e.width * (imageZoom - 1))).clamp(
                -1.0,
                1.0,
              );
          e.imageOffsetY =
              (e.imageOffsetY - 2 * dy / (e.height * (imageZoom - 1))).clamp(
                -1.0,
                1.0,
              );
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
            details.focalPointDelta.dx / effScale,
            details.focalPointDelta.dy / effScale,
          ),
        );
        return;
      }
      // Individual photo slots stay locked to their grid cell.
      if (e.gridId != null) return;
      // Track the unsnapped pointer position so engaging a guide never glues
      // the element in place on subsequent small drag deltas.
      _dragRawX += details.focalPointDelta.dx / effScale;
      _dragRawY += details.focalPointDelta.dy / effScale;
      _snapFromRaw(e, _dragRawX, _dragRawY, effScale);
      widget.onChanged(e);
      return;
    }
    _sizing = true;
    if (widget.selectionCount > 1 || e.gridId != null) return;
    final ratio = _lastScale == 0 ? 1.0 : details.scale / _lastScale;
    _lastScale = details.scale;
    final center = Offset(e.x + e.width / 2, e.y + e.height / 2);
    final w = (e.width * ratio).clamp(20.0, 10000.0);
    final h = (e.height * ratio).clamp(20.0, 10000.0);
    e.width = w;
    e.height = h;
    e.x = center.dx - w / 2;
    e.y = center.dy - h / 2;
    _dragRawX = e.x;
    _dragRawY = e.y;
    e.rotation += details.rotation - _lastRotation;
    _lastRotation = details.rotation;
    if (e.type == ElementType.text) {
      e.fontSize = (e.fontSize * ratio).clamp(4.0, 400.0);
    }
    widget.onChanged(e);
  }

  void _scaleEnd(ScaleEndDetails details) {
    if (_sizing) setState(() => _sizing = false);
    widget.onTransforming?.call(false);
    widget.onGuides(const []);
    widget.onGestureEnd();
  }

  bool _snappedX = false;
  bool _snappedY = false;

  /// Soft-snaps from the unsnapped pointer anchor to canvas edges/centre and
  /// sibling elements, with a light haptic tick when engaging a snap guide.
  void _snapFromRaw(
    EditorElement e,
    double rawX,
    double rawY,
    double effScale,
  ) {
    final result = computeSnap(
      Rect.fromLTWH(rawX, rawY, e.width, e.height),
      targets: widget.snapTargets,
      exclude: widget.snapExclude,
      canvas: widget.designSize,
      threshold: 6 / effScale,
    );
    e.x = rawX + result.dx;
    e.y = rawY + result.dy;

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
    final showFrame = widget.selected && !e.locked;
    // Handles sit half outside the element, so the whole view is padded to
    // keep their hit boxes inside this Stack (a Stack only hit-tests its
    // own bounds, even with clipBehavior none).
    return Positioned(
      left: widget.origin.dx + left - _pad,
      top: widget.origin.dy + top - _pad,
      child: IgnorePointer(
        ignoring: passThrough,
        child: RepaintBoundary(
          key: ValueKey('element-boundary-${e.id}'),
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
                    child: () {
                      final gesture = GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        dragStartBehavior: DragStartBehavior.down,
                        onTap: () {
                          if (!_editing &&
                              widget.selected &&
                              widget.selectionCount == 1 &&
                              e.type == ElementType.text &&
                              !e.locked) {
                            _beginEdit();
                          } else {
                            widget.onSelect();
                          }
                        },
                        onLongPress: _editing ? null : widget.onLongPress,
                        onDoubleTap: _editing ||
                                (widget.selected &&
                                    widget.selectionCount == 1 &&
                                    e.type == ElementType.text &&
                                    !e.locked)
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
                        child: applyElementBlendMode(
                          e.opacity >= 0.999
                              ? (_editing
                                    ? _buildTextEditor(e, w, h)
                                    : _renderGated(e, w, h))
                              : Opacity(
                                  opacity: e.opacity,
                                  child: _editing
                                      ? _buildTextEditor(e, w, h)
                                      : _renderGated(e, w, h),
                                ),
                          e.blendMode,
                        ),
                      );
                      // Lower slop when mounted standalone; CanvasScreen already
                      // sets touchSlop: 4 once around the whole elements Stack.
                      if (MediaQuery.gestureSettingsOf(context).touchSlop == 4) {
                        return gesture;
                      }
                      return MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          gestureSettings: const DeviceGestureSettings(
                            touchSlop: 4,
                          ),
                        ),
                        child: gesture,
                      );
                    }(),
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
                              color: widget.cropping
                                  ? const Color(0xFF111214)
                                  : const Color(0xFF2563EB),
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if ((widget.removingBg || widget.revealingBg) &&
                        e.type == ElementType.image)
                      Positioned(
                        left: _pad,
                        top: _pad,
                        width: w,
                        height: h,
                        child: BgRemovalOverlay(revealing: widget.revealingBg),
                      ),
                    if (widget.cropping && e.type == ElementType.image)
                      ..._cropOverlay(e, w, h),
                    if (widget.showHandles && !widget.cropping && !_editing) ...[
                      _handle(Alignment.topLeft, s, 'topLeft', w, h),
                      _handle(Alignment.topRight, s, 'topRight', w, h),
                      _handle(Alignment.bottomLeft, s, 'bottomLeft', w, h),
                      _handle(Alignment.bottomRight, s, 'bottomRight', w, h),
                      if (w >= 52) ...[
                        _handle(Alignment.topCenter, s, 'topCenter', w, h),
                        _handle(Alignment.bottomCenter, s, 'bottomCenter', w, h),
                      ],
                      if (h >= 52) ...[
                        _handle(Alignment.centerLeft, s, 'centerLeft', w, h),
                        _handle(Alignment.centerRight, s, 'centerRight', w, h),
                      ],
                      _rotateHandle(w),
                    ],
                    if (_sizing) _sizeBadge(e),
                    if (_rotating) _rotationBadge(e),
                    if (widget.cropping) _cropBadge(e),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Highlights cropped-out margins with a dark veil and adds 4 draggable
  /// side handles so users can crop an image cleanly from any edge.
  List<Widget> _cropOverlay(EditorElement e, double w, double h) {
    final l = w * e.cropLeft.clamp(0.0, 0.45);
    final t = h * e.cropTop.clamp(0.0, 0.45);
    final r = w * e.cropRight.clamp(0.0, 0.45);
    final b = h * e.cropBottom.clamp(0.0, 0.45);
    const veil = Color(0x8C000000);
    const hit = 32.0;

    Widget edgeHandle({
      required String name,
      required double left,
      required double top,
      required bool horizontal,
      required void Function(DragUpdateDetails) onDrag,
    }) {
      return Positioned(
        left: left - hit / 2,
        top: top - hit / 2,
        width: hit,
        height: hit,
        child: GestureDetector(
          key: ValueKey('crop-handle-$name'),
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) => widget.onGestureStart(),
          onPanUpdate: onDrag,
          onPanEnd: (_) => widget.onGestureEnd(),
          child: Center(
            child: Container(
              width: horizontal ? 26 : 6,
              height: horizontal ? 6 : 26,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: const Color(0xFFD62828), width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 3,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return [
      if (t > 0.5)
        Positioned(
          left: _pad,
          top: _pad,
          width: w,
          height: t,
          child: const IgnorePointer(child: ColoredBox(color: veil)),
        ),
      if (b > 0.5)
        Positioned(
          left: _pad,
          top: _pad + h - b,
          width: w,
          height: b,
          child: const IgnorePointer(child: ColoredBox(color: veil)),
        ),
      if (l > 0.5)
        Positioned(
          left: _pad,
          top: _pad + t,
          width: l,
          height: h - t - b,
          child: const IgnorePointer(child: ColoredBox(color: veil)),
        ),
      if (r > 0.5)
        Positioned(
          left: _pad + w - r,
          top: _pad + t,
          width: r,
          height: h - t - b,
          child: const IgnorePointer(child: ColoredBox(color: veil)),
        ),
      Positioned(
        left: _pad + l,
        top: _pad + t,
        width: math.max(8, w - l - r),
        height: math.max(8, h - t - b),
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ),
      edgeHandle(
        name: 'top',
        left: _pad + l + (w - l - r) / 2,
        top: _pad + t,
        horizontal: true,
        onDrag: (d) {
          final next = (e.cropTop + d.delta.dy / math.max(1, h)).clamp(
            0.0,
            math.min(0.45, 0.9 - e.cropBottom),
          ).toDouble();
          e.cropTop = next;
          widget.onChanged(e);
        },
      ),
      edgeHandle(
        name: 'bottom',
        left: _pad + l + (w - l - r) / 2,
        top: _pad + h - b,
        horizontal: true,
        onDrag: (d) {
          final next = (e.cropBottom - d.delta.dy / math.max(1, h)).clamp(
            0.0,
            math.min(0.45, 0.9 - e.cropTop),
          ).toDouble();
          e.cropBottom = next;
          widget.onChanged(e);
        },
      ),
      edgeHandle(
        name: 'left',
        left: _pad + l,
        top: _pad + t + (h - t - b) / 2,
        horizontal: false,
        onDrag: (d) {
          final next = (e.cropLeft + d.delta.dx / math.max(1, w)).clamp(
            0.0,
            math.min(0.45, 0.9 - e.cropRight),
          ).toDouble();
          e.cropLeft = next;
          widget.onChanged(e);
        },
      ),
      edgeHandle(
        name: 'right',
        left: _pad + w - r,
        top: _pad + t + (h - t - b) / 2,
        horizontal: false,
        onDrag: (d) {
          final next = (e.cropRight - d.delta.dx / math.max(1, w)).clamp(
            0.0,
            math.min(0.45, 0.9 - e.cropLeft),
          ).toDouble();
          e.cropRight = next;
          widget.onChanged(e);
        },
      ),
    ];
  }

}
