import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/draft.dart';
import '../../widgets/template_preview.dart';

class OptionActionRow extends StatelessWidget {
  const OptionActionRow({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.onSurface),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurface,
                ),
              ),
            ),
            Icon(
              TablerIcons.chevronRight,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class OptionSwitchRow extends StatelessWidget {
  const OptionSwitchRow({
    super.key,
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
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 12, 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: scheme.onSurface),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurface,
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
                color: value ? scheme.primary : scheme.outlineVariant,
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

class PageIndicatorBar extends StatelessWidget {
  const PageIndicatorBar({
    super.key,
    required this.pageCount,
    required this.currentIndex,
    required this.onTap,
  });

  final int pageCount;
  final int currentIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                            ? (isDark
                                  ? const Color(0xFF6B707A)
                                  : scheme.onSurface.withValues(alpha: 0.78))
                            : (isDark
                                  ? const Color(0xFF33363F)
                                  : scheme.onSurfaceVariant.withValues(
                                      alpha: 0.35,
                                    )),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Text(
                    '${currentIndex + 1}/$pageCount',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFF8B909A)
                          : scheme.onSurfaceVariant,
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

class PagePeekCard extends StatelessWidget {
  const PagePeekCard({
    super.key,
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
        backgroundGradientEnd: page.backgroundGradientEnd,
        backgroundImagePath: page.backgroundImagePath,
        elements: page.elements,
      ),
    );
  }
}

class NewPagePeekCard extends StatelessWidget {
  const NewPagePeekCard({super.key, this.progress = 0});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ready = progress >= 0.999;
    final accent = ready ? const Color(0xFF2563EB) : scheme.onSurface;
    final iconScale = 0.88 + 0.22 * progress;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: ready
            ? (isDark
                  ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                  : const Color(0xFFEFF6FF).withValues(alpha: 0.95))
            : scheme.surfaceContainer.withValues(alpha: 0.72),
        border: Border.all(
          color: ready
              ? const Color(0xFF2563EB)
              : scheme.onSurface.withValues(alpha: 0.22),
          width: ready ? 2.2 : 1.5,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Transform.scale(
            scale: iconScale,
            child: Icon(
              ready ? TablerIcons.circleCheck : TablerIcons.plus,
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

class GridResizeOverlay extends StatefulWidget {
  const GridResizeOverlay({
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
  State<GridResizeOverlay> createState() => _GridResizeOverlayState();
}

class _GridResizeOverlayState extends State<GridResizeOverlay> {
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
