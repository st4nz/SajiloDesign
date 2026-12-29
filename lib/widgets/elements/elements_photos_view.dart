import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/element_catalog.dart';
import '../../services/photo_search_service.dart';

/// Photo search tab inside the Elements sheet (Wikimedia Commons / Openverse)
/// with quick topic chips and a gallery fallback.
class ElementsPhotosView extends StatelessWidget {
  const ElementsPhotosView({
    super.key,
    required this.photos,
    required this.loading,
    required this.lastQuery,
    required this.error,
    required this.downloadingPhotoId,
    required this.onTopicSelected,
    required this.onRetry,
    required this.onSelectPhoto,
    required this.onPickGallery,
    this.scrollController,
    this.scrollPhysics,
  });

  final List<RemotePhoto> photos;
  final bool loading;
  final String lastQuery;
  final String? error;
  final String? downloadingPhotoId;
  final ValueChanged<String> onTopicSelected;
  final VoidCallback onRetry;
  final ValueChanged<RemotePhoto> onSelectPhoto;
  final VoidCallback onPickGallery;
  final ScrollController? scrollController;
  final ScrollPhysics? scrollPhysics;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      controller: scrollController,
      physics: scrollPhysics,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photoTopicChips.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, i) {
              if (i == 0) {
                return ActionChip(
                  avatar: const Icon(TablerIcons.libraryPhoto, size: 16),
                  label: const Text('Gallery'),
                  onPressed: onPickGallery,
                );
              }
              final topic = photoTopicChips[i - 1];
              final selected = lastQuery.toLowerCase() == topic.toLowerCase();
              return ChoiceChip(
                label: Text(topic),
                selected: selected,
                showCheckmark: false,
                onSelected: (_) => onTopicSelected(topic),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Free photos via Wikipedia / Openverse. Saved locally when added.',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        if (loading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (error != null && photos.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Column(
              children: [
                Text(
                  error!,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(
                        TablerIcons.refresh,
                        size: 16,
                      ),
                      label: const Text('Retry'),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: onPickGallery,
                      icon: const Icon(TablerIcons.libraryPhoto, size: 16),
                      label: const Text('Pick from gallery'),
                    ),
                  ],
                ),
              ],
            ),
          )
        else ...[
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: photos.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.25,
            ),
            itemBuilder: (context, i) {
              final photo = photos[i];
              final busy = downloadingPhotoId == photo.id;
              return ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Material(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest,
                      child: InkWell(
                        onTap: busy ? null : () => onSelectPhoto(photo),
                        child: Image.network(
                          photo.thumbnailUrl,
                          fit: BoxFit.cover,
                          // Bias upward so portrait heads aren't cropped.
                          alignment: const Alignment(0, -0.35),
                          // Grid cells are ~half the phone width; decode for
                          // that instead of the full source image.
                          cacheWidth: 640,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            );
                          },
                          errorBuilder: (_, _, _) =>
                              photo.thumbnailUrl != photo.imageUrl &&
                                  photo.imageUrl.isNotEmpty
                              ? Image.network(
                                  photo.imageUrl,
                                  fit: BoxFit.cover,
                                  alignment: const Alignment(0, -0.35),
                                  cacheWidth: 640,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      TablerIcons.photo,
                                      color: Color(0xFF9CA3AF),
                                    ),
                                  ),
                                )
                              : const Center(
                                  child: Icon(
                                    TablerIcons.photo,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (busy)
                      ColoredBox(
                        color: Colors.black.withValues(alpha: 0.4),
                        child: const Center(
                          child: SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}
