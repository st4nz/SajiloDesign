import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../data/mockups.dart';

/// Fitted sheet picking a mockup scene for the current canvas page.
class MockupSheet extends StatelessWidget {
  const MockupSheet({super.key, this.scenes = mockupScenes});

  final List<MockupScene> scenes;

  static Future<MockupScene?> show(
    BuildContext context, {
    List<MockupScene> scenes = mockupScenes,
  }) {
    return GlassModalSheet.show<MockupScene>(
      context: context,
      barrierColor: Colors.transparent,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (_) => MockupSheet(scenes: scenes),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final single = scenes.length == 1;
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Text(
                  'Mockup',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text(
                  'Place your design in a scene',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF64748B),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (single)
                Center(
                  child: SizedBox(
                    width: 230,
                    height: 258,
                    child: _MockupCard(
                      scene: scenes.first,
                      onTap: () => Navigator.of(context).pop(scenes.first),
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: scenes.length,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.92,
                      ),
                  itemBuilder: (context, i) {
                    final scene = scenes[i];
                    return _MockupCard(
                      scene: scene,
                      onTap: () => Navigator.of(context).pop(scene),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MockupCard extends StatelessWidget {
  const _MockupCard({required this.scene, required this.onTap});

  final MockupScene scene;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.06),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(17),
                child: Image.asset(
                  scene.assetPath,
                  fit: BoxFit.cover,
                  cacheWidth:
                      (1024 * MediaQuery.devicePixelRatioOf(context))
                          .round()
                          .clamp(512, 1280),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            scene.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
