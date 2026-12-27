import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../services/brand_kit_store.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/element_image.dart';
import '../more/brand_kit_page.dart';

/// Docked Brand Kit panel inside the canvas editor: 1-tap brand colors (to
/// recolor the page background), brand fonts (insert heading/body text), saved
/// logos (insert onto canvas), and an Edit link to manage the kit.
class BrandSheet extends StatelessWidget {
  const BrandSheet({
    super.key,
    required this.onApplyColor,
    required this.onAddHeading,
    required this.onAddBody,
    required this.onAddLogo,
  });

  final ValueChanged<Color> onApplyColor;
  final ValueChanged<String?> onAddHeading;
  final ValueChanged<String?> onAddBody;
  final ValueChanged<String> onAddLogo;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<Color> onApplyColor,
    required ValueChanged<String?> onAddHeading,
    required ValueChanged<String?> onAddBody,
    required ValueChanged<String> onAddLogo,
    bool docked = true,
  }) {
    return showCanvasModalPopup<void>(
      context: context,
      docked: docked,
      builder: (_) => BrandSheet(
        onApplyColor: onApplyColor,
        onAddHeading: onAddHeading,
        onAddBody: onAddBody,
        onAddLogo: onAddLogo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: ValueListenableBuilder<BrandKit>(
          valueListenable: BrandKitStore.notifier,
          builder: (context, kit, _) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              Row(
                children: [
                  const Icon(LucideIcons.palette, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      kit.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () {
                      Navigator.of(context, rootNavigator: true).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BrandKitPage(),
                        ),
                      );
                    },
                    icon: const Icon(LucideIcons.pencil, size: 15),
                    label: const Text('Edit'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              const Text(
                'Brand colors',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              if (kit.colors.isEmpty)
                const Text(
                  'No brand colors yet. Tap Edit to add your palette.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final c in kit.colors)
                      InkWell(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => onApplyColor(c),
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.black.withValues(alpha: 0.14),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 18),
              const Text(
                'Brand fonts',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              Material(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onAddHeading(kit.headingFont),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Text(
                      'Add a heading',
                      style: TextStyle(
                        fontFamily: kit.headingFont,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF111214),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Material(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onAddBody(kit.bodyFont),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    child: Text(
                      'Add body text',
                      style: TextStyle(
                        fontFamily: kit.bodyFont,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: const Color(0xFF111214),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Logos',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF475569),
                ),
              ),
              const SizedBox(height: 8),
              if (kit.logoPaths.isEmpty)
                const Text(
                  'No logos saved yet. Tap Edit to add logos.',
                  style: TextStyle(fontSize: 12.5, color: Color(0xFF94A3B8)),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final path in kit.logoPaths)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onAddLogo(path),
                        child: Container(
                          width: 68,
                          height: 68,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F9FB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE5E7EB)),
                          ),
                          child: ElementImage(path: path, fit: BoxFit.contain),
                        ),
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
