import 'package:flutter/material.dart';

import '../../models/draft.dart';
import '../../services/version_store.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/empty_state_view.dart';

/// Shows the saved versions of draft [draftId] as a vertical timeline with
/// relative timestamps (e.g. "1 minute ago"). [onRestore] applies a chosen
/// version to the canvas.
Future<void> showVersionHistorySheet(
  BuildContext context, {
  required String draftId,
  required void Function(Draft) onRestore,
  DateTime Function()? clock,
}) async {
  final versions = await VersionStore.load(draftId);
  if (!context.mounted) return;
  final now = (clock ?? DateTime.now)();
  final newestFirst = versions.reversed.toList();
  await showCanvasModalPopup<void>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Version history',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (newestFirst.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    await VersionStore.clear(draftId);
                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Clear'),
                ),
            ],
          ),
        ),
        Divider(height: 1, thickness: 1, color: scheme.outlineVariant),
        Expanded(
          child: newestFirst.isEmpty
              ? const EmptyStateView(
                  imageAsset: 'assets/empty/history.webp',
                  title: 'No saved versions yet.',
                  message: 'Snapshots save automatically as you edit.',
                  compact: true,
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 12, 16, 20),
                  itemCount: newestFirst.length,
                  itemBuilder: (context, i) => _VersionTimelineRow(
                    version: newestFirst[i],
                    now: now,
                    isFirst: i == 0,
                    isLast: i == newestFirst.length - 1,
                    onTap: () {
                      Navigator.pop(context);
                      onRestore(newestFirst[i].draft);
                    },
                  ),
                ),
        ),
      ],
    );
    },
  );
}

class _VersionTimelineRow extends StatelessWidget {
  const _VersionTimelineRow({
    required this.version,
    required this.now,
    required this.isFirst,
    required this.isLast,
    required this.onTap,
  });

  final DraftVersion version;
  final DateTime now;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final railColor = scheme.outlineVariant;
    final haloColor = isDark
        ? const Color(0xFF4C1D1D)
        : const Color(0xFFFEE2E2);
    final badgeTextColor = isDark
        ? const Color(0xFFFCA5A5)
        : const Color(0xFFB91C1C);
    final relative = formatVersionRelativeTime(version.savedAt, now: now);
    final exact = _formatExactTime(version.savedAt, now: now);
    final elCount = version.draft.elements.length;
    final elLabel = '$elCount ${elCount == 1 ? 'element' : 'elements'}';

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                SizedBox(
                  height: 16,
                  child: isFirst
                      ? null
                      : Center(
                          child: SizedBox(
                            width: 1.5,
                            height: double.infinity,
                            child: ColoredBox(color: railColor),
                          ),
                        ),
                ),
                isFirst
                    ? Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: haloColor,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: scheme.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: scheme.onSurfaceVariant,
                            width: 2,
                          ),
                        ),
                      ),
                Expanded(
                  child: isLast
                      ? const SizedBox.shrink()
                      : Center(
                          child: SizedBox(
                            width: 1.5,
                            height: double.infinity,
                            child: ColoredBox(color: railColor),
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 10, 8, 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              relative,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: isFirst
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$exact • $elLabel • ${version.draft.sizeLabel}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      isFirst
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: haloColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'Latest',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: badgeTextColor,
                                ),
                              ),
                            )
                          : Text(
                              'Restore',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Formats [savedAt] relative to [now], e.g. "Just now", "1 minute ago",
/// "5 minutes ago", "2 hours ago", "Yesterday", or "3 days ago".
String formatVersionRelativeTime(DateTime savedAt, {DateTime? now}) {
  final ref = (now ?? DateTime.now()).toLocal();
  final local = savedAt.toLocal();
  final diff = ref.difference(local);
  if (diff.isNegative || diff.inSeconds < 60) return 'Just now';
  if (diff.inMinutes == 1) return '1 minute ago';
  if (diff.inMinutes < 60) return '${diff.inMinutes} minutes ago';
  if (diff.inHours == 1) return '1 hour ago';
  if (diff.inHours < 24) return '${diff.inHours} hours ago';
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return '${diff.inDays} days ago';
  final weeks = diff.inDays ~/ 7;
  if (weeks == 1) return '1 week ago';
  if (weeks < 5) return '$weeks weeks ago';
  return '${local.day}/${local.month}/${local.year}';
}

String _formatExactTime(DateTime savedAt, {required DateTime now}) {
  final ref = now.toLocal();
  final local = savedAt.toLocal();
  final hh = local.hour.toString().padLeft(2, '0');
  final mm = local.minute.toString().padLeft(2, '0');
  final sameDay =
      ref.year == local.year &&
      ref.month == local.month &&
      ref.day == local.day;
  if (sameDay) return 'Today, $hh:$mm';
  final yesterday = ref.subtract(const Duration(days: 1));
  final isYesterday =
      yesterday.year == local.year &&
      yesterday.month == local.month &&
      yesterday.day == local.day;
  if (isYesterday) return 'Yesterday, $hh:$mm';
  return '${local.day}/${local.month}, $hh:$mm';
}
