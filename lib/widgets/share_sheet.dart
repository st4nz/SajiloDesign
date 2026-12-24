import 'package:flutter/material.dart';

import '../icons/phosphor_icons.dart';

class _ShareTarget {
  const _ShareTarget({
    required this.id,
    required this.label,
    required this.color,
    required this.icon,
  });

  final String id;
  final String label;
  final Color color;
  final IconData icon;
}

const _shareTargets = <_ShareTarget>[
  _ShareTarget(
    id: 'facebook',
    label: 'Facebook',
    color: Color(0xFF1877F2),
    icon: Icons.facebook_rounded,
  ),
  _ShareTarget(
    id: 'instagram',
    label: 'Instagram',
    color: Color(0xFFE4405F),
    icon: Icons.camera_alt_rounded,
  ),
  _ShareTarget(
    id: 'tiktok',
    label: 'TikTok',
    color: Color(0xFF111214),
    icon: Icons.music_note_rounded,
  ),
  _ShareTarget(
    id: 'whatsapp',
    label: 'WhatsApp',
    color: Color(0xFF25D366),
    icon: Icons.chat_rounded,
  ),
  _ShareTarget(
    id: 'messenger',
    label: 'Messenger',
    color: Color(0xFF0084FF),
    icon: Icons.send_rounded,
  ),
  _ShareTarget(
    id: 'more',
    label: 'More',
    color: Color(0xFF64748B),
    icon: Icons.more_horiz_rounded,
  ),
];

/// Sleek bottom sheet opened from the editor Share/Export button. Lets users
/// search and pick a social app (handing the exported image to the system
/// share sheet) and provides a prominent bottom Download button.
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
                const SizedBox(height: 18),
                if (filtered.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 18),
                    child: Text(
                      'No matching apps',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                    ),
                  )
                else
                  Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    alignment: WrapAlignment.start,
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
                const SizedBox(height: 22),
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
                      backgroundColor: const Color(0xFFD62828),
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
    return SizedBox(
      width: 68,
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
                  color: target.color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Icon(target.icon, color: Colors.white, size: 24),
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
