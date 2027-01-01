import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/draft.dart';
import '../../services/canvas_exporter.dart';
import '../../widgets/editor_slider.dart';
import '../../widgets/glass_surface.dart';

part 'export_sheet_widgets.dart';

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
  static const _prefsPdfCropMarksKey = 'export_pdf_crop_marks_v1';
  static const _prefsVideoQualityKey = 'export_video_quality_v1';

  bool get _hasVideo =>
      widget.draft.elements.any((e) => e.isTimelineClip) ||
      widget.draft.pages.any(
        (p) => p.elements.any((e) => e.isTimelineClip),
      );

  late ExportFormat _format = _hasVideo ? ExportFormat.mp4 : ExportFormat.png;
  int _scaleIndex = 1; // 1x default
  _JpgQuality _jpgQuality = _JpgQuality.medium;
  VideoQuality _videoQuality = VideoQuality.p1080;
  bool _transparent = false;
  _PdfPreset _pdfPreset = _PdfPreset.digital;
  bool _compressPdf = false;
  bool _cropMarks = false;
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
      final loaded =
          ExportFormat.values[formatIdx.clamp(0, ExportFormat.values.length - 1)];
      _format = (!_hasVideo && loaded == ExportFormat.mp4)
          ? ExportFormat.png
          : loaded;
      _scaleIndex = (prefs.getInt(_prefsScaleIdxKey) ?? 1).clamp(
        0,
        _scales.length - 1,
      );
      final qIdx = prefs.getInt(_prefsJpgQualityKey) ?? 1;
      _jpgQuality = _JpgQuality.values[qIdx.clamp(0, 2)];
      final vqIdx = prefs.getInt(_prefsVideoQualityKey) ?? VideoQuality.p1080.index;
      _videoQuality = VideoQuality.values[vqIdx.clamp(0, VideoQuality.values.length - 1)];
      _transparent = prefs.getBool(_prefsTransparentKey) ?? false;
      final pIdx = prefs.getInt(_prefsPdfPresetKey) ?? 0;
      _pdfPreset = _PdfPreset.values[pIdx.clamp(0, 1)];
      _compressPdf = prefs.getBool(_prefsPdfCompressKey) ?? false;
      _cropMarks = prefs.getBool(_prefsPdfCropMarksKey) ?? false;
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
      prefs.setBool(_prefsPdfCropMarksKey, _cropMarks),
      prefs.setInt(_prefsVideoQualityKey, _videoQuality.index),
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
      ExportFormat.png || ExportFormat.svg || ExportFormat.mp4 => 100,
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
      scale: _format == ExportFormat.svg ? 1.0 : scale,
      quality: quality,
      transparentBackground:
          (_format == ExportFormat.png || _format == ExportFormat.svg) &&
          _transparent,
      cropMarks: _format == ExportFormat.pdf && _cropMarks,
      videoQuality: _videoQuality,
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

  (IconData, Color, Color) _formatIconStyle(ExportFormat f, bool isDark) =>
      switch (f) {
        ExportFormat.pdf => (
          TablerIcons.fileText,
          isDark ? const Color(0xFFFCA5A5) : const Color(0xFFD62828),
          isDark ? const Color(0xFF451A1A) : const Color(0xFFFDECEC),
        ),
        ExportFormat.png => (
          TablerIcons.photo,
          isDark ? const Color(0xFF93C5FD) : const Color(0xFF2563EB),
          isDark ? const Color(0xFF172554) : const Color(0xFFEFF6FF),
        ),
        ExportFormat.jpg => (
          TablerIcons.photo,
          isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111214),
          isDark ? const Color(0xFF2A2D36) : const Color(0xFFF1F2F4),
        ),
        ExportFormat.svg => (
          TablerIcons.fileCode2,
          isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED),
          isDark ? const Color(0xFF2E1065) : const Color(0xFFF3E8FF),
        ),
        ExportFormat.mp4 => (
          TablerIcons.video,
          isDark ? const Color(0xFFC4B5FD) : const Color(0xFF7C3AED),
          isDark ? const Color(0xFF2E1065) : const Color(0xFFF3E8FF),
        ),
      };

  Future<void> _pickFileType() async {
    if (_busy) return;
    final picked = await showModalBottomSheet<ExportFormat>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetContext) =>
          _FileTypePickerSheet(selected: _format, hasVideo: _hasVideo),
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
      if (_format == ExportFormat.pdf || _format == ExportFormat.svg) {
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
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = scheme.onSurface;
    final muted = scheme.onSurfaceVariant;
    final options = _options;
    final outW = options.outputWidth(widget.draft.width, widget.draft.height);
    final outH = options.outputHeight(widget.draft.height, widget.draft.width);
    final (icon, iconFg, iconBg) = _formatIconStyle(_format, isDark);

    return Material(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(kAppSheetTopRadius),
      ),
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
                    color: scheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Material(
                    color: scheme.surfaceContainerHighest,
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
                      child: SizedBox(
                        width: 36,
                        height: 36,
                        child: Icon(
                          TablerIcons.chevronLeft,
                          size: 18,
                          color: ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Download',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: ink,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _formatSize(outW, outH),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: muted,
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
                    color: scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: scheme.outlineVariant),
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
                                  _format == ExportFormat.mp4
                                      ? 'MP4 Video'
                                      : _format.name.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: ink,
                                  ),
                                ),
                                if ((_hasVideo &&
                                        _format == ExportFormat.mp4) ||
                                    (!_hasVideo &&
                                        _format == ExportFormat.png)) ...[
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
                                  'Print-ready document (bleed/crop marks)',
                                ExportFormat.svg =>
                                  'Scalable vector XML for web & design',
                                ExportFormat.mp4 =>
                                  'High-quality video for sharing',
                              },
                              style: TextStyle(
                                fontSize: 12,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        TablerIcons.chevronDown,
                        color: ink,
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
                    if (_format == ExportFormat.mp4) ...[
                      _SettingsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Quality • ${_formatSize(outW, outH)}',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: ink,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _PillSegmented<VideoQuality>(
                              value: _videoQuality,
                              items: const [
                                (VideoQuality.p480, '480p'),
                                (VideoQuality.p720, '720p'),
                                (VideoQuality.p1080, '1080p'),
                              ],
                              onChanged: _busy
                                  ? null
                                  : (v) {
                                      setState(() => _videoQuality = v);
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
                    if (_format != ExportFormat.pdf &&
                        _format != ExportFormat.svg &&
                        _format != ExportFormat.mp4) ...[
                      _SettingsCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Size',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainer,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: scheme.outlineVariant,
                                    ),
                                  ),
                                  child: Text(
                                    _scaleValueBox,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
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
                                Expanded(
                                  child: Text(
                                    'Quality',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${options.quality}%',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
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
                                Expanded(
                                  child: Text(
                                    'Select pages',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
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
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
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
                                Expanded(
                                  child: Text(
                                    'Presets',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ),
                                Text(
                                  _compressPdf
                                      ? '1× · 45%'
                                      : _pdfPreset == _PdfPreset.print
                                      ? '2× · 95%'
                                      : '1× · 85%',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: muted,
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
                          if (_format == ExportFormat.png ||
                              _format == ExportFormat.svg) ...[
                            _ToggleRow(
                              icon: TablerIcons.opacity,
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
                            Divider(height: 1, color: scheme.outlineVariant),
                          ],
                          if (_format == ExportFormat.pdf) ...[
                            _ToggleRow(
                              icon: TablerIcons.crop,
                              label: 'Crop marks & bleed',
                              subtitle: 'Add corner trim marks for printing',
                              value: _cropMarks,
                              onChanged: _busy
                                  ? null
                                  : (v) {
                                      setState(() => _cropMarks = v);
                                      if (_saveSettings) {
                                        unawaited(_persistSettings());
                                      }
                                    },
                            ),
                            Divider(height: 1, color: scheme.outlineVariant),
                            _ToggleRow(
                              icon: TablerIcons.fileZip,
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
                            Divider(height: 1, color: scheme.outlineVariant),
                          ],
                          _ToggleRow(
                            icon: TablerIcons.bookmark,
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
                              ? TablerIcons.fileText
                              : TablerIcons.download,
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
                              : _format == ExportFormat.svg
                              ? 'Download SVG'
                              : 'Download',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                  style: FilledButton.styleFrom(
                    backgroundColor: ink,
                    foregroundColor: scheme.surface,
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

