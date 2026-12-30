import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

/// Modern animated scanning + reveal overlay shown directly over an image
/// while background removal runs (no bottom toast).
///
/// Uses lightweight gradients and [CustomPainter] sparkles/reticles so it
/// stays smooth at 60 fps on Android without heavy blur/refraction shaders.
class BgRemovalOverlay extends StatefulWidget {
  const BgRemovalOverlay({super.key, this.revealing = false});

  /// Switches the overlay from the continuous scan phase to the one-shot
  /// luminous reveal sweep once the cut-out image is swapped in.
  final bool revealing;

  @override
  State<BgRemovalOverlay> createState() => _BgRemovalOverlayState();
}

class _BgRemovalOverlayState extends State<BgRemovalOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _enterCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  )..forward();

  late final CurvedAnimation _enterFade = CurvedAnimation(
    parent: _enterCtrl,
    curve: Curves.easeOutCubic,
  );

  late final AnimationController _scanCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2100),
  )..repeat();

  late final AnimationController _ambientCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3800),
  )..repeat();

  late final AnimationController _revealCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );

  @override
  void initState() {
    super.initState();
    if (widget.revealing) {
      _revealCtrl.forward();
    }
  }

  @override
  void didUpdateWidget(covariant BgRemovalOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revealing && !oldWidget.revealing) {
      _revealCtrl.forward(from: 0);
    } else if (!widget.revealing && oldWidget.revealing) {
      _revealCtrl.reset();
      if (!_scanCtrl.isAnimating) _scanCtrl.repeat();
    }
  }

  @override
  void dispose() {
    _enterFade.dispose();
    _enterCtrl.dispose();
    _scanCtrl.dispose();
    _ambientCtrl.dispose();
    _revealCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ClipRect(
        child: FadeTransition(
          opacity: _enterFade,
          child: AnimatedBuilder(
            animation: Listenable.merge([
              _scanCtrl,
              _ambientCtrl,
              _revealCtrl,
            ]),
            builder: (context, _) {
              final scan = _scanCtrl.value;
              final ambient = _ambientCtrl.value;
              final revealRaw = _revealCtrl.value;
              final reveal = Curves.easeOutCubic.transform(revealRaw);
              final isRevealing = widget.revealing;

              // Overlay fades smoothly out across the tail of the reveal pass.
              final scrimFade = isRevealing
                  ? (1.0 - Curves.easeInOut.transform(revealRaw)).clamp(
                      0.0,
                      1.0,
                    )
                  : 1.0;

              return Stack(
                fit: StackFit.expand,
                children: [
                  // Soft darkened frosted wash + drifting iridescent aurora.
                  CustomPaint(
                    painter: _AuroraScanPainter(
                      scan: scan,
                      ambient: ambient,
                      reveal: reveal,
                      isRevealing: isRevealing,
                      scrimFade: scrimFade,
                    ),
                  ),
                  // Subtle corner AI detection reticle.
                  CustomPaint(
                    painter: _ReticlePainter(
                      ambient: ambient,
                      reveal: reveal,
                      isRevealing: isRevealing,
                    ),
                  ),
                  // Compact floating status pill.
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _StatusPill(
                          ambient: ambient,
                          isRevealing: isRevealing,
                          revealRaw: revealRaw,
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

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.ambient,
    required this.isRevealing,
    required this.revealRaw,
  });

  final double ambient;
  final bool isRevealing;
  final double revealRaw;

  @override
  Widget build(BuildContext context) {
    final pulse = 0.5 + 0.5 * math.sin(ambient * math.pi * 4);
    final pillOpacity = isRevealing
        ? (1.0 - ((revealRaw - 0.55) / 0.45).clamp(0.0, 1.0))
        : 1.0;
    final pillScale = isRevealing ? 1.0 + 0.04 * (1.0 - revealRaw) : 1.0;

    return Opacity(
      opacity: pillOpacity,
      child: Transform.scale(
        scale: pillScale,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xC2111214),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: Colors.white.withValues(alpha: isRevealing ? 0.34 : 0.2),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.9, end: 1).animate(anim),
                child: child,
              ),
            ),
            child: isRevealing
                ? const Row(
                    key: ValueKey('bg-done'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        TablerIcons.check,
                        size: 14,
                        color: Color(0xFF4ADE80),
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Done',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  )
                : Row(
                    key: const ValueKey('bg-scanning'),
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.9 + 0.18 * pulse,
                        child: Transform.rotate(
                          angle: math.sin(ambient * math.pi * 2) * 0.25,
                          child: ShaderMask(
                            blendMode: BlendMode.srcIn,
                            shaderCallback: (bounds) => const LinearGradient(
                              colors: [
                                Color(0xFF7DD3FC),
                                Color(0xFFC4B5FD),
                                Color(0xFFFDA4AF),
                              ],
                            ).createShader(bounds),
                            child: const Icon(
                              TablerIcons.sparkles,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 7),
                      const Text(
                        'Removing background',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _AuroraScanPainter extends CustomPainter {
  const _AuroraScanPainter({
    required this.scan,
    required this.ambient,
    required this.reveal,
    required this.isRevealing,
    required this.scrimFade,
  });

  final double scan;
  final double ambient;
  final double reveal;
  final bool isRevealing;
  final double scrimFade;

  static const _sparkles = <(double x, double y, double phase, double size)>[
    (0.18, 0.22, 0.0, 6.0),
    (0.82, 0.19, 0.27, 5.0),
    (0.32, 0.56, 0.52, 4.5),
    (0.72, 0.48, 0.14, 6.5),
    (0.24, 0.78, 0.76, 5.0),
    (0.78, 0.74, 0.39, 5.5),
    (0.52, 0.30, 0.64, 4.0),
    (0.46, 0.82, 0.88, 4.5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final w = size.width;
    final h = size.height;
    final baseRadius = math.max(w, h);

    if (scrimFade > 0.01) {
      // Base subtle dim scrim keeps the scan luminous on both light & dark photos.
      canvas.drawRect(
        rect,
        Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.20 * scrimFade),
      );

      // Drifting iridescent radial glow blobs.
      final a1 = ambient * math.pi * 2;
      final blobs = [
        (
          center: Offset(
            w * (0.28 + 0.18 * math.cos(a1)),
            h * (0.30 + 0.16 * math.sin(a1)),
          ),
          color: const Color(0xFF38BDF8),
          alpha: 0.22 * scrimFade,
        ),
        (
          center: Offset(
            w * (0.72 + 0.16 * math.sin(a1 + 1.4)),
            h * (0.48 + 0.18 * math.cos(a1 + 0.8)),
          ),
          color: const Color(0xFF818CF8),
          alpha: 0.20 * scrimFade,
        ),
        (
          center: Offset(
            w * (0.45 + 0.22 * math.cos(a1 + 2.6)),
            h * (0.75 + 0.12 * math.sin(a1 + 2.1)),
          ),
          color: const Color(0xFFF43F5E),
          alpha: 0.16 * scrimFade,
        ),
      ];

      for (final b in blobs) {
        final r = baseRadius * 0.62;
        final paint = Paint()
          ..shader = RadialGradient(
            colors: [
              b.color.withValues(alpha: b.alpha),
              b.color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: b.center, radius: r));
        canvas.drawRect(rect, paint);
      }
    }

    if (isRevealing) {
      // One-shot glowing reveal sweep across the freshly cut-out image.
      final beamY = h * reveal;
      final beamFade = (1.0 - reveal).clamp(0.0, 1.0);
      final trailH = h * 0.24;
      final sweepRect = Rect.fromLTWH(0, beamY - trailH, w, trailH + 10);
      final sweepPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0),
            const Color(0xFF818CF8).withValues(alpha: 0.22 * beamFade),
            const Color(0xFF7DD3FC).withValues(alpha: 0.42 * beamFade),
            Colors.white.withValues(alpha: 0.85 * beamFade),
            Colors.white.withValues(alpha: 0),
          ],
          stops: const [0.0, 0.42, 0.78, 0.94, 1.0],
        ).createShader(sweepRect);
      canvas.drawRect(sweepRect, sweepPaint);

      // Crisp 2px flash line at the reveal wavefront.
      final linePaint = Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0.1 * beamFade),
            Colors.white.withValues(alpha: 0.95 * beamFade),
            const Color(0xFF7DD3FC).withValues(alpha: 0.95 * beamFade),
            Colors.white.withValues(alpha: 0.1 * beamFade),
          ],
        ).createShader(Rect.fromLTWH(0, beamY - 1, w, 2))
        ..strokeWidth = 2.2;
      canvas.drawLine(Offset(0, beamY), Offset(w, beamY), linePaint);

      // Subtle expanding shimmer sparkles along the reveal pass.
      for (final sp in _sparkles) {
        final dist = ((beamY / math.max(1.0, h)) - sp.$2).abs();
        final twinkle = (1.0 - dist * 4.5).clamp(0.0, 1.0) * beamFade;
        if (twinkle <= 0.02) continue;
        _drawSparkle(
          canvas,
          Offset(w * sp.$1, h * sp.$2),
          sp.$4 * (0.8 + 0.6 * twinkle),
          twinkle,
        );
      }
      return;
    }

    // Continuous smooth scan pass (top -> bottom with soft edge fade).
    final easedScan = Curves.easeInOutSine.transform(scan);
    final beamY = -h * 0.14 + (h * 1.28) * easedScan;
    final edgeFade = (math.sin(scan * math.pi)).clamp(0.0, 1.0);

    // Wide trailing glow behind the scan edge.
    final auraH = h * 0.28;
    final auraRect = Rect.fromLTWH(0, beamY - auraH, w, auraH + h * 0.06);
    final auraPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0),
          const Color(0xFF818CF8).withValues(alpha: 0.18 * edgeFade),
          const Color(0xFF38BDF8).withValues(alpha: 0.34 * edgeFade),
          Colors.white.withValues(alpha: 0.55 * edgeFade),
          Colors.white.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.40, 0.72, 0.86, 1.0],
      ).createShader(auraRect);
    canvas.drawRect(auraRect, auraPaint);

    // Razor-crisp glowing leading scan line.
    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFF7DD3FC).withValues(alpha: 0.0),
          const Color(0xFF7DD3FC).withValues(alpha: 0.9 * edgeFade),
          Colors.white.withValues(alpha: 0.98 * edgeFade),
          const Color(0xFFFDA4AF).withValues(alpha: 0.9 * edgeFade),
          const Color(0xFFFDA4AF).withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(Rect.fromLTWH(0, beamY - 1, w, 2))
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, beamY), Offset(w, beamY), linePaint);

    // Soft diagonal sheen gliding slowly across the image.
    final sheenX = -w * 0.5 + (w * 2.0) * ambient;
    final sheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0),
          Colors.white.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTWH(sheenX, 0, w * 0.45, h));
    canvas.drawRect(rect, sheenPaint);

    // Gentle twinkling 4-point star sparkles.
    for (final sp in _sparkles) {
      final wave = 0.5 + 0.5 * math.sin((ambient + sp.$3) * math.pi * 2);
      final alpha = math.pow(wave, 2.2).toDouble() * 0.85;
      if (alpha <= 0.05) continue;
      final driftY = math.sin((ambient + sp.$3) * math.pi * 2) * 3.0;
      _drawSparkle(
        canvas,
        Offset(w * sp.$1, h * sp.$2 + driftY),
        sp.$4 * (0.65 + 0.55 * wave),
        alpha,
      );
    }
  }

  void _drawSparkle(Canvas canvas, Offset c, double r, double alpha) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = Colors.white.withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(covariant _AuroraScanPainter old) =>
      old.scan != scan ||
      old.ambient != ambient ||
      old.reveal != reveal ||
      old.isRevealing != isRevealing ||
      old.scrimFade != scrimFade;
}

class _ReticlePainter extends CustomPainter {
  const _ReticlePainter({
    required this.ambient,
    required this.reveal,
    required this.isRevealing,
  });

  final double ambient;
  final double reveal;
  final bool isRevealing;

  @override
  void paint(Canvas canvas, Size size) {
    final shortSide = math.min(size.width, size.height);
    if (shortSide < 36) return;

    final breathe = 0.5 + 0.5 * math.sin(ambient * math.pi * 4);
    final inset = isRevealing
        ? 8.0 - 6.0 * reveal
        : 8.0 + 3.0 * breathe;
    final len = (shortSide * 0.14).clamp(10.0, 26.0);
    final alpha = isRevealing
        ? (0.85 * (1.0 - reveal)).clamp(0.0, 1.0)
        : 0.45 + 0.35 * breathe;

    final paint = Paint()
      ..color = Colors.white.withValues(alpha: alpha)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final l = inset;
    final t = inset;
    final r = size.width - inset;
    final b = size.height - inset;
    const rad = 5.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(l, t + len)
        ..lineTo(l, t + rad)
        ..quadraticBezierTo(l, t, l + rad, t)
        ..lineTo(l + len, t),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(r - len, t)
        ..lineTo(r - rad, t)
        ..quadraticBezierTo(r, t, r, t + rad)
        ..lineTo(r, t + len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(l, b - len)
        ..lineTo(l, b - rad)
        ..quadraticBezierTo(l, b, l + rad, b)
        ..lineTo(l + len, b),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(r - len, b)
        ..lineTo(r - rad, b)
        ..quadraticBezierTo(r, b, r, b - rad)
        ..lineTo(r, b - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _ReticlePainter old) =>
      old.ambient != ambient ||
      old.reveal != reveal ||
      old.isRevealing != isRevealing;
}
