import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'glass_surface.dart';

/// Resting height fraction of the editor stage used by the Elements popup.
/// Every popup opened inside the canvas matches this exact size.
const double kCanvasPopupExtent = 0.48;

/// Drag handle height matching the Elements panel (`elements_drag_handle`).
const double kCanvasPopupHandleHeight = 18;

/// Top corner radius matching all app bottom sheets.
const double kCanvasPopupTopRadius = kAppSheetTopRadius;

/// Tracks the live pixel height and stage navigator of `CanvasScreen` so every
/// canvas popup opens docked above `EditorBottomBar` at the exact same height
/// as the Elements panel.
class CanvasPopupMetrics {
  CanvasPopupMetrics._();

  static Object? _owner;
  static double? _height;
  static double _bottomBarHeight = 0;
  static GlobalKey<NavigatorState>? _navigatorKey;

  /// Whether [owner] has already recorded an Elements panel height.
  static bool hasHeightFor(Object owner) =>
      identical(_owner, owner) && _height != null;

  /// Records the current Elements panel pixel height for [owner].
  static void register(
    Object owner,
    double height, {
    double? bottomBarHeight,
  }) {
    _owner = owner;
    _height = height;
    if (bottomBarHeight != null) _bottomBarHeight = bottomBarHeight;
  }

  /// Registers the nested stage [Navigator] key hosted above `EditorBottomBar`.
  static void attachNavigator(Object owner, GlobalKey<NavigatorState> key) {
    _owner = owner;
    _navigatorKey = key;
  }

  /// Clears the recorded height and navigator when [owner] is disposed.
  static void unregister(Object owner) {
    if (identical(_owner, owner)) {
      _owner = null;
      _height = null;
      _bottomBarHeight = 0;
      _navigatorKey = null;
    }
  }

  /// The mounted stage navigator above `EditorBottomBar`, if inside the editor.
  static NavigatorState? get navigator {
    final nav = _navigatorKey?.currentState;
    return (nav != null && nav.mounted) ? nav : null;
  }

  /// Whether a canvas popup is currently open in the stage navigator.
  static bool get hasActivePopup => navigator?.canPop() ?? false;

  /// Dismisses all open popups in the stage navigator.
  static void popAll() {
    final nav = navigator;
    if (nav != null && nav.canPop()) {
      nav.popUntil((route) => route.isFirst);
    }
  }

  /// Pushes a docked route, or crossfades over the currently open docked route
  /// so switching main-menu tabs never shows a vertical slide gap.
  static Future<T?> pushOrReplace<T>(
    NavigatorState nav, {
    required WidgetBuilder builder,
    required bool scrollable,
    required bool dismissible,
    required Color barrierColor,
    required Color backgroundColor,
  }) {
    final replacing = nav.canPop();
    final route = _CanvasSheetRoute<T>(
      builder: builder,
      scrollable: scrollable,
      dismissible: dismissible,
      barrierColor: barrierColor,
      backgroundColor: backgroundColor,
      crossfade: replacing,
    );
    return replacing ? nav.pushReplacement<T, void>(route) : nav.push<T>(route);
  }

  /// Pixel height occupied by `EditorBottomBar` below the stage navigator.
  static double get bottomBarHeight => _bottomBarHeight;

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

/// Shows a canvas popup sized identically to the Elements panel. When
/// [docked] is `true` and inside `CanvasScreen`, opens inline above the main
/// `EditorBottomBar` so the bottom nav bar stays visible and interactive.
/// Contextual popups keep [docked] `false` and open as modal sheets.
Future<T?> showCanvasGlassPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool scrollable = true,
  bool dismissible = true,
  bool docked = false,
  Color barrierColor = Colors.transparent,
  Color? expandedColor,
}) {
  final stageNav = docked ? CanvasPopupMetrics.navigator : null;
  final resolvedColor =
      expandedColor ?? Theme.of(context).colorScheme.surfaceContainer;
  if (stageNav != null) {
    return CanvasPopupMetrics.pushOrReplace<T>(
      stageNav,
      builder: builder,
      scrollable: scrollable,
      dismissible: dismissible,
      barrierColor: barrierColor,
      backgroundColor: resolvedColor,
    );
  }
  return showAppSheet<T>(
    barrierColor: barrierColor,
    context: context,
    dismissible: dismissible,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    expandedColor: resolvedColor,
    expandedDarkColor: resolvedColor,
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

/// Shows a canvas popup with the exact same height, `18px` drag handle, and
/// `18px` top radius as the Elements panel. When [docked] is `true` and inside
/// `CanvasScreen`, opens inline above the main `EditorBottomBar`. Contextual
/// popups keep [docked] `false` and open as modal bottom sheets.
Future<T?> showCanvasModalPopup<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool scrollable = false,
  bool docked = false,
  Color barrierColor = Colors.transparent,
  Color? backgroundColor,
}) {
  final resolvedBg =
      backgroundColor ?? Theme.of(context).colorScheme.surfaceContainer;
  final stageNav = docked ? CanvasPopupMetrics.navigator : null;
  if (stageNav != null) {
    return CanvasPopupMetrics.pushOrReplace<T>(
      stageNav,
      builder: builder,
      scrollable: scrollable,
      dismissible: true,
      barrierColor: barrierColor,
      backgroundColor: resolvedBg,
    );
  }
  return showModalBottomSheet<T>(
    barrierColor: barrierColor,
    context: context,
    isScrollControlled: true,
    showDragHandle: false,
    backgroundColor: resolvedBg,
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

/// Docked popup route pushed into the stage `Navigator` directly above
/// `EditorBottomBar` so the bottom nav bar stays visible and interactive.
class _CanvasSheetRoute<T> extends PopupRoute<T> {
  _CanvasSheetRoute({
    required this.builder,
    required this.scrollable,
    required this.dismissible,
    required Color? barrierColor,
    required this.backgroundColor,
    this.crossfade = false,
  }) : barrierColor = barrierColor ?? Colors.transparent;

  final WidgetBuilder builder;
  final bool scrollable;
  final bool dismissible;
  @override
  final Color barrierColor;
  final Color backgroundColor;
  final bool crossfade;

  @override
  bool get barrierDismissible => dismissible;

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  Duration get transitionDuration =>
      Duration(milliseconds: crossfade ? 180 : 240);

  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: crossfade ? 140 : 190);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: _DockedSheetShell(
        backgroundColor: backgroundColor,
        dismissible: dismissible,
        scrollable: scrollable,
        onDismiss: () {
          if (isCurrent && navigator != null) {
            navigator!.maybePop();
          }
        },
        builder: builder,
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    if (crossfade) {
      return FadeTransition(opacity: curve, child: child);
    }
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curve),
      child: child,
    );
  }
}

/// Cross-fades and smoothly resizes between tab/panel children without a
/// blank gap. Outgoing children are positioned at the top and ignored so the
/// height begins animating immediately toward the incoming child.
class SmoothTabView extends StatelessWidget {
  const SmoothTabView({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 180),
    this.alignment = Alignment.topCenter,
  });

  final Widget child;
  final Duration duration;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final anchorBottom = alignment == Alignment.bottomCenter;
    return AnimatedSize(
      duration: duration,
      curve: Curves.easeOutCubic,
      alignment: alignment,
      child: AnimatedSwitcher(
        duration: duration,
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: alignment,
          clipBehavior: Clip.none,
          children: [
            for (final prev in previousChildren)
              Positioned(
                top: anchorBottom ? null : 0,
                bottom: anchorBottom ? 0 : null,
                left: 0,
                right: 0,
                child: IgnorePointer(child: prev),
              ),
            ?currentChild,
          ],
        ),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: RepaintBoundary(child: child),
        ),
        child: child,
      ),
    );
  }
}

class _DockedSheetShell extends StatefulWidget {
  const _DockedSheetShell({
    required this.backgroundColor,
    required this.dismissible,
    required this.scrollable,
    required this.onDismiss,
    required this.builder,
  });

  final Color backgroundColor;
  final bool dismissible;
  final bool scrollable;
  final VoidCallback onDismiss;
  final WidgetBuilder builder;

  @override
  State<_DockedSheetShell> createState() => _DockedSheetShellState();
}

class _DockedSheetShellState extends State<_DockedSheetShell> {
  double _dragOffset = 0;

  void _onDragUpdate(DragUpdateDetails details) {
    if (!widget.dismissible) return;
    final next = (_dragOffset + details.delta.dy).clamp(0.0, double.infinity);
    if (next != _dragOffset) {
      setState(() => _dragOffset = next);
    }
  }

  void _onDragEnd(DragEndDetails details, double sheetHeight) {
    if (!widget.dismissible) return;
    final velocity = details.velocity.pixelsPerSecond.dy;
    if (velocity > 450 || _dragOffset > sheetHeight * 0.28) {
      widget.onDismiss();
    } else if (_dragOffset != 0) {
      setState(() => _dragOffset = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalHeight = CanvasPopupMetrics.heightFor(context);
    final keyboardInset = math.max(
      0.0,
      MediaQuery.viewInsetsOf(context).bottom -
          CanvasPopupMetrics.bottomBarHeight,
    );
    final sheet = AnimatedContainer(
      duration: _dragOffset == 0
          ? const Duration(milliseconds: 160)
          : Duration.zero,
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(0, _dragOffset, 0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(kCanvasPopupTopRadius),
          ),
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: CanvasPopupFrame(
            scrollable: false,
            child: Column(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: _onDragUpdate,
                  onVerticalDragEnd: (d) => _onDragEnd(d, totalHeight),
                  child: SizedBox(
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
                ),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: widget.scrollable
                        ? SingleChildScrollView(child: widget.builder(context))
                        : widget.builder(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (keyboardInset <= 0) return sheet;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: sheet,
    );
  }
}
