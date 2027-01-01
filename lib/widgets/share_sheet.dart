import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import 'glass_surface.dart';

import '../services/canvas_exporter.dart';

class _ShareTarget {
  const _ShareTarget({
    required this.id,
    required this.label,
    this.asset,
    this.androidPackage,
    this.core = false,
    this.bgColor = const Color(0xFFF3F4F6),
    this.svgColorFilter,
  });

  final String id;
  final String label;
  final String? asset;
  final String? androidPackage;
  final bool core;
  final Color bgColor;
  final ColorFilter? svgColorFilter;
}

const _shareTargets = <_ShareTarget>[
  _ShareTarget(
    id: 'facebook',
    label: 'Facebook',
    asset: 'assets/social/facebook.svg',
    androidPackage: 'com.facebook.katana',
    core: true,
  ),
  _ShareTarget(
    id: 'instagram',
    label: 'Instagram',
    asset: 'assets/social/instagram.svg',
    androidPackage: 'com.instagram.android',
    core: true,
  ),
  _ShareTarget(
    id: 'tiktok',
    label: 'TikTok',
    asset: 'assets/social/tiktok.svg',
    androidPackage: 'com.zhiliaoapp.musically',
    core: true,
  ),
  _ShareTarget(
    id: 'whatsapp',
    label: 'WhatsApp',
    asset: 'assets/social/whatsapp.svg',
    androidPackage: 'com.whatsapp',
    core: true,
  ),
  _ShareTarget(
    id: 'messenger',
    label: 'Messenger',
    asset: 'assets/social/messenger.svg',
    androidPackage: 'com.facebook.orca',
    core: true,
  ),
  _ShareTarget(
    id: 'viber',
    label: 'Viber',
    asset: 'assets/social/viber.svg',
    androidPackage: 'com.viber.voip',
    core: true,
  ),
  _ShareTarget(
    id: 'telegram',
    label: 'Telegram',
    asset: 'assets/social/telegram.svg',
    androidPackage: 'org.telegram.messenger',
    core: true,
  ),
  _ShareTarget(
    id: 'x',
    label: 'X',
    asset: 'assets/social/x.svg',
    androidPackage: 'com.twitter.android',
  ),
  _ShareTarget(
    id: 'youtube',
    label: 'YouTube',
    asset: 'assets/social/youtube.svg',
    androidPackage: 'com.google.android.youtube',
  ),
  _ShareTarget(
    id: 'youtubeshorts',
    label: 'Shorts',
    asset: 'assets/social/youtubeshorts.svg',
    androidPackage: 'com.google.android.youtube',
  ),
  _ShareTarget(
    id: 'pinterest',
    label: 'Pinterest',
    asset: 'assets/social/pinterest.svg',
    androidPackage: 'com.pinterest',
  ),
  _ShareTarget(
    id: 'snapchat',
    label: 'Snapchat',
    asset: 'assets/social/snapchat.svg',
    androidPackage: 'com.snapchat.android',
    bgColor: Color(0xFFFFFC00),
    svgColorFilter: ColorFilter.mode(Color(0xFF111214), BlendMode.srcIn),
  ),
  _ShareTarget(
    id: 'threads',
    label: 'Threads',
    asset: 'assets/social/threads.svg',
    androidPackage: 'com.instagram.barcelona',
  ),
  _ShareTarget(
    id: 'reddit',
    label: 'Reddit',
    asset: 'assets/social/reddit.svg',
    androidPackage: 'com.reddit.frontpage',
  ),
  _ShareTarget(
    id: 'discord',
    label: 'Discord',
    asset: 'assets/social/discord.svg',
    androidPackage: 'com.discord',
  ),
  _ShareTarget(
    id: 'gmail',
    label: 'Gmail',
    asset: 'assets/social/gmail.svg',
    androidPackage: 'com.google.android.gm',
  ),
  _ShareTarget(
    id: 'googledrive',
    label: 'Drive',
    asset: 'assets/social/googledrive.svg',
    androidPackage: 'com.google.android.apps.docs',
  ),
  _ShareTarget(
    id: 'spotify',
    label: 'Spotify',
    asset: 'assets/social/spotify.svg',
    androidPackage: 'com.spotify.music',
  ),
  _ShareTarget(
    id: 'youtubemusic',
    label: 'YT Music',
    asset: 'assets/social/youtubemusic.svg',
    androidPackage: 'com.google.android.apps.youtube.music',
  ),
  _ShareTarget(
    id: 'googlemaps',
    label: 'Maps',
    asset: 'assets/social/googlemaps.svg',
    androidPackage: 'com.google.android.apps.maps',
  ),
  _ShareTarget(id: 'more', label: 'More', core: true),
];

/// Sleek bottom sheet opened from the editor Share/Export button. On Android,
/// queries installed apps via PackageManager and displays only available apps
/// (+ More). On web/desktop, falls back to core targets + live search.
Future<void> showShareSheet(
  BuildContext context, {
  required Future<void> Function(String? androidPackage) onShareTarget,
  required VoidCallback onDownload,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: false,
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

  final Future<void> Function(String? androidPackage) onShareTarget;
  final VoidCallback onDownload;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  final TextEditingController _search = TextEditingController();
  Set<String>? _installedPackages;
  String? _busyId;

  @override
  void initState() {
    super.initState();
    unawaited(_loadInstalledApps());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadInstalledApps() async {
    final packages = _shareTargets
        .map((t) => t.androidPackage)
        .whereType<String>()
        .toSet()
        .toList();
    final installed = await CanvasExporter.installedAndroidApps(packages);
    if (!mounted || installed == null) return;
    setState(() => _installedPackages = installed);
  }

  Future<void> _tapTarget(_ShareTarget target) async {
    if (_busyId != null) return;
    setState(() => _busyId = target.id);
    try {
      await widget.onShareTarget(target.androidPackage);
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  List<_ShareTarget> _visibleTargets(String query) {
    final installed = _installedPackages;
    final available = installed != null
        // Android: show only installed apps (+ More).
        ? _shareTargets
              .where(
                (t) =>
                    t.androidPackage == null ||
                    installed.contains(t.androidPackage),
              )
              .toList()
        // Web/desktop: show clean 2-row core set by default; search spans all.
        : (query.isEmpty
              ? _shareTargets.where((t) => t.core).toList()
              : _shareTargets);
    if (query.isEmpty) return available;
    return available
        .where((t) => t.label.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final query = _search.text.trim().toLowerCase();
    final filtered = _visibleTargets(query);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final rows = (filtered.length / 4).ceil().clamp(1, 3);
    final gridHeight = rows * 84.0;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Material(
        color: scheme.surfaceContainer,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(kAppSheetTopRadius),
        ),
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
                      color: scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Share',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        TablerIcons.x,
                        color: ink,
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
                    hintStyle: TextStyle(color: muted),
                    prefixIcon: Icon(
                      TablerIcons.search,
                      size: 18,
                      color: muted,
                    ),
                    suffixIcon: query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(TablerIcons.x, size: 18),
                            onPressed: () {
                              _search.clear();
                              setState(() {});
                            },
                          ),
                    filled: true,
                    fillColor: scheme.surfaceContainerHighest,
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
                const SizedBox(height: 18),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'No matching apps',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                  )
                else
                  SizedBox(
                    height: gridHeight,
                    child: GridView.builder(
                      padding: EdgeInsets.zero,
                      physics: filtered.length > 12
                          ? const BouncingScrollPhysics()
                          : const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisExtent: 84,
                            crossAxisSpacing: 8,
                          ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final target = filtered[index];
                        return _ShareTargetTile(
                          target: target,
                          busy: _busyId == target.id,
                          enabled: _busyId == null,
                          onTap: () => _tapTarget(target),
                        );
                      },
                    ),
                  ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: widget.onDownload,
                    icon: const Icon(
                      TablerIcons.download,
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
                      backgroundColor: ink,
                      foregroundColor: scheme.surface,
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
    final scheme = Theme.of(context).colorScheme;
    final asset = target.asset;
    final isBrandYellow = target.bgColor == const Color(0xFFFFFC00);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: isBrandYellow ? target.bgColor : scheme.surfaceContainerHighest,
          shape: CircleBorder(
            side: BorderSide(
              color: isBrandYellow
                  ? const Color(0xFFE5DF00)
                  : scheme.outlineVariant,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('share-target-${target.id}'),
            customBorder: const CircleBorder(),
            onTap: enabled ? onTap : null,
            child: SizedBox(
              width: 52,
              height: 52,
              child: Center(
                child: busy
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.onSurface,
                        ),
                      )
                    : asset != null
                    ? SvgPicture.asset(
                        asset,
                        width: 27,
                        height: 27,
                        colorFilter: target.svgColorFilter,
                      )
                    : Icon(
                        TablerIcons.dots,
                        color: scheme.onSurface,
                        size: 24,
                      ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          target.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }
}
