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
    builder: (context) => Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 10),
          child: Row(
            children: [
              const Expanded(
                child: Text(
                  'Version history',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                    color: Color(0xFF111214),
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
        const Divider(height: 1, thickness: 1, color: Color(0xFFECEEF2)),
        Expanded(
          child: newestFirst.isEmpty
              ? const EmptyStateView(
                  imageAsset: 'assets/empty/history.png',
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
    ),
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
                      : const Center(
                          child: SizedBox(
                            width: 1.5,
                            height: double.infinity,
                            child: ColoredBox(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                ),
                isFirst
                    ? Container(
                        width: 14,
                        height: 14,
                        decoration: const BoxDecoration(
                          color: Color(0xFFFEE2E2),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFFD62828),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      )
                    : Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: const Color(0xFF94A3B8),
                            width: 2,
                          ),
                        ),
                      ),
                Expanded(
                  child: isLast
                      ? const SizedBox.shrink()
                      : const Center(
                          child: SizedBox(
                            width: 1.5,
                            height: double.infinity,
                            child: ColoredBox(color: Color(0xFFE2E8F0)),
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
                                color: const Color(0xFF111214),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '$exact • $elLabel • ${version.draft.sizeLabel}',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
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
                                color: const Color(0xFFFEE2E2),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Latest',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFB91C1C),
                                ),
                              ),
                            )
                          : const Text(
                              'Restore',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFF475569),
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
