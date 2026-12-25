import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../icons/phosphor_icons.dart';
import '../../models/draft.dart';
import '../../services/canvas_exporter.dart';
import '../../widgets/editor_slider.dart';

enum _JpgQuality { low, medium, high }

enum _PdfPreset { digital, print }

/// Modern Canva-style Download settings sheet with File type picker (PNG
/// Suggested / JPG / PDF with dedicated PDF icon), resolution slider, JPG
/// quality pills, PDF Digital/Print presets + strong Compress PDF (caps scale
/// to 1× and lowers JPEG quality to 45%), local "Save download settings"
/// persistence, and a black Download CTA with white text.
class ExportSheet extends StatefulWidget {
  const ExportSheet({
    super.key,
    required this.draft,
    required this.onDownload,
    required this.onShare,
    this.onBack,
    this.pageCount = 1,
    this.currentPageIndex = 0,
  });

  final Draft draft;
  final Future<void> Function(ExportOptions options) onDownload;
  final Future<void> Function(ExportOptions options) onShare;
  final VoidCallback? onBack;
  final int pageCount;
  final int currentPageIndex;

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
  late Set<int> _selectedPages = {
    for (var i = 0; i < widget.pageCount; i++) i,
  };
  late int _singlePageIndex = widget.currentPageIndex.clamp(
    0,
    widget.pageCount > 0 ? widget.pageCount - 1 : 0,
  );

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
        ? (_compressPdf ? 1.0 : (_pdfPreset == _PdfPreset.print ? 2.0 : 1.0))
        : _scales[_scaleIndex];
    final quality = switch (_format) {
      ExportFormat.jpg => switch (_jpgQuality) {
        _JpgQuality.low => 60,
        _JpgQuality.medium => 80,
        _JpgQuality.high => 95,
      },
      ExportFormat.pdf =>
        _compressPdf ? 45 : (_pdfPreset == _PdfPreset.print ? 95 : 85),
      ExportFormat.png => 100,
    };
    final pageIndices = widget.pageCount <= 1
        ? null
        : _format == ExportFormat.pdf
        ? ((_selectedPages.isEmpty
                  ? [widget.currentPageIndex]
                  : _selectedPages.toList())
              ..sort())
        : [_singlePageIndex];
    return ExportOptions(
      format: _format,
      scale: scale,
      quality: quality,
      transparentBackground: _format == ExportFormat.png && _transparent,
      pageIndices: pageIndices,
    );
  }

  String get _scaleValueBox {
    final s = _scales[_scaleIndex];
    return s % 1 == 0 ? '${s.toInt()}×' : '$s×';
  }

  String _formatSize(int w, int h) {
    String fmt(int n) => n.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '${fmt(w)} × ${fmt(h)} px';
  }

  (IconData, Color, Color) _formatIconStyle(ExportFormat f) => switch (f) {
    ExportFormat.pdf => (
      Icons.picture_as_pdf_rounded,
      const Color(0xFFD62828),
      const Color(0xFFFDECEC),
    ),
    ExportFormat.png => (
      PhosphorIconsRegular.image,
      const Color(0xFF2563EB),
      const Color(0xFFEFF6FF),
    ),
    ExportFormat.jpg => (
      PhosphorIconsRegular.image,
      const Color(0xFF111214),
      const Color(0xFFF1F2F4),
    ),
  };

  Future<void> _pickFileType() async {
    if (_busy) return;
    final picked = await showModalBottomSheet<ExportFormat>(
      context: context,
      showDragHandle: false,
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
    final (icon, iconFg, iconBg) = _formatIconStyle(_format);

    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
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
                  Material(
                    color: const Color(0xFFF3F4F6),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: _busy
                          ? null
                          : () {
                              if (widget.onBack != null) {
                                widget.onBack!();
                              } else {
                                Navigator.of(context).pop();
                              }
                            },
                      child: const SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          PhosphorIconsRegular.caretLeft,
                          size: 18,
                          color: Color(0xFF111214),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Download',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: Color(0xFF111214),
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _formatSize(outW, outH),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const _SectionLabel('File type'),
              const SizedBox(height: 8),
              InkWell(
                key: const ValueKey('export-file-type-dropdown'),
                onTap: _busy ? null : _pickFileType,
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8F9FB),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: iconBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, size: 21, color: iconFg),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  _format.name.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF111214),
                                  ),
                                ),
                                if (_format == ExportFormat.png) ...[
                                  const SizedBox(width: 8),
                                  const _SuggestedBadge(),
                                ],
                              ],
                            ),
                            const SizedBox(height: 1),
                            Text(
                              switch (_format) {
                                ExportFormat.png =>
                                  'Crisp images & transparent layers',
                                ExportFormat.jpg =>
                                  'Smaller file, best for sharing',
                                ExportFormat.pdf =>
                                  'Single-page document for print',
                              },
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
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
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_format != ExportFormat.pdf) ...[
                      _SettingsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Size',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111214),
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFE5E7EB),
                                    ),
                                  ),
                                  child: Text(
                                    _scaleValueBox,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111214),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            SajiloSlider(
                              value: _scaleIndex.toDouble(),
                              min: 0,
                              max: (_scales.length - 1).toDouble(),
                              divisions: _scales.length - 1,
                              defaultValue: 1,
                              label: 'Size',
                              valueText: _scaleValueBox,
                              onChanged: _busy
                                  ? null
                                  : (v) {
                                      setState(() => _scaleIndex = v.round());
                                      if (_saveSettings) {
                                        unawaited(_persistSettings());
                                      }
                                    },
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _ScaleTick('0.5×'),
                                  _ScaleTick('1×'),
                                  _ScaleTick('2×'),
                                  _ScaleTick('3×'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_format == ExportFormat.jpg) ...[
                      _SettingsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Quality',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111214),
                                    ),
                                  ),
                                ),
                                Text(
                                  '${options.quality}%',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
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
                                      if (_saveSettings) {
                                        unawaited(_persistSettings());
                                      }
                                    },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (widget.pageCount > 1) ...[
                      _SettingsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Select pages',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111214),
                                    ),
                                  ),
                                ),
                                Text(
                                  _format == ExportFormat.pdf
                                      ? (_selectedPages.length ==
                                                widget.pageCount
                                            ? 'All ${widget.pageCount} pages'
                                            : '${_selectedPages.length} selected')
                                      : 'Page ${_singlePageIndex + 1}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (_format == ExportFormat.pdf)
                                  FilterChip(
                                    label: const Text('All'),
                                    selected:
                                        _selectedPages.length ==
                                        widget.pageCount,
                                    onSelected: _busy
                                        ? null
                                        : (v) => setState(() {
                                            _selectedPages = v
                                                ? {
                                                    for (
                                                      var i = 0;
                                                      i < widget.pageCount;
                                                      i++
                                                    )
                                                      i,
                                                  }
                                                : {widget.currentPageIndex};
                                          }),
                                  ),
                                for (var i = 0; i < widget.pageCount; i++)
                                  FilterChip(
                                    label: Text('Page ${i + 1}'),
                                    selected: _format == ExportFormat.pdf
                                        ? _selectedPages.contains(i)
                                        : _singlePageIndex == i,
                                    onSelected: _busy
                                        ? null
                                        : (v) => setState(() {
                                            if (_format == ExportFormat.pdf) {
                                              if (v) {
                                                _selectedPages.add(i);
                                              } else if (_selectedPages.length >
                                                  1) {
                                                _selectedPages.remove(i);
                                              }
                                            } else {
                                              _singlePageIndex = i;
                                            }
                                          }),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (_format == ExportFormat.pdf) ...[
                      _SettingsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Presets',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF111214),
                                    ),
                                  ),
                                ),
                                Text(
                                  _compressPdf
                                      ? '1× · 45%'
                                      : _pdfPreset == _PdfPreset.print
                                      ? '2× · 95%'
                                      : '1× · 85%',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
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
                                      if (_saveSettings) {
                                        unawaited(_persistSettings());
                                      }
                                    },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _SettingsCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      child: Column(
                        children: [
                          if (_format == ExportFormat.png) ...[
                            _ToggleRow(
                              icon: Icons.grid_on_rounded,
                              label: 'Transparent background',
                              subtitle: 'Keep background empty (alpha PNG)',
                              value: _transparent,
                              onChanged: _busy
                                  ? null
                                  : (v) {
                                      setState(() => _transparent = v);
                                      if (_saveSettings) {
                                        unawaited(_persistSettings());
                                      }
                                    },
                            ),
                            const Divider(height: 1, color: Color(0xFFEAECEF)),
                          ],
                          if (_format == ExportFormat.pdf) ...[
                            _ToggleRow(
                              icon: Icons.compress_rounded,
                              label: 'Compress PDF',
                              subtitle: 'Much smaller file · 45%, max 1×',
                              value: _compressPdf,
                              onChanged: _busy
                                  ? null
                                  : (v) {
                                      setState(() => _compressPdf = v);
                                      if (_saveSettings) {
                                        unawaited(_persistSettings());
                                      }
                                    },
                            ),
                            const Divider(height: 1, color: Color(0xFFEAECEF)),
                          ],
                          _ToggleRow(
                            icon: Icons.bookmark_outline_rounded,
                            label: 'Save download settings',
                            subtitle: 'Remember choices on this device',
                            value: _saveSettings,
                            onChanged: _busy
                                ? null
                                : (v) {
                                    setState(() => _saveSettings = v);
                                    unawaited(_persistSettings());
                                  },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _runDownload,
                  icon: _busy
                      ? const SizedBox.shrink()
                      : Icon(
                          _format == ExportFormat.pdf
                              ? Icons.picture_as_pdf_rounded
                              : PhosphorIconsRegular.downloadSimple,
                          size: 19,
                        ),
                  label: _busy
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
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.black,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: Color(0xFF475569),
      ),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.child,
    this.padding = const EdgeInsets.all(14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEAECEF)),
      ),
      child: child,
    );
  }
}

class _ScaleTick extends StatelessWidget {
  const _ScaleTick(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: Color(0xFF64748B),
      ),
    );
  }
}

class _SuggestedBadge extends StatelessWidget {
  const _SuggestedBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Suggested',
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 19, color: const Color(0xFF334155)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF111214),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: Colors.black,
            activeThumbColor: Colors.white,
          ),
        ],
      ),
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
        color: const Color(0xFFEAEEF3),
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
                              color: Colors.black.withValues(alpha: 0.07),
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
                          ? FontWeight.w700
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
    const entries = <(ExportFormat, String, String, IconData, Color, Color)>[
      (
        ExportFormat.jpg,
        'JPG',
        'Best for sharing',
        PhosphorIconsRegular.image,
        Color(0xFF111214),
        Color(0xFFF1F2F4),
      ),
      (
        ExportFormat.png,
        'PNG',
        'Best for complex images, illustrations',
        PhosphorIconsRegular.image,
        Color(0xFF2563EB),
        Color(0xFFEFF6FF),
      ),
      (
        ExportFormat.pdf,
        'PDF',
        'Best for documents and printing',
        Icons.picture_as_pdf_rounded,
        Color(0xFFD62828),
        Color(0xFFFDECEC),
      ),
    ];

    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD1D5DB),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  'File type',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF111214),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              for (final entry in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Material(
                    color: entry.$1 == selected
                        ? const Color(0xFFF3F4F6)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => Navigator.of(context).pop(entry.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: entry.$6,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(entry.$4, size: 21, color: entry.$5),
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
                                          fontWeight: FontWeight.w700,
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
                                Icons.check_circle_rounded,
                                color: Colors.black,
                                size: 22,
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
