import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../models/draft.dart';
import 'glass_surface.dart';
import 'template_preview.dart';

/// Canva-style "Downloading" sheet shown while a long export runs.
Future<void> showDownloadingSheet(
  BuildContext context, {
  required String title,
  required Draft draft,
  required ValueListenable<double> progress,
  required VoidCallback onClose,
  required Future<void> Function() onCancel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: false,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => DownloadingSheet(
      title: title,
      draft: draft,
      progress: progress,
      onClose: onClose,
      onCancel: onCancel,
    ),
  );
}

class DownloadingSheet extends StatefulWidget {
  const DownloadingSheet({
    super.key,
    required this.title,
    required this.draft,
    required this.progress,
    required this.onClose,
    required this.onCancel,
  });

  final String title;
  final Draft draft;
  final ValueListenable<double> progress;
  final VoidCallback onClose;
  final Future<void> Function() onCancel;

  @override
  State<DownloadingSheet> createState() => _DownloadingSheetState();
}

class _DownloadingSheetState extends State<DownloadingSheet> {
  bool _canceling = false;

  Future<void> _cancel() async {
    if (_canceling) return;
    setState(() => _canceling = true);
    await widget.onCancel();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final aspect = widget.draft.width <= 0 || widget.draft.height <= 0
        ? 1.0
        : widget.draft.width / widget.draft.height;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(kAppSheetTopRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(TablerIcons.download, size: 24, color: ink),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Downloading',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: _canceling ? null : widget.onClose,
                    icon: Icon(TablerIcons.x, size: 24, color: ink),
                  ),
                ],
              ),
              Divider(color: scheme.outlineVariant, height: 1),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                height: 224,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxHeight: 196,
                    maxWidth: 300,
                  ),
                  child: AspectRatio(
                    aspectRatio: aspect,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: DesignPreview(
                        width: widget.draft.width.toDouble(),
                        height: widget.draft.height.toDouble(),
                        backgroundColor: widget.draft.backgroundColor,
                        backgroundGradientEnd:
                            widget.draft.backgroundGradientEnd,
                        backgroundImagePath:
                            widget.draft.backgroundImagePath,
                        elements: widget.draft.elements,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                widget.title,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Your download has started. You can close the app — it will continue in the background.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: muted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              ValueListenableBuilder<double>(
                valueListenable: widget.progress,
                builder: (context, value, _) {
                  final p = value.clamp(0.0, 1.0);
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      height: 10,
                      color: scheme.surfaceContainerHighest,
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: p <= 0 ? 0.001 : p,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                scheme.primary,
                                scheme.primary.withValues(alpha: 0.55),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: _canceling ? null : _cancel,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: ink,
                    side: BorderSide(color: scheme.outlineVariant, width: 1.2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    _canceling ? 'Cancelling…' : 'Cancel',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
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
