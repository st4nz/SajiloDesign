part of '../canvas_screen.dart';

extension _CanvasToolSheetsExt on _CanvasScreenState {
  Future<void> _showBrandSheet() async {
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetMedium,
      docked: true,
      () => BrandSheet.show(
        context,
        docked: true,
        hasSelection: _selectedIds.length == 1 && _selected != null,
        onApplyColor: (c) {
          final el = _selectedIds.length == 1 ? _selected : null;
          _mutate(() {
            if (el != null && el.type != ElementType.image) {
              el.color = c;
              el.gradientEndColor = null;
            } else {
              _background = c;
              _backgroundGradientEnd = null;
            }
          });
        },
        onShuffleColors: (palette, step) {
          _mutate(() {
            _background = BrandStyleApplier.shuffleColors(
              palette: palette,
              step: step,
              elements: _elements,
            );
            _backgroundGradientEnd = null;
          });
        },
        onApplyFonts: (kit) {
          _mutate(() {
            BrandStyleApplier.applyFonts(kit: kit, elements: _elements);
          });
        },
        onAddTextStyle: (role, spec) {
          final w = _draft.width.toDouble();
          final h = _draft.height.toDouble();
          final scale = math.min(w, h) / 1080.0;
          final fontSize = (spec.fontSize * (scale > 0 ? scale * 1.45 : 1.0))
              .clamp(16.0, 180.0);
          final ew = w * 0.78;
          final eh = (fontSize * 1.65).clamp(56.0, 280.0);
          final yRatio = switch (role) {
            BrandTextRole.title => 0.24,
            BrandTextRole.heading => 0.34,
            BrandTextRole.subtitle => 0.42,
            BrandTextRole.subheading => 0.48,
            BrandTextRole.body => 0.56,
            BrandTextRole.caption => 0.68,
          };
          _addElement(
            EditorElement(
              id: _newId(),
              type: ElementType.text,
              x: (w - ew) / 2,
              y: h * yRatio,
              width: ew,
              height: eh,
              text: 'Add ${role.label.toLowerCase()}',
              fontSize: fontSize,
              bold: spec.fontWeight >= 600,
              fontFamily: spec.family,
              color: const Color(0xFF111214),
            ),
          );
        },
        onAddAsset: (path) =>
            _addImagePath(path, imageFit: 'contain', square: true),
      ),
    );
  }

  Future<void> _showTextSheet() async {
    await _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetMedium,
      docked: true,
      () => TextSheet.show(
        context,
        docked: true,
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
      _fontStripVisible = false;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _inlineSlider = null;
      _editTextId = el.id;
      _editTextToken++;
    });
    _canvasTick.value++;
  }

  void _openQuickFontStrip(EditorElement el) {
    _toggleFontStrip();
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
    _toggleInlineSlider(_InlineSliderPanel.fontSize);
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
          documentColors: _documentColors,
          onPickFromCanvas: _sampleColorFromCanvas,
          onLiveUpdate: () => _updateElementLive(el),
          onGestureStart: _startGesture,
          onGestureEnd: _endGesture,
          onToggle: (fn) => _mutate(fn),
        ),
      ),
    );
  }

  void _openCornersSheet(EditorElement el) {
    _toggleInlineSlider(_InlineSliderPanel.corners);
  }

  /// Builds slider descriptors for the active floating slider panel, or null
  /// when the current selection no longer matches it.
  List<InlineSliderSpec>? _buildInlineSliderSpecs() {
    switch (_inlineSlider) {
      case _InlineSliderPanel.fontSize:
        final el = _selected;
        if (_selectedIds.length != 1 ||
            el == null ||
            el.type != ElementType.text) {
          return null;
        }
        final current = el.fontSize.clamp(1.0, 300.0);
        return [
          InlineSliderSpec(
            label: 'Font size',
            value: current,
            min: 1,
            max: 300,
            valueText: '${current.round()}',
            sliderKey: const ValueKey('font-size-slider'),
            decreaseTooltip: 'Decrease font size',
            increaseTooltip: 'Increase font size',
            onStep: (delta) => _mutate(
              () => el.fontSize = (el.fontSize + delta).clamp(1.0, 300.0),
            ),
            onChangeStart: (_) => _startGesture(),
            onChanged: (v) {
              el.fontSize = v.roundToDouble().clamp(1.0, 300.0);
              _updateElementLive(el);
            },
            onChangeEnd: (_) => _endGesture(),
          ),
        ];
      case _InlineSliderPanel.corners:
        final el = _selected;
        if (_selectedIds.length != 1 || el == null) return null;
        final rounding = el.borderRadius.clamp(0.0, 100.0);
        final sides = CornersSheet.sidesOf(el);
        return [
          InlineSliderSpec(
            label: 'Corner rounding',
            value: rounding,
            min: 0,
            max: 100,
            divisions: 100,
            valueText: '${rounding.round()}',
            sliderKey: const ValueKey('corner-rounding-slider'),
            decreaseTooltip: 'Decrease corner rounding',
            increaseTooltip: 'Increase corner rounding',
            onStep: (delta) => _mutate(
              () => el.borderRadius = (el.borderRadius + delta).clamp(0.0, 100.0),
            ),
            onChangeStart: (_) => _startGesture(),
            onChanged: (v) {
              el.borderRadius = v;
              _updateElementLive(el);
            },
            onChangeEnd: (_) => _endGesture(),
          ),
          if (el.type != ElementType.image)
            InlineSliderSpec(
              label: 'Sides',
              caption: CornersSheet.sidesName(sides),
              value: sides.toDouble(),
              min: CornersSheet.minSides.toDouble(),
              max: CornersSheet.maxSides.toDouble(),
              divisions: CornersSheet.maxSides - CornersSheet.minSides,
              valueText: '$sides',
              sliderKey: const ValueKey('sides-slider'),
              decreaseTooltip: 'Decrease sides',
              increaseTooltip: 'Increase sides',
              onStep: (delta) => _mutate(() {
                el.sides = (sides + delta).clamp(
                  CornersSheet.minSides,
                  CornersSheet.maxSides,
                );
                el.shape = el.sides == 4
                    ? ShapeType.rectangle
                    : ShapeType.polygon;
              }),
              onChangeStart: (_) => _startGesture(),
              onChanged: (v) {
                el.sides = v.round().clamp(
                  CornersSheet.minSides,
                  CornersSheet.maxSides,
                );
                el.shape = el.sides == 4
                    ? ShapeType.rectangle
                    : ShapeType.polygon;
                _updateElementLive(el);
              },
              onChangeEnd: (_) => _endGesture(),
            ),
        ];
      case _InlineSliderPanel.gridSpacing:
        final gid = _activeWholeGridId ?? _selected?.gridId;
        if (gid == null) return null;
        final members = _gridMembers(gid);
        if (members.isEmpty) return null;
        final initialRatio =
            members.first.gridSpacingRatio ?? defaultGridSpacingRatio;
        final spacing =
            (initialRatio.clamp(0.0, maxGridSpacingRatio) /
                maxGridSpacingRatio) *
            100.0;
        return [
          InlineSliderSpec(
            label: 'Grid spacing',
            value: spacing,
            min: 0,
            max: 100,
            defaultValue: 10,
            valueText: '${spacing.round()}',
            sliderKey: const ValueKey('grid-spacing-slider'),
            decreaseTooltip: 'Decrease spacing',
            increaseTooltip: 'Increase spacing',
            onStep: (delta) => _mutate(() {
              final next = (spacing.round() + delta).clamp(0, 100);
              _applyGridSpacing(gid, (next / 100.0) * maxGridSpacingRatio);
            }),
            onChangeStart: (_) => _startGesture(),
            onChanged: (v) => _updateGesture(
              () => _applyGridSpacing(gid, (v / 100.0) * maxGridSpacingRatio),
            ),
            onChangeEnd: (_) {
              if (_gestureOpen) _endGesture();
            },
          ),
        ];
      case _InlineSliderPanel.transparency:
        final el = _selected;
        if (_selectedIds.length != 1 || el == null) return null;
        double opacityFor(int t) => (1 - t.clamp(0, 100) / 100).clamp(0.0, 1.0);
        final pct = ((1 - el.opacity.clamp(0.0, 1.0)) * 100).round();
        return [
          InlineSliderSpec(
            label: 'Transparency',
            value: pct.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            valueText: '$pct%',
            sliderKey: const ValueKey('transparency-slider'),
            decreaseTooltip: 'Less transparent',
            increaseTooltip: 'More transparent',
            onStep: (delta) => _mutate(
              () => el.opacity = opacityFor(pct + delta),
            ),
            onChangeStart: (_) => _startGesture(),
            onChanged: (v) {
              el.opacity = opacityFor(v.round());
              _updateElementLive(el);
            },
            onChangeEnd: (_) => _endGesture(),
          ),
        ];
      case _InlineSliderPanel.nudge:
      case _InlineSliderPanel.flip:
      case null:
        return null;
    }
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
    _toggleInlineSlider(_InlineSliderPanel.flip);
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
          icon: TablerIcons.circle,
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
    _toggleInlineSlider(_InlineSliderPanel.nudge);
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

  void _showLayersSheet({bool docked = false}) {
    unawaited(
      _withSheetCanvasInset(
        _CanvasScreenState._sheetInsetTall,
        docked: docked,
        () => showCanvasModalPopup<void>(
          context: context,
          docked: docked,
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
              final remaining = _elements
                  .where((x) => x.id != e.id)
                  .toList();
              _restoreWhiteCanvasWhenVideosGone(remaining);
              _draft = _draft.copyWith(elements: remaining);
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
          if (options.format == ExportFormat.mp4) {
            await _exportVideoMp4(options);
            return;
          }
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
      docked: true,
      () => showCanvasModalPopup<void>(
        context: context,
        docked: true,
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
