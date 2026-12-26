import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Resting height fraction of the editor stage used by the Elements popup.
/// Every popup opened inside the canvas matches this exact size.
const double kCanvasPopupExtent = 0.48;

/// Drag handle height matching the Elements panel (`elements_drag_handle`).
const double kCanvasPopupHandleHeight = 18;

/// Top corner radius matching the Elements panel.
const double kCanvasPopupTopRadius = 18;

/// Tracks the live pixel height of the Elements panel inside `CanvasScreen`
/// so every modal popup opened from the canvas matches its exact size.
class CanvasPopupMetrics {
  CanvasPopupMetrics._();

  static Object? _owner;
  static double? _height;

  /// Whether [owner] has already recorded an Elements panel height.
  static bool hasHeightFor(Object owner) =>
      identical(_owner, owner) && _height != null;

  /// Records the current Elements panel pixel height for [owner].
  static void register(Object owner, double height) {
    _owner = owner;
    _height = height;
  }

  /// Clears the recorded height when [owner] is disposed.
  static void unregister(Object owner) {
    if (identical(_owner, owner)) {
      _owner = null;
      _height = null;
    }
  }

  /// Resolves the exact popup pixel height for the current viewport.
  ///
  /// When `CanvasScreen` is mounted this equals `stageHeight * 0.48`
  /// (identical to the Elements panel). Outside the editor (e.g. standalone
  /// tests), falls back to `screenHeight * 0.48`. Clamps below the keyboard
  /// when visible so inputs never overflow.
  static double heightFor(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screenH = mq.size.height;
    final base = _height ?? (screenH * kCanvasPopupExtent);
    final available = math.max(
      140.0,
      screenH - mq.viewInsets.bottom - mq.viewPadding.top - 16,
    );
    return math.min(base, available);
  }
}

/// Constrains a canvas popup to the exact pixel height of the Elements panel
/// and allows scrolling when content exceeds that height.
///
/// Set [scrollable] to `true` for column content that does not own an outer
/// vertical scroll view, and `false` for sheets with an inner
/// `Expanded`/`Flexible` `ListView`/`GridView` or outer `SingleChildScrollView`.
class CanvasPopupFrame extends StatelessWidget {
  const CanvasPopupFrame({
    super.key,
    required this.child,
    this.scrollable = false,
    this.topPadding = 0,
  });

  final Widget child;
  final bool scrollable;
  final double topPadding;

  @override
  Widget build(BuildContext context) {
    final height = CanvasPopupMetrics.heightFor(context);
    return SizedBox(
      width: double.infinity,
      height: height,
      child: Column(
        children: [
          if (topPadding > 0) SizedBox(height: topPadding),
          Expanded(
            child: scrollable ? SingleChildScrollView(child: child) : child,
          ),
        ],
      ),
    );
  }
}

/// Shows a `GlassModalSheet` sized identically to the Elements panel.
Future<T?> showCanvasGlassPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool scrollable = true,
  bool dismissible = true,
  Color barrierColor = Colors.transparent,
  Color? expandedColor,
}) {
  return GlassModalSheet.show<T>(
    barrierColor: barrierColor,
    context: context,
    dismissible: dismissible,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    expandedColor: expandedColor,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: CanvasPopupFrame(
        scrollable: scrollable,
        topPadding: 14,
        child: builder(sheetContext),
      ),
    ),
  );
}

/// Shows a Material bottom sheet sized identically to the Elements panel,
/// with the same `18px` drag handle and `18px` top corner radius.
Future<T?> showCanvasModalPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool scrollable = false,
  Color barrierColor = Colors.transparent,
  Color backgroundColor = Colors.white,
}) {
  return showModalBottomSheet<T>(
    barrierColor: barrierColor,
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: backgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(kCanvasPopupTopRadius),
      ),
    ),
    builder: (sheetContext) {
      final totalHeight = CanvasPopupMetrics.heightFor(sheetContext);
      final theme = Theme.of(sheetContext);
      final contentHeight = math.max(
        100.0,
        totalHeight - kCanvasPopupHandleHeight,
      );
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SizedBox(
          width: double.infinity,
          height: totalHeight,
          child: Column(
            children: [
              SizedBox(
                height: kCanvasPopupHandleHeight,
                width: double.infinity,
                child: Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: double.infinity,
                height: contentHeight,
                child: scrollable
                    ? SingleChildScrollView(child: builder(sheetContext))
                    : builder(sheetContext),
              ),
            ],
          ),
        ),
      );
    },
  );
}
