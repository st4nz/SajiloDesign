import 'dart:typed_data';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../services/canvas_exporter.dart';
import 'glass_surface.dart';

bool get _hasDeviceGallery =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// Canva-style post-download sheet shown after saving a design via quick
/// Download or the Export sheet.
Future<void> showDownloadCompleteSheet(
  BuildContext context, {
  required String title,
  required Uint8List bytes,
  required ExportOptions options,
  required Future<void> Function() onShare,
  Widget? previewFallback,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: false,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => _DownloadCompleteSheet(
      title: title,
      bytes: bytes,
      options: options,
      onShare: onShare,
      previewFallback: previewFallback,
    ),
  );
}

class _DownloadCompleteSheet extends StatefulWidget {
  const _DownloadCompleteSheet({
    required this.title,
    required this.bytes,
    required this.options,
    required this.onShare,
    this.previewFallback,
  });

  final String title;
  final Uint8List bytes;
  final ExportOptions options;
  final Future<void> Function() onShare;
  final Widget? previewFallback;

  @override
  State<_DownloadCompleteSheet> createState() => _DownloadCompleteSheetState();
}

class _DownloadCompleteSheetState extends State<_DownloadCompleteSheet> {
  bool _sharing = false;

  Future<void> _handleShare() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      await widget.onShare();
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final isImage =
        widget.options.format != ExportFormat.pdf &&
        widget.options.format != ExportFormat.mp4;
    final preview = (isImage && widget.bytes.isNotEmpty)
        ? Image.memory(widget.bytes, fit: BoxFit.contain)
        : (widget.previewFallback ??
              Icon(
                TablerIcons.fileText,
                size: 48,
                color: scheme.primary,
              ));

    return Material(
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
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(
                    TablerIcons.circleCheck,
                    color: Color(0xFF2E7D32),
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Download complete',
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
              const SizedBox(height: 14),
              Container(
                height: 220,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.16),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: preview,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _hasDeviceGallery ? 'Saved to your gallery' : 'Ready to share',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: muted,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: OutlinedButton(
                  onPressed: _sharing ? null : _handleShare,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    side: BorderSide(color: scheme.outlineVariant),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _sharing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text(
                          'Share',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Done',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
