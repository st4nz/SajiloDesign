part of '../canvas_screen.dart';

extension _CanvasActionsExt on _CanvasScreenState {
  void _addElement(EditorElement el) {
    _mutate(() {
      el.zIndex = _elements.isEmpty
          ? 0
          : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      _draft = _draft.copyWith(elements: [..._elements, el]);
      _selectOnly(el.id);
    });
    // Adding an element finishes the Elements workflow: close the panel so
    // the new layer and its contextual selection bar are visible.
    _closeElementsPanel();
  }

  void _addText({String? fontFamily}) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: w * 0.25,
        y: h * 0.4,
        width: w * 0.5,
        height: 80,
        text: 'Double-tap to edit',
        fontFamily: fontFamily,
      ),
    );
  }

  void _addStyledText({
    required String text,
    required double fontSizeRatio,
    required bool bold,
    required double widthRatio,
    required double yRatio,
    String? fontFamily,
  }) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final base = math.min(w, h);
    final fontSize = (base * fontSizeRatio).clamp(18.0, 180.0);
    final ew = w * widthRatio;
    final eh = (fontSize * 1.6).clamp(64.0, 260.0);
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: (w - ew) / 2,
        y: (h * yRatio) - (eh / 2),
        width: ew,
        height: eh,
        text: text,
        fontSize: fontSize,
        fontFamily: fontFamily,
        bold: bold,
      ),
    );
  }

  void _addShape(ShapeType shape) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final base = math.min(w, h);
    final isLine = isLineShape(shape);
    final isWide =
        shape == ShapeType.arrowRight ||
        shape == ShapeType.arrowLeft ||
        shape == ShapeType.doubleArrow ||
        shape == ShapeType.flowTerminator ||
        shape == ShapeType.bannerRibbon ||
        shape == ShapeType.bannerFlag ||
        shape == ShapeType.bannerTag;
    final ew = isLine ? w * 0.55 : (isWide ? base * 0.42 : base * 0.34);
    final eh = isLine
        ? math.max(base * 0.05, 36.0)
        : (isWide ? base * 0.24 : base * 0.34);
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.shape,
        x: (w - ew) / 2,
        y: (h - eh) / 2,
        width: ew,
        height: eh,
        shape: shape,
        color: Colors.black,
      ),
    );
  }

  /// Adds a Canva-style photo frame slot that masks any photo dropped into it.
  void _addFrame(FrameDefinition frame) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final base = math.min(w, h) * 0.48;
    final ar = frame.aspectRatio;
    final fw = ar >= 1.0 ? base : base * ar;
    final fh = ar >= 1.0 ? base / ar : base;
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.image,
        x: (w - fw) / 2,
        y: (h - fh) / 2,
        width: fw,
        height: fh,
        shape: frame.shape,
        frameId: frame.id,
        color: const Color(0xFFC5EBFF),
        imageFit: 'cover',
        text: '',
      ),
    );
  }


  /// Adds a fade/scrim gradient overlay aligned cleanly to the matching edge.
  void _addGradient(GradientPreset preset) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final (double gw, double gh, double gx, double gy) = switch (preset.style) {
      GradientStyle.fade => (w, h * 0.45, 0.0, h - h * 0.45),
      GradientStyle.vertical => (w, h * 0.45, 0.0, 0.0),
      GradientStyle.horizontal => (w * 0.55, h, 0.0, 0.0),
      _ => (w, h, 0.0, 0.0),
    };
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.shape,
        x: gx,
        y: gy,
        width: gw,
        height: gh,
        shape: ShapeType.rectangle,
        color: preset.startColor,
        gradientEndColor: preset.endColor,
        gradientStyle: preset.style,
      ),
    );
  }

  /// Adds [grid] directly with default spacing and Canva-style photo slots
  /// (no pre-insert spacing/radius popup).
  void _addGrid(GridDefinition grid) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final gridId = 'grid_${_newId()}';
    final cells = grid.buildElements(
      w,
      h,
      _newId,
      gapRatio: defaultGridSpacingRatio,
      gridId: gridId,
    );
    _mutate(() {
      var nextZ = _elements.isEmpty
          ? 0
          : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      for (final cell in cells) {
        cell.zIndex = nextZ++;
      }
      _draft = _draft.copyWith(elements: [..._elements, ...cells]);
      _activeTool = null;
      _elementsSheetSlideFrom = _sheetInsetFraction.value
          .clamp(0.0, _CanvasScreenState._elementsInitialExtent)
          .toDouble();
      _elementsSheetSliding = _elementsMounted;
      _animateSheetInset(0);
      _canvasSelected = false;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _fontStripVisible = false;
      _inlineSlider = null;
      _wholeGridId = cells.isEmpty ? null : gridId;
      _selectedIds
        ..clear()
        ..addAll(cells.map((c) => c.id));
    });
    _canvasTick.value++;
  }

  List<EditorElement> _gridMembers(String gridId) =>
      gridMembersFor(_elements, gridId);

  /// Returns the active gridId when the whole grid (not a single photo slot)
  /// is selected, supporting both multi-cell and single-cell grids.
  String? get _activeWholeGridId {
    if (_selectedIds.isEmpty || _cropId != null) return null;
    if (_wholeGridId != null) {
      final members = _gridMembers(_wholeGridId!);
      if (members.isNotEmpty &&
          _selectedIds.length == members.length &&
          members.every((e) => _selectedIds.contains(e.id))) {
        return _wholeGridId;
      }
    }
    if (_selectedIds.length > 1) {
      final sel = _selectionList;
      final gid = sel.first.gridId;
      if (gid != null && sel.every((e) => e.gridId == gid)) {
        final members = _gridMembers(gid);
        if (members.length == sel.length) return gid;
      }
    }
    return null;
  }

  Rect? _gridFrameRect(String gridId) => gridFrameRectFor(_elements, gridId);

  void _selectWholeGrid(String gridId) {
    final members = _gridMembers(gridId);
    if (members.isEmpty) return;
    _closeElementsPanel();
    _applyState(() {
      _canvasSelected = false;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _fontStripVisible = false;
      _inlineSlider = null;
      _wholeGridId = gridId;
      _selectedIds
        ..clear()
        ..addAll(members.map((e) => e.id));
    });
    _canvasTick.value++;
  }

  void _layoutGridInBounds(String gridId, Rect bounds, double gapRatio) =>
      layoutGridInBounds(_elements, gridId, bounds, gapRatio);

  void _applyGridSpacing(String gridId, double gapRatio) {
    final bounds = _gridFrameRect(gridId);
    if (bounds == null) return;
    _layoutGridInBounds(gridId, bounds, gapRatio);
  }

  void _resizeGrid(String gridId, Rect newBounds) {
    final members = _gridMembers(gridId);
    if (members.isEmpty) return;
    final gapRatio = members.first.gridSpacingRatio ?? defaultGridSpacingRatio;
    _updateGesture(() => _layoutGridInBounds(gridId, newBounds, gapRatio));
  }

  void _openGridSpacingSheet(String gridId) {
    if (_gridMembers(gridId).isEmpty) return;
    _toggleInlineSlider(_InlineSliderPanel.gridSpacing);
  }

  Future<Directory> _uploadsDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/uploads');
    await folder.create(recursive: true);
    return folder;
  }

  Future<void> _loadUploads() async {
    try {
      final folder = await _uploadsDir();
      // Async listing keeps directory IO off the UI thread.
      final files = <File>[];
      await for (final entity in folder.list()) {
        if (entity is File && !entity.path.endsWith('.tmp')) files.add(entity);
      }
      files.sort((a, b) => b.path.compareTo(a.path));
      if (!mounted) return;
      _applyState(() => _uploads = files);
    } catch (_) {
      // Uploads are best-effort outside a real device (e.g. widget tests).
    }
  }

  /// Opens the shared [CameraRollSheet] and refreshes the local uploads cache.
  Future<String?> _pickPhoto() async {
    final picked = await CameraRollSheet.show(context);
    if (picked == null) return null;
    await _loadUploads();
    return picked.path;
  }

  Future<String?> _capturePhoto() async {
    final picked = await CameraRollSheet.pickFromCamera(context);
    if (picked == null) return null;
    await _loadUploads();
    return picked.path;
  }

  Future<void> _replaceImage(EditorElement el) async {
    if (el.locked) return;
    final path = await _pickPhoto();
    if (path == null || !mounted) return;
    _mutate(() {
      el.imagePath = path;
    });
    unawaited(_syncPhotoColors());
  }

  Future<void> _removeBackground(EditorElement el) async {
    final path = el.imagePath;
    if (path == null || path.isEmpty || _removingBg) return;
    const minScanDuration = Duration(milliseconds: 1800);
    const revealDuration = Duration(milliseconds: 850);
    final started = DateTime.now();
    _applyState(() {
      _removingBg = true;
      _removingBgRevealing = false;
      _removingBgId = el.id;
    });
    try {
      final resultPath = await BgRemovalService.removeBackground(path);
      final elapsed = DateTime.now().difference(started);
      if (elapsed < minScanDuration) {
        await Future<void>.delayed(minScanDuration - elapsed);
      }
      if (!mounted) return;
      _mutate(() {
        el.imagePath = resultPath;
        _removingBgRevealing = true;
      });
      await Future.wait<void>([
        _loadUploads(),
        Future<void>.delayed(revealDuration),
      ]);
    } on BgRemovalException catch (e) {
      if (!mounted) return;
      _applyState(() {
        _removingBg = false;
        _removingBgRevealing = false;
        _removingBgId = null;
      });
      await GlassDialog.show<void>(
        context: context,
        title: 'Background removal failed',
        message: e.message,
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) {
        _applyState(() {
          _removingBg = false;
          _removingBgRevealing = false;
          _removingBgId = null;
        });
      }
    }
  }

  void _addImagePath(
    String path, {
    String imageFit = 'cover',
    String? imageRole,
    bool square = false,
  }) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final side = math.min(w, h) * 0.36;
    final ew = square ? side : w * 0.6;
    final eh = square ? side : h * 0.4;
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.image,
        x: square ? (w - ew) / 2 : w * 0.2,
        y: square ? (h - eh) / 2 : h * 0.2,
        width: ew,
        height: eh,
        imagePath: path,
        imageRole: imageRole,
        imageFit: imageFit,
      ),
    );
    if (imageRole == null) unawaited(_syncPhotoColors());
  }

  void _applyTemplate(TemplateItem template, {bool keepExisting = false}) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final built =
        template.buildElements?.call(w, h, _newId) ?? <EditorElement>[];
    _mutate(() {
      var nextZ = keepExisting && _elements.isNotEmpty
          ? _elements.map((e) => e.zIndex).reduce(math.max) + 1
          : 0;
      for (final e in built) {
        e.zIndex = nextZ++;
      }
      _draft = _draft.copyWith(
        title: (!keepExisting || _draft.title == Draft.untitledTitle)
            ? template.name
            : _draft.title,
        category: template.category,
        elements: keepExisting ? [..._elements, ...built] : built,
        backgroundColor: keepExisting ? _background : template.backgroundColor,
      );
      if (!keepExisting) {
        _background = template.backgroundColor;
        _backgroundGradientEnd = null;
        _backgroundImagePath = null;
      }
      _selectOnly(built.isEmpty ? null : built.first.id);
    });
  }

  void _addChart(ChartType chartType) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final cw = w * 0.68;
    final ch = math.min(h * 0.42, cw * 0.68);
    final el = EditorElement(
      id: _newId(),
      type: ElementType.chart,
      x: (w - cw) / 2,
      y: (h - ch) / 2,
      width: cw,
      height: ch,
      color: const Color(0xFF1F2937),
      chartType: chartType,
      chartData: defaultChartData.toList(),
    );
    _addElement(el);
  }

  Future<void> _openChartEditor(EditorElement el) async {
    _pushHistory();
    await ChartEditorSheet.show(
      context,
      element: el,
      documentColors: _documentColors,
      onPickFromCanvas: _sampleColorFromCanvas,
      onChanged: () {
        _canvasTick.value++;
        _applyState(() {});
      },
    );
    if (mounted) _save();
  }

  void _addEmoji(String emoji) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: w * 0.35,
        y: h * 0.35,
        width: w * 0.3,
        height: w * 0.3,
        text: emoji,
        fontSize: w * 0.2,
        color: Colors.black,
      ),
    );
  }

  /// Adds a grouped sticky note (rounded card + editable centered text).
  void _addStickyNote([Color color = const Color(0xFFFFD60A)]) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final side = (math.min(w, h) * 0.34).clamp(160.0, 420.0);
    final x = (w - side) / 2;
    final y = (h - side) / 2;
    final groupId = 'sticky_${_newId()}';
    _mutate(() {
      var nextZ = _elements.isEmpty
          ? 0
          : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      final card = EditorElement(
        id: _newId(),
        type: ElementType.shape,
        x: x,
        y: y,
        width: side,
        height: side,
        shape: ShapeType.roundedRect,
        color: color,
        borderRadius: side * 0.08,
        shadowBlur: 12,
        shadowOffsetY: 4,
        groupId: groupId,
        zIndex: nextZ++,
      );
      final note = EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: x + side * 0.1,
        y: y + side * 0.14,
        width: side * 0.8,
        height: side * 0.72,
        text: 'Sticky note',
        fontSize: (side * 0.13).clamp(16.0, 48.0),
        color: const Color(0xFF1F2937),
        groupId: groupId,
        zIndex: nextZ,
      );
      _draft = _draft.copyWith(elements: [..._elements, card, note]);
      _resetToolsFlags();
      _activeTool = null;
      _selectedIds
        ..clear()
        ..addAll([card.id, note.id]);
    });
    _canvasTick.value++;
  }

  /// Video drafts used to start with a black canvas; when the last video clip
  /// is deleted, return to a white canvas instead of leaving an empty black page.
  void _restoreWhiteCanvasWhenVideosGone(
    Iterable<EditorElement> remaining,
  ) {
    if (!_elements.any((e) => e.type == ElementType.video)) return;
    if (remaining.any((e) => e.type == ElementType.video)) return;
    if (_background != const Color(0xFF000000)) return;
    _background = const Color(0xFFFFFFFF);
    _backgroundGradientEnd = null;
    _backgroundImagePath = null;
  }

  void _deleteSelected() {
    if (_selectedIds.isEmpty) return;
    _mutate(() {
      final remaining = _elements
          .where((e) => !_selectedIds.contains(e.id))
          .toList();
      _restoreWhiteCanvasWhenVideosGone(remaining);
      VideoTimelineMath.repackSequential(remaining);
      _draft = _draft.copyWith(elements: remaining);
      _selectedIds.clear();
      _wholeGridId = null;
      _cropId = null;
      _colorStripVisible = false;
      _strokeColorStripVisible = false;
      _fontStripVisible = false;
      _inlineSlider = null;
    });
    _clampVideoPlayhead();
    unawaited(_syncPhotoColors());
  }

  void _duplicateElement(EditorElement sel) {
    final copy = sel.copy(id: _newId());
    if (copy.type == ElementType.video) {
      copy.timelineStartMs = _videoTotalDurationMs;
    } else {
      copy.x += 20;
      copy.y += 20;
    }
    if (copy.gridId != null) {
      copy.gridId = 'grid_${_newId()}';
    }
    _addElement(copy);
  }

  void _duplicateSelected() {
    final sel = _selectionList;
    if (sel.isEmpty) return;
    if (sel.length == 1) {
      _duplicateElement(sel.single);
      return;
    }
    _mutate(() {
      var nextZ = _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      final groupIds = <String, String>{};
      final gridIds = <String, String>{};
      final copies = <EditorElement>[];
      for (final e in sel) {
        final copy = e.copy(id: _newId())
          ..x += 20
          ..y += 20
          ..zIndex = nextZ++;
        final group = copy.groupId;
        if (group != null) {
          copy.groupId = groupIds.putIfAbsent(group, _newId);
        }
        final grid = copy.gridId;
        if (grid != null) {
          copy.gridId = gridIds.putIfAbsent(grid, () => 'grid_${_newId()}');
        }
        copies.add(copy);
      }
      _draft = _draft.copyWith(elements: [..._elements, ...copies]);
      _selectedIds
        ..clear()
        ..addAll(copies.map((c) => c.id));
      if (_wholeGridId != null) {
        _wholeGridId = gridIds[_wholeGridId!];
      }
    });
  }

  void _bringFront() {
    final sel = _selectionList;
    if (sel.isEmpty) return;
    _mutate(() {
      var z = _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      for (final e in sel) {
        e.zIndex = z++;
      }
    });
  }

  void _sendBack() {
    final sel = _selectionList;
    if (sel.isEmpty) return;
    _mutate(() {
      var z = _elements.map((e) => e.zIndex).reduce(math.min) - sel.length;
      for (final e in sel) {
        e.zIndex = z++;
      }
    });
  }

  void _groupSelection() {
    if (_selectedIds.length < 2) return;
    final groupId = _newId();
    _mutate(() {
      for (final e in _elements) {
        if (_selectedIds.contains(e.id)) e.groupId = groupId;
      }
    });
  }

  void _ungroupSelection() {
    _mutate(() {
      for (final e in _elements) {
        if (_selectedIds.contains(e.id)) e.groupId = null;
      }
    });
  }

  void _moveSelection(Offset delta) {
    _updateGesture(() {
      for (final e in _elements) {
        if (_selectedIds.contains(e.id)) {
          e.x += delta.dx;
          e.y += delta.dy;
        }
      }
    });
  }

  /// Canva flow matching Font: Color toggles a floating swatch strip above
  /// the bar; the full picker opens from the strip's rainbow + / up-arrow.
  void _openColorStrip() {
    final next = !_colorStripVisible;
    _applyState(() {
      _colorStripVisible = next;
      if (next) {
        _strokeColorStripVisible = false;
        _fontStripVisible = false;
        _inlineSlider = null;
      }
    });
  }

  /// Same toggling swatch-strip flow as Color, but for the shape's stroke color.
  void _openStrokeColorStrip() {
    final next = !_strokeColorStripVisible;
    _applyState(() {
      _strokeColorStripVisible = next;
      if (next) {
        _colorStripVisible = false;
        _fontStripVisible = false;
        _inlineSlider = null;
      }
    });
  }

  /// Same floating strip flow for Font: active font ring, horizontal list, and
  /// up arrow opening the full searchable font picker.
  void _toggleFontStrip() {
    final next = !_fontStripVisible;
    _applyState(() {
      _fontStripVisible = next;
      if (next) {
        _colorStripVisible = false;
        _strokeColorStripVisible = false;
        _inlineSlider = null;
      }
    });
    if (next) {
      unawaited(
        FontStore.loadAll().then((_) {
          if (mounted && _fontStripVisible) _applyState(() {});
        }),
      );
    }
  }

  /// Toggles a floating inline slider panel directly above the selection bar,
  /// closing any other inline strip or slider panel.
  void _toggleInlineSlider(_InlineSliderPanel panel) {
    final next = _inlineSlider == panel ? null : panel;
    _applyState(() {
      _inlineSlider = next;
      if (next != null) {
        _colorStripVisible = false;
        _strokeColorStripVisible = false;
        _fontStripVisible = false;
      }
    });
  }

  /// Makes a picked stroke visible: a zero weight or "No stroke" pattern would
  /// otherwise hide the new color.
  void _applyStrokeColor(EditorElement el, Color color) {
    el.strokeColor = color;
    if (el.strokeWidth == 0) el.strokeWidth = 6;
    if (el.strokeStyle == StrokeStyle.none) {
      el.strokeStyle = StrokeStyle.solid;
    }
  }

  Future<void> _pickStrokeColor(EditorElement el) =>
      _pickColorFor(el, stroke: true);

  Future<void> _pickColor(EditorElement el) => _pickColorFor(el, stroke: false);

  /// Shared picker flow for fill and stroke color: live-previews on the canvas,
  /// reverts and drops the session's undo steps on cancel, and records Done as
  /// one undo step when nothing was dragged.
  Future<void> _pickColorFor(EditorElement el, {required bool stroke}) async {
    if (stroke) {
      if (_strokeColorStripVisible) {
        _applyState(() => _strokeColorStripVisible = false);
      }
    } else if (_colorStripVisible) {
      _applyState(() => _colorStripVisible = false);
    }
    final allowGradient = !stroke && el.type != ElementType.image;
    final prevColor = stroke ? el.strokeColor : el.color;
    final prevEnd = el.gradientEndColor;
    final prevStyle = el.gradientStyle;
    final prevWidth = el.strokeWidth;
    final prevStrokeStyle = el.strokeStyle;
    final undoDepth = _history.undoDepth;

    void apply(ColorSelection sel) {
      if (stroke) {
        _applyStrokeColor(el, sel.color);
      } else {
        el.color = sel.color;
        if (allowGradient) {
          el.gradientEndColor = sel.gradientEnd;
          el.gradientStyle = sel.style ?? el.gradientStyle;
        }
      }
    }

    final picked = await ColorPickerSheet.show(
      context,
      initial: stroke ? (el.strokeColor ?? const Color(0xFF111214)) : el.color,
      initialGradientEnd: allowGradient ? el.gradientEndColor : null,
      initialStyle: allowGradient ? el.gradientStyle : null,
      allowGradient: allowGradient,
      title: stroke ? 'Stroke color' : null,
      documentColors: _documentColors,
      onPickFromCanvas: _sampleColorFromCanvas,
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onColorChanged: (sel) {
        apply(sel);
        _updateElementLive(el);
      },
    );
    if (_gestureOpen) _endGesture();
    if (!mounted) return;
    if (picked == null) {
      // Cancelled: revert the live preview and drop the session's undo steps.
      _applyState(() {
        if (stroke) {
          el.strokeColor = prevColor;
          el.strokeWidth = prevWidth;
          el.strokeStyle = prevStrokeStyle;
        } else {
          el.color = prevColor!;
          if (allowGradient) {
            el.gradientEndColor = prevEnd;
            el.gradientStyle = prevStyle;
          }
        }
        _draft = _draft.copyWith(elements: [..._elements]);
      });
      _history.rollbackTo(undoDepth);
      _save();
      return;
    }
    if (_history.undoDepth == undoDepth) {
      // No live interaction happened: record Done as a single undo step.
      _mutate(() => apply(picked));
    } else {
      _applyState(() => apply(picked));
      _save();
    }
  }

  Future<void> _pickFont(EditorElement el) {
    if (_fontStripVisible) {
      _applyState(() => _fontStripVisible = false);
    }
    return _withSheetCanvasInset(
      _CanvasScreenState._sheetInsetTall,
      () => showFontPicker(
        context,
        element: el,
        updateElement: _updateElement,
      ),
    );
  }

  /// Applies [change] to [el] as one undoable step. The change runs inside the
  /// history capture, so undo restores the value from before it.
  void _updateElement(EditorElement el, void Function() change) {
    _mutate(() {
      change();
      final idx = _elements.indexWhere((e) => e.id == el.id);
      if (idx >= 0) _elements[idx] = el;
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  /// Same as [_updateElement] but coalesced into the active gesture.
  void _updateElementLive(EditorElement el) {
    _updateGesture(() {
      final idx = _elements.indexWhere((e) => e.id == el.id);
      if (idx >= 0) _elements[idx] = el;
    });
  }

  Future<void> _pickBackgroundColor() async {
    if (_colorStripVisible) {
      _applyState(() => _colorStripVisible = false);
    }
    final prevBg = _background;
    final prevEnd = _backgroundGradientEnd;
    final undoDepth = _history.undoDepth;

    final picked = await ColorPickerSheet.show(
      context,
      initial: _background,
      initialGradientEnd: _backgroundGradientEnd,
      allowGradientStyle: false,
      title: 'Background',
      documentColors: _documentColors,
      onPickFromCanvas: _sampleColorFromCanvas,
      onGestureStart: _startGesture,
      onGestureEnd: _endGesture,
      onColorChanged: (sel) {
        _updateGesture(() {
          _background = sel.color;
          _backgroundGradientEnd = sel.gradientEnd;
        });
      },
    );
    if (_gestureOpen) _endGesture();
    if (!mounted) return;
    if (picked == null) {
      _applyState(() {
        _background = prevBg;
        _backgroundGradientEnd = prevEnd;
      });
      _history.rollbackTo(undoDepth);
      _save();
      return;
    }
    if (_history.undoDepth == undoDepth) {
      _mutate(() {
        _background = picked.color;
        _backgroundGradientEnd = picked.gradientEnd;
      });
    } else {
      _applyState(() {
        _background = picked.color;
        _backgroundGradientEnd = picked.gradientEnd;
      });
      _save();
    }
  }

  void _cycleTextAlign() {
    final e = _selected;
    if (e == null) return;
    _mutate(() {
      e.textAlign = switch (e.textAlign) {
        'left' => 'center',
        'center' => 'right',
        _ => 'left',
      };
    });
  }

}
