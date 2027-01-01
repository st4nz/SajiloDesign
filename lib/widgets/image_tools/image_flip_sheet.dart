import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/editor_element.dart';
import '../glass_surface.dart';

/// Reusable Flip sheet offering Flip horizontal and Flip vertical toggles.
class ImageFlipSheet extends StatefulWidget {
  const ImageFlipSheet({
    super.key,
    required this.element,
    required this.onToggle,
    this.onClose,
    this.inline = false,
  });

  final EditorElement element;
  final ValueChanged<VoidCallback> onToggle;
  final VoidCallback? onClose;

  /// When true, renders as a compact floating card above the selection bar
  /// matching `NudgeSheet(inline: true)`.
  final bool inline;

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
        child: ImageFlipSheet(element: element, onToggle: onToggle),
      ),
    );
  }

  @override
  State<ImageFlipSheet> createState() => _ImageFlipSheetState();
}

class _ImageFlipSheetState extends State<ImageFlipSheet> {
  Widget _flipButton({
    required Key key,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final fg = active ? scheme.primary : scheme.onSurface;
    return Expanded(
      child: Material(
        color: active
            ? scheme.primary.withValues(alpha: 0.12)
            : scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: active ? scheme.primary : scheme.outlineVariant,
                width: active ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 19, color: fg),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buttonsRow(EditorElement e) {
    return Row(
      children: [
        _flipButton(
          key: const ValueKey('flip-horizontal-button'),
          icon: TablerIcons.flipHorizontal,
          label: 'Flip horizontal',
          active: e.flipX,
          onTap: () {
            widget.onToggle(() => e.flipX = !e.flipX);
            setState(() {});
          },
        ),
        const SizedBox(width: 10),
        _flipButton(
          key: const ValueKey('flip-vertical-button'),
          icon: TablerIcons.flipVertical,
          label: 'Flip vertical',
          active: e.flipY,
          onTap: () {
            widget.onToggle(() => e.flipY = !e.flipY);
            setState(() {});
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final theme = Theme.of(context);
    if (widget.inline) {
      final isDark = theme.brightness == Brightness.dark;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF20222A) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? .32 : .08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  'Flip',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _buttonsRow(e),
            ],
          ),
        ),
      );
    }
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
                child: Text('Flip', style: theme.textTheme.titleLarge),
              ),
              const SizedBox(height: 12),
              _buttonsRow(e),
            ],
          ),
        ),
      ),
    );
  }
}
