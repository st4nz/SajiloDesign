import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

/// Compact translucent circular favorite toggle for template previews.
class FavoriteTemplateButton extends StatelessWidget {
  const FavoriteTemplateButton({
    super.key,
    required this.isFavorite,
    required this.onTap,
  });

  final bool isFavorite;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Tooltip(
      message: isFavorite ? 'Remove from favorites' : 'Save to favorites',
      child: Material(
        color: isFavorite
            ? Colors.white.withValues(alpha: .94)
            : Colors.black.withValues(alpha: .36),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              TablerIcons.heart,
              size: 15,
              color: isFavorite ? theme.colorScheme.primary : Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
