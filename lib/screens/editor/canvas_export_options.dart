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


  Future<void> _precachePageImages(CanvasPage page) async {
    final paths = <String>{
      if (page.backgroundImagePath != null &&
          page.backgroundImagePath!.isNotEmpty)
        page.backgroundImagePath!,
      for (final el in page.elements)
        if (el.visible &&
            el.type == ElementType.image &&
            el.imagePath != null &&
            el.imagePath!.isNotEmpty)
          el.imagePath!,
    };
    for (final path in paths) {
      if (!mounted) return;
      final provider = path.startsWith('asset:')
          ? AssetImage(path.substring(6)) as ImageProvider
          : FileImage(File(path));
      try {
        await precacheImage(provider, context);
      } catch (_) {
        // Missing/corrupt image shouldn't abort exporting the rest of the page.
      }
    }
  }

  Future<Uint8List> _renderExport(ExportOptions options) async {
    final prevSelected = Set<String>.from(_selectedIds);
    final prevCanvasSelected = _canvasSelected;
    final prevZoom = Matrix4.copy(_zoom.value);
    final prevIsZoomedIn = _isZoomedIn;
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
      if (options.format == ExportFormat.mp4) {
        throw StateError(
          'Use MP4 Download to export video with Media3.',
        );
      }
      if (options.format == ExportFormat.svg) {
        final target = targetPages.first;
        final page = _pages[target];
        return await SvgExporter.buildSvgBytesAsync(
          width: _draft.width,
          height: _draft.height,
          backgroundColor: page.backgroundColor,
          backgroundGradientEnd: page.backgroundGradientEnd,
          backgroundImagePath: page.backgroundImagePath,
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
          await _precachePageImages(_pages[pageIdx]);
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
        await _precachePageImages(_pages[onlyPage]);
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
          _zoom.value = prevZoom;
          _isZoomedIn = prevIsZoomedIn;
          _canvasSelected = prevCanvasSelected;
          _selectedIds
            ..clear()
            ..addAll(prevSelected);
          _exporting = false;
          _exportTransparent = prevTransparent;
        });
      }
    }
  }

  Future<String> _renderVideoOverlayPng(ExportOptions options) async {
    final prevSelected = Set<String>.from(_selectedIds);
    final prevCanvasSelected = _canvasSelected;
    final prevZoom = Matrix4.copy(_zoom.value);
    final prevIsZoomedIn = _isZoomedIn;
    final prevTransparent = _exportTransparent;
    final hiddenIds = <String>[];
    for (final el in _elements) {
      if (el.isTimelineClip && el.visible) {
        el.visible = false;
        hiddenIds.add(el.id);
      }
    }
    _applyState(() {
      _selectedIds.clear();
      _exporting = true;
      _exportTransparent = true;
    });
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) throw StateError('Editor closed during export.');
      final boundary =
          _canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Canvas is not ready to export.');
      }
      final outW = options.outputWidth(_draft.width, _draft.height);
      final pngBytes = await CanvasExporter.encodeBoundary(
        boundary: boundary,
        designWidth: _draft.width,
        options: ExportOptions(
          format: ExportFormat.png,
          scale: outW / math.max(1, _draft.width),
          transparentBackground: true,
        ),
      );
      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/sajilo_overlay_${DateTime.now().microsecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(pngBytes, flush: true);
      return file.path;
    } finally {
      for (final el in _elements) {
        if (hiddenIds.contains(el.id)) el.visible = true;
      }
      if (mounted) {
        _applyState(() {
          _zoom.value = prevZoom;
          _isZoomedIn = prevIsZoomedIn;
          _canvasSelected = prevCanvasSelected;
          _selectedIds
            ..clear()
            ..addAll(prevSelected);
          _exporting = false;
          _exportTransparent = prevTransparent;
        });
      }
    }
  }

  Future<void> _exportVideoMp4(ExportOptions options) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError(
        'MP4 video export is supported on Android devices. On web, choose PNG, JPG, or PDF.',
      );
    }
    _stopVideoPlayback();
    final allClips = VideoTimelineMath.sortedClips(_elements);
    final seqClips = allClips.where((c) => !c.videoIsOverlay).toList();
    final clips = seqClips.isNotEmpty ? seqClips : allClips;
    if (clips.isEmpty) {
      throw StateError('No video clips found on this page.');
    }
    final hasOverlay = _elements.any(
      (e) => e.visible && !e.isTimelineClip,
    );
    final outW = options.outputWidth(_draft.width, _draft.height);
    final outH = options.outputHeight(_draft.height, _draft.width);
    String? overlayPath;
    final progress = ValueNotifier<double>(0);
    BuildContext? sheetContext;
    var sheetOpen = false;

    void dismissSheet() {
      final ctx = sheetContext;
      sheetContext = null;
      sheetOpen = false;
      if (ctx != null && ctx.mounted) Navigator.of(ctx).pop();
    }

    try {
      if (hasOverlay) {
        overlayPath = await _renderVideoOverlayPng(options);
      }
      try {
        await VideoMetadataService.startExportMp4(
          clips: clips,
          outputWidth: outW,
          outputHeight: outH,
          overlayPngPath: overlayPath,
        );
      } on PlatformException catch (e) {
        if (e.code != 'busy') rethrow;
      }
      if (!mounted) return;
      sheetOpen = true;
      unawaited(
        showDownloadingSheet(
          context,
          title: _draft.title,
          draft: _draft,
          progress: progress,
          onClose: dismissSheet,
          onCancel: () async {
            await VideoMetadataService.cancelExport();
            dismissSheet();
          },
        ),
      );

      String? mp4Path;
      var saved = false;
      while (mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        final status = await VideoMetadataService.exportStatus();
        progress.value = status.progress;
        if (status.isDone) {
          mp4Path = status.outputPath;
          saved = status.savedToGallery;
          break;
        }
        if (status.isFailed) {
          throw StateError(status.error ?? 'MP4 export failed.');
        }
        if (status.isCanceled) {
          return;
        }
      }
      if (sheetOpen) dismissSheet();
      if (!mounted) return;
      if (mp4Path == null || mp4Path.isEmpty) {
        throw StateError('MP4 export did not produce an output file.');
      }
      if (!saved) {
        await CanvasExporter.saveVideoToGallery(mp4Path);
      }
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Video saved',
        message: 'Saved to gallery (${options.videoQuality.label}).',
        actions: [
          GlassDialogAction(
            label: 'Share',
            onPressed: () {
              Navigator.of(context).pop();
              unawaited(
                CanvasExporter.shareVideoFile(
                  title: _draft.title,
                  videoPath: mp4Path!,
                ),
              );
            },
          ),
          GlassDialogAction(
            label: 'Done',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      dismissSheet();
      if (overlayPath != null) {
        try {
          final f = File(overlayPath);
          if (await f.exists()) await f.delete();
        } catch (_) {}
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
    final ar = scene.aspectRatio;
    final ew = (w / h > ar) ? w : h * ar;
    final eh = ew / ar;
    final element = EditorElement(
      id: _newId(),
      type: ElementType.image,
      x: (w - ew) / 2,
      y: (h - eh) / 2,
      width: ew,
      height: eh,
      imagePath: '',
      imageFit: 'cover',
      mockupAsset: scene.assetPath,
      mockupScreen: scene.screen,
      mockupQuad: scene.screenQuad,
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

  Future<void> _createNewDesignFromMenu() async {
    final next = await ResizeDesignSheet.show(
      context,
      currentWidth: _draft.width,
      currentHeight: _draft.height,
    );
    if (next == null || !mounted) return;
    final now = DateTime.now();
    final created = Draft(
      id: now.microsecondsSinceEpoch.toString(),
      title: Draft.untitledTitle,
      width: next.width,
      height: next.height,
      createdAt: now,
      updatedAt: now,
    );
    await DraftStore.upsert(created);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: created)),
    );
  }

  Future<void> _duplicateCurrentDraft() async {
    _syncActivePage();
    final base = Draft.fromPages(_draft, _pages, updatedAt: DateTime.now());
    final copy = base.duplicate(title: '${base.title} (Copy)');
    await DraftStore.upsert(copy);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: copy)),
    );
  }

  Future<void> _moveCurrentDraftToTrash() async {
    final confirmed = await GlassDialog.show<bool>(
      context: context,
      title: 'Move to trash?',
      message: '"${_draft.title}" will be moved to Trash. You can restore it anytime from More → Trash.',
      actions: [
        GlassDialogAction(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: 'Move to trash',
          isPrimary: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    await _saveQueue;
    _syncActivePage();
    final snapshot = Draft.fromPages(_draft, _pages, updatedAt: DateTime.now());
    await TrashStore.upsert(snapshot);
    await DraftStore.remove(snapshot.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _showResizeSheet() async {
    final next = await ResizeDesignSheet.show(
      context,
      currentWidth: _draft.width,
      currentHeight: _draft.height,
    );
    if (next == null || !mounted) return;
    if (next.width == _draft.width && next.height == _draft.height) return;
    _syncActivePage();
    _mutate(() {
      final base = Draft.fromPages(_draft, _pages);
      final resized = resizeDraft(
        base,
        newWidth: next.width,
        newHeight: next.height,
      );
      _draft = resized;
      _pages = resized.pages.map((p) => p.copy()).toList();
      _loadPageIntoActive(_pageIndex.clamp(0, _pages.length - 1));
    });
  }

  List<({int pageIndex, String elementId, int start, int end})>
  _findTextMatches(String query) {
    if (query.isEmpty) return const [];
    _syncActivePage();
    final pattern = RegExp(RegExp.escape(query), caseSensitive: false);
    final matches = <({int pageIndex, String elementId, int start, int end})>[];
    for (var pageIdx = 0; pageIdx < _pages.length; pageIdx++) {
      final page = _pages[pageIdx];
      for (final el in page.elements) {
        if (el.type != ElementType.text) continue;
        for (final m in pattern.allMatches(el.text)) {
          matches.add((
            pageIndex: pageIdx,
            elementId: el.id,
            start: m.start,
            end: m.end,
          ));
        }
      }
    }
    return matches;
  }

  void _focusTextMatch(
    ({int pageIndex, String elementId, int start, int end}) match,
  ) {
    _applyState(() {
      if (_pageIndex != match.pageIndex) {
        _loadPageIntoActive(match.pageIndex);
      }
      if (!_viewingMode) {
        _canvasSelected = false;
        _selectedIds
          ..clear()
          ..add(match.elementId);
      }
    });
    _canvasTick.value++;
  }

  bool _replaceSingleTextMatch(
    ({int pageIndex, String elementId, int start, int end}) match,
    String replace,
  ) {
    _syncActivePage();
    var replaced = false;
    _mutate(() {
      final nextPages = _pages.map((p) => p.copy()).toList();
      if (match.pageIndex >= nextPages.length) return;
      final page = nextPages[match.pageIndex];
      final idx = page.elements.indexWhere((e) => e.id == match.elementId);
      if (idx == -1) return;
      final el = page.elements[idx];
      if (el.type != ElementType.text) return;
      if (match.start < 0 || match.end > el.text.length) return;
      el.text = el.text.replaceRange(match.start, match.end, replace);
      _pages = nextPages;
      _loadPageIntoActive(match.pageIndex);
      if (!_viewingMode) {
        _canvasSelected = false;
        _selectedIds
          ..clear()
          ..add(match.elementId);
      }
      replaced = true;
    });
    return replaced;
  }

  int _replaceAllText(String find, String replace) {
    if (find.isEmpty) return 0;
    _syncActivePage();
    final pattern = RegExp(RegExp.escape(find), caseSensitive: false);
    var replaced = 0;
    _mutate(() {
      final nextPages = _pages.map((p) => p.copy()).toList();
      for (final page in nextPages) {
        for (final el in page.elements) {
          if (el.type != ElementType.text) continue;
          final matches = pattern.allMatches(el.text).length;
          if (matches > 0) {
            el.text = el.text.replaceAll(pattern, replace);
            replaced += matches;
          }
        }
      }
      if (replaced > 0) {
        _pages = nextPages;
        _loadPageIntoActive(_pageIndex.clamp(0, _pages.length - 1));
      }
    });
    return replaced;
  }

  Future<void> _showViewOptionsSheet() async {
    final media = MediaQuery.of(context);
    var subview = 0; // 0 = main, 1 = guides, 2 = find/replace, 3 = help, 4 = mode
    var activeMatchIndex = 0;
    String saveStatus = _saveFailed ? 'Save failed' : 'All changes saved';

    final sheetBg = Theme.of(context).colorScheme.surfaceContainer;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: false,
      backgroundColor: sheetBg,
      barrierColor: Colors.black.withValues(alpha: 0.35),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(kAppSheetTopRadius),
        ),
      ),
      builder: (sheetContext) => _FindReplaceControllerScope(
        builder: (context, findCtrl, replaceCtrl) => ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
          child: StatefulBuilder(
            builder: (context, setSheetState) {
            final scheme = Theme.of(context).colorScheme;
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final ink = scheme.onSurface;
            final muted = scheme.onSurfaceVariant;
            void toggle(VoidCallback fn) {
              _applyState(fn);
              _canvasTick.value++;
              setSheetState(() {});
            }

            void closeAndRun(VoidCallback fn) {
              Navigator.of(sheetContext).pop();
              fn();
            }

            final divider = Divider(
              height: 1,
              thickness: 1,
              color: scheme.outlineVariant,
            );

            Widget handle() => Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 14),
                child: SizedBox(
                  width: 38,
                  height: 4,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF454954)
                          : const Color(0xFFD5D8DE),
                      borderRadius: const BorderRadius.all(Radius.circular(2)),
                    ),
                  ),
                ),
              ),
            );

            Widget subHeader(String title) => Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 16, 10),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: Icon(
                      TablerIcons.chevronLeft,
                      size: 22,
                      color: ink,
                    ),
                    onPressed: () => setSheetState(() => subview = 0),
                  ),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      letterSpacing: -0.2,
                    ),
                  ),
                ],
              ),
            );

            Widget content;
            if (subview == 1) {
              content = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  handle(),
                  subHeader('Rulers and guides'),
                  divider,
                  const SizedBox(height: 6),
                  _MoreSwitchRow(
                    icon: TablerIcons.ruler,
                    label: 'Rulers',
                    value: _showRulers,
                    onChanged: (v) => toggle(() => _showRulers = v),
                  ),
                  _MoreSwitchRow(
                    icon: TablerIcons.grid3x3,
                    label: 'Grid',
                    value: _showGrid,
                    onChanged: (v) => toggle(() => _showGrid = v),
                  ),
                  _MoreSwitchRow(
                    icon: TablerIcons.scan,
                    label: 'Margins',
                    value: _showMargins,
                    onChanged: (v) => toggle(() => _showMargins = v),
                  ),
                  if (_elements.isNotEmpty || _selectedIds.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    divider,
                    const SizedBox(height: 6),
                    if (_elements.isNotEmpty)
                      _MoreMenuRow(
                        icon: TablerIcons.squareCheck,
                        label: 'Select all',
                        onTap: () => closeAndRun(() {
                          _applyState(() {
                            _canvasSelected = false;
                            _selectedIds
                              ..clear()
                              ..addAll(_elements.map((e) => e.id));
                          });
                          _canvasTick.value++;
                        }),
                      ),
                    if (_selectedIds.isNotEmpty)
                      _MoreMenuRow(
                        icon: TablerIcons.squareX,
                        label: 'Deselect',
                        onTap: () => closeAndRun(_clearSelection),
                      ),
                  ],
                  const SizedBox(height: 18),
                ],
              );
            } else if (subview == 2) {
              final query = findCtrl.text;
              final matches = _findTextMatches(query);
              final hasMatches = matches.isNotEmpty;
              final clampedIndex = hasMatches
                  ? activeMatchIndex.clamp(0, matches.length - 1)
                  : 0;
              final primary = scheme.primary;
              final fieldBorder = BorderSide(
                color: isDark
                    ? const Color(0xFF3A3E48)
                    : const Color(0xFFD1D5DB),
                width: 1.2,
              );
              final fieldFill = isDark
                  ? const Color(0xFF23252C)
                  : Colors.white;
              final disabledBg = isDark
                  ? const Color(0xFF262932)
                  : const Color(0xFFF1F2F4);
              final disabledFg = isDark
                  ? const Color(0xFF6B7280)
                  : const Color(0xFF94A3B8);
              final fieldDecoration = InputDecoration(
                filled: true,
                fillColor: fieldFill,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: fieldBorder,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: fieldBorder,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: primary, width: 1.5),
                ),
              );

              void stepMatch(int delta) {
                if (!hasMatches) return;
                final nextIndex = (clampedIndex + delta + matches.length) %
                    matches.length;
                activeMatchIndex = nextIndex;
                _focusTextMatch(matches[nextIndex]);
                setSheetState(() {});
              }

              content = Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    handle(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
                      child: SizedBox(
                        height: 44,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Text(
                              'Find and replace text',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: ink,
                                letterSpacing: -0.2,
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: 'Back',
                                icon: Icon(
                                  TablerIcons.arrowLeft,
                                  size: 22,
                                  color: ink,
                                ),
                                onPressed: () =>
                                    setSheetState(() => subview = 0),
                              ),
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: IconButton(
                                tooltip: 'Close',
                                icon: Icon(
                                  TablerIcons.x,
                                  size: 22,
                                  color: ink,
                                ),
                                onPressed: () =>
                                    Navigator.of(sheetContext).pop(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 16, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Find',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: findCtrl,
                                  autofocus: true,
                                  style: TextStyle(
                                    fontSize: 15,
                                    color: ink,
                                  ),
                                  decoration: fieldDecoration,
                                  onChanged: (value) {
                                    final nextMatches = _findTextMatches(value);
                                    activeMatchIndex = 0;
                                    if (nextMatches.isNotEmpty) {
                                      _focusTextMatch(nextMatches.first);
                                    }
                                    setSheetState(() {});
                                  },
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                tooltip: 'Previous match',
                                icon: const Icon(
                                  TablerIcons.chevronLeft,
                                  size: 20,
                                ),
                                color: ink,
                                disabledColor: disabledFg,
                                visualDensity: VisualDensity.compact,
                                onPressed: hasMatches
                                    ? () => stepMatch(-1)
                                    : null,
                              ),
                              IconButton(
                                tooltip: 'Next match',
                                icon: const Icon(
                                  TablerIcons.chevronRight,
                                  size: 20,
                                ),
                                color: ink,
                                disabledColor: disabledFg,
                                visualDensity: VisualDensity.compact,
                                onPressed: hasMatches
                                    ? () => stepMatch(1)
                                    : null,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Text(
                              'Replace with',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: TextField(
                              controller: replaceCtrl,
                              style: TextStyle(
                                fontSize: 15,
                                color: ink,
                              ),
                              decoration: fieldDecoration,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      backgroundColor: Colors.transparent,
                                      foregroundColor: ink,
                                      disabledForegroundColor: disabledFg,
                                      side: BorderSide(
                                        color: hasMatches
                                            ? (isDark
                                                  ? const Color(0xFF4B5563)
                                                  : const Color(0xFFD1D5DB))
                                            : scheme.outlineVariant,
                                        width: 1.2,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      textStyle: const TextStyle(
                                        fontFamily: 'InterUI',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onPressed: hasMatches
                                        ? () {
                                            _replaceAllText(
                                              query,
                                              replaceCtrl.text,
                                            );
                                            activeMatchIndex = 0;
                                            setSheetState(() {});
                                          }
                                        : null,
                                    child: const Text('Replace all'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(48),
                                      elevation: 0,
                                      backgroundColor: primary,
                                      foregroundColor: Colors.white,
                                      disabledBackgroundColor: disabledBg,
                                      disabledForegroundColor: disabledFg,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      textStyle: const TextStyle(
                                        fontFamily: 'InterUI',
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    onPressed: hasMatches
                                        ? () {
                                            final replacement =
                                                replaceCtrl.text;
                                            final current =
                                                matches[clampedIndex];
                                            final selfMatches = RegExp(
                                              RegExp.escape(query),
                                              caseSensitive: false,
                                            ).allMatches(replacement).length;
                                            if (_replaceSingleTextMatch(
                                              current,
                                              replacement,
                                            )) {
                                              final remaining =
                                                  _findTextMatches(query);
                                              if (remaining.isNotEmpty) {
                                                activeMatchIndex =
                                                    (clampedIndex +
                                                        selfMatches) %
                                                    remaining.length;
                                                _focusTextMatch(
                                                  remaining[activeMatchIndex],
                                                );
                                              } else {
                                                activeMatchIndex = 0;
                                              }
                                            }
                                            setSheetState(() {});
                                          }
                                        : null,
                                    child: const Text('Replace'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            } else if (subview == 3) {
              content = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  handle(),
                  subHeader('Help'),
                  divider,
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Quick tips',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Tap any template or size on Home to start designing. Double-tap any text layer to edit it inline, or long-press multiple elements to group them.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Recovering deleted work',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Deleted designs move to More → Trash instead of disappearing right away. Open a card menu to restore it back to Library.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Feedback & bugs',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Open an issue or feature request anytime at github.com/st4nz/SajiloDesign/issues.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            } else if (subview == 4) {
              content = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  handle(),
                  subHeader('Mode'),
                  divider,
                  const SizedBox(height: 6),
                  _ModeOptionRow(
                    icon: TablerIcons.pencil,
                    title: 'Editing',
                    subtitle: 'Add, move, and edit elements',
                    selected: !_viewingMode,
                    onTap: () {
                      _setViewingMode(false);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                  _ModeOptionRow(
                    icon: TablerIcons.eye,
                    title: 'Viewing',
                    subtitle: 'Read-only preview without accidental edits',
                    selected: _viewingMode,
                    onTap: () {
                      _setViewingMode(true);
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                  const SizedBox(height: 16),
                ],
              );
            } else {
              content = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  handle(),
                  // Header: bold inline title + pencil, metadata folder line.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _InlineDraftTitle(
                          title: _draft.title,
                          textStyle: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.3,
                            color: ink,
                          ),
                          iconSize: 19,
                          iconColor: ink,
                          cursorColor: ink,
                          selectionColor: ink.withValues(alpha: 0.16),
                          onCommit: (next) {
                            _commitDraftTitle(next);
                            setSheetState(() {});
                          },
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(top: 1.5),
                              child: Icon(
                                TablerIcons.folder,
                                size: 15,
                                color: muted,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                'Your drafts • ${_draft.width}px × ${_draft.height}px',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  height: 1.35,
                                  color: muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  divider,
                  const SizedBox(height: 4),
                  _MoreMenuRow(
                    icon: _viewingMode ? TablerIcons.eye : TablerIcons.pencil,
                    label: 'Mode',
                    trailingText: _viewingMode ? 'Viewing' : 'Editing',
                    showChevron: true,
                    onTap: () => setSheetState(() => subview = 4),
                  ),
                  const SizedBox(height: 4),
                  divider,
                  const SizedBox(height: 6),
                  _MoreMenuRow(
                    icon: TablerIcons.squarePlus,
                    label: 'Create new design',
                    onTap: () => closeAndRun(
                      () => unawaited(_createNewDesignFromMenu()),
                    ),
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.cloudUpload,
                    label: 'Upload files',
                    onTap: () =>
                        closeAndRun(() => unawaited(_showUploadsSheet())),
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.copy,
                    label: 'Make a copy',
                    onTap: () =>
                        closeAndRun(() => unawaited(_duplicateCurrentDraft())),
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.resize,
                    label: 'Resize',
                    onTap: () =>
                        closeAndRun(() => unawaited(_showResizeSheet())),
                  ),
                  const SizedBox(height: 6),
                  divider,
                  const SizedBox(height: 6),
                  _MoreMenuRow(
                    icon: TablerIcons.layoutGrid,
                    label: 'View all pages',
                    onTap: () =>
                        closeAndRun(() => unawaited(_openPagesOverview())),
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.hash,
                    label: 'Rulers and guides',
                    showChevron: true,
                    onTap: () => setSheetState(() => subview = 1),
                  ),
                  const SizedBox(height: 6),
                  divider,
                  const SizedBox(height: 6),
                  _MoreMenuRow(
                    icon: TablerIcons.cloudCheck,
                    label: 'Save',
                    trailingText: saveStatus,
                    onTap: () {
                      _save();
                      setSheetState(() {
                        saveStatus = _saveFailed
                            ? 'Save failed'
                            : 'All changes saved';
                      });
                    },
                  ),
                  _MoreMenuRow(
                    icon: _draft.starred
                        ? TablerIcons.heartFilled
                        : TablerIcons.heart,
                    label: _draft.starred
                        ? 'Saved to favorites'
                        : 'Save to favorites',
                    fontWeight: _draft.starred
                        ? FontWeight.w600
                        : FontWeight.w400,
                    onTap: () {
                      _applyState(() {
                        _draft = _draft.copyWith(starred: !_draft.starred);
                      });
                      _save();
                      setSheetState(() {});
                    },
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.download,
                    label: 'Download',
                    onTap: () =>
                        closeAndRun(() => unawaited(_showExportSheet())),
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.share,
                    label: 'Share',
                    onTap: () =>
                        closeAndRun(() => unawaited(_showShareSheet())),
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.history,
                    label: 'Version history',
                    onTap: () => closeAndRun(() {
                      unawaited(
                        showVersionHistorySheet(
                          this.context,
                          draftId: _draft.id,
                          onRestore: (restored) {
                            _mutate(() {
                              _draft = Draft.fromPages(
                                _draft,
                                restored.pages,
                                updatedAt: DateTime.now(),
                              ).copyWith(
                                title: restored.title,
                                width: restored.width,
                                height: restored.height,
                              );
                              _pages = restored.pages
                                  .map((p) => p.copy())
                                  .toList();
                              _loadPageIntoActive(
                                _pageIndex.clamp(0, _pages.length - 1),
                              );
                            });
                          },
                        ),
                      );
                    }),
                  ),
                  _MoreMenuRow(
                    icon: TablerIcons.trash,
                    label: 'Move to trash',
                    onTap: () => closeAndRun(
                      () => unawaited(_moveCurrentDraftToTrash()),
                    ),
                  ),
                  const SizedBox(height: 6),
                  divider,
                  const SizedBox(height: 6),
                  _MoreMenuRow(
                    icon: TablerIcons.search,
                    label: 'Find and replace text',
                    onTap: () => setSheetState(() => subview = 2),
                  ),
                  const SizedBox(height: 6),
                  divider,
                  const SizedBox(height: 6),
                  _MoreMenuRow(
                    icon: TablerIcons.helpCircle,
                    label: 'Help',
                    showChevron: true,
                    onTap: () => setSheetState(() => subview = 3),
                  ),
                  const SizedBox(height: 16),
                ],
              );
            }

            return SafeArea(
              top: false,
              child: SingleChildScrollView(child: content),
            );
          },
        ),
        ),
      ),
    );
  }
}

/// Owns the Find/Replace text controllers for the lifetime of the modal route
/// so they are disposed only after the exit animation unmounts the sheet.
class _FindReplaceControllerScope extends StatefulWidget {
  const _FindReplaceControllerScope({required this.builder});

  final Widget Function(
    BuildContext context,
    TextEditingController findCtrl,
    TextEditingController replaceCtrl,
  ) builder;

  @override
  State<_FindReplaceControllerScope> createState() =>
      _FindReplaceControllerScopeState();
}

class _FindReplaceControllerScopeState
    extends State<_FindReplaceControllerScope> {
  final _findCtrl = TextEditingController();
  final _replaceCtrl = TextEditingController();

  @override
  void dispose() {
    _findCtrl.dispose();
    _replaceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _findCtrl, _replaceCtrl);
}

/// One row inside the Canva-style canvas More bottom sheet.
class _MoreMenuRow extends StatelessWidget {
  const _MoreMenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showChevron = false,
    this.trailingText,
    this.fontWeight = FontWeight.w400,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showChevron;
  final String? trailingText;
  final FontWeight fontWeight;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 22, color: ink),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: fontWeight,
                  color: ink,
                ),
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 10),
              Text(
                trailingText!,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (showChevron)
              Icon(
                TablerIcons.chevronRight,
                size: 18,
                color: ink,
              ),
          ],
        ),
      ),
    );
  }
}

/// Selectable mode row inside the canvas More menu's Mode subview.
class _ModeOptionRow extends StatelessWidget {
  const _ModeOptionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          children: [
            Icon(icon, size: 22, color: ink),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(
                TablerIcons.check,
                size: 20,
                color: ink,
              ),
          ],
        ),
      ),
    );
  }
}

/// Switch row matching the spacing and weight of [_MoreMenuRow].
class _MoreSwitchRow extends StatelessWidget {
  const _MoreSwitchRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = scheme.onSurface;
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Icon(icon, size: 22, color: ink),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w400,
                  color: ink,
                ),
              ),
            ),
            Switch.adaptive(
              value: value,
              activeTrackColor: scheme.primary,
              onChanged: onChanged,
            ),
          ],
        ),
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
              TablerIcons.pencil,
              size: widget.iconSize,
              color: widget.iconColor,
            ),
          ],
        ),
      ),
    );
  }
}
