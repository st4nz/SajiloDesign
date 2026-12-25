import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/editor_element.dart';

/// Reusable Flip sheet offering Flip horizontal and Flip vertical toggles.
class ImageFlipSheet extends StatefulWidget {
  const ImageFlipSheet({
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
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => ImageFlipSheet(element: element, onToggle: onToggle),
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
    final fg = active ? const Color(0xFFD62828) : const Color(0xFF111214);
    return Expanded(
      child: Material(
        color: active
            ? const Color(0xFFD62828).withValues(alpha: 0.10)
            : const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 26, color: fg),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 44),
                  const Expanded(
                    child: Center(
                      child: Text(
                        'Flip',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111214),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Done',
                    onPressed: () {
                      final close = widget.onClose;
                      if (close != null) {
                        close();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(LucideIcons.check),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _flipButton(
                    key: const ValueKey('flip-horizontal-button'),
                    icon: LucideIcons.flipHorizontal2,
                    label: 'Flip horizontal',
                    active: e.flipX,
                    onTap: () {
                      widget.onToggle(() => e.flipX = !e.flipX);
                      setState(() {});
                    },
                  ),
                  const SizedBox(width: 12),
                  _flipButton(
                    key: const ValueKey('flip-vertical-button'),
                    icon: LucideIcons.arrowUpDown,
                    label: 'Flip vertical',
                    active: e.flipY,
                    onTap: () {
                      widget.onToggle(() => e.flipY = !e.flipY);
                      setState(() {});
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
