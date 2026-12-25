import 'package:flutter/material.dart';

/// Shared rounded-square category preview card used on Home and Templates.
class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.label,
    required this.imageAsset,
    required this.icon,
    required this.tint,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final String? imageAsset;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 90,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected
                      ? theme.colorScheme.primary
                      : Colors.black.withValues(alpha: .06),
                  width: selected ? 2.2 : 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(selected ? 15.8 : 17),
                child: imageAsset != null
                    ? Image.asset(
                        imageAsset!,
                        width: 90,
                        height: 90,
                        cacheWidth: (90 * MediaQuery.devicePixelRatioOf(context))
                            .round()
                            .clamp(90, 512),
                        fit: BoxFit.cover,
                      )
                    : Center(child: Icon(icon, color: tint, size: 32)),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                color: selected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurface,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
