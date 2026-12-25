import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/editor_element.dart';
import '../../icons/phosphor_icons.dart';
import '../../widgets/element_image.dart';
import '../../widgets/element_style_helpers.dart';
import '../../widgets/grid_placeholder_painter.dart';
import '../../widgets/image_tools/bg_removal_overlay.dart';
import '../../widgets/shape_painter.dart';
import '../../widgets/snap_helper.dart';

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
    this.removingBg = false,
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

  /// Shows the animated scanning overlay while background removal runs.
  final bool removingBg;

  @override
  State<ElementView> createState() => ElementViewState();
}

class ElementViewState extends State<ElementView> {
  double _startAngle = 0;
  double _startRotation = 0;
  double _startWidth = 0;
  double _startHeight = 0;
  double _lastScale = 1;
  double _lastRotation = 0;
  double _dragRawX = 0;
  double _dragRawY = 0;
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
    final e = widget.element;
    // Only auto-select on drag start when unselected so dragging inside a
    // whole-grid or multi-element selection never collapses it.
    if (!widget.selected) widget.onSelect();
    widget.onGestureStart();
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
    final showFrame = !_editing && widget.selected && !e.locked;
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
                    child: MediaQuery(
                      // Lower slop on elements so drags feel immediate and win
                      // the gesture arena over the outer InteractiveViewer
                      // (default ScaleGestureRecognizer pan slop is 36px).
                      data: MediaQuery.of(context).copyWith(
                        gestureSettings: const DeviceGestureSettings(
                          touchSlop: 4,
                        ),
                      ),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        dragStartBehavior: DragStartBehavior.down,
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
                        child: e.opacity >= 0.999
                            ? (_editing
                                  ? _buildTextEditor(e, w, h)
                                  : _render(e, w, h))
                            : Opacity(
                                opacity: e.opacity,
                                child: _editing
                                    ? _buildTextEditor(e, w, h)
                                    : _render(e, w, h),
                              ),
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
                              color: widget.cropping
                                  ? Colors.green
                                  : Colors.blue,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (widget.removingBg && e.type == ElementType.image)
                      Positioned(
                        left: _pad,
                        top: _pad,
                        width: w,
                        height: h,
                        child: const BgRemovalOverlay(),
                      ),
                    if (widget.cropping && e.type == ElementType.image)
                      ..._cropOverlay(e, w, h),
                    if (widget.showHandles && !widget.cropping) ...[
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
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (_) {
          _startWidth = widget.element.width;
          _startHeight = widget.element.height;
          widget.onGestureStart();
          setState(() => _sizing = true);
        },
        onPanUpdate: (d) {
          final e = widget.element;
          if (e.locked) return;
          final zoom = widget.getZoomScale();
          final effScale = s * (zoom <= 0 ? 1.0 : zoom);
          final dx = d.delta.dx / effScale;
          final dy = d.delta.dy / effScale;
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
        dragStartBehavior: DragStartBehavior.down,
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
            ? (e.gridId != null
                  ? SizedBox(
                      width: w,
                      height: h,
                      child: const CustomPaint(
                        painter: CanvaPlaceholderPainter(),
                      ),
                    )
                  : Container(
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
                            size: (math.min(w, h) * (isCircle ? 0.28 : 0.14))
                                .clamp(16.0, 44.0),
                            color: const Color(0xFF171513)
                                .withValues(alpha: .55),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            e.text.isEmpty ? 'Add photo' : e.text,
                            style: TextStyle(
                              fontSize:
                                  (math.min(w, h) * (isCircle ? 0.1 : 0.042))
                                      .clamp(9.0, 14.0),
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF171513)
                                  .withValues(alpha: .65),
                            ),
                          ),
                        ],
                      ),
                    ))
            : _imageContent(e, w, h);
        final clipped = applyElementImageEffects(
          SizedBox(width: w, height: h, child: content),
          e,
          widget.scale,
          isCircle: isCircle,
          applyCrop: !widget.cropping,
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
