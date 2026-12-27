part of '../canvas_screen.dart';

extension _CanvasExportOptionsExt on _CanvasScreenState {
  Future<void> _showTemplatesSheet() async {
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetTall,
      docked: true,
      () => showCanvasModalPopup<void>(
        context: context,
        docked: true,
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
          (options.format == ExportFormat.png ||
              options.format == ExportFormat.svg) &&
          options.transparentBackground;
    });
    try {
      if (options.format == ExportFormat.svg) {
        final target = targetPages.first;
        final page = _pages[target];
        return SvgExporter.buildSvgBytes(
          width: _draft.width,
          height: _draft.height,
          backgroundColor: page.backgroundColor,
          backgroundGradientEnd: page.backgroundGradientEnd,
          elements: page.elements,
          transparentBackground: options.transparentBackground,
        );
      }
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
        return CanvasExporter.buildMultiPagePdf(
          pdfPages,
          cropMarks: options.cropMarks,
        );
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

  /// Adds the mockup scene as an image element with a photo slot in the
  /// phone screen, then opens the photo picker straight away.
  void _startMockup(MockupScene scene) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final side = math.max(w, h);
    final element = EditorElement(
      id: _newId(),
      type: ElementType.image,
      x: (w - side) / 2,
      y: (h - side) / 2,
      width: side,
      height: side,
      imagePath: '',
      imageFit: 'cover',
      mockupAsset: scene.assetPath,
      mockupScreen: scene.screen,
    );
    _addElement(element);
    unawaited(_replaceImage(element));
  }

  void _commitDraftTitle(String next) {
    final trimmed = next.trim();
    if (trimmed.isEmpty || trimmed == _draft.title || !mounted) return;
    _applyState(() {
      _draft = _draft.copyWith(title: trimmed);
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
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: _InlineDraftTitle(
                                  title: _draft.title,
                                  textStyle: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                    color: Color(0xFF111214),
                                  ),
                                  iconSize: 13,
                                  iconColor: const Color(0xFF64748B),
                                  cursorColor: const Color(0xFF111827),
                                  selectionColor: const Color(0x26111827),
                                  onCommit: (next) {
                                    _commitDraftTitle(next);
                                    setMenuState(() {});
                                  },
                                ),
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
                        const Divider(height: 1, color: Color(0xFFF0F1F4)),
                        OptionActionRow(
                          icon: LucideIcons.scaling,
                          label: 'Resize design',
                          onTap: () async {
                            Navigator.of(dialogContext).pop();
                            final next = await ResizeDesignSheet.show(
                              context,
                              currentWidth: _draft.width,
                              currentHeight: _draft.height,
                            );
                            if (next == null || !mounted) return;
                            if (next.width == _draft.width &&
                                next.height == _draft.height) {
                              return;
                            }
                            _syncActivePage();
                            _mutate(() {
                              final base = Draft.fromPages(_draft, _pages);
                              final resized = resizeDraft(
                                base,
                                newWidth: next.width,
                                newHeight: next.height,
                              );
                              _draft = resized;
                              _pages = resized.pages
                                  .map((p) => p.copy())
                                  .toList();
                              _loadPageIntoActive(
                                _pageIndex.clamp(0, _pages.length - 1),
                              );
                            });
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

/// Borderless inline draft title editor with pencil icon next to the text.
/// Saves on keyboard Done, focus loss, or tap outside.
class _InlineDraftTitle extends StatefulWidget {
  const _InlineDraftTitle({
    required this.title,
    required this.textStyle,
    required this.iconColor,
    required this.cursorColor,
    required this.selectionColor,
    required this.onCommit,
    this.iconSize = 14,
  });

  final String title;
  final TextStyle textStyle;
  final Color iconColor;
  final Color cursorColor;
  final Color selectionColor;
  final ValueChanged<String> onCommit;
  final double iconSize;

  @override
  State<_InlineDraftTitle> createState() => _InlineDraftTitleState();
}

class _InlineDraftTitleState extends State<_InlineDraftTitle> {
  late String _title = widget.title;
  bool _editing = false;
  TextEditingController? _ctrl;
  FocusNode? _focus;

  @override
  void didUpdateWidget(covariant _InlineDraftTitle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_editing && widget.title != oldWidget.title) {
      _title = widget.title;
    }
  }

  @override
  void dispose() {
    _focus?.removeListener(_handleFocusChange);
    _ctrl?.dispose();
    _focus?.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (_editing && _focus != null && !_focus!.hasFocus) {
      _commit();
    }
  }

  void _startEditing() {
    if (_editing) return;
    final ctrl = TextEditingController(text: _title)
      ..selection = TextSelection(baseOffset: 0, extentOffset: _title.length);
    final focus = FocusNode()..addListener(_handleFocusChange);
    _focus?.removeListener(_handleFocusChange);
    _ctrl?.dispose();
    _focus?.dispose();
    setState(() {
      _ctrl = ctrl;
      _focus = focus;
      _editing = true;
    });
  }

  void _commit() {
    if (!_editing) return;
    final next = _ctrl?.text.trim() ?? '';
    final unchanged = next.isEmpty || next == _title;
    setState(() {
      if (!unchanged) _title = next;
      _editing = false;
    });
    if (!unchanged) {
      widget.onCommit(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_editing) {
      final theme = Theme.of(context);
      return Theme(
        data: theme.copyWith(
          textSelectionTheme: TextSelectionThemeData(
            selectionColor: widget.selectionColor,
            cursorColor: widget.cursorColor,
            selectionHandleColor: widget.cursorColor,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: TextField(
            controller: _ctrl,
            focusNode: _focus,
            autofocus: true,
            cursorColor: widget.cursorColor,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _commit(),
            onTapOutside: (_) => _commit(),
            style: widget.textStyle,
            decoration: const InputDecoration(
              isCollapsed: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: 'Rename design',
      child: GestureDetector(
        onTap: _startEditing,
        behavior: HitTestBehavior.opaque,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                _title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: widget.textStyle,
              ),
            ),
            const SizedBox(width: 6),
            Icon(
              LucideIcons.pencil,
              size: widget.iconSize,
              color: widget.iconColor,
            ),
          ],
        ),
      ),
    );
  }
}
