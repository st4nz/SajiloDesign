import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Animated Sajilo brand splash matching `assets/branding/app_icon.png`
/// typography (`DMSans`, warm ivory `#F9F4E8`, crisp square crop mark) and
/// reproducing the `sajilo_splash_premium` choreography smoothly at 60–120fps:
/// 1. 0.00–0.38: Crimson arrow with long curved tail flies from top-right to center.
/// 2. 0.36–0.50: Tail locks into the crop-mark slash; ivory frame snaps outward.
/// 3. 0.46–0.70: Dotless `ı` appears; `Sajilo` curtain-reveals outward left & right.
/// 4. 0.72–0.92: Tapered crimson underline arc sweeps left-to-right behind `j`.
/// 5. 0.92–1.00: Brief hold before fading into the app shell.
///
/// Performance: zero per-frame `MaskFilter.blur` passes, static background
/// outside `AnimatedBuilder`, and cached static text widgets.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.animation});

  final Animation<double>? animation;

  static const _ivory = Color(0xFFF9F4E8);
  static const _red = Color(0xFFFF181C);
  static const _redDeep = Color(0xFFD91418);

  static const _wordStyle = TextStyle(
    fontFamily: 'DMSans',
    fontSize: 82,
    fontWeight: FontWeight.w700,
    fontVariations: [FontVariation('wght', 680)],
    letterSpacing: -1.6,
    height: 1.0,
    color: _ivory,
    shadows: [
      Shadow(
        color: Color(0x52000000),
        blurRadius: 12,
        offset: Offset(0, 5),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final t = animation ?? const AlwaysStoppedAnimation<double>(1.0);

    final arrowFly = CurvedAnimation(
      parent: t,
      curve: const Interval(0.08, 0.44, curve: Curves.easeInOutCubic),
    );
    final cropAssemble = CurvedAnimation(
      parent: t,
      curve: const Interval(0.42, 0.56, curve: Curves.easeOutBack),
    );
    final markLift = CurvedAnimation(
      parent: t,
      curve: const Interval(0.52, 0.66, curve: Curves.easeOutCubic),
    );
    final iReveal = CurvedAnimation(
      parent: t,
      curve: const Interval(0.54, 0.64, curve: Curves.easeOutCubic),
    );
    final wordWipe = CurvedAnimation(
      parent: t,
      curve: const Interval(0.56, 0.74, curve: Curves.easeOutCubic),
    );
    final swooshDraw = CurvedAnimation(
      parent: t,
      curve: const Interval(0.75, 0.93, curve: Curves.easeInOutCubic),
    );

    // Pre-build static text widgets once so animation frames never re-layout glyphs.
    const leftLetters = RepaintBoundary(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text('Sa', style: _wordStyle),
          ClipRect(
            clipper: _DropDotClipper(),
            child: Text('j', style: _wordStyle),
          ),
        ],
      ),
    );
    const dotlessI = RepaintBoundary(
      child: Text('\u0131', style: _wordStyle),
    );
    const rightLetters = RepaintBoundary(
      child: Text('lo', style: _wordStyle),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFF0E0002),
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Static background cached once outside the animation loop.
            const RepaintBoundary(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF3E050C),
                          Color(0xFF230206),
                          Color(0xFF0C0002),
                        ],
                        stops: [0.0, 0.56, 1.0],
                      ),
                    ),
                  ),
                  IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(0.86, -0.86),
                          radius: 0.95,
                          colors: [
                            Color(0xC2B81120),
                            Color(0x47700712),
                            Color(0x00000000),
                          ],
                          stops: [0.0, 0.48, 1.0],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Animated foreground only.
            AnimatedBuilder(
              animation: t,
              builder: (context, _) {
                final rawT = t.value;
                final showFlyingArrow = rawT >= 0.08 && rawT < 0.442;
                final rawArrow = ((rawT - 0.08) / 0.36).clamp(0.0, 1.0);
                final assembleT = cropAssemble.value;
                final liftT = markLift.value;
                final iT = iReveal.value;
                final wipeT = wordWipe.value;
                final markDropY = 30.0 * (1.0 - liftT);

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (showFlyingArrow)
                      IgnorePointer(
                        child: CustomPaint(
                          painter: _FlyingArrowPainter(
                            progress: arrowFly.value,
                            rawProgress: rawArrow,
                            redColor: _red,
                            deepColor: _redDeep,
                          ),
                        ),
                      ),
                    Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Semantics(
                            label: 'Sajilo',
                            child: ExcludeSemantics(
                              child: Stack(
                                clipBehavior: Clip.none,
                                alignment: Alignment.center,
                                children: [
                                  Positioned(
                                    left: -10,
                                    right: -10,
                                    bottom: -24,
                                    height: 30,
                                    child: CustomPaint(
                                      painter: _SwooshPainter(
                                        progress: swooshDraw.value,
                                        startColor: _redDeep,
                                        endColor: _red,
                                      ),
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      ClipRect(
                                        clipper: _HorizontalRevealClipper(
                                          progress: wipeT,
                                          fromRight: true,
                                        ),
                                        child: leftLetters,
                                      ),
                                      Stack(
                                        clipBehavior: Clip.none,
                                        alignment: Alignment.topCenter,
                                        children: [
                                          Opacity(
                                            opacity: iT.clamp(0.0, 1.0),
                                            child: Transform.scale(
                                              scaleY: 0.72 + 0.28 * iT,
                                              alignment: Alignment.topCenter,
                                              child: dotlessI,
                                            ),
                                          ),
                                          if (rawT >= 0.442)
                                            Positioned(
                                              top: -20 + markDropY,
                                              child: Transform.translate(
                                                offset: const Offset(-1.5, 0),
                                                child: Transform.scale(
                                                  scale:
                                                      0.88 +
                                                      0.12 *
                                                          assembleT.clamp(
                                                            0.0,
                                                            1.10,
                                                          ),
                                                  child: SizedBox(
                                                    width: 34,
                                                    height: 34,
                                                    child: CustomPaint(
                                                      painter: _CropMarkPainter(
                                                        creamProgress: assembleT
                                                            .clamp(0.0, 1.0),
                                                        ivoryColor: _ivory,
                                                        redColor: _red,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      ClipRect(
                                        clipper: _HorizontalRevealClipper(
                                          progress: wipeT,
                                          fromRight: false,
                                        ),
                                        child: rightLetters,
                                      ),
                                    ],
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
          ],
        ),
      ),
    );
  }
}

/// Shader- and blur-free flying red arrow descending from top-right with a
/// smooth curved comet tail, landing at the crop-mark corner above `ı`.
class _FlyingArrowPainter extends CustomPainter {
  const _FlyingArrowPainter({
    required this.progress,
    required this.rawProgress,
    required this.redColor,
    required this.deepColor,
  });

  final double progress;
  final double rawProgress;
  final Color redColor;
  final Color deepColor;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    final start = Offset(size.width * 0.96, -42);
    final end = Offset(size.width * 0.525, size.height * 0.50 - 20);
    final control = Offset(size.width * 0.78, size.height * 0.18);

    Offset pointAt(double u) {
      final inv = 1.0 - u;
      return Offset(
        inv * inv * start.dx + 2 * inv * u * control.dx + u * u * end.dx,
        inv * inv * start.dy + 2 * inv * u * control.dy + u * u * end.dy,
      );
    }

    Offset normalAt(double u) {
      final dx =
          2 * (1 - u) * (control.dx - start.dx) +
          2 * u * (end.dx - control.dx);
      final dy =
          2 * (1 - u) * (control.dy - start.dy) +
          2 * u * (end.dy - control.dy);
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-4) return const Offset(0, 1);
      return Offset(-dy / len, dx / len);
    }

    final tailLen = (0.58 * (1.0 - rawProgress * 0.65)).clamp(0.10, 0.58);
    final tailStart = (p - tailLen).clamp(0.0, 1.0);
    const steps = 22;
    final upper = <Offset>[];
    final lower = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final frac = i / steps;
      final u = tailStart + (p - tailStart) * frac;
      final pt = pointAt(u);
      final n = normalAt(u);
      final halfThick = 2.4 * frac;
      upper.add(pt + n * halfThick);
      lower.add(pt - n * halfThick);
    }

    final trailPath = Path()..moveTo(upper.first.dx, upper.first.dy);
    for (var i = 1; i < upper.length; i++) {
      trailPath.lineTo(upper[i].dx, upper[i].dy);
    }
    for (var i = lower.length - 1; i >= 0; i--) {
      trailPath.lineTo(lower[i].dx, lower[i].dy);
    }
    trailPath.close();

    final tip = pointAt(p);
    final tailPt = pointAt(tailStart);

    // Lightweight offset shadow without per-frame MaskFilter.blur.
    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(trailPath, Paint()..color = const Color(0x38000000));
    canvas.restore();

    canvas.drawPath(
      trailPath,
      Paint()
        ..shader = LinearGradient(
          colors: [deepColor.withValues(alpha: 0.0), redColor],
          stops: const [0.0, 0.72],
        ).createShader(Rect.fromPoints(tailPt, tip)),
    );

    const arm = 21.0;
    const stroke = 4.6;
    final lPath = Path()
      ..moveTo(tip.dx, tip.dy - arm)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(tip.dx + arm, tip.dy);

    canvas.save();
    canvas.translate(0, 3.5);
    canvas.drawPath(
      lPath,
      Paint()
        ..color = const Color(0x45000000)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke + 1.2
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter,
    );
    canvas.restore();

    canvas.drawPath(
      lPath,
      Paint()
        ..color = redColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _FlyingArrowPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.rawProgress != rawProgress;
}

/// Crisp geometric crop-tool tittle matching `assets/branding/app_icon.png`
/// (blur-free for locked 60–120fps playback).
class _CropMarkPainter extends CustomPainter {
  const _CropMarkPainter({
    required this.creamProgress,
    required this.ivoryColor,
    required this.redColor,
  });

  final double creamProgress;
  final Color ivoryColor;
  final Color redColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.135;
    final left = s * 0.18;
    final right = s * 0.78;
    final top = s * 0.22;
    final bottom = s * 0.80;

    if (creamProgress > 0.01) {
      final expand = 0.72 + 0.28 * creamProgress;
      final cx = (left + right) / 2;
      final cy = (top + bottom) / 2;
      final ivoryPath = Path()
        ..moveTo(cx + (left - s * 0.13 - cx) * expand, cy + (top - cy) * expand)
        ..lineTo(cx + (right - cx) * expand, cy + (top - cy) * expand)
        ..lineTo(
          cx + (right - cx) * expand,
          cy + (bottom + s * 0.13 - cy) * expand,
        );

      canvas.save();
      canvas.translate(0, 2);
      canvas.drawPath(
        ivoryPath,
        Paint()
          ..color = Colors.black.withValues(alpha: 0.24 * creamProgress)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke + 1.0
          ..strokeCap = StrokeCap.butt
          ..strokeJoin = StrokeJoin.miter,
      );
      canvas.restore();

      canvas.drawPath(
        ivoryPath,
        Paint()
          ..color = ivoryColor.withValues(alpha: creamProgress.clamp(0.0, 1.0))
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..strokeJoin = StrokeJoin.miter,
      );
    }

    final lPath = Path()
      ..moveTo(left, top - s * 0.13)
      ..lineTo(left, bottom)
      ..lineTo(right + s * 0.13, bottom);

    final slashPath = Path()
      ..moveTo(left + stroke * 0.08, bottom - stroke * 0.08)
      ..lineTo(right + s * 0.14, top - s * 0.14);

    final shadowPaint = Paint()
      ..color = const Color(0x42000000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.miter;

    final redPaint = Paint()
      ..color = redColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.90
      ..strokeCap = StrokeCap.butt
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(0, 2.5);
    canvas.drawPath(lPath, shadowPaint);
    canvas.drawPath(slashPath, shadowPaint);
    canvas.restore();

    canvas.drawPath(lPath, redPaint);
    canvas.drawPath(slashPath, redPaint);
  }

  @override
  bool shouldRepaint(covariant _CropMarkPainter oldDelegate) =>
      oldDelegate.creamProgress != creamProgress;
}

/// Tapered crimson-red arc drawn progressively from left to right underneath
/// `Sajilo`, curving gracefully behind the descender of `j`.
class _SwooshPainter extends CustomPainter {
  const _SwooshPainter({
    required this.progress,
    required this.startColor,
    required this.endColor,
  });

  final double progress;
  final Color startColor;
  final Color endColor;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.005) return;

    final w = size.width;
    final h = size.height;
    final start = Offset(w * 0.02, h * 0.86);
    final control = Offset(w * 0.50, -h * 0.14);
    final end = Offset(w * 0.98, h * 0.80);

    Offset pointAt(double u) {
      final inv = 1.0 - u;
      return Offset(
        inv * inv * start.dx + 2 * inv * u * control.dx + u * u * end.dx,
        inv * inv * start.dy + 2 * inv * u * control.dy + u * u * end.dy,
      );
    }

    Offset normalAt(double u) {
      final dx =
          2 * (1 - u) * (control.dx - start.dx) +
          2 * u * (end.dx - control.dx);
      final dy =
          2 * (1 - u) * (control.dy - start.dy) +
          2 * u * (end.dy - control.dy);
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-4) return const Offset(0, 1);
      return Offset(-dy / len, dx / len);
    }

    const steps = 32;
    final upper = <Offset>[];
    final lower = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final frac = i / steps;
      final u = p * frac;
      final pt = pointAt(u);
      final n = normalAt(u);
      final env = math.sin(math.pi * frac).clamp(0.0, 1.0);
      final halfThick = 3.5 * env * (0.45 + 0.55 * p);
      upper.add(pt + n * halfThick);
      lower.add(pt - n * halfThick);
    }

    final path = Path()..moveTo(upper.first.dx, upper.first.dy);
    for (var i = 1; i < upper.length; i++) {
      path.lineTo(upper[i].dx, upper[i].dy);
    }
    for (var i = lower.length - 1; i >= 0; i--) {
      path.lineTo(lower[i].dx, lower[i].dy);
    }
    path.close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [startColor, endColor, startColor],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _SwooshPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HorizontalRevealClipper extends CustomClipper<Rect> {
  const _HorizontalRevealClipper({
    required this.progress,
    required this.fromRight,
  });

  final double progress;
  final bool fromRight;

  @override
  Rect getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.001) return Rect.zero;
    if (p >= 0.999) {
      return Rect.fromLTRB(-24, -40, size.width + 24, size.height + 40);
    }
    if (fromRight) {
      final left = size.width * (1.0 - p);
      return Rect.fromLTRB(left, -40, size.width + 24, size.height + 40);
    }
    final right = size.width * p;
    return Rect.fromLTRB(-24, -40, right, size.height + 40);
  }

  @override
  bool shouldReclip(covariant _HorizontalRevealClipper oldClipper) =>
      oldClipper.progress != progress || oldClipper.fromRight != fromRight;
}

/// Clips the dot above `j` so it never peeks out beside the crop mark.
class _DropDotClipper extends CustomClipper<Rect> {
  const _DropDotClipper();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-24, size.height * 0.34, size.width + 24, size.height + 24);

  @override
  bool shouldReclip(covariant _DropDotClipper oldClipper) => false;
}

/// Shows [SplashScreen] for [duration], then swaps in [child].
///
/// Uses an [AnimationController] rather than a timer so widget tests can
/// advance through it with `pumpAndSettle`.
class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 2900),
  });

  final Widget child;
  final Duration duration;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _done = true);
        }
      });
    // Wait until the first frame actually paints so Android launch / shader
    // warm-up never eats the opening arrow dive from the top edge.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: _done
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : KeyedSubtree(
              key: const ValueKey('splash'),
              child: SplashScreen(animation: _controller),
            ),
    );
  }
}
