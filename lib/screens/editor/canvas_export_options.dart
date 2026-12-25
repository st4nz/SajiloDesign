part of '../canvas_screen.dart';

extension _CanvasExportOptionsExt on _CanvasScreenState {
  Future<void> _showTemplatesSheet() async {
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetTall,
      () => showModalBottomSheet<void>(
        barrierColor: Colors.transparent,
        context: context,
        isScrollControlled: true,
        builder: (context) => TemplatesSheet(
          onApply: (t, keepExisting) =>
              _applyTemplate(t, keepExisting: keepExisting),
        ),
      ),
    );
  }


  Future<Uint8List> _renderExport(ExportOptions options) async {
    final prevSelected = Set<String>.from(_selectedIds);
    final prevTransparent = _exportTransparent;
    final prevPageIndex = _pageIndex;
    _syncActivePage();
    final requested = options.pageIndices ?? [_pageIndex];
    final targetPages = requested
        .where((i) => i >= 0 && i < _pages.length)
        .toList();
    if (targetPages.isEmpty) targetPages.add(_pageIndex);

    _applyState(() {
      _selectedIds.clear();
      _exporting = true;
      _exportTransparent =
          options.format == ExportFormat.png && options.transparentBackground;
    });
    try {
      if (options.format == ExportFormat.pdf && targetPages.length > 1) {
        final pdfPages =
            <({Uint8List jpegBytes, int widthPx, int heightPx})>[];
        for (final pageIdx in targetPages) {
          if (!mounted) throw StateError('Editor closed during export.');
          if (_pageIndex != pageIdx) {
            _applyState(() => _loadPageIntoActive(pageIdx));
          }
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted) throw StateError('Editor closed during export.');
          final boundary =
              _canvasKey.currentContext?.findRenderObject()
                  as RenderRepaintBoundary?;
          if (boundary == null) {
            throw StateError('Canvas is not ready to export.');
          }
          pdfPages.add(
            await CanvasExporter.encodeBoundaryJpeg(
              boundary: boundary,
              designWidth: _draft.width,
              options: options,
            ),
          );
        }
        return CanvasExporter.buildMultiPagePdf(pdfPages);
      }

      if (!mounted) throw StateError('Editor closed during export.');
      final onlyPage = targetPages.first;
      if (_pageIndex != onlyPage) {
        _applyState(() => _loadPageIntoActive(onlyPage));
      }
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) throw StateError('Editor closed during export.');
      final boundary =
          _canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Canvas is not ready to export.');
      }
      return await CanvasExporter.encodeBoundary(
        boundary: boundary,
        designWidth: _draft.width,
        options: options,
      );
    } finally {
      if (mounted) {
        _applyState(() {
          if (_pageIndex != prevPageIndex) {
            _loadPageIntoActive(prevPageIndex);
          }
          _selectedIds
            ..clear()
            ..addAll(prevSelected);
          _exporting = false;
          _exportTransparent = prevTransparent;
        });
      }
    }
  }

  Future<void> _quickDownload() async {
    if (_quickDownloading) return;
    _applyState(() => _quickDownloading = true);
    const options = ExportOptions(format: ExportFormat.png);
    try {
      final bytes = await _renderExport(options);
      await CanvasExporter.saveToGallery(
        title: _draft.title,
        bytes: bytes,
        options: options,
      );
      if (!mounted) return;
      await showDownloadCompleteSheet(
        context,
        title: _draft.title,
        bytes: bytes,
        options: options,
        previewFallback: DraftPreview(draft: _draft),
        onShare: () => CanvasExporter.shareBytes(
          title: _draft.title,
          bytes: bytes,
          options: options,
        ),
      );
    } catch (err) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Download failed',
        message: '$err',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) _applyState(() => _quickDownloading = false);
    }
  }

  Future<void> _renameCurrentDraft() async {
    final next = await showRenameDraftDialog(
      context,
      currentTitle: _draft.title,
    );
    if (next == null || !mounted) return;
    _applyState(() {
      _draft = _draft.copyWith(title: next);
    });
    _save();
  }

  Future<void> _showViewOptionsSheet() async {
    final media = MediaQuery.of(context);
    final box = _moreButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final topOffset = box != null
        ? box.localToGlobal(Offset(0, box.size.height)).dy + 10
        : media.padding.top + 62;
    const rightOffset = 12.0;

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close view options',
      barrierColor: Colors.transparent,
      transitionDuration: const Duration(milliseconds: 160),
      transitionBuilder: (context, anim, _, child) {
        final curve = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curve,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.92, end: 1.0).animate(curve),
            alignment: Alignment.topRight,
            child: child,
          ),
        );
      },
      pageBuilder: (dialogContext, _, _) => Stack(
        children: [
          Positioned(
            top: topOffset,
            right: rightOffset,
            width: 248,
            child: StatefulBuilder(
              builder: (context, setMenuState) {
                void toggle(VoidCallback fn) {
                  _applyState(fn);
                  _canvasTick.value++;
                  setMenuState(() {});
                }

                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  elevation: 12,
                  shadowColor: Colors.black.withValues(alpha: 0.14),
                  clipBehavior: Clip.antiAlias,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(
                          onTap: () {
                            Navigator.of(dialogContext).pop();
                            unawaited(_renameCurrentDraft());
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _draft.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: Color(0xFF111214),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  LucideIcons.pencil,
                                  size: 13,
                                  color: Color(0xFF64748B),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _draft.sizeLabel,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w400,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const Divider(height: 1, color: Color(0xFFF0F1F4)),
                        OptionActionRow(
                          icon: LucideIcons.history,
                          label: 'Version history',
                          onTap: () {
                            Navigator.of(dialogContext).pop();
                            _showVersionHistory();
                          },
                        ),
                        if (_elements.isNotEmpty) ...[
                          const Divider(height: 1, color: Color(0xFFF0F1F4)),
                          OptionActionRow(
                            icon: LucideIcons.squareCheckBig,
                            label: 'Select all',
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              _applyState(() {
                                _canvasSelected = false;
                                _selectedIds
                                  ..clear()
                                  ..addAll(_elements.map((e) => e.id));
                              });
                              _canvasTick.value++;
                            },
                          ),
                        ],
                        if (_selectedIds.isNotEmpty) ...[
                          const Divider(height: 1, color: Color(0xFFF0F1F4)),
                          OptionActionRow(
                            icon: LucideIcons.squareMinus,
                            label: 'Deselect',
                            onTap: () {
                              Navigator.of(dialogContext).pop();
                              _clearSelection();
                            },
                          ),
                        ],
                        const Divider(height: 1, color: Color(0xFFF0F1F4)),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(14, 10, 14, 4),
                          child: Text(
                            'Guides',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w400,
                              letterSpacing: 0.2,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                        OptionSwitchRow(
                          icon: LucideIcons.ruler,
                          label: 'Rulers',
                          value: _showRulers,
                          onChanged: (v) => toggle(() => _showRulers = v),
                        ),
                        OptionSwitchRow(
                          icon: LucideIcons.grid3x3,
                          label: 'Grid',
                          value: _showGrid,
                          onChanged: (v) => toggle(() => _showGrid = v),
                        ),
                        OptionSwitchRow(
                          icon: LucideIcons.scan,
                          label: 'Margins',
                          value: _showMargins,
                          onChanged: (v) => toggle(() => _showMargins = v),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

}
