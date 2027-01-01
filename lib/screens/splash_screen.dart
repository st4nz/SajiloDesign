import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Animated Sajilo brand splash recreating the dark burgundy gradient,
/// flying crop-tool tittle above the dotless `i`, rounded cream `Sajilo`
/// wordmark, and tapered crimson swoosh arc — pure Flutter, zero video assets.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.animation});

  final Animation<double>? animation;

  static const _cream = Color(0xFFFFF3E3);
  static const _red = Color(0xFFE62024);
  static const _redBright = Color(0xFFFF3636);

  @override
  Widget build(BuildContext context) {
    final t = animation ?? const AlwaysStoppedAnimation<double>(1.0);

    final bracketFly = CurvedAnimation(
      parent: t,
      curve: const Interval(0.0, 0.34, curve: Curves.easeOutCubic),
    );
    final cropAssemble = CurvedAnimation(
      parent: t,
      curve: const Interval(0.24, 0.48, curve: Curves.easeOutBack),
    );
    final iFade = CurvedAnimation(
      parent: t,
      curve: const Interval(0.32, 0.50, curve: Curves.easeOut),
    );
    final lettersReveal = CurvedAnimation(
      parent: t,
      curve: const Interval(0.38, 0.68, curve: Curves.easeOutCubic),
    );
    final swooshDraw = CurvedAnimation(
      parent: t,
      curve: const Interval(0.56, 0.86, curve: Curves.easeInOutCubic),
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
          child: Stack(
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
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: Semantics(
                      label: 'Sajilo',
                      child: ExcludeSemantics(
                        child: AnimatedBuilder(
                          animation: t,
                          builder: (context, _) {
                            final flyT = bracketFly.value;
                            final assembleT = cropAssemble.value;
                            final iT = iFade.value;
                            final revealT = lettersReveal.value;
                            final slideDx = 20.0 * (1.0 - revealT);

                            return Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.center,
                              children: [
                                // Tapered crimson swoosh sits behind `j`'s descender.
                                Positioned(
                                  left: -10,
                                  right: -10,
                                  bottom: -22,
                                  height: 30,
                                  child: CustomPaint(
                                    painter: _SwooshPainter(
                                      progress: swooshDraw.value,
                                      startColor: _red,
                                      endColor: _redBright,
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.baseline,
                                  textBaseline: TextBaseline.alphabetic,
                                  children: [
                                    Opacity(
                                      opacity: revealT.clamp(0.0, 1.0),
                                      child: Transform.translate(
                                        offset: Offset(slideDx, 0),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.baseline,
                                          textBaseline: TextBaseline.alphabetic,
                                          children: [
                                            Text('Sa', style: wordStyle),
                                            ClipRect(
                                              clipper: const _DropDotClipper(),
                                              child: Text(
                                                'j',
                                                style: wordStyle,
                                              ),
                                            ),
                                          ],
                                        ),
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
                                            alignment: Alignment.bottomCenter,
                                            child: Text(
                                              '\u0131',
                                              style: wordStyle,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: -20,
                                          child: Transform.translate(
                                            offset: Offset(
                                              -2.0 + 155.0 * (1.0 - flyT),
                                              -240.0 * (1.0 - flyT),
                                            ),
                                            child: Transform.rotate(
                                              angle: -0.10 * (1.0 - flyT),
                                              child: Transform.scale(
                                                scale:
                                                    0.88 +
                                                    0.12 *
                                                        assembleT.clamp(
                                                          0.0,
                                                          1.15,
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
                                        ),
                                      ],
                                    ),
                                    Opacity(
                                      opacity: revealT.clamp(0.0, 1.0),
                                      child: Transform.translate(
                                        offset: Offset(-slideDx, 0),
                                        child: Text('lo', style: wordStyle),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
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
    );
  }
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

    // Cream top-right crop frame (left overhang + top bar + right bar + bottom stub).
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

      final creamPath = Path()
        ..moveTo(left - s * 0.13, top)
        ..lineTo(right, top)
        ..lineTo(right, bottom + s * 0.13);

      canvas.save();
      canvas.translate(0, 2.5);
      canvas.drawPath(creamPath, shadowPaint);
      canvas.restore();
      canvas.drawPath(creamPath, creamPaint);
    }

    // Vibrant red bottom-left L-bracket + diagonal crop handle slash.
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
    final maxU = p;
    final upper = <Offset>[];
    final lower = <Offset>[];
    for (var i = 0; i <= steps; i++) {
      final u = maxU * (i / steps);
      final pt = pointAt(u);
      final n = normalAt(u);
      // Taper cleanly to sharp ends, peaking near the middle.
      final halfThick = 3.5 * math.sin(math.pi * u).clamp(0.0, 1.0);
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
    this.duration = const Duration(milliseconds: 1850),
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
