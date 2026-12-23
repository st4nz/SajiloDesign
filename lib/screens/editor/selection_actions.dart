import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../icons/phosphor_icons.dart';
import '../../models/editor_element.dart';
import '../../widgets/glass_surface.dart';

/// Floating contextual action bar shown when a canvas element is selected.
class SelectionActions extends StatelessWidget {
  const SelectionActions({
    super.key,
    required this.element,
    required this.onColor,
    required this.onFont,
    required this.onReplaceImage,
    required this.onImageFit,
    required this.onCrop,
    required this.cropping,
    this.onRemoveBackground,
    this.removingBackground = false,
    required this.onFontSize,
    required this.onFontSizeStart,
    required this.onFontSizeEnd,
    required this.onBold,
    required this.onItalic,
    required this.onTextAlign,
    this.onTextStyle,
    this.onEffects,
    required this.onOpacity,
    required this.onOpacityStart,
    required this.onOpacityEnd,
    required this.onAspectLock,
    required this.onAlign,
    required this.onDuplicate,
    required this.onBringFront,
    required this.onSendBack,
    required this.onDelete,
  });

  final EditorElement element;
  final VoidCallback onColor;
  final VoidCallback onFont;
  final VoidCallback onReplaceImage;
  final VoidCallback onImageFit;
  final VoidCallback onCrop;
  final bool cropping;
  final VoidCallback? onRemoveBackground;
  final bool removingBackground;
  final ValueChanged<double> onFontSize;
  final VoidCallback onFontSizeStart;
  final VoidCallback onFontSizeEnd;
  final VoidCallback onBold;
  final VoidCallback onItalic;
  final VoidCallback onTextAlign;
  final VoidCallback? onTextStyle;
  final VoidCallback? onEffects;
  final ValueChanged<double> onOpacity;
  final VoidCallback onOpacityStart;
  final VoidCallback onOpacityEnd;
  final VoidCallback onAspectLock;
  final VoidCallback onAlign;
  final VoidCallback onDuplicate;
  final VoidCallback onBringFront;
  final VoidCallback onSendBack;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: AdaptiveGlass(
        shape: const LiquidRoundedSuperellipse(borderRadius: 22),
        settings: appGlassSettings.copyWith(
          glassColor: const Color(0xAAFFFFFF),
        ),
        useOwnLayer: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (element.type == ElementType.image) ...[
                  IconButton(
                    onPressed: onReplaceImage,
                    icon: const Icon(PhosphorIconsRegular.images),
                    tooltip: 'Add or replace photo',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onImageFit,
                    icon: Icon(
                      element.imageFit == 'cover'
                          ? PhosphorIconsRegular.arrowsOutSimple
                          : PhosphorIconsRegular.arrowsInSimple,
                    ),
                    tooltip: element.imageFit == 'cover' ? 'Fill' : 'Fit',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onCrop,
                    isSelected: cropping,
                    icon: const Icon(Icons.crop),
                    tooltip: cropping ? 'Done cropping' : 'Crop',
                    iconSize: 20,
                  ),
                  if (element.imagePath != null &&
                      element.imagePath!.isNotEmpty &&
                      onRemoveBackground != null)
                    IconButton(
                      onPressed: removingBackground ? null : onRemoveBackground,
                      icon: removingBackground
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(PhosphorIconsRegular.sparkle),
                      tooltip: 'Remove background',
                      iconSize: 20,
                    ),
                ],
                IconButton(
                  onPressed: onColor,
                  icon: const Icon(PhosphorIconsRegular.paintBrush),
                  tooltip: 'Color',
                  iconSize: 20,
                ),
                if (element.type == ElementType.text) ...[
                  IconButton(
                    onPressed: onFont,
                    icon: const Icon(PhosphorIconsRegular.textAa),
                    tooltip: 'Font',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onBold,
                    isSelected: element.bold,
                    icon: const Icon(PhosphorIconsRegular.textB),
                    tooltip: 'Bold',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onItalic,
                    isSelected: element.italic,
                    icon: const Icon(PhosphorIconsRegular.textItalic),
                    tooltip: 'Italic',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onTextAlign,
                    icon: Icon(switch (element.textAlign) {
                      'left' => PhosphorIconsRegular.textAlignLeft,
                      'right' => PhosphorIconsRegular.textAlignRight,
                      _ => PhosphorIconsRegular.textAlignCenter,
                    }),
                    tooltip: 'Text align',
                    iconSize: 20,
                  ),
                  if (onTextStyle != null)
                    IconButton(
                      onPressed: onTextStyle,
                      icon: const Icon(Icons.tune_rounded),
                      tooltip: 'Text style',
                      iconSize: 20,
                    ),
                  SizedBox(
                    width: 88,
                    child: Slider(
                      value: element.fontSize.clamp(8, 120),
                      min: 8,
                      max: 120,
                      onChangeStart: (_) => onFontSizeStart(),
                      onChanged: onFontSize,
                      onChangeEnd: (_) => onFontSizeEnd(),
                    ),
                  ),
                ],
                if (element.type != ElementType.text && onEffects != null)
                  IconButton(
                    onPressed: onEffects,
                    icon: const Icon(Icons.tune_rounded),
                    tooltip: 'Effects & border',
                    iconSize: 20,
                  ),
                Tooltip(
                  message: 'Opacity',
                  child: SizedBox(
                    width: 84,
                    child: Slider(
                      value: element.opacity.clamp(0.0, 1.0),
                      onChangeStart: (_) => onOpacityStart(),
                      onChanged: onOpacity,
                      onChangeEnd: (_) => onOpacityEnd(),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onAspectLock,
                  isSelected: element.lockAspect,
                  icon: const Icon(PhosphorIconsRegular.lockSimple),
                  tooltip: 'Lock aspect ratio',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onAlign,
                  icon: const Icon(PhosphorIconsRegular.cornersOut),
                  tooltip: 'Align to canvas',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onDuplicate,
                  icon: const Icon(PhosphorIconsRegular.copy),
                  tooltip: 'Duplicate',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onBringFront,
                  icon: const Icon(PhosphorIconsRegular.selectionForeground),
                  tooltip: 'Bring to front',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onSendBack,
                  icon: const Icon(PhosphorIconsRegular.selectionBackground),
                  tooltip: 'Send to back',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(PhosphorIconsRegular.trash),
                  tooltip: 'Delete',
                  iconSize: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Contextual bar for a multi-element selection (move, group, align, order).
class MultiSelectionActions extends StatelessWidget {
  const MultiSelectionActions({
    super.key,
    required this.count,
    required this.onGroup,
    required this.onUngroup,
    required this.onAlign,
    required this.onBringFront,
    required this.onSendBack,
    required this.onDuplicate,
    required this.onDelete,
  });

  final int count;
  final VoidCallback onGroup;
  final VoidCallback onUngroup;
  final VoidCallback onAlign;
  final VoidCallback onBringFront;
  final VoidCallback onSendBack;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: AdaptiveGlass(
        shape: const LiquidRoundedSuperellipse(borderRadius: 22),
        settings: appGlassSettings.copyWith(
          glassColor: const Color(0xAAFFFFFF),
        ),
        useOwnLayer: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '$count selected',
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(onPressed: onGroup, child: const Text('Group')),
                TextButton(onPressed: onUngroup, child: const Text('Ungroup')),
                IconButton(
                  onPressed: onAlign,
                  icon: const Icon(PhosphorIconsRegular.cornersOut),
                  tooltip: 'Align selection',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onDuplicate,
                  icon: const Icon(PhosphorIconsRegular.copy),
                  tooltip: 'Duplicate',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onBringFront,
                  icon: const Icon(PhosphorIconsRegular.selectionForeground),
                  tooltip: 'Bring to front',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onSendBack,
                  icon: const Icon(PhosphorIconsRegular.selectionBackground),
                  tooltip: 'Send to back',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(PhosphorIconsRegular.trash),
                  tooltip: 'Delete',
                  iconSize: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
