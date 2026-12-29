import 'package:flutter/material.dart';

/// Shared empty-state illustration block used across Home/Templates/Library,
/// More sub-pages, and editor sheets. Renders a transparent frosted-glass PNG
/// over a soft luminous halo with a gentle entrance animation.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.imageAsset,
    required this.title,
    this.message,
    this.action,
    this.compact = false,
  });

  final String imageAsset;
  final String title;
  final String? message;
  final Widget? action;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final artSize = compact ? 128.0 : 184.0;

    return Center(
      child: Padding(
        padding: compact
            ? const EdgeInsets.symmetric(horizontal: 24, vertical: 20)
            : const EdgeInsets.fromLTRB(32, 8, 32, 36),
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
          builder: (context, t, child) => Transform.translate(
            offset: Offset(0, 10.0 * (1.0 - t)),
            child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: artSize,
                height: artSize,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: theme.brightness == Brightness.dark
                              ? [
                                  Colors.white.withValues(alpha: 0.09),
                                  Colors.white.withValues(alpha: 0.03),
                                  Colors.white.withValues(alpha: 0.0),
                                ]
                              : [
                                  Colors.white.withValues(alpha: 0.78),
                                  Colors.white.withValues(alpha: 0.25),
                                  Colors.white.withValues(alpha: 0.0),
                                ],
                          stops: const [0.0, 0.55, 1.0],
                        ),
                      ),
                      child: SizedBox(width: artSize, height: artSize),
                    ),
                    Image.asset(
                      imageAsset,
                      width: artSize,
                      height: artSize,
                      cacheWidth:
                          (artSize * MediaQuery.devicePixelRatioOf(context))
                              .round()
                              .clamp(128, 512),
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
              SizedBox(height: compact ? 6 : 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style:
                    (compact
                            ? theme.textTheme.titleMedium
                            : theme.textTheme.titleLarge)
                        ?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                        ),
              ),
              if (message != null) ...[
                const SizedBox(height: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 264),
                  child: Text(
                    message!,
                    textAlign: TextAlign.center,
                    style:
                        (compact
                                ? theme.textTheme.bodySmall
                                : theme.textTheme.bodyMedium)
                            ?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                              height: 1.48,
                            ),
                  ),
                ),
              ],
              if (action != null) ...[
                SizedBox(height: compact ? 16 : 22),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
