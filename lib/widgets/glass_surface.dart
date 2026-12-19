import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Shared liquid-glass optical settings for floating chrome only.
const appGlassSettings = LiquidGlassSettings(
  thickness: 16,
  blur: 12,
  glassColor: Color(0x88FFFFFF),
  lightIntensity: 0.7,
  ambientStrength: 0.25,
);

/// Soft atmospheric light backdrop behind [GlassScaffold] screens so floating
/// glass chrome refracts subtle crimson/slate light instead of flat white.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFDF2F2),
            Color(0xFFF4F5F8),
            Color(0xFFEFF1F7),
            Color(0xFFF8F2F3),
          ],
          stops: [0.0, 0.35, 0.72, 1.0],
        ),
      ),
      child: child ?? const SizedBox.expand(),
    );
  }
}

/// Content card helper obeying liquid_glass_widgets Rule 1:
/// scrolling content cards use [GlassSurfaceStyle.solid] with zero shader cost.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.tint,
    this.padding,
    this.shadows,
  });

  final Widget child;
  final double borderRadius;
  final Color? tint;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    return GlassContainer.card(
      surfaceStyle: GlassSurfaceStyle.solid,
      useOwnLayer: false,
      shape: LiquidRoundedSuperellipse(borderRadius: borderRadius),
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );
  }
}
