part of '../canvas_screen.dart';

extension _CanvasToolSheetsExt on _CanvasScreenState {
  Future<void> _showTextSheet() async {
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetMedium,
      () => TextSheet.show(
        context,
        onAddTextBox: _addText,
        onAddHeading: () => _addStyledText(
          text: 'Add a heading',
          fontSizeRatio: 0.075,
          bold: true,
          widthRatio: 0.78,
          yRatio: 0.34,
        ),
        onAddSubheading: () => _addStyledText(
          text: 'Add a subheading',
          fontSizeRatio: 0.048,
          bold: true,
          widthRatio: 0.70,
          yRatio: 0.44,
        ),
        onAddBodyText: () => _addStyledText(
          text: 'Add a little bit of body text',
          fontSizeRatio: 0.032,
          bold: false,
          widthRatio: 0.68,
          yRatio: 0.54,
        ),
        onAddWithFont: (fontFamily) => _addText(fontFamily: fontFamily),
      ),
    );
  }

  void _editText(EditorElement el) {
    _applyState(() {
      _editTextId = el.id;
      _editTextToken++;
    });
    _canvasTick.value++;
  }

  void _openQuickFontStrip(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetCompact,
        () => showQuickFontStrip(
          context,
          element: el,
          updateElement: _updateElement,
          onOpenFullPicker: () => _pickFont(el),
        ),
      ),
    );
  }

  void _openDocumentTextStylesSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetMedium,
        () => showDocumentTextStylesSheet(
          context,
          element: el,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  void _openFontSizeSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetCompact,
        () => showFontSizeSheet(
          context,
          element: el,
          mutate: _mutate,
          liveUpdate: _updateElementLive,
          startGesture: _startGesture,
          endGesture: _endGesture,
        ),
      ),
    );
  }

  void _openTextFormatSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetCompact,
        () => showTextFormatSheet(
          context,
          element: el,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  void _openTextAdvancedSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetMedium,
        () => showTextAdvancedSheet(
          context,
          element: el,
          mutate: _mutate,
          liveUpdate: _updateElementLive,
          startGesture: _startGesture,
          endGesture: _endGesture,
        ),
      ),
    );
  }

  void _openTextEffectsSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetMedium,
        () => showTextEffectsSheet(
          context,
          element: el,
          onToggle: (fn) => _mutate(fn),
          liveUpdate: _updateElementLive,
          startGesture: _startGesture,
          endGesture: _endGesture,
        ),
      ),
    );
  }

  /// Opens the effects panel, keeping the selection visible above it.
  void _openEffectsSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetMedium,
        () => EffectsSheet.show(
          context,
          element: el,
          onLiveUpdate: () => _updateElementLive(el),
          onGestureStart: _startGesture,
          onGestureEnd: _endGesture,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  void _openCornersSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetCompact,
        () => CornersSheet.show(
          context,
          element: el,
          onLiveUpdate: () => _updateElementLive(el),
          onGestureStart: _startGesture,
          onGestureEnd: _endGesture,
        ),
      ),
    );
  }

  void _openImageAdjustSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetMedium,
        () => ImageAdjustSheet.show(
          context,
          element: el,
          onLiveUpdate: () => _updateElementLive(el),
          onGestureStart: _startGesture,
          onGestureEnd: _endGesture,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  void _openImageFiltersSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetMedium,
        () => ImageFiltersSheet.show(
          context,
          element: el,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  void _openImageFlipSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetCompact,
        () => ImageFlipSheet.show(
          context,
          element: el,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  void _openImageShadowSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetMedium,
        () => ImageShadowSheet.show(
          context,
          element: el,
          onLiveUpdate: () => _updateElementLive(el),
          onGestureStart: _startGesture,
          onGestureEnd: _endGesture,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  List<EditorBarAction> _photoColorBarActions(EditorElement el) {
    final path = el.imagePath;
    if (path == null || path.isEmpty) return const [];
    final colors = ImagePaletteService.cached(path) ?? const [];
    if (colors.isEmpty) return const [];
    return [
      for (var i = 0; i < colors.length; i++)
        EditorBarAction(
          icon: LucideIcons.circle,
          label: 'Color ${i + 1}',
          swatchColor: colors[i],
          onTap: () => _openPhotoColorsSheet(el, initialIndex: i),
        ),
    ];
  }

  Future<void> _openPhotoColorsSheet(
    EditorElement el, {
    int initialIndex = 0,
  }) async {
    final path = el.imagePath;
    if (path == null || path.isEmpty) return;
    final colors = await ImagePaletteService.extractFromPath(path);
    if (!mounted) return;
    await _syncPhotoColors();
    if (!mounted) return;
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetCompact,
      () => ImageColorsSheet.show(
        context,
        colors: colors,
        initialIndex: initialIndex,
        onSetBackground: (c) => _mutate(() {
          _background = c;
          _backgroundGradientEnd = null;
          _backgroundImagePath = null;
        }),
        onSetBorder: (c) => _mutate(() => _applyStrokeColor(el, c)),
      ),
    );
  }

  Future<void> _openPixelEraser(EditorElement el) async {
    final path = el.imagePath;
    if (path == null || path.isEmpty) return;
    final erasedPath = await PixelEraserScreen.open(context, path: path);
    if (erasedPath == null || !mounted) return;
    _mutate(() {
      el.imagePath = erasedPath;
    });
    await _loadUploads();
    unawaited(_syncPhotoColors());
  }

  void _openNudgeSheet(EditorElement el) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetCompact,
        () => NudgeSheet.show(
          context,
          onStart: _startGesture,
          onStep: (dx, dy) {
            if (el.locked) return;
            el.x += dx * NudgeSheet.step;
            el.y += dy * NudgeSheet.step;
            _updateElementLive(el);
          },
          onEnd: _endGesture,
        ),
      ),
    );
  }


  Future<void> _showAlignSheet(EditorElement el) async {
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetMedium,
      () => PositionSheet.show(
        context,
        element: el,
        designWidth: _draft.width.toDouble(),
        designHeight: _draft.height.toDouble(),
        mutate: _mutate,
        onForward: () => _reorderSelected(1),
        onBackward: () => _reorderSelected(-1),
        onToFront: _bringFront,
        onToBack: _sendBack,
      ),
    );
  }

  /// Moves the selected element one step up (+1) or down (-1) the layer stack.
  void _reorderSelected(int delta) {
    final e = _selected;
    if (e == null || _elements.length < 2) return;
    _mutate(() {
      final sorted = _elements.toList()
        ..sort((a, b) => a.zIndex.compareTo(b.zIndex));
      final from = sorted.indexWhere((x) => x.id == e.id);
      final to = from + delta;
      if (from < 0 || to < 0 || to >= sorted.length) return;
      sorted
        ..removeAt(from)
        ..insert(to, e);
      for (var i = 0; i < sorted.length; i++) {
        sorted[i].zIndex = i;
      }
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  Future<void> _showMultiAlignSheet() async {
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetCompact,
      () => showMultiAlignSheet(
        context,
        elements: _selectionList,
        mutate: _mutate,
      ),
    );
  }

  void _showLayersSheet() {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetTall,
        () => showModalBottomSheet<void>(
          barrierColor: Colors.transparent,
          context: context,
          isScrollControlled: true,
          builder: (context) => LayersSheet(
            elements: () => _elements,
            selectedIds: _selectedIds,
            onReorder: (oldIndex, newIndex) => _mutate(() {
              final display = _elements.reversed.toList();
              final item = display.removeAt(oldIndex);
              display.insert(newIndex, item);
              _elements
                ..clear()
                ..addAll(display.reversed);
              for (var i = 0; i < _elements.length; i++) {
                _elements[i].zIndex = i;
              }
              _draft = _draft.copyWith(elements: [..._elements]);
            }),
            onSelect: (e, toggle) => _selectElement(e, toggle: toggle),
            onToggleVisible: (e) =>
                _updateElement(e, () => e.visible = !e.visible),
            onToggleLock: (e) => _updateElement(e, () => e.locked = !e.locked),
            onRename: (e, name) =>
                _mutate(() => e.name = name.isEmpty ? null : name),
            onDuplicate: _duplicateElement,
            onDelete: (e) => _mutate(() {
              _draft = _draft.copyWith(
                elements: _elements.where((x) => x.id != e.id).toList(),
              );
              _selectedIds.remove(e.id);
            }),
          ),
        ),
      ),
    );
  }

  Future<void> _showShareSheet() async {
    await showShareSheet(
      context,
      onShareTarget: (packageName) async {
        const options = ExportOptions(format: ExportFormat.png);
        final bytes = await _renderExport(options);
        await CanvasExporter.shareBytes(
          title: _draft.title,
          bytes: bytes,
          options: options,
          androidPackage: packageName,
        );
      },
      onDownload: _showExportSheet,
    );
  }

  Future<void> _showExportSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ExportSheet(
        draft: _draft,
        pageCount: _pages.length,
        currentPageIndex: _pageIndex,
        onBack: () {
          Navigator.of(sheetContext).pop();
          unawaited(_showShareSheet());
        },
        onDownload: (options) async {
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
        },
        onShare: (options) async {
          final bytes = await _renderExport(options);
          await CanvasExporter.shareBytes(
            title: _draft.title,
            bytes: bytes,
            options: options,
          );
        },
      ),
    );
  }

  Future<void> _showUploadsSheet() async {
    // The list is kept fresh on import/removal; opening must not wait on IO.
    unawaited(_loadUploads());
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetTall,
      () => showModalBottomSheet<void>(
        barrierColor: Colors.transparent,
        context: context,
        isScrollControlled: true,
        builder: (context) => UploadsSheet(
          uploads: _uploads,
          onAdd: _addImagePath,
          onPickFile: _pickPhoto,
          onTakePhoto: _capturePhoto,
        ),
      ),
    );
  }

}
