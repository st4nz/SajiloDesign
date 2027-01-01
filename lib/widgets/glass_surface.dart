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

/// Pill search bar decoration with a subtle crimson border and soft outer glow.
/// Multiply alphas directly via [alpha] so scroll-collapsing headers avoid
/// allocating an offscreen `Opacity` layer.
BoxDecoration glowSearchBarDecoration(
  ThemeData theme, {
  bool focused = false,
  double alpha = 1.0,
}) {
  final isDark = theme.brightness == Brightness.dark;
  final primary = theme.colorScheme.primary;
  final borderAlpha = isDark
      ? (focused ? 0.56 : 0.34)
      : (focused ? 0.48 : 0.28);
  final glowAlpha = isDark
      ? (focused ? 0.26 : 0.16)
      : (focused ? 0.20 : 0.14);
  final depthAlpha = isDark
      ? (focused ? 0.24 : 0.18)
      : (focused ? 0.06 : 0.04);

  return BoxDecoration(
    color: theme.colorScheme.surfaceContainer.withValues(alpha: alpha),
    borderRadius: BorderRadius.circular(999),
    border: Border.all(
      color: primary.withValues(alpha: borderAlpha * alpha),
      width: focused ? 1.35 : 1.05,
    ),
    boxShadow: [
      BoxShadow(
        color: primary.withValues(alpha: glowAlpha * alpha),
        blurRadius: isDark ? (focused ? 22 : 18) : (focused ? 26 : 22),
        spreadRadius: isDark ? 0.0 : (focused ? 1.0 : 0.4),
      ),
      BoxShadow(
        color: Colors.black.withValues(alpha: depthAlpha * alpha),
        blurRadius: 10,
        offset: const Offset(0, 3),
      ),
    ],
  );
}

/// Ambient atmospheric backdrop behind [GlassScaffold] screens with dual
/// top-corner crimson/warm-coral radial glows fading smoothly into the surface.
/// Pure `DecoratedBox` gradients inside a `RepaintBoundary` (zero shaders).
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? const [
                        Color(0xFF141518),
                        Color(0xFF141518),
                        Color(0xFF101114),
                      ]
                    : const [
                        Color(0xFFFFF8F6),
                        Color(0xFFFFFFFF),
                        Color(0xFFF6F7FA),
                      ],
                stops: const [0.0, 0.42, 1.0],
              ),
            ),
          ),
          // Top-left warm coral-ember glow.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-1.0, -1.0),
                radius: isDark ? 1.05 : 1.15,
                colors: isDark
                    ? const [
                        Color(0x619A3412),
                        Color(0x267C2D12),
                        Color(0x00141518),
                      ]
                    : const [
                        Color(0x88FFAA80),
                        Color(0x36FFD6C4),
                        Color(0x00FFFFFF),
                      ],
                stops: const [0.0, 0.46, 0.92],
              ),
            ),
          ),
          // Top-right SajiloDesign crimson-rose glow.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.0, -0.96),
                radius: isDark ? 1.05 : 1.15,
                colors: isDark
                    ? const [
                        Color(0x5CDC2626),
                        Color(0x248F1D1D),
                        Color(0x00141518),
                      ]
                    : const [
                        Color(0x60EF4444),
                        Color(0x28FCA5A5),
                        Color(0x00FFFFFF),
                      ],
                stops: const [0.0, 0.48, 0.94],
              ),
            ),
          ),
          // Subtle top-center bridge so both corners blend seamlessly.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -1.12),
                radius: isDark ? 0.85 : 0.95,
                colors: isDark
                    ? const [
                        Color(0x1F8F1D1D),
                        Color(0x00141518),
                      ]
                    : const [
                        Color(0x45FFE4E6),
                        Color(0x00FFFFFF),
                      ],
                stops: const [0.0, 0.88],
              ),
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

/// Uniform top corner radius for all bottom sheets, matching Canva's sheet
/// geometry (flush bottom, full width, crisp top corners).
const double kAppSheetTopRadius = 20;

/// Shows a full-width, flush-bottom modal sheet matching Canva's bottom sheets
/// (zero horizontal or bottom margin, flat bottom corners, uniform top radius).
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  Set<GlassSheetDetent> detents = const {GlassSheetDetent.fitted},
  GlassSheetState initialState = GlassSheetState.half,
  double halfSize = 0.525,
  double? fullSize,
  Color? barrierColor,
  bool dismissible = true,
  Color? expandedColor,
  Color? expandedDarkColor,
  GlassSurfaceStyle surfaceStyle = GlassSurfaceStyle.solid,
}) {
  return GlassModalSheet.show<T>(
    context: context,
    builder: builder,
    detents: detents,
    initialState: initialState,
    halfSize: halfSize,
    fullSize: fullSize,
    barrierColor: barrierColor,
    dismissible: dismissible,
    expandedColor: expandedColor,
    expandedDarkColor: expandedDarkColor,
    surfaceStyle: surfaceStyle,
    horizontalMargin: 0,
    bottomMargin: 0,
    topBorderRadius: kAppSheetTopRadius,
    bottomBorderRadius: 0,
    fullTopBorderRadius: kAppSheetTopRadius,
    fullBottomBorderRadius: 0,
    dragIndicatorWidth: 40,
    dragIndicatorHeight: 4,
    dragIndicatorTopPadding: 8,
  );
}

/// Content card helper obeying liquid_glass_widgets Rule 1:
/// scrolling content cards use [GlassSurfaceStyle.solid] with zero shader cost.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = 20,
    this.padding,
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;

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
