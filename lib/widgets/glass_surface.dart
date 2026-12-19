import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Shared liquid-glass optical settings tuned for SajiloDesign's light theme.
const appGlassSettings = LiquidGlassSettings(
  thickness: 16,
  blur: 12,
  glassColor: Color(0x88FFFFFF),
  lightIntensity: 0.7,
  ambientStrength: 0.25,
);

/// Soft atmospheric light backdrop so liquid-glass surfaces visibly refract
/// light and subtle crimson/slate tones instead of sitting on flat white.
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, required this.child});

  final Widget child;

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
      child: child,
    );
  }
}

/// Reusable adaptive liquid-glass card/pill surface (works on Android, iOS, and Web).
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.tint = const Color(0x88FFFFFF),
    this.padding,
    this.shadows,
  });

  final Widget child;
  final double borderRadius;
  final Color tint;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final content =
        padding != null ? Padding(padding: padding!, child: child) : child;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: shadows ??
            [
              BoxShadow(
                color: Colors.black.withValues(alpha: .06),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
      ),
      child: AdaptiveGlass(
        shape: LiquidRoundedSuperellipse(borderRadius: borderRadius),
        settings: appGlassSettings.copyWith(glassColor: tint),
        useOwnLayer: true,
        child: content,
      ),
    );
  }
}
