part of '../canvas_screen.dart';

extension _CanvasVideoExt on _CanvasScreenState {
  List<EditorElement> get _videoClips =>
      VideoTimelineMath.sortedClips(_elements);

  int get _videoTotalDurationMs =>
      VideoTimelineMath.totalDurationMs(_elements);

  void _ensureVideoTicker() {
    _videoTicker ??= createTicker(_onVideoTick);
  }

  void _onVideoTick(Duration elapsed) {
    if (!mounted || !_videoPlaying.value) return;
    final total = _videoTotalDurationMs;
    if (total <= 0) {
      _stopVideoPlayback();
      return;
    }
    final next = _videoStartPlayheadMs + elapsed.inMilliseconds;
    if (next >= total) {
      _videoPlayheadMs.value = total;
      _stopVideoPlayback();
    } else {
      _videoPlayheadMs.value = next;
    }
  }

  void _stopVideoPlayback() {
    _videoTicker?.stop();
    if (_videoPlaying.value) {
      _videoPlaying.value = false;
    }
  }

  void _clampVideoPlayhead() {
    final total = _videoTotalDurationMs;
    if (_videoPlayheadMs.value > total) {
      _videoPlayheadMs.value = total;
    } else if (_videoPlayheadMs.value < 0) {
      _videoPlayheadMs.value = 0;
    }
  }

  void _syncVideoMetadata(
    EditorElement el,
    int durationMs,
    int width,
    int height,
  ) {
    if (!mounted || durationMs <= 0) return;
    final durDiff = (el.videoDurationMs - durationMs).abs();
    final needsDur = el.videoDurationMs <= 0 ||
        (el.videoTrimStartMs == 0 &&
            el.videoTrimEndMs == el.videoDurationMs &&
            durDiff > 250);
    if (!needsDur) return;
    _applyState(() {
      final wasUntrimmed =
          el.videoTrimStartMs == 0 && el.videoTrimEndMs == el.videoDurationMs;
      el.videoDurationMs = durationMs;
      if (wasUntrimmed || el.videoTrimEndMs > durationMs) {
        el.videoTrimEndMs = durationMs;
      }
      if (el.videoTrimStartMs > el.videoTrimEndMs) {
        el.videoTrimStartMs = 0;
      }
      VideoTimelineMath.repackSequential(_elements);
    });
    _save();
  }

  Future<void> _addVideoClipFromMedia() async {
    _applyState(() {
      _resetToolsFlags();
      _activeTool = null;
    });
    final picked = await CameraRollSheet.pickMedia(context);
    if (picked == null || !mounted) return;
    await _addTimelineMedia(picked);
  }

  Future<void> _addVideoClipFromCameraRoll() async {
    _applyState(() {
      _resetToolsFlags();
      _activeTool = null;
    });
    final picked = await CameraRollSheet.show(context, allowVideo: true);
    if (picked == null || !mounted) return;
    await _addTimelineMedia(picked);
  }

  Future<void> _addTimelineMedia(CameraRollSelection picked) async {
    if (picked.isVideo) {
      await _insertVideoClip(picked.path);
      return;
    }
    _insertTimelineImage(picked.path);
  }

  void _insertTimelineImage(String path) {
    final startMs = _videoTotalDurationMs;
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.image,
        x: 0,
        y: 0,
        width: _draft.width.toDouble(),
        height: _draft.height.toDouble(),
        imagePath: path,
        imageFit: 'cover',
        imageDurationMs: 5000,
        timelineStartMs: startMs,
      ),
    );
    _applyState(() => _videoTimelineCollapsed = false);
  }

  Future<String> _blankClipPath() async {
    if (kIsWeb) {
      // Web serves bundled assets by URL; there is no documents directory.
      return Uri.base.resolve('assets/videos/blank_5s.mp4').toString();
    }
    final base = await getApplicationDocumentsDirectory();
    final uploads = Directory('${base.path}/uploads');
    if (!await uploads.exists()) await uploads.create(recursive: true);
    final file = File('${uploads.path}/sajilo_blank_5s.mp4');
    if (!await file.exists()) {
      final data = await rootBundle.load('assets/videos/blank_5s.mp4');
      await file.writeAsBytes(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        flush: true,
      );
    }
    return file.path;
  }

  Future<void> _addBlankVideoClip() async {
    _applyState(() {
      _resetToolsFlags();
      _activeTool = null;
    });
    final videoPath = await _blankClipPath();
    if (!mounted) return;
    final startMs = _videoTotalDurationMs;
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.video,
        x: 0,
        y: 0,
        width: _draft.width.toDouble(),
        height: _draft.height.toDouble(),
        videoPath: videoPath,
        videoDurationMs: 5000,
        videoTrimEndMs: 5000,
        timelineStartMs: startMs,
      ),
    );
    _applyState(() => _videoTimelineCollapsed = false);
  }

  Future<void> _insertBlankClipAfter(EditorElement before) async {
    final videoPath = await _blankClipPath();
    if (!mounted) return;
    final index = _elements.indexWhere((e) => e.id == before.id);
    if (index < 0) return;
    _mutate(() {
      _elements.insert(
        index + 1,
        EditorElement(
          id: _newId(),
          type: ElementType.video,
          x: 0,
          y: 0,
          width: _draft.width.toDouble(),
          height: _draft.height.toDouble(),
          videoPath: videoPath,
          videoDurationMs: 5000,
          videoTrimEndMs: 5000,
        ),
      );
      VideoTimelineMath.repackSequential(_elements);
    });
  }

  void _setTransition(
    EditorElement incoming,
    String transition,
    int durationMs,
  ) {
    _mutate(() {
      incoming.transition = transition;
      incoming.transitionDurationMs = durationMs.clamp(100, 5000);
    });
  }

  Future<void> _insertVideoClip(String path) async {
    final probe = await VideoMetadataService.probe(path, count: 6);
    if (!mounted) return;
    if (probe.thumbnails.isNotEmpty) {
      _videoThumbs[path] = probe.thumbnails;
    }
    final durationMs = probe.durationMs > 0 ? probe.durationMs : 7000;
    final startMs = _videoTotalDurationMs;
    final aspect = (probe.width > 0 && probe.height > 0)
        ? probe.width / probe.height
        : (_draft.width / _draft.height);
    final maxW = _draft.width * 0.92;
    final maxH = _draft.height * 0.92;
    var w = maxW;
    var h = w / aspect;
    if (h > maxH) {
      h = maxH;
      w = h * aspect;
    }
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.video,
        x: (_draft.width - w) / 2,
        y: (_draft.height - h) / 2,
        width: w,
        height: h,
        videoPath: path,
        videoThumbPath: probe.thumbnails.isNotEmpty
            ? probe.thumbnails.first
            : null,
        videoDurationMs: durationMs,
        videoTrimEndMs: durationMs,
        timelineStartMs: startMs,
      ),
    );
    _applyState(() => _videoTimelineCollapsed = false);
  }

  Future<void> _replaceVideo(EditorElement el) async {
    _stopVideoPlayback();
    final picked = await CameraRollSheet.pickVideo(context);
    if (picked == null || !mounted) return;
    final probe = await VideoMetadataService.probe(picked.path, count: 6);
    if (!mounted) return;
    if (probe.thumbnails.isNotEmpty) {
      _videoThumbs[picked.path] = probe.thumbnails;
    }
    final durationMs = probe.durationMs > 0 ? probe.durationMs : 7000;
    _mutate(() {
      el.videoPath = picked.path;
      el.videoThumbPath = probe.thumbnails.isNotEmpty
          ? probe.thumbnails.first
          : null;
      el.videoDurationMs = durationMs;
      el.videoTrimStartMs = 0;
      el.videoTrimEndMs = durationMs;
      VideoTimelineMath.repackSequential(_elements);
    });
    _clampVideoPlayhead();
  }

  void _splitVideoAtPlayhead(EditorElement el) {
    _stopVideoPlayback();
    final split = VideoTimelineMath.splitClip(
      el,
      playheadMs: _videoPlayheadMs.value,
      newId: _newId(),
      nextZIndex: _elements.length,
    );
    if (split == null) return;
    _mutate(() {
      if (el.type == ElementType.image) {
        el.imageDurationMs = split.firstTrimEndMs;
      } else {
        el.videoTrimEndMs = split.firstTrimEndMs;
      }
      _elements.add(split.second);
      VideoTimelineMath.repackSequential(_elements);
      _selectOnly(split.second.id);
    });
  }

  void _cycleVideoSpeed(EditorElement el) {
    _stopVideoPlayback();
    const speeds = [0.5, 1.0, 1.5, 2.0];
    final idx = speeds.indexWhere((s) => (s - el.videoSpeed).abs() < 0.05);
    final next = speeds[(idx + 1) % speeds.length];
    _mutate(() {
      el.videoSpeed = next;
      VideoTimelineMath.repackSequential(_elements);
    });
    _clampVideoPlayhead();
  }

  void _toggleVideoPlayback() {
    final total = _videoTotalDurationMs;
    if (total <= 0) return;
    if (_videoPlaying.value) {
      _stopVideoPlayback();
      return;
    }
    if (_videoPlayheadMs.value >= total) {
      _videoPlayheadMs.value = 0;
    }
    _videoStartPlayheadMs = _videoPlayheadMs.value;
    _videoPlaying.value = true;
    _ensureVideoTicker();
    _videoTicker!
      ..stop()
      ..start();
  }

  Future<void> _pickTimelineAudio() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Pick audio track',
      type: FileType.audio,
    );
    if (picked == null || !mounted) return;
    final current = _pages[_pageIndex];
    _pages[_pageIndex] = CanvasPage(
      elements: current.elements,
      backgroundColor: current.backgroundColor,
      backgroundGradientEnd: current.backgroundGradientEnd,
      backgroundImagePath: current.backgroundImagePath,
      audioPath: picked.path,
      audioLabel: picked.name,
      audioVolume: current.audioVolume,
    );
    _applyState(() {});
    _save();
  }

  void _clearTimelineAudio() {
    final current = _pages[_pageIndex];
    _pages[_pageIndex] = CanvasPage(
      elements: current.elements,
      backgroundColor: current.backgroundColor,
      backgroundGradientEnd: current.backgroundGradientEnd,
      backgroundImagePath: current.backgroundImagePath,
    );
    _applyState(() {});
    _save();
  }

  Widget _buildVideoTimelinePanel() {
    final clips = _videoClips;
    final audioLabel = _pages[_pageIndex].audioLabel;
    for (final clip in clips) {
      final path = clip.videoPath;
      if (path != null && path.isNotEmpty && !_videoThumbs.containsKey(path)) {
        _videoThumbs[path] = const [];
        unawaited(
          VideoMetadataService.probe(path, count: 6).then((probe) {
            if (!mounted || probe.thumbnails.isEmpty) return;
            _applyState(() => _videoThumbs[path] = probe.thumbnails);
          }),
        );
      }
    }
    return VideoTimelinePanel(
      clips: clips,
      selectedId: _selected?.id,
      thumbnailsByPath: _videoThumbs,
      playheadListenable: _videoPlayheadMs,
      playingListenable: _videoPlaying,
      totalDurationMs: _videoTotalDurationMs,
      collapsed: _videoTimelineCollapsed,
      onToggleCollapsed: () =>
          _applyState(() => _videoTimelineCollapsed = !_videoTimelineCollapsed),
      onTogglePlay: _toggleVideoPlayback,
      onSeek: (ms) {
        _stopVideoPlayback();
        if (ms == _videoPlayheadMs.value) return;
        _videoPlayheadMs.value = ms;
      },
      onSelectClip: (clip) {
        _stopVideoPlayback();
        _videoPlayheadMs.value = clip.timelineStartMs;
        _applyState(() {
          _selectOnly(clip.id);
          _videoTimelineCollapsed = false;
        });
      },
      onTrimChanged: (clip, startMs, endMs) {
        _stopVideoPlayback();
        if (!_gestureOpen) _startGesture();
        _gestureDirty = true;
        _applyState(() {
          clip.videoTrimStartMs = startMs;
          clip.videoTrimEndMs = endMs;
          VideoTimelineMath.repackSequential(_elements);
        });
        _clampVideoPlayhead();
      },
      onTrimEnd: _endGesture,
      onAddMedia: () => unawaited(_addVideoClipFromMedia()),
      onAddCameraRoll: () => unawaited(_addVideoClipFromCameraRoll()),
      onAddBlank: () => unawaited(_addBlankVideoClip()),
      onAddBlankBetween: (before) =>
          unawaited(_insertBlankClipAfter(before)),
      onTransitionChanged: _setTransition,
      onAddElements: () => unawaited(_handleTool(EditorTool.elements)),
      onAddText: () => unawaited(_handleTool(EditorTool.text)),
      onAddAudio: () => unawaited(_pickTimelineAudio()),
      audioLabel: audioLabel,
      onClearAudio: audioLabel == null ? null : _clearTimelineAudio,
    );
  }
}
