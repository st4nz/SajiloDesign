import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/editor_element.dart';
import '../../widgets/editor_slider.dart';
import '../../widgets/element_image.dart';
import '../../widgets/glass_surface.dart';

/// A transition that can be applied between two sequential timeline clips.
class VideoTransitionOption {
  const VideoTransitionOption({
    required this.id,
    required this.label,
    required this.icon,
  });

  final String id;
  final String label;
  final IconData icon;
}

const videoTransitionOptions = <VideoTransitionOption>[
  VideoTransitionOption(id: 'none', label: 'None', icon: TablerIcons.ban),
  VideoTransitionOption(id: 'dissolve', label: 'Dissolve', icon: TablerIcons.blur),
  VideoTransitionOption(id: 'slide', label: 'Slide', icon: TablerIcons.arrowRight),
  VideoTransitionOption(
    id: 'circleWipe',
    label: 'Circle Wipe',
    icon: TablerIcons.circle,
  ),
  VideoTransitionOption(
    id: 'colorWipe',
    label: 'Color Wipe',
    icon: TablerIcons.colorSwatch,
  ),
  VideoTransitionOption(id: 'lineWipe', label: 'Line Wipe', icon: TablerIcons.line),
  VideoTransitionOption(
    id: 'matchMove',
    label: 'Match & Move',
    icon: TablerIcons.arrowsMove,
  ),
  VideoTransitionOption(id: 'flow', label: 'Flow', icon: TablerIcons.waveSine),
  VideoTransitionOption(id: 'stack', label: 'Stack', icon: TablerIcons.stack),
  VideoTransitionOption(id: 'chop', label: 'Chop', icon: TablerIcons.cut),
];

/// Pure timeline math helpers shared by the editor and unit tests.
class VideoTimelineMath {
  static const int minClipDurationMs = 250;

  /// Returns timeline clips (videos + timed image clips) sorted by
  /// `timelineStartMs` (stable tie-break by id).
  static List<EditorElement> sortedClips(Iterable<EditorElement> elements) {
    final clips = elements.where((e) => e.isTimelineClip).toList();
    clips.sort((a, b) {
      final cmp = a.timelineStartMs.compareTo(b.timelineStartMs);
      return cmp != 0 ? cmp : a.id.compareTo(b.id);
    });
    return clips;
  }

  /// Packs non-overlay timeline clips back-to-back starting at `0ms` so
  /// trimming, splitting, deleting, or toggling Overlay never leaves stray
  /// gaps or visual/timing mismatch.
  static void repackSequential(Iterable<EditorElement> elements) {
    var cursor = 0;
    for (final clip in sortedClips(elements)) {
      if (clip.type == ElementType.video && clip.videoIsOverlay) continue;
      clip.timelineStartMs = cursor;
      final dur = clip.timelineClipDurationMs > 0
          ? clip.timelineClipDurationMs
          : clip.videoDurationMs;
      cursor += math.max(minClipDurationMs, dur);
    }
  }

  /// Returns the total timeline duration across all timeline clips (ms).
  static int totalDurationMs(Iterable<EditorElement> elements) {
    var total = 0;
    for (final c in elements) {
      if (!c.isTimelineClip) continue;
      total = math.max(total, c.timelineEndMs);
    }
    return total;
  }

  /// Returns whether [clip] should be visible on the canvas at [playheadMs].
  /// Overlay clips appear only inside their `[start, end)` window; sequential
  /// clips stay visible for their window, with the first clip covering `0ms`
  /// and the last clip holding the final frame at exact timeline end.
  static bool isClipActiveAt(
    EditorElement clip,
    int playheadMs,
    List<EditorElement> allClips,
  ) {
    final start = clip.timelineStartMs;
    final end = clip.timelineEndMs;
    if (clip.videoIsOverlay) {
      return playheadMs >= start && playheadMs < end;
    }
    final seq = allClips.where((c) => !c.videoIsOverlay).toList();
    if (seq.length <= 1) return true;
    final idx = seq.indexWhere((c) => c.id == clip.id);
    final isLast = idx >= 0
        ? idx == seq.length - 1
        : identical(seq.last, clip);
    if (isLast && playheadMs >= start) return true;
    var effectiveEnd = end;
    if (idx >= 0 && idx + 1 < seq.length) {
      final next = seq[idx + 1];
      if (next.transition != 'none') {
        effectiveEnd += next.transitionDurationMs;
      }
    }
    return playheadMs >= start && playheadMs < effectiveEnd;
  }

  /// Computes splitting [clip] at [playheadMs] (or midpoint when the playhead
  /// sits outside the clip's interior) without mutating [clip]. Returns the
  /// updated `firstTrimEndMs` and new trailing clip, or `null` if too short.
  static ({int firstTrimEndMs, EditorElement second})? splitClip(
    EditorElement clip, {
    required int playheadMs,
    required String newId,
    required int nextZIndex,
  }) {
    if (clip.type == ElementType.image) {
      final total = clip.imageDurationMs;
      if (total < minClipDurationMs * 2 + 100) return null;
      final local = playheadMs - clip.timelineStartMs;
      final splitMs =
          (local > minClipDurationMs && local < total - minClipDurationMs)
          ? local
          : total ~/ 2;
      final second = clip.copy(id: newId)
        ..imageDurationMs = total - splitMs
        ..timelineStartMs = clip.timelineStartMs + splitMs
        ..zIndex = nextZIndex;
      return (firstTrimEndMs: splitMs, second: second);
    }
    final start = clip.videoTrimStartMs;
    final end = clip.effectiveVideoTrimEndMs;
    final totalClipMs = clip.trimmedVideoDurationMs;
    if (totalClipMs < minClipDurationMs * 2 + 100) return null;
    final speed = math.max(0.25, clip.videoSpeed);
    final localMs = playheadMs - clip.timelineStartMs;
    final splitOffsetMs =
        (localMs > minClipDurationMs &&
            localMs < totalClipMs - minClipDurationMs)
        ? (localMs * speed).round()
        : (end - start) ~/ 2;
    final splitSourceMs = (start + splitOffsetMs).clamp(
      start + minClipDurationMs,
      end - minClipDurationMs,
    );
    final second = clip.copy(id: newId)
      ..videoTrimStartMs = splitSourceMs
      ..videoTrimEndMs = end
      ..timelineStartMs =
          clip.timelineStartMs + ((splitSourceMs - start) / speed).round()
      ..zIndex = nextZIndex;
    return (firstTrimEndMs: splitSourceMs, second: second);
  }
}

/// Canva-style collapsible video timeline panel (`IMG_0734.jpg`):
/// - Collapse chevron handle directly above the panel
/// - Sticky left column with Play/Pause button + `0:00 / 0:07` readout
/// - Horizontally scrollable ruler, `Add elements` lane, filmstrip clip track
///   with draggable left/right trim handles + trailing `+` button, and
///   `Add audio` lane below.
///
/// Subscribes directly to [playheadListenable] and [playingListenable] so
/// playback and scrubbing never trigger full-editor rebuilds.
class VideoTimelinePanel extends StatefulWidget {
  const VideoTimelinePanel({
    super.key,
    required this.clips,
    required this.selectedId,
    required this.thumbnailsByPath,
    required this.playheadListenable,
    required this.playingListenable,
    required this.totalDurationMs,
    required this.collapsed,
    required this.onToggleCollapsed,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onSelectClip,
    required this.onTrimChanged,
    required this.onTrimEnd,
    required this.onAddMedia,
    required this.onAddCameraRoll,
    required this.onAddBlank,
    required this.onAddBlankBetween,
    required this.onTransitionChanged,
    required this.onAddElements,
    this.onAddText,
    required this.onAddAudio,
    this.audioLabel,
    this.onClearAudio,
  });

  final List<EditorElement> clips;
  final String? selectedId;
  final Map<String, List<String>> thumbnailsByPath;
  final ValueListenable<int> playheadListenable;
  final ValueListenable<bool> playingListenable;
  final int totalDurationMs;
  final bool collapsed;
  final VoidCallback onToggleCollapsed;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onSeek;
  final ValueChanged<EditorElement> onSelectClip;
  final void Function(EditorElement clip, int startMs, int endMs) onTrimChanged;
  final VoidCallback onTrimEnd;
  final VoidCallback onAddMedia;
  final VoidCallback onAddCameraRoll;
  final VoidCallback onAddBlank;
  final void Function(EditorElement beforeClip) onAddBlankBetween;
  final void Function(
    EditorElement incoming,
    String transition,
    int durationMs,
  )
  onTransitionChanged;
  final VoidCallback onAddElements;
  final VoidCallback? onAddText;
  final VoidCallback onAddAudio;
  final String? audioLabel;
  final VoidCallback? onClearAudio;

  static const double pxPerSecond = 44.0;
  static const double _leftRailWidth = 96.0;
  static const double _trackHeight = 52.0;
  static const Color _accent = Color(0xFF8B5CF6);

  /// Width of a clip block on the filmstrip track (excluding its trailing
  /// 4px margin), matching what [_ClipBlock] actually renders.
  static double clipBlockWidth(EditorElement clip) {
    if (clip.type == ElementType.image) {
      final dur = clip.imageDurationMs > 0 ? clip.imageDurationMs : 500;
      return math.max(76.0, (dur / 1000.0) * pxPerSecond);
    }
    final total = math.max(500, clip.videoDurationMs);
    final startMs = clip.videoTrimStartMs.clamp(0, total - 200);
    final endMs = clip.effectiveVideoTrimEndMs.clamp(startMs + 200, total);
    final speed = math.max(0.25, clip.videoSpeed);
    return math.max(76.0, ((endMs - startMs) / 1000.0 / speed) * pxPerSecond);
  }

  static String formatTime(int ms) {
    final totalSec = math.max(0, ms) ~/ 1000;
    final m = totalSec ~/ 60;
    final s = totalSec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  static String formatSecondsShort(int ms) {
    final sec = math.max(0, ms) / 1000.0;
    return '${sec.toStringAsFixed(1)}s';
  }

  @override
  State<VideoTimelinePanel> createState() => _VideoTimelinePanelState();
}

class _VideoTimelinePanelState extends State<VideoTimelinePanel> {
  final ScrollController _scroll = ScrollController();
  final LayerLink _addElementsLink = LayerLink();
  final LayerLink _addClipLink = LayerLink();
  final GlobalKey _addClipKey = GlobalKey();
  OverlayEntry? _addElementsMenu;
  OverlayEntry? _addClipMenu;
  bool _programmaticScroll = false;
  bool _userScrolling = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    widget.playheadListenable.addListener(_syncScrollToPlayhead);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncScrollToPlayhead();
    });
  }

  @override
  void didUpdateWidget(covariant VideoTimelinePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playheadListenable != widget.playheadListenable) {
      oldWidget.playheadListenable.removeListener(_syncScrollToPlayhead);
      widget.playheadListenable.addListener(_syncScrollToPlayhead);
    }
    if (oldWidget.collapsed != widget.collapsed && widget.collapsed) {
      _closeAddElementsMenu();
      _closeAddClipMenu();
    }
    if (oldWidget.collapsed && !widget.collapsed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncScrollToPlayhead();
      });
    } else if (oldWidget.totalDurationMs != widget.totalDurationMs) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncScrollToPlayhead();
      });
    }
  }

  void _closeAddElementsMenu() {
    _addElementsMenu?.remove();
    _addElementsMenu = null;
  }

  bool _isSequentialClip(EditorElement clip) =>
      !(clip.type == ElementType.video && clip.videoIsOverlay);

  Future<void> _showAddBetweenSheet(
    EditorElement previous,
    EditorElement incoming,
  ) async {
    await showAppSheet<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) => _AddBetweenSheet(
        onBlank: () {
          Navigator.of(sheetContext).pop();
          widget.onAddBlankBetween(previous);
        },
        onTransition: () {
          Navigator.of(sheetContext).pop();
          _showTransitionSheet(incoming);
        },
      ),
    );
  }

  Future<void> _showTransitionSheet(EditorElement incoming) async {
    await showAppSheet<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) => _TransitionSheet(
        selected: incoming.transition,
        durationMs: incoming.transitionDurationMs,
        onSelect: (transition, durationMs) {
          widget.onTransitionChanged(incoming, transition, durationMs);
        },
      ),
    );
  }

  void _closeAddClipMenu() {
    _addClipMenu?.remove();
    _addClipMenu = null;
  }

  void _handleAddClipTap() {
    if (_addClipMenu != null) {
      _closeAddClipMenu();
      return;
    }
    if (widget.playingListenable.value) {
      widget.onTogglePlay();
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) {
      widget.onAddMedia();
      return;
    }
    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    final buttonBox =
        _addClipKey.currentContext?.findRenderObject() as RenderBox?;
    var extendRight = true;
    if (overlayBox != null && buttonBox != null && buttonBox.hasSize) {
      final center = buttonBox.localToGlobal(
        buttonBox.size.center(Offset.zero),
        ancestor: overlayBox,
      );
      extendRight =
          center.dx - 25 + _AddClipPopover.width <= overlayBox.size.width - 8;
    }
    _addElementsMenu?.remove();
    _addElementsMenu = null;
    _addClipMenu = OverlayEntry(
      builder: (_) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeAddClipMenu,
            ),
          ),
          CompositedTransformFollower(
            link: _addClipLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topCenter,
            followerAnchor: extendRight
                ? Alignment.bottomLeft
                : Alignment.bottomRight,
            offset: Offset(extendRight ? -25 : 25, -10),
            child: _AddClipPopover(
              isDark: isDark,
              tailOnLeft: extendRight,
              onMedia: () {
                _closeAddClipMenu();
                widget.onAddMedia();
              },
              onCameraRoll: () {
                _closeAddClipMenu();
                widget.onAddCameraRoll();
              },
              onBlank: () {
                _closeAddClipMenu();
                widget.onAddBlank();
              },
            ),
          ),
        ],
      ),
    );
    overlay.insert(_addClipMenu!);
  }

  void _handleAddElementsTap() {
    final onAddText = widget.onAddText;
    if (onAddText == null) {
      widget.onAddElements();
      return;
    }
    if (_addElementsMenu != null) {
      _closeAddElementsMenu();
      return;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) {
      widget.onAddElements();
      return;
    }
    _addElementsMenu = OverlayEntry(
      builder: (_) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _closeAddElementsMenu,
            ),
          ),
          CompositedTransformFollower(
            link: _addElementsLink,
            showWhenUnlinked: false,
            targetAnchor: Alignment.topLeft,
            followerAnchor: Alignment.bottomLeft,
            offset: const Offset(0, -10),
            child: _AddElementsPopover(
              isDark: isDark,
              onElements: () {
                _closeAddElementsMenu();
                widget.onAddElements();
              },
              onText: () {
                _closeAddElementsMenu();
                onAddText();
              },
            ),
          ),
        ],
      ),
    );
    overlay.insert(_addElementsMenu!);
  }

  void _syncScrollToPlayhead() {
    if (_userScrolling || !_scroll.hasClients || widget.collapsed) return;
    final target =
        (widget.playheadListenable.value / 1000.0) *
        VideoTimelinePanel.pxPerSecond;
    final clamped = target.clamp(0.0, _scroll.position.maxScrollExtent);
    if ((clamped - _scroll.offset).abs() <= 0.75) return;
    _programmaticScroll = true;
    _scroll.jumpTo(clamped);
    _programmaticScroll = false;
  }

  void _onScroll() {
    if (!_programmaticScroll) {
      // Menus are anchored to the moving track; dismiss them as soon as the
      // timeline scrolls so they never drift away from the plus button.
      if (_addElementsMenu != null) _closeAddElementsMenu();
      if (_addClipMenu != null) _closeAddClipMenu();
    }
    if (_programmaticScroll) return;
    final ms = (_scroll.offset / VideoTimelinePanel.pxPerSecond * 1000)
        .round()
        .clamp(0, math.max(0, widget.totalDurationMs))
        .toInt();
    widget.onSeek(ms);
  }

  @override
  void dispose() {
    _closeAddElementsMenu();
    _closeAddClipMenu();
    widget.playheadListenable.removeListener(_syncScrollToPlayhead);
    _scroll.removeListener(_onScroll);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0E0F13) : const Color(0xFFECEEF2);
    final laneBg = isDark ? const Color(0xFF1A1B21) : Colors.white;
    final ink = isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827);
    final muted = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
    final border = isDark ? const Color(0xFF2B2E36) : const Color(0xFFD5D9E0);

    final totalMs = math.max(1000, widget.totalDurationMs);
    final seconds = math.max(2, (totalMs / 1000.0).ceil());
    var trackRowWidth = 8.0 + 38.0;
    for (var i = 0; i < widget.clips.length; i++) {
      trackRowWidth += VideoTimelinePanel.clipBlockWidth(widget.clips[i]) + 4.0;
      if (i + 1 < widget.clips.length &&
          _isSequentialClip(widget.clips[i]) &&
          _isSequentialClip(widget.clips[i + 1])) {
        trackRowWidth += 30.0;
      }
    }
    final trackContentWidth = math.max(
      math.max(260.0, seconds * VideoTimelinePanel.pxPerSecond + 96.0),
      trackRowWidth,
    );

    return RepaintBoundary(
      child: Container(
        key: const ValueKey('video-timeline-panel'),
        color: bg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Collapse/expand chevron matching IMG_0734.jpg.
            InkWell(
              key: const ValueKey('video-timeline-toggle'),
              onTap: widget.onToggleCollapsed,
              child: SizedBox(
                width: double.infinity,
                height: 22,
                child: Center(
                  child: Icon(
                    widget.collapsed
                        ? TablerIcons.chevronUp
                        : TablerIcons.chevronDown,
                    size: 18,
                    color: muted,
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: widget.collapsed
                  ? const SizedBox.shrink()
                  : SizedBox(
                      height: 178,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Left sticky Play/Pause + timestamp readout.
                          SizedBox(
                            width: VideoTimelinePanel._leftRailWidth,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ValueListenableBuilder<bool>(
                                  valueListenable: widget.playingListenable,
                                  builder: (context, playing, _) => Material(
                                    color: isDark
                                        ? const Color(0xFF23252C)
                                        : Colors.white,
                                    shape: const CircleBorder(),
                                    elevation: 1,
                                    child: InkWell(
                                      key: const ValueKey('video-play-toggle'),
                                      customBorder: const CircleBorder(),
                                      onTap: widget.onTogglePlay,
                                      child: SizedBox(
                                        width: 46,
                                        height: 46,
                                        child: Icon(
                                          playing
                                              ? TablerIcons.playerPauseFilled
                                              : TablerIcons.playerPlayFilled,
                                          size: 20,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ValueListenableBuilder<int>(
                                  valueListenable: widget.playheadListenable,
                                  builder: (context, headMs, _) => Text(
                                    '${VideoTimelinePanel.formatTime(headMs)} / '
                                    '${VideoTimelinePanel.formatTime(widget.totalDurationMs)}',
                                    style: TextStyle(
                                      fontFamily: 'InterUI',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Right scrollable timeline anchored under a fixed playhead.
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final playheadX = constraints.maxWidth * 0.28;
                                return Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    NotificationListener<ScrollNotification>(
                                      onNotification: (n) {
                                        if (n is ScrollStartNotification &&
                                            n.dragDetails != null) {
                                          _userScrolling = true;
                                        } else if (n is ScrollEndNotification) {
                                          _userScrolling = false;
                                        }
                                        return false;
                                      },
                                      child: SingleChildScrollView(
                                        controller: _scroll,
                                        scrollDirection: Axis.horizontal,
                                        physics: const ClampingScrollPhysics(),
                                        padding: EdgeInsets.only(
                                          left: playheadX,
                                          right: math.max(
                                            80.0,
                                            constraints.maxWidth - playheadX,
                                          ),
                                        ),
                                        child: SizedBox(
                                          width: trackContentWidth,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // Ruler ticks row (`0s`, `1s`, ...).
                                              SizedBox(
                                                height: 22,
                                                child: Stack(
                                                  children: [
                                                    for (
                                                      var s = 0;
                                                      s <= seconds;
                                                      s++
                                                    )
                                                      Positioned(
                                                        left:
                                                            s *
                                                            VideoTimelinePanel
                                                                .pxPerSecond,
                                                        top: 0,
                                                        child: Row(
                                                          children: [
                                                            Container(
                                                              width: 1,
                                                              height: s % 2 == 0
                                                                  ? 10
                                                                  : 6,
                                                              color: muted
                                                                  .withValues(
                                                                    alpha: 0.45,
                                                                  ),
                                                            ),
                                                            if (s % 2 == 0)
                                                              Padding(
                                                                padding:
                                                                    const EdgeInsets.only(
                                                                      left: 3,
                                                                    ),
                                                                child: Text(
                                                                  '${s}s',
                                                                  style: TextStyle(
                                                                    fontFamily:
                                                                        'Poppins',
                                                                    fontSize:
                                                                        10,
                                                                    color:
                                                                        muted,
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              // `Add elements` lane.
                                              CompositedTransformTarget(
                                                link: _addElementsLink,
                                                child: _TimelineLaneButton(
                                                  key: const ValueKey(
                                                    'video-lane-elements',
                                                  ),
                                                  icon: TablerIcons.category2,
                                                  label: 'Add elements',
                                                  bg: laneBg,
                                                  border: border,
                                                  ink: ink,
                                                  width: math.max(
                                                    190,
                                                    totalMs /
                                                        1000.0 *
                                                        VideoTimelinePanel
                                                            .pxPerSecond,
                                                  ),
                                                  onTap: _handleAddElementsTap,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              // Video clip filmstrip track + trailing `+`.
                                              SizedBox(
                                                height: VideoTimelinePanel
                                                    ._trackHeight,
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    for (
                                                      var i = 0;
                                                      i < widget.clips.length;
                                                      i++
                                                    ) ...[
                                                      _ClipBlock(
                                                        key: ValueKey(
                                                          'clip-block-${widget.clips[i].id}',
                                                        ),
                                                        clip: widget.clips[i],
                                                        selected:
                                                            widget.clips[i].id ==
                                                            widget.selectedId,
                                                        thumbs:
                                                            widget.thumbnailsByPath[widget
                                                                .clips[i]
                                                                .videoPath] ??
                                                            const [],
                                                        onTap: () =>
                                                            widget.onSelectClip(
                                                              widget.clips[i],
                                                            ),
                                                        onTrimChanged: (s, e) =>
                                                            widget
                                                                .onTrimChanged(
                                                                  widget.clips[i],
                                                                  s,
                                                                  e,
                                                                ),
                                                        onTrimEnd:
                                                            widget.onTrimEnd,
                                                      ),
                                                      if (i + 1 <
                                                              widget
                                                                  .clips
                                                                  .length &&
                                                          _isSequentialClip(
                                                            widget.clips[i],
                                                          ) &&
                                                          _isSequentialClip(
                                                            widget.clips[i + 1],
                                                          ))
                                                        _TransitionJoinButton(
                                                          key: ValueKey(
                                                            'video-transition-${widget.clips[i + 1].id}',
                                                          ),
                                                          incoming:
                                                              widget.clips[i + 1],
                                                          onTap: () =>
                                                              _showAddBetweenSheet(
                                                                widget.clips[i],
                                                                widget.clips[i + 1],
                                                              ),
                                                        ),
                                                    ],
                                                    const SizedBox(width: 8),
                                                    CompositedTransformTarget(
                                                      link: _addClipLink,
                                                      child: Material(
                                                        key: _addClipKey,
                                                        color: Colors.white,
                                                        shape: const CircleBorder(),
                                                        elevation: 2,
                                                        child: InkWell(
                                                          key: const ValueKey(
                                                            'video-timeline-add-clip',
                                                          ),
                                                          customBorder:
                                                              const CircleBorder(),
                                                          onTap: _handleAddClipTap,
                                                          child: const SizedBox(
                                                            width: 38,
                                                            height: 38,
                                                            child: Icon(
                                                              TablerIcons.plus,
                                                              size: 20,
                                                              color: Colors.black,
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              // `Add audio` lane.
                                              _TimelineLaneButton(
                                                key: const ValueKey(
                                                  'video-lane-audio',
                                                ),
                                                icon: TablerIcons.music,
                                                label:
                                                    widget.audioLabel ??
                                                    'Add audio',
                                                bg: laneBg,
                                                border: border,
                                                ink: ink,
                                                width: math.max(
                                                  190,
                                                  totalMs /
                                                      1000.0 *
                                                      VideoTimelinePanel
                                                          .pxPerSecond,
                                                ),
                                                trailing:
                                                    widget.audioLabel != null &&
                                                        widget.onClearAudio !=
                                                            null
                                                    ? GestureDetector(
                                                        onTap:
                                                            widget.onClearAudio,
                                                        child: Icon(
                                                          TablerIcons.x,
                                                          size: 15,
                                                          color: muted,
                                                        ),
                                                      )
                                                    : null,
                                                onTap: widget.onAddAudio,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Fixed vertical playhead line.
                                    Positioned(
                                      left: playheadX,
                                      top: 0,
                                      bottom: 0,
                                      child: IgnorePointer(
                                        child: Container(
                                          width: 2,
                                          color: isDark
                                              ? Colors.white
                                              : const Color(0xFF111827),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddElementsPopover extends StatelessWidget {
  const _AddElementsPopover({
    required this.isDark,
    required this.onElements,
    required this.onText,
  });

  final bool isDark;
  final VoidCallback onElements;
  final VoidCallback onText;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF1F2129) : Colors.white;
    final border = isDark ? const Color(0xFF343742) : const Color(0xFFDDE1E7);
    final ink = isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827);

    Widget row({
      required Key key,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) => InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 20, color: ink),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'InterUI',
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: ink,
              ),
            ),
          ],
        ),
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            key: const ValueKey('video-add-elements-popover'),
            width: 176,
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row(
                  key: const ValueKey('video-popover-elements'),
                  icon: TablerIcons.category2,
                  label: 'Elements',
                  onTap: onElements,
                ),
                row(
                  key: const ValueKey('video-popover-text'),
                  icon: TablerIcons.letterT,
                  label: 'Text',
                  onTap: onText,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: CustomPaint(
              size: const Size(14, 7),
              painter: _PopoverTailPainter(fill: bg, border: border),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddClipPopover extends StatelessWidget {
  const _AddClipPopover({
    required this.isDark,
    required this.tailOnLeft,
    required this.onMedia,
    required this.onCameraRoll,
    required this.onBlank,
  });

  static const double width = 188.0;

  final bool isDark;
  final bool tailOnLeft;
  final VoidCallback onMedia;
  final VoidCallback onCameraRoll;
  final VoidCallback onBlank;

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF1F2129) : Colors.white;
    final border = isDark ? const Color(0xFF343742) : const Color(0xFFDDE1E7);
    final ink = isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111827);

    Widget row({
      required Key key,
      required IconData icon,
      required String label,
      required VoidCallback onTap,
    }) => InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 22, color: ink),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'InterUI',
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: tailOnLeft
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          Container(
            key: const ValueKey('video-add-clip-popover'),
            width: width,
            padding: const EdgeInsets.symmetric(vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.14),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row(
                  key: const ValueKey('video-popover-media'),
                  icon: TablerIcons.photoVideo,
                  label: 'Media',
                  onTap: onMedia,
                ),
                row(
                  key: const ValueKey('video-popover-camera-roll'),
                  icon: TablerIcons.camera,
                  label: 'Camera Roll',
                  onTap: onCameraRoll,
                ),
                row(
                  key: const ValueKey('video-popover-blank'),
                  icon: TablerIcons.texture,
                  label: 'Blank',
                  onTap: onBlank,
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.only(
              left: tailOnLeft ? 18 : 0,
              right: tailOnLeft ? 0 : 18,
            ),
            child: CustomPaint(
              size: const Size(14, 7),
              painter: _PopoverTailPainter(fill: bg, border: border),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransitionJoinButton extends StatelessWidget {
  const _TransitionJoinButton({super.key, required this.incoming, required this.onTap});

  final EditorElement incoming;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final active = incoming.transition != 'none';
    final option = videoTransitionOptions.firstWhere(
      (o) => o.id == incoming.transition,
      orElse: () => videoTransitionOptions.first,
    );
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 30,
        height: VideoTimelinePanel._trackHeight,
        child: Center(
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: active ? accent : const Color(0xFF181922),
              shape: BoxShape.circle,
              border: Border.all(
                color: active
                    ? accent
                    : Colors.white.withValues(alpha: 0.35),
                width: 1.1,
              ),
            ),
            child: Icon(
              active ? option.icon : TablerIcons.plus,
              size: 13,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _AddBetweenSheet extends StatelessWidget {
  const _AddBetweenSheet({required this.onBlank, required this.onTransition});

  final VoidCallback onBlank;
  final VoidCallback onTransition;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Add',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _AddBetweenOption(
                    key: const ValueKey('video-add-between-blank'),
                    icon: TablerIcons.texture,
                    label: 'Blank',
                    onTap: onBlank,
                  ),
                  const SizedBox(width: 56),
                  _AddBetweenOption(
                    key: const ValueKey('video-add-between-transition'),
                    icon: TablerIcons.chevronsRight,
                    label: 'Transition',
                    onTap: onTransition,
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddBetweenOption extends StatelessWidget {
  const _AddBetweenOption({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ink = theme.colorScheme.onSurface;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1C1D22) : Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: isDark
                    ? const Color(0xFF2B2E36)
                    : const Color(0xFFE2E5EA),
              ),
            ),
            child: Icon(icon, size: 28, color: ink),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'InterUI',
              fontSize: 13,
              color: ink,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

class _TransitionSheet extends StatefulWidget {
  const _TransitionSheet({
    required this.selected,
    required this.durationMs,
    required this.onSelect,
  });

  final String selected;
  final int durationMs;
  final void Function(String transition, int durationMs) onSelect;

  @override
  State<_TransitionSheet> createState() => _TransitionSheetState();
}

class _TransitionSheetState extends State<_TransitionSheet> {
  late String _selected = widget.selected;
  late double _durationSec = (widget.durationMs / 1000).clamp(0.1, 5.0);
  String? _settingsFor;

  void _tapOption(VideoTransitionOption option) {
    if (option.id == 'none') {
      widget.onSelect('none', (_durationSec * 1000).round());
      Navigator.of(context).pop();
      return;
    }
    if (_selected == option.id) {
      _openSettings(option);
      return;
    }
    setState(() => _selected = option.id);
    widget.onSelect(option.id, (_durationSec * 1000).round());
  }

  void _openSettings(VideoTransitionOption option) {
    setState(() {
      _selected = option.id;
      _settingsFor = option.id;
    });
    widget.onSelect(option.id, (_durationSec * 1000).round());
  }

  void _onDurationChanged(double value) {
    final clamped = value.clamp(0.1, 5.0);
    setState(() => _durationSec = clamped);
    widget.onSelect(_settingsFor ?? _selected, (clamped * 1000).round());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final option = _settingsFor == null
        ? null
        : videoTransitionOptions.firstWhere(
            (o) => o.id == _settingsFor,
            orElse: () => videoTransitionOptions.first,
          );
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 20),
          child: option == null
              ? _buildOptions(context, theme, ink)
              : _buildSettings(context, theme, ink, option),
        ),
      ),
    );
  }

  Widget _buildOptions(BuildContext context, ThemeData theme, Color ink) {
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                'Transitions',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close',
                  icon: Icon(TablerIcons.x, size: 26, color: ink),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 160,
          child: ListView.separated(
            key: const ValueKey('video-transition-list'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: videoTransitionOptions.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final option = videoTransitionOptions[index];
              return _TransitionCard(
                option: option,
                selected: option.id == _selected,
                isDark: isDark,
                onTap: () => _tapOption(option),
                onSettings: () => _openSettings(option),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildSettings(
    BuildContext context,
    ThemeData theme,
    Color ink,
    VideoTransitionOption option,
  ) {
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Text(
                option.label,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: 'Back',
                  icon: Icon(TablerIcons.arrowLeft, size: 24, color: ink),
                  onPressed: () => setState(() => _settingsFor = null),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close',
                  icon: Icon(TablerIcons.x, size: 26, color: ink),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 16, 0),
          child: Row(
            children: [
              Expanded(
                child: SajiloSlider(
                  value: _durationSec,
                  min: 0.1,
                  max: 5.0,
                  divisions: 49,
                  onChanged: _onDurationChanged,
                ),
              ),
              const SizedBox(width: 14),
              Container(
                width: 62,
                height: 62,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1C1D22) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF34363F)
                        : const Color(0xFFE2E5EA),
                  ),
                ),
                child: Text(
                  _durationSec.toStringAsFixed(1),
                  style: TextStyle(
                    fontFamily: 'InterUI',
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                    color: ink,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _TransitionCard extends StatelessWidget {
  const _TransitionCard({
    required this.option,
    required this.selected,
    required this.isDark,
    required this.onTap,
    required this.onSettings,
  });

  final VideoTransitionOption option;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final muted = theme.colorScheme.onSurfaceVariant;
    final accent = theme.colorScheme.primary;
    return GestureDetector(
      key: ValueKey('video-transition-option-${option.id}'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 118,
            height: 118,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: 0.16)
                  : (isDark ? const Color(0xFF17181D) : Colors.white),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? accent
                    : (isDark
                          ? const Color(0xFF34363F)
                          : const Color(0xFFE2E5EA)),
                width: selected ? 2.5 : 1.5,
              ),
            ),
            child: Stack(
              fit: StackFit.expand,
              alignment: Alignment.center,
              children: [
                Center(
                  child: Container(
                    width: 76,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: isDark ? 0.20 : 0.10),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      option.icon,
                      size: 24,
                      color: selected
                          ? accent
                          : accent.withValues(alpha: 0.78),
                    ),
                  ),
                ),
                if (option.id != 'none')
                  Positioned(
                    top: 6,
                    right: 6,
                    child: GestureDetector(
                      key: ValueKey(
                        'video-transition-settings-${option.id}',
                      ),
                      behavior: HitTestBehavior.opaque,
                      onTap: onSettings,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected
                              ? accent
                              : (isDark
                                    ? const Color(0xFF262833)
                                    : const Color(0xFFF1F2F6)),
                        ),
                        child: Icon(
                          TablerIcons.adjustments,
                          size: 14,
                          color: selected ? Colors.white : accent,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            option.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'InterUI',
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? ink : muted,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }
}

class _PopoverTailPainter extends CustomPainter {
  const _PopoverTailPainter({required this.fill, required this.border});

  final Color fill;
  final Color border;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = fill);
    final edge = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0);
    canvas.drawPath(
      edge,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant _PopoverTailPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.border != border;
}

class _TimelineLaneButton extends StatelessWidget {
  const _TimelineLaneButton({
    super.key,
    required this.icon,
    required this.label,
    required this.bg,
    required this.border,
    required this.ink,
    required this.width,
    required this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final Color bg;
  final Color border;
  final Color ink;
  final double width;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: width,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 15, color: ink.withValues(alpha: 0.85)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'InterUI',
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: ink,
                ),
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

class _ClipBlock extends StatefulWidget {
  const _ClipBlock({
    super.key,
    required this.clip,
    required this.selected,
    required this.thumbs,
    required this.onTap,
    required this.onTrimChanged,
    required this.onTrimEnd,
  });

  final EditorElement clip;
  final bool selected;
  final List<String> thumbs;
  final VoidCallback onTap;
  final void Function(int startMs, int endMs) onTrimChanged;
  final VoidCallback onTrimEnd;

  @override
  State<_ClipBlock> createState() => _ClipBlockState();
}

class _ClipBlockState extends State<_ClipBlock> {
  // Track drag origin + accumulated px so trimming stays 1:1 with zero drift.
  int _trimOriginStartMs = 0;
  int _trimOriginEndMs = 0;
  double _trimAccumDx = 0;

  void _startTrim(int startMs, int endMs) {
    _trimOriginStartMs = startMs;
    _trimOriginEndMs = endMs;
    _trimAccumDx = 0;
  }

  void _updateLeftTrim(double dx, double speed) {
    _trimAccumDx += dx;
    final deltaMs =
        (_trimAccumDx / VideoTimelinePanel.pxPerSecond * 1000 * speed).round();
    final maxStart = math.max(
      0,
      _trimOriginEndMs - VideoTimelineMath.minClipDurationMs,
    );
    final nextStart = (_trimOriginStartMs + deltaMs).clamp(0, maxStart);
    widget.onTrimChanged(nextStart, _trimOriginEndMs);
  }

  void _updateRightTrim(double dx, double speed, int totalMs) {
    _trimAccumDx += dx;
    final deltaMs =
        (_trimAccumDx / VideoTimelinePanel.pxPerSecond * 1000 * speed).round();
    final minEnd = _trimOriginStartMs + VideoTimelineMath.minClipDurationMs;
    final safeTotal = math.max(minEnd, totalMs);
    final nextEnd = (_trimOriginEndMs + deltaMs).clamp(minEnd, safeTotal);
    widget.onTrimChanged(_trimOriginStartMs, nextEnd);
  }

  Widget _buildFilmstrip(double width) {
    final clip = widget.clip;
    if (clip.type == ElementType.image) {
      final path = clip.imagePath;
      if (path != null && path.isNotEmpty) {
        return ElementImage(path: path, fit: BoxFit.cover, cacheWidth: 240);
      }
      return const ColoredBox(color: Color(0xFF27272A));
    }
    final thumbs = widget.thumbs;
    if (thumbs.isNotEmpty) {
      const tileW = 48.0;
      final tileCount = math.max(1, (width / tileW).ceil());
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < tileCount; i++)
            Expanded(
              child: ElementImage(
                path: thumbs[((i * thumbs.length) ~/ tileCount).clamp(
                  0,
                  thumbs.length - 1,
                )],
                fit: BoxFit.cover,
                cacheWidth: 160,
              ),
            ),
        ],
      );
    }
    final thumb = widget.clip.videoThumbPath;
    if (thumb != null && thumb.isNotEmpty) {
      return ElementImage(path: thumb, fit: BoxFit.cover, cacheWidth: 240);
    }
    return const ColoredBox(color: Color(0xFF27272A));
  }

  @override
  Widget build(BuildContext context) {
    final clip = widget.clip;
    final total = math.max(500, clip.videoDurationMs);
    final startMs = clip.videoTrimStartMs.clamp(0, total - 200);
    final endMs = clip.effectiveVideoTrimEndMs.clamp(startMs + 200, total);
    final speed = math.max(0.25, clip.videoSpeed);
    final width = VideoTimelinePanel.clipBlockWidth(clip);
    const handleW = 14.0;
    final durMs = clip.timelineClipDurationMs > 0
        ? clip.timelineClipDurationMs
        : total;
    final durLabel = VideoTimelinePanel.formatSecondsShort(durMs);
    final speedLabel = (speed - 1.0).abs() > 0.05
        ? ' · ${speed == speed.roundToDouble() ? speed.toInt() : speed}×'
        : '';

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        key: ValueKey('video-clip-${clip.id}'),
        width: width,
        height: VideoTimelinePanel._trackHeight,
        margin: const EdgeInsets.only(right: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: widget.selected
                ? VideoTimelinePanel._accent
                : Colors.white.withValues(alpha: 0.25),
            width: widget.selected ? 2.5 : 1,
          ),
          gradient: const LinearGradient(
            colors: [Color(0xFF312E81), Color(0xFF4C1D95)],
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildFilmstrip(width),
              // Duration badge (+ speed when != 1×).
              Positioned(
                left: widget.selected ? handleW + 4 : 6,
                bottom: 5,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 1.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.62),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (clip.videoMuted) ...[
                        const Icon(
                          TablerIcons.volumeOff,
                          size: 10,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        '$durLabel$speedLabel',
                        style: const TextStyle(
                          fontFamily: 'InterUI',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.selected && clip.type == ElementType.video) ...[
                // Left trim handle.
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: handleW,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) => _startTrim(startMs, endMs),
                    onHorizontalDragUpdate: (d) =>
                        _updateLeftTrim(d.delta.dx, speed),
                    onHorizontalDragEnd: (_) => widget.onTrimEnd(),
                    child: Container(
                      color: VideoTimelinePanel._accent,
                      alignment: Alignment.center,
                      child: Container(
                        width: 2.5,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
                // Right trim handle.
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  width: handleW,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragStart: (_) => _startTrim(startMs, endMs),
                    onHorizontalDragUpdate: (d) =>
                        _updateRightTrim(d.delta.dx, speed, total),
                    onHorizontalDragEnd: (_) => widget.onTrimEnd(),
                    child: Container(
                      color: VideoTimelinePanel._accent,
                      alignment: Alignment.center,
                      child: Container(
                        width: 2.5,
                        height: 18,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
