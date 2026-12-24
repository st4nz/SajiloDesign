import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../icons/phosphor_icons.dart';
import '../../models/draft.dart';
import '../../services/canvas_exporter.dart';

enum _JpgQuality { low, medium, high }

enum _PdfPreset { digital, print }

/// Canva-style Download settings sheet matching IMG_0643–IMG_0646:
/// File type dropdown (PNG Suggested / JPG / PDF), Size slider, JPG quality
/// presets, PDF Digital/Print presets + Compress toggle, transparent PNG
/// toggle, local "Save download settings" persistence, and a black Download
/// button with white text.
class ExportSheet extends StatefulWidget {
  const ExportSheet({
    super.key,
    required this.draft,
    required this.onDownload,
    required this.onShare,
    this.onBack,
  });

  final Draft draft;
  final Future<void> Function(ExportOptions options) onDownload;
  final Future<void> Function(ExportOptions options) onShare;
  final VoidCallback? onBack;

  @override
  State<ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<ExportSheet> {
  static const _scales = <double>[0.5, 1.0, 2.0, 3.0];
  static const _prefsEnabledKey = 'export_save_settings_v1';
  static const _prefsFormatKey = 'export_format_v1';
  static const _prefsScaleIdxKey = 'export_scale_idx_v1';
  static const _prefsJpgQualityKey = 'export_jpg_quality_v1';
  static const _prefsTransparentKey = 'export_transparent_v1';
  static const _prefsPdfPresetKey = 'export_pdf_preset_v1';
  static const _prefsPdfCompressKey = 'export_pdf_compress_v1';

  ExportFormat _format = ExportFormat.png;
  int _scaleIndex = 1; // 1x default
  _JpgQuality _jpgQuality = _JpgQuality.medium;
  bool _transparent = false;
  _PdfPreset _pdfPreset = _PdfPreset.digital;
  bool _compressPdf = false;
  bool _saveSettings = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadSavedSettings());
  }

  Future<void> _loadSavedSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (!(prefs.getBool(_prefsEnabledKey) ?? false) || !mounted) return;
    setState(() {
      _saveSettings = true;
      final formatIdx = prefs.getInt(_prefsFormatKey) ?? 0;
      _format = ExportFormat.values[formatIdx.clamp(0, 2)];
      _scaleIndex = (prefs.getInt(_prefsScaleIdxKey) ?? 1).clamp(
        0,
        _scales.length - 1,
      );
      final qIdx = prefs.getInt(_prefsJpgQualityKey) ?? 1;
      _jpgQuality = _JpgQuality.values[qIdx.clamp(0, 2)];
      _transparent = prefs.getBool(_prefsTransparentKey) ?? false;
      final pIdx = prefs.getInt(_prefsPdfPresetKey) ?? 0;
      _pdfPreset = _PdfPreset.values[pIdx.clamp(0, 1)];
      _compressPdf = prefs.getBool(_prefsPdfCompressKey) ?? false;
    });
  }

  Future<void> _persistSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefsEnabledKey, _saveSettings);
    if (!_saveSettings) return;
    await Future.wait([
      prefs.setInt(_prefsFormatKey, _format.index),
      prefs.setInt(_prefsScaleIdxKey, _scaleIndex),
      prefs.setInt(_prefsJpgQualityKey, _jpgQuality.index),
      prefs.setBool(_prefsTransparentKey, _transparent),
      prefs.setInt(_prefsPdfPresetKey, _pdfPreset.index),
      prefs.setBool(_prefsPdfCompressKey, _compressPdf),
    ]);
  }

  ExportOptions get _options {
    final scale = _format == ExportFormat.pdf
        ? (_pdfPreset == _PdfPreset.print ? 2.0 : 1.0)
        : _scales[_scaleIndex];
    final quality = switch (_format) {
      ExportFormat.jpg => switch (_jpgQuality) {
        _JpgQuality.low => 60,
        _JpgQuality.medium => 80,
        _JpgQuality.high => 95,
      },
      ExportFormat.pdf =>
        _compressPdf ? 65 : (_pdfPreset == _PdfPreset.print ? 95 : 85),
      ExportFormat.png => 100,
    };
    return ExportOptions(
      format: _format,
      scale: scale,
      quality: quality,
      transparentBackground: _format == ExportFormat.png && _transparent,
    );
  }

  String get _scaleValueBox {
    final s = _scales[_scaleIndex];
    return s % 1 == 0 ? '${s.toInt()}' : '$s';
  }

  String _formatSize(int w, int h) {
    String fmt(int n) => n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '${fmt(w)} × ${fmt(h)} px';
  }

  Future<void> _pickFileType() async {
    if (_busy) return;
    final picked = await showModalBottomSheet<ExportFormat>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) => _FileTypePickerSheet(selected: _format),
    );
    if (picked == null || picked == _format || !mounted) return;
    setState(() => _format = picked);
    if (_saveSettings) unawaited(_persistSettings());
  }

  Future<void> _runDownload() async {
    if (_busy) return;
    setState(() => _busy = true);
    final options = _options;
    try {
      if (_saveSettings) await _persistSettings();
      if (_format == ExportFormat.pdf) {
        await widget.onShare(options);
      } else {
        await widget.onDownload(options);
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Download failed',
        message: '$e',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = _options;
    final outW = options.outputWidth(widget.draft.width);
    final outH = options.outputHeight(widget.draft.height);
    final formatIcon = _format == ExportFormat.pdf
        ? PhosphorIconsRegular.article
        : PhosphorIconsRegular.image;

    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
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
              const SizedBox(height: 10),
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    visualDensity: VisualDensity.compact,
                    onPressed: _busy
                        ? null
                        : () {
                            if (widget.onBack != null) {
                              widget.onBack!();
                            } else {
                              Navigator.of(context).pop();
                            }
                          },
                    icon: const Icon(
                      PhosphorIconsRegular.caretLeft,
                      size: 20,
                      color: Color(0xFF111214),
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Text(
                    'Download',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF111214),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'File type',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111214),
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                key: const ValueKey('export-file-type-dropdown'),
                onTap: _busy ? null : _pickFileType,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD1D5DB)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        formatIcon,
                        size: 20,
                        color: const Color(0xFF111214),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _format.name.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF111214),
                        ),
                      ),
                      if (_format == ExportFormat.png) ...[
                        const SizedBox(width: 8),
                        const _SuggestedBadge(),
                      ],
                      const Spacer(),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: Color(0xFF111214),
                        size: 22,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              if (_format != ExportFormat.pdf) ...[
                Row(
                  children: [
                    const Text(
                      'Size',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111214),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '• ${_formatSize(outW, outH)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: Colors.black,
                          inactiveTrackColor: const Color(0xFFE5E7EB),
                          thumbColor: Colors.white,
                          trackHeight: 4,
                          overlayColor: Colors.black.withValues(alpha: 0.08),
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 10,
                            elevation: 2,
                          ),
                        ),
                        child: Slider(
                          value: _scaleIndex.toDouble(),
                          min: 0,
                          max: (_scales.length - 1).toDouble(),
                          divisions: _scales.length - 1,
                          onChanged: _busy
                              ? null
                              : (v) {
                                  setState(() => _scaleIndex = v.round());
                                  if (_saveSettings) {
                                    unawaited(_persistSettings());
                                  }
                                },
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      width: 44,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD1D5DB)),
                      ),
                      child: Text(
                        _scaleValueBox,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF111214),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (_format == ExportFormat.png) ...[
                _ToggleRow(
                  label: 'Transparent background',
                  value: _transparent,
                  onChanged: _busy
                      ? null
                      : (v) {
                          setState(() => _transparent = v);
                          if (_saveSettings) unawaited(_persistSettings());
                        },
                ),
                const SizedBox(height: 6),
              ],
              if (_format == ExportFormat.jpg) ...[
                const Text(
                  'Quality',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111214),
                  ),
                ),
                const SizedBox(height: 8),
                _PillSegmented<_JpgQuality>(
                  value: _jpgQuality,
                  items: const [
                    (_JpgQuality.low, 'Low'),
                    (_JpgQuality.medium, 'Medium'),
                    (_JpgQuality.high, 'High'),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) {
                          setState(() => _jpgQuality = v);
                          if (_saveSettings) unawaited(_persistSettings());
                        },
                ),
                const SizedBox(height: 14),
              ],
              if (_format == ExportFormat.pdf) ...[
                const Text(
                  'Presets',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111214),
                  ),
                ),
                const SizedBox(height: 8),
                _PillSegmented<_PdfPreset>(
                  value: _pdfPreset,
                  items: const [
                    (_PdfPreset.digital, 'Digital'),
                    (_PdfPreset.print, 'Print'),
                  ],
                  onChanged: _busy
                      ? null
                      : (v) {
                          setState(() => _pdfPreset = v);
                          if (_saveSettings) unawaited(_persistSettings());
                        },
                ),
                const SizedBox(height: 14),
                _ToggleRow(
                  label: 'Compress PDF',
                  value: _compressPdf,
                  onChanged: _busy
                      ? null
                      : (v) {
                          setState(() => _compressPdf = v);
                          if (_saveSettings) unawaited(_persistSettings());
                        },
                ),
                const SizedBox(height: 6),
              ],
              _ToggleRow(
                label: 'Save download settings',
                value: _saveSettings,
                onChanged: _busy
                    ? null
                    : (v) {
                        setState(() => _saveSettings = v);
                        unawaited(_persistSettings());
                      },
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _busy ? null : _runDownload,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _format == ExportFormat.pdf
                              ? 'Download PDF'
                              : 'Download',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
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

class _SuggestedBadge extends StatelessWidget {
  const _SuggestedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Suggested',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w400,
              color: Color(0xFF111214),
            ),
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeTrackColor: Colors.black,
          activeThumbColor: Colors.white,
        ),
      ],
    );
  }
}

class _PillSegmented<T> extends StatelessWidget {
  const _PillSegmented({
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final T value;
  final List<(T, String)> items;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: GestureDetector(
                onTap: onChanged == null ? null : () => onChanged!(item.$1),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: item.$1 == value ? Colors.white : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: item.$1 == value
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.06),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    item.$2,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: item.$1 == value
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: item.$1 == value
                          ? const Color(0xFF111214)
                          : const Color(0xFF64748B),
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

class _FileTypePickerSheet extends StatelessWidget {
  const _FileTypePickerSheet({required this.selected});

  final ExportFormat selected;

  @override
  Widget build(BuildContext context) {
    const entries = <(ExportFormat, String, String, IconData)>[
      (ExportFormat.jpg, 'JPG', 'Best for sharing', PhosphorIconsRegular.image),
      (
        ExportFormat.png,
        'PNG',
        'Best for complex images, illustrations',
        PhosphorIconsRegular.image,
      ),
      (
        ExportFormat.pdf,
        'PDF',
        'Best for documents and printing',
        PhosphorIconsRegular.article,
      ),
    ];

    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Material(
                    color: entry.$1 == selected
                        ? const Color(0xFFF1F2F4)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Navigator.of(context).pop(entry.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              entry.$4,
                              size: 22,
                              color: const Color(0xFF111214),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        entry.$2,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF111214),
                                        ),
                                      ),
                                      if (entry.$1 == ExportFormat.png) ...[
                                        const SizedBox(width: 8),
                                        const _SuggestedBadge(),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    entry.$3,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (entry.$1 == selected)
                              const Icon(
                                Icons.check_rounded,
                                color: Color(0xFF111214),
                                size: 20,
                              ),
                          ],
                        ),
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
