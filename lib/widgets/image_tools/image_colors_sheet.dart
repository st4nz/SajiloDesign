import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../glass_surface.dart';

/// Compact reusable sheet showing colors extracted from a photo with 1-tap
/// Copy hex, Set canvas background, and Set image border actions.
class ImageColorsSheet extends StatefulWidget {
  const ImageColorsSheet({
    super.key,
    required this.colors,
    required this.onSetBackground,
    required this.onSetBorder,
    this.initialIndex = 0,
    this.onClose,
  });

  final List<Color> colors;
  final ValueChanged<Color> onSetBackground;
  final ValueChanged<Color> onSetBorder;
  final int initialIndex;
  final VoidCallback? onClose;

  static Future<void> show(
    BuildContext context, {
    required List<Color> colors,
    required ValueChanged<Color> onSetBackground,
    required ValueChanged<Color> onSetBorder,
    int initialIndex = 0,
  }) {
    return showAppSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      dismissible: true,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) => SingleChildScrollView(
        child: ImageColorsSheet(
          colors: colors,
          initialIndex: initialIndex,
          onSetBackground: onSetBackground,
          onSetBorder: onSetBorder,
          onClose: () => Navigator.of(sheetContext).pop(),
        ),
      ),
    );
  }

  @override
  State<ImageColorsSheet> createState() => _ImageColorsSheetState();
}

class _ImageColorsSheetState extends State<ImageColorsSheet> {
  late int _selectedIndex = widget.colors.isEmpty
      ? 0
      : widget.initialIndex.clamp(0, widget.colors.length - 1);
  bool _copied = false;

  String _hex(Color c) {
    final argb = c.toARGB32();
    return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    final selected = colors.isEmpty
        ? null
        : colors[_selectedIndex.clamp(0, colors.length - 1)];

    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Text(
                  'Photo colors',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),
              if (colors.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Text(
                    'No colors found for this photo yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF6B7280)),
                  ),
                )
              else ...[
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (var i = 0; i < colors.length; i++)
                      GestureDetector(
                        onTap: () => setState(() {
                          _selectedIndex = i;
                          _copied = false;
                        }),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: colors[i],
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: i == _selectedIndex
                                      ? Theme.of(context).colorScheme.onSurface
                                      : Theme.of(context)
                                            .colorScheme
                                            .onSurface
                                            .withValues(alpha: 0.2),
                                  width: i == _selectedIndex ? 2.5 : 1,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _hex(colors[i]),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                fontWeight: i == _selectedIndex
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          widget.onSetBackground(selected!);
                          (widget.onClose ?? () => Navigator.of(context).pop())();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onSurface,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Set BG',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          widget.onSetBorder(selected!);
                          (widget.onClose ?? () => Navigator.of(context).pop())();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context)
                              .colorScheme
                              .onSurface,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Set border',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(
                          ClipboardData(text: _hex(selected!)),
                        );
                        if (mounted) setState(() => _copied = true);
                      },
                      icon: Icon(
                        _copied ? TablerIcons.check : TablerIcons.copy,
                        size: 16,
                      ),
                      label: Text(_copied ? 'Copied' : 'Copy'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Theme.of(context)
                            .colorScheme
                            .onSurface,
                        side: BorderSide(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
