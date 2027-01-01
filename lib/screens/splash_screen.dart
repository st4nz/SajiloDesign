import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Animated Sajilo brand splash recreating `sajilo_splash_premium.MP4` in
/// pure Flutter (60fps, zero video assets):
/// 1. 0.00–0.38: Crimson arrow with long curved tail flies from top-right to center.
/// 2. 0.36–0.49: Tail retracts into the crop-mark diagonal slash; cream frame snaps in.
/// 3. 0.48–0.70: Dotless `ı` appears; `Sajilo` curtain-reveals outward left & right.
/// 4. 0.73–0.92: Tapered crimson underline arc draws left-to-right behind `j`.
/// 5. 0.92–1.00: Brief hold before fading into the app shell.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.animation});

  final Animation<double>? animation;

  static const _cream = Color(0xFFFFF3E3);
  static const _red = Color(0xFFE62024);
  static const _redBright = Color(0xFFFF3A3A);

  @override
  Widget build(BuildContext context) {
    final t = animation ?? const AlwaysStoppedAnimation<double>(1.0);

    final arrowFly = CurvedAnimation(
      parent: t,
      curve: const Interval(0.0, 0.38, curve: Curves.easeOutCubic),
    );
    final cropAssemble = CurvedAnimation(
      parent: t,
      curve: const Interval(0.36, 0.50, curve: Curves.easeOutBack),
    );
    final markLift = CurvedAnimation(
      parent: t,
      curve: const Interval(0.46, 0.62, curve: Curves.easeOutCubic),
    );
    final iReveal = CurvedAnimation(
      parent: t,
      curve: const Interval(0.48, 0.58, curve: Curves.easeOutCubic),
    );
    final wordWipe = CurvedAnimation(
      parent: t,
      curve: const Interval(0.50, 0.70, curve: Curves.easeOutCubic),
    );
    final swooshDraw = CurvedAnimation(
      parent: t,
      curve: const Interval(0.73, 0.92, curve: Curves.easeInOutCubic),
    );

    final wordStyle = TextStyle(
      fontFamily: 'Fredoka',
      fontSize: 84,
      fontWeight: FontWeight.w600,
      fontVariations: const [
        FontVariation('wght', 620),
        FontVariation('wdth', 100),
      ],
      letterSpacing: -0.6,
      height: 1.0,
      color: _cream,
      shadows: [
        Shadow(
          color: Colors.black.withValues(alpha: 0.42),
          blurRadius: 16,
          offset: const Offset(0, 6),
        ),
      ],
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
        body: RepaintBoundary(
          child: AnimatedBuilder(
            animation: t,
            builder: (context, _) {
              final rawT = t.value;
              final flyT = arrowFly.value;
              final assembleT = cropAssemble.value;
              final liftT = markLift.value;
              final iT = iReveal.value;
              final wipeT = wordWipe.value;
              final swooshT = swooshDraw.value;

              // Show flying full-screen arrow until the crop mark locks in.
              final showFlyingArrow = rawT < 0.385;
              // Gently lift the assembled crop mark upward as `Sajilo` emerges.
              final markDropY = 34.0 * (1.0 - liftT);

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Deep burgundy vertical gradient with top-right crimson glow.
                  const DecoratedBox(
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
                  const IgnorePointer(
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
                  // Full-screen flying crimson arrow descending from top-right.
                  if (showFlyingArrow)
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _FlyingArrowPainter(
                          progress: flyT,
                          rawProgress: rawT / 0.38,
                          redColor: _red,
                          brightColor: _redBright,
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
                                // Tapered crimson swoosh draws left-to-right behind `j`.
                                Positioned(
                                  left: -10,
                                  right: -10,
                                  bottom: -22,
                                  height: 30,
                                  child: CustomPaint(
                                    painter: _SwooshPainter(
                                      progress: swooshT,
                                      startColor: _red,
                                      endColor: _redBright,
                                    ),
                                  ),
                                ),
                                // Curtain-reveals `Sajilo` outward from center `ı`.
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
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.baseline,
                                        textBaseline: TextBaseline.alphabetic,
                                        children: [
                                          Text('Sa', style: wordStyle),
                                          ClipRect(
                                            clipper: const _DropDotClipper(),
                                            child: Text('j', style: wordStyle),
                                          ),
                                        ],
                                      ),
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
                                            child: Text(
                                              '\u0131',
                                              style: wordStyle,
                                            ),
                                          ),
                                        ),
                                        if (!showFlyingArrow)
                                          Positioned(
                                            top: -20 + markDropY,
                                            child: Transform.translate(
                                              offset: const Offset(-2.0, 0),
                                              child: Transform.scale(
                                                scale:
                                                    0.88 +
                                                    0.12 *
                                                        assembleT.clamp(
                                                          0.0,
                                                          1.12,
                                                        ),
                                                child: SizedBox(
                                                  width: 34,
                                                  height: 34,
                                                  child: CustomPaint(
                                                    painter: _CropMarkPainter(
                                                      creamProgress: assembleT
                                                          .clamp(0.0, 1.0),
                                                      creamColor: _cream,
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
                                      child: Text('lo', style: wordStyle),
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
        ),
      ),
    );
  }
}

/// Paints the red chevron arrowhead descending from the top-right screen edge
/// along a graceful curved trajectory with a tapered comet trail, landing
/// right at the crop-mark tittle position above `ı`.
class _FlyingArrowPainter extends CustomPainter {
  const _FlyingArrowPainter({
    required this.progress,
    required this.rawProgress,
    required this.redColor,
    required this.brightColor,
  });

  final double progress;
  final double rawProgress;
  final Color redColor;
  final Color brightColor;

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    // Start above the top-right edge; land right on the crop-mark bottom-left corner.
    final start = Offset(size.width * 0.94, -36);
    final end = Offset(size.width * 0.525, size.height * 0.50 - 19);
    final control = Offset(size.width * 0.78, size.height * 0.22);

    Offset pointAt(double u) {
      final inv = 1.0 - u;
      return Offset(
        inv * inv * start.dx + 2 * inv * u * control.dx + u * u * end.dx,
        inv * inv * start.dy + 2 * inv * u * control.dy + u * u * end.dy,
      );
    }

    Offset normalAt(double u) {
      final dx = 2 * (1 - u) * (control.dx - start.dx) +
          2 * u * (end.dx - control.dx);
      final dy = 2 * (1 - u) * (control.dy - start.dy) +
          2 * u * (end.dy - control.dy);
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-4) return const Offset(0, 1);
      return Offset(-dy / len, dx / len);
    }

    // Long curved tail shrinks cleanly into the crop-mark slash as it lands.
    final tailLen = (0.42 * (1.0 - rawProgress * 0.72)).clamp(0.08, 0.42);
    final tailStart = (p - tailLen).clamp(0.0, 1.0);
    const steps = 28;
    final upper = <Offset>[];
    final lower = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final frac = i / steps;
      final u = tailStart + (p - tailStart) * frac;
      final pt = pointAt(u);
      final n = normalAt(u);
      final halfThick = 2.6 * frac;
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

    // Subtle soft shadow behind the flying arrow & trail.
    canvas.save();
    canvas.translate(0, 5);
    canvas.drawPath(
      trailPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.restore();

    canvas.drawPath(
      trailPath,
      Paint()
        ..shader = LinearGradient(
          colors: [redColor.withValues(alpha: 0.0), brightColor, redColor],
          stops: const [0.0, 0.65, 1.0],
        ).createShader(Rect.fromPoints(tailPt, tip)),
    );

    // Red bottom-left L-bracket arrowhead matching the crop-mark geometry.
    const arm = 22.0;
    const stroke = 4.6;
    final lPath = Path()
      ..moveTo(tip.dx, tip.dy - arm)
      ..lineTo(tip.dx, tip.dy)
      ..lineTo(tip.dx + arm, tip.dy);

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.36)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final headPaint = Paint()
      ..color = redColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.save();
    canvas.translate(0, 4);
    canvas.drawPath(lPath, shadowPaint);
    canvas.restore();
    canvas.drawPath(lPath, headPaint);
  }

  @override
  bool shouldRepaint(covariant _FlyingArrowPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.rawProgress != rawProgress;
}

/// Paints the interlocking cream/red crop-tool tittle above the dotless `i`.
class _CropMarkPainter extends CustomPainter {
  const _CropMarkPainter({
    required this.creamProgress,
    required this.creamColor,
    required this.redColor,
  });

  final double creamProgress;
  final Color creamColor;
  final Color redColor;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final stroke = s * 0.125;
    final left = s * 0.18;
    final right = s * 0.78;
    final top = s * 0.22;
    final bottom = s * 0.80;

    if (creamProgress > 0.01) {
      final creamPaint = Paint()
        ..color = creamColor.withValues(alpha: creamProgress.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final shadowPaint = Paint()
        ..color = Colors.black.withValues(alpha: 0.28 * creamProgress)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

      final expand = 0.72 + 0.28 * creamProgress;
      final cx = (left + right) / 2;
      final cy = (top + bottom) / 2;
      final creamPath = Path()
        ..moveTo(cx + (left - s * 0.13 - cx) * expand, cy + (top - cy) * expand)
        ..lineTo(cx + (right - cx) * expand, cy + (top - cy) * expand)
        ..lineTo(
          cx + (right - cx) * expand,
          cy + (bottom + s * 0.13 - cy) * expand,
        );

      canvas.save();
      canvas.translate(0, 2.5);
      canvas.drawPath(creamPath, shadowPaint);
      canvas.restore();
      canvas.drawPath(creamPath, creamPaint);
    }

    final redShadow = Paint()
      ..color = Colors.black.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.92
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

    final redPaint = Paint()
      ..color = redColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke * 0.92
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final lPath = Path()
      ..moveTo(left, top - s * 0.13)
      ..lineTo(left, bottom)
      ..lineTo(right + s * 0.13, bottom);

    final slashPath = Path()
      ..moveTo(left + stroke * 0.15, bottom - stroke * 0.15)
      ..lineTo(right + s * 0.15, top - s * 0.15);

    canvas.save();
    canvas.translate(0, 3);
    canvas.drawPath(lPath, redShadow);
    canvas.drawPath(slashPath, redShadow);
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
      final dx = 2 * (1 - u) * (control.dx - start.dx) +
          2 * u * (end.dx - control.dx);
      final dy = 2 * (1 - u) * (control.dy - start.dy) +
          2 * u * (end.dy - control.dy);
      final len = math.sqrt(dx * dx + dy * dy);
      if (len < 1e-4) return const Offset(0, 1);
      return Offset(-dy / len, dx / len);
    }

    const steps = 40;
    final upper = <Offset>[];
    final lower = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final frac = i / steps;
      final u = p * frac;
      final pt = pointAt(u);
      final n = normalAt(u);
      // Taper cleanly to razor tips at both ends of the live drawn sweep.
      final env = math.sin(math.pi * frac).clamp(0.0, 1.0);
      final halfThick = 3.6 * env * (0.45 + 0.55 * p);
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

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [startColor, endColor, startColor],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SwooshPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Reveals letter groups cleanly outward from the central dotless `ı`.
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

/// Clips the dot above Fredoka's `j` so it doesn't peek out beside the crop mark.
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
    this.duration = const Duration(milliseconds: 3000),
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
      })
      ..forward();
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
