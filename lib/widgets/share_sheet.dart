import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../icons/phosphor_icons.dart';

class _ShareTarget {
  const _ShareTarget({
    required this.id,
    required this.label,
    this.asset,
    this.bgColor = const Color(0xFFF3F4F6),
    this.svgColorFilter,
  });

  final String id;
  final String label;
  final String? asset;
  final Color bgColor;
  final ColorFilter? svgColorFilter;
}

const _shareTargets = <_ShareTarget>[
  _ShareTarget(
    id: 'facebook',
    label: 'Facebook',
    asset: 'assets/social/facebook.svg',
  ),
  _ShareTarget(
    id: 'instagram',
    label: 'Instagram',
    asset: 'assets/social/instagram.svg',
  ),
  _ShareTarget(
    id: 'tiktok',
    label: 'TikTok',
    asset: 'assets/social/tiktok.svg',
  ),
  _ShareTarget(
    id: 'whatsapp',
    label: 'WhatsApp',
    asset: 'assets/social/whatsapp.svg',
  ),
  _ShareTarget(
    id: 'messenger',
    label: 'Messenger',
    asset: 'assets/social/messenger.svg',
  ),
  _ShareTarget(id: 'viber', label: 'Viber', asset: 'assets/social/viber.svg'),
  _ShareTarget(
    id: 'telegram',
    label: 'Telegram',
    asset: 'assets/social/telegram.svg',
  ),
  _ShareTarget(id: 'x', label: 'X', asset: 'assets/social/x.svg'),
  _ShareTarget(
    id: 'youtube',
    label: 'YouTube',
    asset: 'assets/social/youtube.svg',
  ),
  _ShareTarget(
    id: 'youtubeshorts',
    label: 'Shorts',
    asset: 'assets/social/youtubeshorts.svg',
  ),
  _ShareTarget(
    id: 'pinterest',
    label: 'Pinterest',
    asset: 'assets/social/pinterest.svg',
  ),
  _ShareTarget(
    id: 'snapchat',
    label: 'Snapchat',
    asset: 'assets/social/snapchat.svg',
    bgColor: Color(0xFFFFFC00),
    svgColorFilter: ColorFilter.mode(Color(0xFF111214), BlendMode.srcIn),
  ),
  _ShareTarget(
    id: 'threads',
    label: 'Threads',
    asset: 'assets/social/threads.svg',
  ),
  _ShareTarget(
    id: 'reddit',
    label: 'Reddit',
    asset: 'assets/social/reddit.svg',
  ),
  _ShareTarget(
    id: 'discord',
    label: 'Discord',
    asset: 'assets/social/discord.svg',
  ),
  _ShareTarget(id: 'gmail', label: 'Gmail', asset: 'assets/social/gmail.svg'),
  _ShareTarget(
    id: 'googledrive',
    label: 'Drive',
    asset: 'assets/social/googledrive.svg',
  ),
  _ShareTarget(
    id: 'spotify',
    label: 'Spotify',
    asset: 'assets/social/spotify.svg',
  ),
  _ShareTarget(
    id: 'youtubemusic',
    label: 'YT Music',
    asset: 'assets/social/youtubemusic.svg',
  ),
  _ShareTarget(
    id: 'googlemaps',
    label: 'Maps',
    asset: 'assets/social/googlemaps.svg',
  ),
  _ShareTarget(id: 'more', label: 'More'),
];

/// Sleek bottom sheet opened from the editor Share/Export button. Lets users
/// search and pick a social app (handing the exported image to the system
/// share sheet) and provides a prominent black bottom Download button.
Future<void> showShareSheet(
  BuildContext context, {
  required Future<void> Function(String targetLabel) onShareTarget,
  required VoidCallback onDownload,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _ShareSheet(
      onShareTarget: onShareTarget,
      onDownload: () {
        Navigator.of(sheetContext).pop();
        onDownload();
      },
    ),
  );
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({required this.onShareTarget, required this.onDownload});

  final Future<void> Function(String targetLabel) onShareTarget;
  final VoidCallback onDownload;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  final TextEditingController _search = TextEditingController();
  String? _busyId;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _tapTarget(_ShareTarget target) async {
    if (_busyId != null) return;
    setState(() => _busyId = target.id);
    try {
      await widget.onShareTarget(target.label);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _shareTargets
        : _shareTargets
              .where((t) => t.label.toLowerCase().contains(query))
              .toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Material(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD1D5DB),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Share',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF111214),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Color(0xFF111214),
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _search,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Search apps…',
                    hintStyle: const TextStyle(color: Color(0xFF64748B)),
                    prefixIcon: const Icon(
                      PhosphorIconsRegular.magnifyingGlass,
                      size: 18,
                      color: Color(0xFF4B5563),
                    ),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                          ),
                    filled: true,
                    fillColor: const Color(0xFFF3F4F6),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text(
                      'No matching apps',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 220),
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final target in filtered)
                            _ShareTargetTile(
                              target: target,
                              busy: _busyId == target.id,
                              enabled: _busyId == null,
                              onTap: () => _tapTarget(target),
                            ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 18),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: widget.onDownload,
                    icon: const Icon(
                      PhosphorIconsRegular.downloadSimple,
                      size: 20,
                    ),
                    label: const Text(
                      'Download',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.black,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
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
}

class _ShareTargetTile extends StatelessWidget {
  const _ShareTargetTile({
    required this.target,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final _ShareTarget target;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final asset = target.asset;
    return SizedBox(
      width: 66,
      child: InkWell(
        key: ValueKey('share-target-${target.id}'),
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: target.bgColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFE5E7EB)),
                ),
                child: Center(
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFF111214),
                          ),
                        )
                      : asset != null
                      ? SvgPicture.asset(
                          asset,
                          width: 24,
                          height: 24,
                          colorFilter: target.svgColorFilter,
                        )
                      : const Icon(
                          Icons.more_horiz_rounded,
                          color: Color(0xFF111214),
                          size: 24,
                        ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                target.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: Color(0xFF111214),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
