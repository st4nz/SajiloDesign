part of '../canvas_screen.dart';

/// Contextual tabs that expose only one or two sliders, rendered inline as a
/// floating pill card directly above the selection bar.
enum _InlineSliderPanel {
  fontSize,
  corners,
  gridSpacing,
  transparency,
  nudge,
  flip,
}

/// One action a selection offers; the bar and the 'More' sheet each render a
/// filtered subset, so availability is decided in one place.
enum _SelKind {
  editText,
  editChart,
  editTable,
  replaceVideo,
  deleteVideo,
  trimVideo,
  splitVideo,
  overlayVideo,
  videoVolume,
  videoSpeed,
  color,
  stroke,
  font,
  fontSize,
  textFormat,
  textAdvanced,
  textAlign,
  textStyle,
  textEffects,
  replace,
  photoColors,
  adjust,
  crop,
  imageFit,
  removeBg,
  pixelEraser,
  filters,
  flip,
  shapeStyle,
  corners,
  shadow,
  gridSpacing,
  selectGrid,
  effects,
  transparency,
  position,
  nudge,
  layers,
  lockSize,
  front,
  back,
  duplicate,
  delete,
  done,
  group,
  ungroup,
  alignMulti,
}

extension _CanvasSelectionExt on _CanvasScreenState {
  /// Everything the current selection can do, in display order. The bar and
  /// the 'More' sheet both render from this list (filtered by [_barKinds] and
  /// [_sheetKinds]), so the two can never disagree about what applies.
  List<_SelKind> _selectionKinds() {
    if (_activeWholeGridId != null) {
      return const [
        _SelKind.gridSpacing,
        _SelKind.layers,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    if (_selectedIds.length > 1) {
      return const [
        _SelKind.group,
        _SelKind.ungroup,
        _SelKind.alignMulti,
        _SelKind.layers,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    final el = _selected;
    if (el == null) return const [];
    if (el.mockupAsset != null) {
      return const [
        _SelKind.replace,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        _SelKind.lockSize,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    if (el.imageRole != null) {
      return const [
        _SelKind.flip,
        _SelKind.shadow,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        _SelKind.lockSize,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    final isImage = el.type == ElementType.image;
    final isGridSlot = el.gridId != null;
    if (isGridSlot) {
      // Single grid slots keep the full image toolkit while staying locked to
      // their grid cell (no individual delete/duplicate/position/nudge).
      final hasImage = el.imagePath != null && el.imagePath!.isNotEmpty;
      return [
        _SelKind.replace,
        if (hasImage) _SelKind.photoColors,
        _SelKind.adjust,
        if (hasImage) ...[_SelKind.removeBg, _SelKind.pixelEraser],
        _SelKind.filters,
        _SelKind.crop,
        _SelKind.flip,
        _SelKind.shapeStyle,
        _SelKind.corners,
        _SelKind.shadow,
        _SelKind.gridSpacing,
        _SelKind.selectGrid,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.done,
      ];
    }
    if (isImage) {
      final hasImage = el.imagePath != null && el.imagePath!.isNotEmpty;
      return [
        _SelKind.replace,
        if (hasImage) _SelKind.photoColors,
        _SelKind.adjust,
        if (hasImage) ...[_SelKind.removeBg, _SelKind.pixelEraser],
        _SelKind.filters,
        _SelKind.crop,
        _SelKind.flip,
        _SelKind.shapeStyle,
        _SelKind.corners,
        _SelKind.shadow,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        if (hasImage) _SelKind.imageFit,
        _SelKind.lockSize,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    if (el.type == ElementType.chart) {
      return const [
        _SelKind.editChart,
        _SelKind.color,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        _SelKind.lockSize,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    if (el.type == ElementType.video) {
      return const [
        _SelKind.replaceVideo,
        _SelKind.deleteVideo,
        _SelKind.trimVideo,
        _SelKind.splitVideo,
        _SelKind.overlayVideo,
        _SelKind.videoVolume,
        _SelKind.videoSpeed,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        _SelKind.lockSize,
        _SelKind.duplicate,
        _SelKind.done,
      ];
    }
    if (el.type == ElementType.table) {
      return const [
        _SelKind.editTable,
        _SelKind.color,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        _SelKind.lockSize,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    if (el.type == ElementType.text) {
      return const [
        _SelKind.editText,
        _SelKind.font,
        _SelKind.textStyle,
        _SelKind.fontSize,
        _SelKind.color,
        _SelKind.textFormat,
        _SelKind.textAdvanced,
        _SelKind.textEffects,
        _SelKind.transparency,
        _SelKind.layers,
        _SelKind.position,
        _SelKind.nudge,
        _SelKind.lockSize,
        _SelKind.front,
        _SelKind.back,
        _SelKind.duplicate,
        _SelKind.delete,
        _SelKind.done,
      ];
    }
    return [
      _SelKind.color,
      if (el.type == ElementType.shape) _SelKind.stroke,
      if (el.type == ElementType.shape) ...[
        _SelKind.shapeStyle,
        _SelKind.corners,
      ],
      _SelKind.transparency,
      _SelKind.position,
      _SelKind.nudge,
      _SelKind.layers,
      _SelKind.lockSize,
      _SelKind.front,
      _SelKind.back,
      _SelKind.duplicate,
      _SelKind.delete,
      _SelKind.done,
    ];
  }

  /// Kinds the contextual bottom bar shows; the rest live in the 'More' sheet.
  static const _barKinds = {
    _SelKind.editText,
    _SelKind.editChart,
    _SelKind.editTable,
    _SelKind.replaceVideo,
    _SelKind.deleteVideo,
    _SelKind.trimVideo,
    _SelKind.splitVideo,
    _SelKind.overlayVideo,
    _SelKind.videoVolume,
    _SelKind.videoSpeed,
    _SelKind.color,
    _SelKind.stroke,
    _SelKind.font,
    _SelKind.textStyle,
    _SelKind.fontSize,
    _SelKind.textFormat,
    _SelKind.textAdvanced,
    _SelKind.textEffects,
    _SelKind.replace,
    _SelKind.photoColors,
    _SelKind.adjust,
    _SelKind.crop,
    _SelKind.removeBg,
    _SelKind.pixelEraser,
    _SelKind.filters,
    _SelKind.flip,
    _SelKind.shapeStyle,
    _SelKind.corners,
    _SelKind.shadow,
    _SelKind.gridSpacing,
    _SelKind.selectGrid,
    _SelKind.effects,
    _SelKind.transparency,
    _SelKind.position,
    _SelKind.nudge,
    _SelKind.layers,
    _SelKind.group,
    _SelKind.ungroup,
    _SelKind.alignMulti,
    _SelKind.done,
  };

  static const _sheetKinds = {
    _SelKind.editText,
    _SelKind.editChart,
    _SelKind.editTable,
    _SelKind.replaceVideo,
    _SelKind.trimVideo,
    _SelKind.splitVideo,
    _SelKind.overlayVideo,
    _SelKind.videoVolume,
    _SelKind.videoSpeed,
    _SelKind.color,
    _SelKind.font,
    _SelKind.fontSize,
    _SelKind.textFormat,
    _SelKind.textAdvanced,
    _SelKind.textAlign,
    _SelKind.textStyle,
    _SelKind.textEffects,
    _SelKind.replace,
    _SelKind.photoColors,
    _SelKind.adjust,
    _SelKind.crop,
    _SelKind.imageFit,
    _SelKind.removeBg,
    _SelKind.pixelEraser,
    _SelKind.filters,
    _SelKind.flip,
    _SelKind.shapeStyle,
    _SelKind.corners,
    _SelKind.shadow,
    _SelKind.gridSpacing,
    _SelKind.nudge,
    _SelKind.effects,
    _SelKind.lockSize,
    _SelKind.front,
    _SelKind.back,
    _SelKind.duplicate,
    _SelKind.delete,
    _SelKind.group,
    _SelKind.ungroup,
  };

  /// Bottom-bar actions for the current selection (Canva-style); null shows
  /// the normal tool row.
  List<EditorBarAction>? _selectionBarItems() {
    if (_selectedIds.isEmpty && _canvasSelected) {
      return [
        EditorBarAction(
          icon: TablerIcons.brush,
          label: 'Color',
          swatchColor: _background,
          active: _colorStripVisible,
          onTap: _openColorStrip,
        ),
        EditorBarAction(
          icon: TablerIcons.photo,
          label: _backgroundImagePath == null ? 'Photo' : 'Replace',
          onTap: () async {
            final path = await _pickPhoto();
            if (path == null || !mounted) return;
            _mutate(() => _backgroundImagePath = path);
          },
        ),
        if (_backgroundImagePath != null)
          EditorBarAction(
            icon: TablerIcons.trash,
            label: 'Clear photo',
            onTap: () => _mutate(() => _backgroundImagePath = null),
          ),
        EditorBarAction(
          icon: TablerIcons.squarePlus,
          label: 'Add page',
          onTap: _addPage,
        ),
        EditorBarAction(
          icon: TablerIcons.copy,
          label: 'Duplicate',
          onTap: () => _duplicatePage(_pageIndex),
        ),
        if (_pages.length > 1)
          EditorBarAction(
            icon: TablerIcons.trash,
            label: 'Delete',
            onTap: () => _deletePage(_pageIndex),
          ),
        if (_elements.isNotEmpty)
          EditorBarAction(
            icon: TablerIcons.squareCheck,
            label: 'Select all',
            onTap: () => _applyState(() {
              _canvasSelected = false;
              _selectedIds
                ..clear()
                ..addAll(_elements.map((e) => e.id));
            }),
          ),
        EditorBarAction(
          icon: TablerIcons.check,
          label: 'Done',
          highlight: true,
          onTap: _clearSelection,
        ),
      ];
    }
    final el = _selected;
    final kinds = _selectionKinds().where(_barKinds.contains).toList();
    if (kinds.isEmpty) return null;
    return [
      for (final kind in kinds)
        if (kind == _SelKind.photoColors)
          ..._photoColorBarActions(el!)
        else
          switch (kind) {
          _SelKind.editText => EditorBarAction(
            icon: TablerIcons.pencil,
            label: 'Edit',
            onTap: () => _editText(el!),
          ),
          _SelKind.color => EditorBarAction(
            icon: TablerIcons.brush,
            label: 'Color',
            swatchColor: el!.color,
            active: _colorStripVisible,
            onTap: _openColorStrip,
          ),
          _SelKind.stroke => EditorBarAction(
            icon: TablerIcons.writing,
            label: 'Stroke color',
            active: _strokeColorStripVisible,
            glyph: StrokeColorGlyph(
              color: el!.strokeColor,
              visible: el.strokeStyle != StrokeStyle.none && el.strokeWidth > 0,
            ),
            onTap: _openStrokeColorStrip,
          ),
          _SelKind.font => EditorBarAction(
            icon: TablerIcons.letterCase,
            label: 'Font',
            active: _fontStripVisible,
            onTap: _toggleFontStrip,
          ),
          _SelKind.textStyle => EditorBarAction(
            icon: TablerIcons.heading,
            label: 'Text styles',
            onTap: () => _openDocumentTextStylesSheet(el!),
          ),
          _SelKind.fontSize => EditorBarAction(
            icon: TablerIcons.textSize,
            label: 'Font size',
            active: _inlineSlider == _InlineSliderPanel.fontSize,
            onTap: () => _openFontSizeSheet(el!),
          ),
          _SelKind.textFormat => EditorBarAction(
            icon: TablerIcons.bold,
            label: 'Format',
            onTap: () => _openTextFormatSheet(el!),
          ),
          _SelKind.textAdvanced => EditorBarAction(
            icon: TablerIcons.settings2,
            label: 'Advanced',
            onTap: () => _openTextAdvancedSheet(el!),
          ),
          _SelKind.textEffects => EditorBarAction(
            icon: TablerIcons.sparkles,
            label: 'Effects',
            onTap: () => _openTextEffectsSheet(el!),
          ),
          _SelKind.editChart => EditorBarAction(
            icon: TablerIcons.chartColumn,
            label: 'Edit chart',
            onTap: () => _openChartEditor(el!),
          ),
          _SelKind.editTable => EditorBarAction(
            icon: TablerIcons.table,
            label: 'Edit table',
            onTap: () => _openTableEditor(el!),
          ),
          _SelKind.replaceVideo => EditorBarAction(
            icon: TablerIcons.refresh,
            label: 'Replace',
            onTap: () => unawaited(_replaceVideo(el!)),
          ),
          _SelKind.deleteVideo => EditorBarAction(
            icon: TablerIcons.trash,
            label: 'Delete',
            onTap: _deleteSelected,
          ),
          _SelKind.trimVideo => EditorBarAction(
            icon: TablerIcons.scissors,
            label: 'Trim',
            active: !_videoTimelineCollapsed,
            onTap: () => _applyState(() => _videoTimelineCollapsed = false),
          ),
          _SelKind.splitVideo => EditorBarAction(
            icon: TablerIcons.layoutColumns,
            label: 'Split',
            onTap: () => _splitVideoAtPlayhead(el!),
          ),
          _SelKind.overlayVideo => EditorBarAction(
            icon: TablerIcons.layersIntersect,
            label: 'Overlay',
            active: el!.videoIsOverlay,
            onTap: () => _mutate(() {
              el.videoIsOverlay = !el.videoIsOverlay;
              VideoTimelineMath.repackSequential(_elements);
            }),
          ),
          _SelKind.videoVolume => EditorBarAction(
            icon: el!.videoMuted
                ? TablerIcons.volumeOff
                : TablerIcons.volume,
            label: el.videoMuted ? 'Muted' : 'Volume',
            onTap: () => _mutate(() => el.videoMuted = !el.videoMuted),
          ),
          _SelKind.videoSpeed => EditorBarAction(
            icon: TablerIcons.gauge,
            label: '${el!.videoSpeed == el.videoSpeed.roundToDouble() ? el.videoSpeed.toInt() : el.videoSpeed}×',
            onTap: () => _cycleVideoSpeed(el),
          ),
          _SelKind.replace => EditorBarAction(
            icon: TablerIcons.photoUp,
            label: (el!.imagePath == null || el.imagePath!.isEmpty)
                ? 'Add photo'
                : 'Replace',
            onTap: () => _replaceImage(el),
          ),
          _SelKind.photoColors => throw StateError('Handled separately'),
          _SelKind.adjust => EditorBarAction(
            icon: TablerIcons.adjustmentsHorizontal,
            label: 'Adjust',
            onTap: () => _openImageAdjustSheet(el!),
          ),
          _SelKind.pixelEraser => EditorBarAction(
            icon: TablerIcons.eraser,
            label: 'Eraser',
            onTap: () => _openPixelEraser(el!),
          ),
          _SelKind.filters => EditorBarAction(
            icon: TablerIcons.blendMode,
            label: 'Filters',
            onTap: () => _openImageFiltersSheet(el!),
          ),
          _SelKind.flip => EditorBarAction(
            icon: TablerIcons.flipHorizontal,
            label: 'Flip',
            active: _inlineSlider == _InlineSliderPanel.flip,
            onTap: () => _openImageFlipSheet(el!),
          ),
          _SelKind.shadow => EditorBarAction(
            icon: TablerIcons.droplets,
            label: 'Shadow',
            glyph: const ShadowGlyph(),
            onTap: () => _openImageShadowSheet(el!),
          ),
          _SelKind.crop => EditorBarAction(
            icon: TablerIcons.crop,
            label: 'Crop',
            onTap: () => _applyState(() {
              _cropId = _cropId == el!.id ? null : el.id;
            }),
          ),
          _SelKind.removeBg => EditorBarAction(
            icon: TablerIcons.wand,
            label: 'BG remover',
            onTap: _removingBg ? () {} : () => _removeBackground(el!),
          ),
          _SelKind.shapeStyle => EditorBarAction(
            icon: TablerIcons.squareDashed,
            label: 'Style',
            onTap: () => _openEffectsSheet(el!),
          ),
          _SelKind.corners => EditorBarAction(
            icon: TablerIcons.borderRadius,
            label: 'Corners',
            active: _inlineSlider == _InlineSliderPanel.corners,
            onTap: () => _openCornersSheet(el!),
          ),
          _SelKind.gridSpacing => EditorBarAction(
            icon: TablerIcons.spacingHorizontal,
            label: 'Spacing',
            active: _inlineSlider == _InlineSliderPanel.gridSpacing,
            onTap: () {
              final gid = _activeWholeGridId ?? el?.gridId;
              if (gid != null) _openGridSpacingSheet(gid);
            },
          ),
          _SelKind.selectGrid => EditorBarAction(
            icon: TablerIcons.layoutGrid,
            label: 'Grid',
            onTap: () {
              final gid = el?.gridId;
              if (gid != null) _selectWholeGrid(gid);
            },
          ),
          _SelKind.effects => EditorBarAction(
            icon: TablerIcons.sparkles,
            label: 'Effects',
            onTap: () => _openEffectsSheet(el!),
          ),
          _SelKind.transparency => EditorBarAction(
            icon: TablerIcons.opacity,
            label: 'Transparency',
            glyph: const TransparencyGlyph(),
            active: _inlineSlider == _InlineSliderPanel.transparency,
            onTap: _showTransparencySheet,
          ),
          _SelKind.position => EditorBarAction(
            icon: TablerIcons.layoutBoard,
            label: 'Position',
            onTap: () => _showAlignSheet(el!),
          ),
          _SelKind.nudge => EditorBarAction(
            icon: TablerIcons.arrowsMove,
            label: 'Nudge',
            active: _inlineSlider == _InlineSliderPanel.nudge,
            onTap: () => _openNudgeSheet(el!),
          ),
          _SelKind.layers => EditorBarAction(
            icon: TablerIcons.stack2,
            label: 'Layers',
            onTap: _showLayersSheet,
          ),
          _SelKind.group => EditorBarAction(
            icon: TablerIcons.layersUnion,
            label: 'Group',
            onTap: _groupSelection,
          ),
          _SelKind.ungroup => EditorBarAction(
            icon: TablerIcons.layersSubtract,
            label: 'Ungroup',
            onTap: _ungroupSelection,
          ),
          _SelKind.alignMulti => EditorBarAction(
            icon: TablerIcons.layoutAlignTop,
            label: 'Align',
            onTap: _showMultiAlignSheet,
          ),
          _SelKind.done => EditorBarAction(
            icon: TablerIcons.check,
            label: 'Done',
            highlight: true,
            onTap: _clearSelection,
          ),
          _ => throw StateError('$kind is not a bar action'),
        },
    ];
  }

  /// Toggles the floating transparency slider panel directly above the
  /// selection bar (0 opaque to 100 invisible).
  void _showTransparencySheet() =>
      _toggleInlineSlider(_InlineSliderPanel.transparency);

  /// 'More' sheet from the selection pill: a labeled action grid.
  Future<void> _showSelectionMoreSheet() {
    return _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetMedium,
      () => showCanvasGlassPopup<void>(
        context: context,
        scrollable: true,
        builder: (sheetContext) =>
            SelectionMoreSheet(actions: _selectionSheetActions(sheetContext)),
      ),
    );
  }

  /// Sheet actions for the current selection, from the same [kinds] list the
  /// bar uses. Actions that open another sheet close this one first.
  List<MoreAction> _selectionSheetActions(BuildContext sheetContext) {
    final el = _selected;
    void close() {
      if (sheetContext.mounted) Navigator.of(sheetContext).pop();
    }

    return [
      for (final kind in _selectionKinds())
        if (_sheetKinds.contains(kind))
          switch (kind) {
            _SelKind.editText => MoreAction(
              icon: TablerIcons.pencil,
              label: 'Edit',
              onTap: () {
                close();
                _editText(el!);
              },
            ),
            _SelKind.color => MoreAction(
              icon: TablerIcons.brush,
              label: 'Color',
              onTap: () {
                close();
                _pickColor(el!);
              },
            ),
            _SelKind.font => MoreAction(
              icon: TablerIcons.letterCase,
              label: 'Font',
              onTap: () {
                close();
                _openQuickFontStrip(el!);
              },
            ),
            _SelKind.fontSize => MoreAction(
              icon: TablerIcons.textSize,
              label: 'Font size',
              onTap: () {
                close();
                _openFontSizeSheet(el!);
              },
            ),
            _SelKind.textFormat => MoreAction(
              icon: TablerIcons.bold,
              label: 'Format',
              onTap: () {
                close();
                _openTextFormatSheet(el!);
              },
            ),
            _SelKind.textAdvanced => MoreAction(
              icon: TablerIcons.settings2,
              label: 'Advanced',
              onTap: () {
                close();
                _openTextAdvancedSheet(el!);
              },
            ),
            _SelKind.textAlign => MoreAction(
              icon: TablerIcons.alignLeft,
              label: 'Text align',
              onTap: _cycleTextAlign,
            ),
            _SelKind.textStyle => MoreAction(
              icon: TablerIcons.heading,
              label: 'Text styles',
              onTap: () {
                close();
                _openDocumentTextStylesSheet(el!);
              },
            ),
            _SelKind.textEffects => MoreAction(
              icon: TablerIcons.sparkles,
              label: 'Effects',
              onTap: () {
                close();
                _openTextEffectsSheet(el!);
              },
            ),
            _SelKind.editChart => MoreAction(
              icon: TablerIcons.chartColumn,
              label: 'Edit chart',
              onTap: () {
                close();
                _openChartEditor(el!);
              },
            ),
            _SelKind.editTable => MoreAction(
              icon: TablerIcons.table,
              label: 'Edit table',
              onTap: () {
                close();
                _openTableEditor(el!);
              },
            ),
            _SelKind.replaceVideo => MoreAction(
              icon: TablerIcons.refresh,
              label: 'Replace',
              onTap: () {
                close();
                unawaited(_replaceVideo(el!));
              },
            ),
            _SelKind.trimVideo => MoreAction(
              icon: TablerIcons.scissors,
              label: 'Trim',
              onTap: () {
                close();
                _applyState(() => _videoTimelineCollapsed = false);
              },
            ),
            _SelKind.splitVideo => MoreAction(
              icon: TablerIcons.layoutColumns,
              label: 'Split',
              onTap: () {
                close();
                _splitVideoAtPlayhead(el!);
              },
            ),
            _SelKind.overlayVideo => MoreAction(
              icon: TablerIcons.layersIntersect,
              label: 'Overlay',
              onTap: () {
                close();
                _mutate(() {
                  el!.videoIsOverlay = !el.videoIsOverlay;
                  VideoTimelineMath.repackSequential(_elements);
                });
              },
            ),
            _SelKind.videoVolume => MoreAction(
              icon: el!.videoMuted ? TablerIcons.volumeOff : TablerIcons.volume,
              label: el.videoMuted ? 'Unmute' : 'Mute',
              onTap: () {
                close();
                _mutate(() => el.videoMuted = !el.videoMuted);
              },
            ),
            _SelKind.videoSpeed => MoreAction(
              icon: TablerIcons.gauge,
              label: 'Speed (${el!.videoSpeed}×)',
              onTap: () {
                close();
                _cycleVideoSpeed(el);
              },
            ),
            _SelKind.replace => MoreAction(
              icon: TablerIcons.photoUp,
              label: (el!.imagePath == null || el.imagePath!.isEmpty)
                  ? 'Add photo'
                  : 'Replace',
              onTap: () {
                close();
                _replaceImage(el);
              },
            ),
            _SelKind.photoColors => MoreAction(
              icon: TablerIcons.palette,
              label: 'Colors',
              onTap: () {
                close();
                _openPhotoColorsSheet(el!);
              },
            ),
            _SelKind.adjust => MoreAction(
              icon: TablerIcons.adjustmentsHorizontal,
              label: 'Adjust',
              onTap: () {
                close();
                _openImageAdjustSheet(el!);
              },
            ),
            _SelKind.pixelEraser => MoreAction(
              icon: TablerIcons.eraser,
              label: 'Eraser',
              onTap: () {
                close();
                _openPixelEraser(el!);
              },
            ),
            _SelKind.filters => MoreAction(
              icon: TablerIcons.blendMode,
              label: 'Filters',
              onTap: () {
                close();
                _openImageFiltersSheet(el!);
              },
            ),
            _SelKind.flip => MoreAction(
              icon: TablerIcons.flipHorizontal,
              label: 'Flip',
              onTap: () {
                close();
                _openImageFlipSheet(el!);
              },
            ),
            _SelKind.shadow => MoreAction(
              icon: TablerIcons.droplets,
              label: 'Shadow',
              onTap: () {
                close();
                _openImageShadowSheet(el!);
              },
            ),
            _SelKind.crop => MoreAction(
              icon: TablerIcons.crop,
              label: 'Crop',
              onTap: () {
                close();
                _applyState(() {
                  _cropId = _cropId == el!.id ? null : el.id;
                });
              },
            ),
            _SelKind.imageFit => MoreAction(
              icon: TablerIcons.arrowsMaximize,
              label: el!.imageFit == 'cover' ? 'Fill' : 'Fit',
              onTap: () => _mutate(() {
                el.imageFit = el.imageFit == 'cover' ? 'contain' : 'cover';
              }),
            ),
            _SelKind.removeBg => MoreAction(
              icon: TablerIcons.wand,
              label: 'BG remover',
              onTap: _removingBg ? () {} : () => _removeBackground(el!),
            ),
            _SelKind.shapeStyle => MoreAction(
              icon: TablerIcons.squareDashed,
              label: 'Style',
              onTap: () {
                close();
                _openEffectsSheet(el!);
              },
            ),
            _SelKind.corners => MoreAction(
              icon: TablerIcons.borderRadius,
              label: 'Corners',
              onTap: () {
                close();
                _openCornersSheet(el!);
              },
            ),
            _SelKind.gridSpacing => MoreAction(
              icon: TablerIcons.spacingHorizontal,
              label: 'Spacing',
              onTap: () {
                close();
                final gid = _activeWholeGridId ?? el?.gridId;
                if (gid != null) _openGridSpacingSheet(gid);
              },
            ),
            _SelKind.nudge => MoreAction(
              icon: TablerIcons.arrowsMove,
              label: 'Nudge',
              onTap: () {
                close();
                _openNudgeSheet(el!);
              },
            ),
            _SelKind.effects => MoreAction(
              icon: TablerIcons.sparkles,
              label: 'Effects',
              onTap: () {
                close();
                _openEffectsSheet(el!);
              },
            ),
            _SelKind.lockSize => MoreAction(
              icon: el!.lockAspect
                  ? TablerIcons.lockOpen
                  : TablerIcons.lock,
              label: el.lockAspect ? 'Unlock size' : 'Lock size',
              onTap: () => _mutate(() {
                el.lockAspect = !el.lockAspect;
              }),
            ),
            _SelKind.front => MoreAction(
              icon: TablerIcons.stackFront,
              label: 'Bring front',
              onTap: _bringFront,
            ),
            _SelKind.back => MoreAction(
              icon: TablerIcons.stackBack,
              label: 'Send back',
              onTap: _sendBack,
            ),
            _SelKind.duplicate => MoreAction(
              icon: TablerIcons.copy,
              label: 'Duplicate',
              onTap: () {
                close();
                _duplicateSelected();
              },
            ),
            _SelKind.delete => MoreAction(
              icon: TablerIcons.trash,
              label: 'Delete',
              onTap: () {
                close();
                _deleteSelected();
              },
            ),
            _SelKind.group => MoreAction(
              icon: TablerIcons.layersUnion,
              label: 'Group',
              onTap: _groupSelection,
            ),
            _SelKind.ungroup => MoreAction(
              icon: TablerIcons.layersSubtract,
              label: 'Ungroup',
              onTap: _ungroupSelection,
            ),
            _ => throw StateError('$kind is not a sheet action'),
          },
      if (el != null && _selectedIds.length == 1)
        MoreAction(
          icon: TablerIcons.paint,
          label: 'Copy style',
          onTap: () {
            _copiedStyle = el.copy();
            close();
          },
        ),
      if (el != null &&
          _selectedIds.length == 1 &&
          _copiedStyle != null &&
          _copiedStyle!.type == el.type)
        MoreAction(
          icon: TablerIcons.paint,
          label: 'Paste style',
          onTap: () {
            final src = _copiedStyle!;
            close();
            _mutate(() => _applyStyle(el, src));
          },
        ),
    ];
  }

  void _applyStyle(EditorElement target, EditorElement src) =>
      applyCopiedElementStyle(target, src);

  /// Screen-space rect (in canvas coordinates) for the floating pill above
  /// the current selection, or null when nothing is selected or cropping.
  Rect? _selectionPillRect(double scale, double canvasWidth) {
    if (_selectedIds.isEmpty || _cropId != null) return null;
    // Individual grid slots cannot be deleted or duplicated; selecting the
    // whole grid re-enables the action pill.
    if (_selectedIds.length == 1 &&
        _selected?.gridId != null &&
        _activeWholeGridId == null) {
      return null;
    }
    Rect? bounds;
    for (final e in _elements) {
      if (!_selectedIds.contains(e.id)) continue;
      final cx = (e.x + e.width / 2) * scale;
      final cy = (e.y + e.height / 2) * scale;
      final hw = (e.width * scale) / 2;
      final hh = (e.height * scale) / 2;
      final cos = math.cos(e.rotation).abs();
      final sin = math.sin(e.rotation).abs();
      final rx = hw * cos + hh * sin;
      final ry = hw * sin + hh * cos;
      final r = Rect.fromLTRB(cx - rx, cy - ry, cx + rx, cy + ry);
      bounds = bounds == null ? r : bounds.expandToInclude(r);
    }
    if (bounds == null) return null;
    const pillWidth = 150.0;
    const pillHeight = 44.0;
    // Rotate handle sits below the box (+8..+30), so clear it only when flipped.
    var top = bounds.top - pillHeight - 14;
    if (top < 4) top = bounds.bottom + 42;
    final left = (bounds.center.dx - pillWidth / 2)
        .clamp(4.0, math.max(4.0, canvasWidth - pillWidth - 4))
        .toDouble();
    return Rect.fromLTWH(left, top, pillWidth, pillHeight);
  }

}
