import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Canva-style animated brand splash on the SajiloDesign crimson gradient,
/// using bundled Kalam (expressive script) and Poppins typography.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.animation});

  final Animation<double>? animation;

  @override
  Widget build(BuildContext context) {
    final t = animation ?? const AlwaysStoppedAnimation<double>(1.0);
    final entrance = CurvedAnimation(
      parent: t,
      curve: const Interval(0.0, 0.58, curve: Curves.easeOutBack),
    );
    final fade = CurvedAnimation(
      parent: t,
      curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
    );
    final dotPop = CurvedAnimation(
      parent: t,
      curve: const Interval(0.32, 0.72, curve: Curves.easeOutBack),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        body: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF8F1D1D), Color(0xFFD62828), Color(0xFFEF4444)],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Subtle ambient highlight for depth without heavy shaders.
              Positioned(
                top: -120,
                right: -90,
                child: IgnorePointer(
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: -140,
                left: -100,
                child: IgnorePointer(
                  child: Container(
                    width: 340,
                    height: 340,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.black.withValues(alpha: 0.08),
                    ),
                  ),
                ),
              ),
              Center(
                child: AnimatedBuilder(
                  animation: t,
                  builder: (context, child) {
                    final scale = 0.86 + 0.14 * entrance.value;
                    final dy = 18.0 * (1.0 - entrance.value.clamp(0.0, 1.0));
                    return FadeTransition(
                      opacity: fade,
                      child: Transform.translate(
                        offset: Offset(0, dy),
                        child: Transform.scale(scale: scale, child: child),
                      ),
                    );
                  },
                  child: RepaintBoundary(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Transform.rotate(
                              angle: -0.04,
                              child: Text(
                                'सजिलो',
                                style: TextStyle(
                                  fontFamily: 'Kalam',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 54,
                                  height: 1.05,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withValues(alpha: 0.18),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            AnimatedBuilder(
                              animation: dotPop,
                              builder: (context, child) => Transform.scale(
                                scale: 0.90 + 0.10 * dotPop.value,
                                child: child,
                              ),
                              child: Text(
                                'Design.',
                                style: TextStyle(
                                  fontFamily: 'Poppins',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 44,
                                  letterSpacing: -1.0,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black.withValues(alpha: 0.16),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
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

/// Shows [SplashScreen] for [duration], then swaps in [child].
///
/// Uses an [AnimationController] rather than a timer so widget tests can
/// advance through it with `pumpAndSettle`.
class SplashGate extends StatefulWidget {
  const SplashGate({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1150),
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
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: child,
      ),
      child: _done
          ? KeyedSubtree(key: const ValueKey('app'), child: widget.child)
          : KeyedSubtree(
              key: const ValueKey('splash'),
              child: SplashScreen(animation: _controller),
            ),
    );
  }
}
