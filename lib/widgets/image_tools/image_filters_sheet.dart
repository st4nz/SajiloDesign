import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/editor_element.dart';
import '../element_image.dart';
import '../element_style_helpers.dart';
import '../glass_surface.dart';

/// Reusable Filters sheet showing the user's real image previewed with every
/// preset in a horizontal swipeable carousel.
class ImageFiltersSheet extends StatefulWidget {
  const ImageFiltersSheet({
    super.key,
    required this.element,
    required this.onToggle,
    this.onClose,
  });

  final EditorElement element;
  final ValueChanged<VoidCallback> onToggle;
  final VoidCallback? onClose;

  static Future<void> show(
    BuildContext context, {
    required EditorElement element,
    required ValueChanged<VoidCallback> onToggle,
  }) {
    return showAppSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      dismissible: true,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => SingleChildScrollView(
        child: ImageFiltersSheet(element: element, onToggle: onToggle),
      ),
    );
  }

  @override
  State<ImageFiltersSheet> createState() => _ImageFiltersSheetState();
}

class _ImageFiltersSheetState extends State<ImageFiltersSheet> {
  bool _matchesPreset(ImageFilterPreset p, EditorElement e) =>
      (e.brightness - p.brightness).abs() < 0.01 &&
      (e.contrast - p.contrast).abs() < 0.01 &&
      (e.saturation - p.saturation).abs() < 0.01 &&
      (e.temperature - p.temperature).abs() < 0.01 &&
      (e.tint - p.tint).abs() < 0.01 &&
      (e.vignette - p.vignette).abs() < 0.01 &&
      e.duotoneColor == p.duotoneColor;

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final path = e.imagePath;
    final theme = Theme.of(context);

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text('Filters', style: theme.textTheme.titleLarge),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: imageFilterPresets.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final preset = imageFilterPresets[i];
                    final selected = _matchesPreset(preset, e);
                    final matrix = presetColorMatrix(preset);
                    final thumbCacheWidth =
                        (74 * MediaQuery.devicePixelRatioOf(context))
                            .round()
                            .clamp(96, 512);
                    Widget thumb = path != null && path.isNotEmpty
                        ? ElementImage(
                            path: path,
                            width: 74,
                            height: 74,
                            cacheWidth: thumbCacheWidth,
                          )
                        : Container(
                            width: 74,
                            height: 74,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [Color(0xFFC5EBFF), Color(0xFF7FA30E)],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          );
                    if (matrix != null) {
                      thumb = ColorFiltered(
                        colorFilter: ColorFilter.matrix(matrix),
                        child: thumb,
                      );
                    }
                    return InkWell(
                      key: ValueKey('filter-${preset.id}'),
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        widget.onToggle(() {
                          preset.applyTo(e);
                          e.highlights = 0;
                          e.shadows = 0;
                          e.whites = 0;
                          e.blacks = 0;
                          e.vibrance = 0;
                          e.sharpness = 0;
                          e.clarity = 0;
                        });
                        setState(() {});
                      },
                      child: SizedBox(
                        width: 78,
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: selected
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                            .colorScheme
                                            .outlineVariant,
                                  width: selected ? 2.2 : 1,
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: SizedBox(
                                  width: 70,
                                  height: 70,
                                  child: thumb,
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              preset.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: selected
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
