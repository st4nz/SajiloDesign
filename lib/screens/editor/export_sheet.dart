import 'package:flutter/material.dart';

import '../../icons/phosphor_icons.dart';
import '../../models/draft.dart';
import '../../services/canvas_exporter.dart';

enum _ExportAction { download, share }

/// Modal sheet for PNG/JPG export resolution, quality, gallery save, and share.
class ExportSheet extends StatefulWidget {
  const ExportSheet({
    super.key,
    required this.draft,
    required this.onDownload,
    required this.onShare,
  });

  final Draft draft;
  final Future<void> Function(ExportOptions options) onDownload;
  final Future<void> Function(ExportOptions options) onShare;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  static const _scales = <double>[0.5, 1.0, 2.0, 3.0];

  ExportFormat _format = ExportFormat.png;
  int _scaleIndex = 1; // 1.0x default
  int _quality = 90;
  bool _transparent = false;
  // Which action is running, so only its own button shows the spinner.
  _ExportAction? _busy;

  bool get _isBusy => _busy != null;

  ExportOptions get _options => ExportOptions(
    format: _format,
    scale: _scales[_scaleIndex],
    quality: _quality,
    transparentBackground: _transparent,
  );

  String get _qualityLabel {
    if (_quality >= 90) return 'Best quality';
    if (_quality >= 70) return 'Balanced';
    return 'Smaller file';
  }

  Future<void> _run(
    _ExportAction kind,
    Future<void> Function(ExportOptions options) action,
  ) async {
    if (_isBusy) return;
    setState(() => _busy = kind);
    try {
      await action(_options);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = _options;
    final scaleText = _scales[_scaleIndex] % 1 == 0
        ? '${_scales[_scaleIndex].toInt()}×'
        : '${_scales[_scaleIndex]}×';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Export', style: theme.textTheme.titleLarge),
                ),
                Text(
                  options.sizeLabel(widget.draft.width, widget.draft.height),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('File type', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<ExportFormat>(
              segments: const [
                ButtonSegment(value: ExportFormat.png, label: Text('PNG')),
                ButtonSegment(value: ExportFormat.jpg, label: Text('JPG')),
                ButtonSegment(value: ExportFormat.pdf, label: Text('PDF')),
              ],
              selected: {_format},
              onSelectionChanged: _isBusy
                  ? null
                  : (s) => setState(() => _format = s.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Size', style: theme.textTheme.labelLarge),
                const Spacer(),
                Text(
                  scaleText,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            Slider(
              value: _scaleIndex.toDouble(),
              min: 0,
              max: (_scales.length - 1).toDouble(),
              divisions: _scales.length - 1,
              label: scaleText,
              onChanged: _isBusy
                  ? null
                  : (v) => setState(() => _scaleIndex = v.round()),
            ),
            if (_format == ExportFormat.jpg || _format == ExportFormat.pdf) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Quality', style: theme.textTheme.labelLarge),
                  const Spacer(),
                  Text(
                    '$_quality% · $_qualityLabel',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _quality.toDouble(),
                min: 10,
                max: 100,
                divisions: 18,
                label: '$_quality%',
                onChanged: _isBusy
                    ? null
                    : (v) => setState(() => _quality = v.round()),
              ),
            ] else ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Transparent background'),
                value: _transparent,
                onChanged: _isBusy
                    ? null
                    : (v) => setState(() => _transparent = v),
              ),
            ],
            const SizedBox(height: 16),
            if (_format != ExportFormat.pdf) ...[
              FilledButton.icon(
                onPressed: _isBusy
                    ? null
                    : () => _run(_ExportAction.download, widget.onDownload),
                icon: _busy == _ExportAction.download
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(PhosphorIconsRegular.downloadSimple, size: 20),
                label: Text(
                  _busy == _ExportAction.download
                      ? 'Exporting…'
                      : 'Save ${options.format.name.toUpperCase()} to Gallery',
                ),
              ),
              const SizedBox(height: 10),
            ],
            OutlinedButton.icon(
              onPressed: _isBusy
                  ? null
                  : () => _run(_ExportAction.share, widget.onShare),
              icon: _busy == _ExportAction.share
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
              label: Text(
                _busy == _ExportAction.share && _format == ExportFormat.pdf
                    ? 'Exporting PDF…'
                    : _format == ExportFormat.pdf
                    ? 'Export & Share PDF'
                    : 'Share',
              ),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
