import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueListenable, kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';
import 'package:video_player/video_player.dart';

import '../models/editor_element.dart';
import 'element_image.dart';

/// Metadata returned by the native Android `MediaMetadataRetriever` bridge.
class VideoProbeResult {
  const VideoProbeResult({
    this.durationMs = 0,
    this.width = 0,
    this.height = 0,
    this.thumbnails = const [],
  });

  final int durationMs;
  final int width;
  final int height;
  final List<String> thumbnails;
}

/// Status of the background MP4 export job.
class VideoExportStatus {
  const VideoExportStatus({
    required this.state,
    required this.progress,
    this.outputPath,
    this.error,
    this.savedToGallery = false,
  });

  final String state;
  final double progress;
  final String? outputPath;
  final String? error;
  final bool savedToGallery;

  bool get isRunning => state == 'running';
  bool get isDone => state == 'done';
  bool get isFailed => state == 'failed';
  bool get isCanceled => state == 'canceled';
}

/// Thin wrapper over Android's `MediaMetadataRetriever` channel so filmstrip
/// thumbnails and durations work offline with zero extra third-party packages.
class VideoMetadataService {
  static const _channel = MethodChannel('com.sajilodesign.app/video');
  static final Map<String, VideoProbeResult> _cache = {};
  static final Map<String, Future<VideoProbeResult>> _inFlight = {};

  static Future<VideoProbeResult> probe(String path, {int count = 6}) {
    if (path.isEmpty) return Future.value(const VideoProbeResult());
    final cached = _cache[path];
    if (cached != null) return Future.value(cached);
    final pending = _inFlight[path];
    if (pending != null) return pending;
    if (kIsWeb || !Platform.isAndroid) {
      return Future.value(const VideoProbeResult());
    }
    final future = _probeAndroid(path, count);
    _inFlight[path] = future;
    return future;
  }

  static Future<VideoProbeResult> _probeAndroid(String path, int count) async {
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>(
        'probeAndThumbnails',
        {'path': path, 'count': count},
      );
      if (raw == null) return const VideoProbeResult();
      final result = VideoProbeResult(
        durationMs: (raw['durationMs'] as num?)?.toInt() ?? 0,
        width: (raw['width'] as num?)?.toInt() ?? 0,
        height: (raw['height'] as num?)?.toInt() ?? 0,
        thumbnails: raw['thumbnails'] is List
            ? [
                for (final p in raw['thumbnails'] as List)
                  if (p is String && p.isNotEmpty) p,
              ]
            : const [],
      );
      _cache[path] = result;
      return result;
    } on MissingPluginException {
      return const VideoProbeResult();
    } on PlatformException {
      return const VideoProbeResult();
    } finally {
      _inFlight.remove(path);
    }
  }

  static List<Map<String, dynamic>> _clipPayload(List<EditorElement> clips) {
    final payload = <Map<String, dynamic>>[];
    for (final c in clips) {
      if (c.type == ElementType.image) {
        final path = c.imagePath;
        if (path == null || path.isEmpty || c.imageDurationMs <= 0) continue;
        payload.add({
          'path': path,
          'image': true,
          'trimStartMs': 0,
          'trimEndMs': c.imageDurationMs,
          'muted': true,
          'speed': 1.0,
        });
      } else if (c.videoPath != null && c.videoPath!.isNotEmpty) {
        payload.add({
          'path': c.videoPath,
          'trimStartMs': c.videoTrimStartMs,
          'trimEndMs': c.effectiveVideoTrimEndMs,
          'muted': c.videoMuted,
          'speed': c.videoSpeed,
        });
      }
    }
    return payload;
  }

  /// Starts a background MP4 export via the foreground ExportService.
  static Future<void> startExportMp4({
    required List<EditorElement> clips,
    required int outputWidth,
    required int outputHeight,
    String? overlayPngPath,
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      throw UnsupportedError(
        'MP4 export is currently supported on Android only.',
      );
    }
    final payload = _clipPayload(clips);
    if (payload.isEmpty) {
      throw StateError('No video clips found to export.');
    }
    await _channel.invokeMethod('startExportMp4', {
      'clips': payload,
      'outputWidth': outputWidth,
      'outputHeight': outputHeight,
      'overlayPngPath': overlayPngPath,
    });
  }

  static Future<VideoExportStatus> exportStatus() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const VideoExportStatus(state: 'idle', progress: 0);
    }
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'getExportStatus',
    );
    return VideoExportStatus(
      state: raw?['state'] as String? ?? 'idle',
      progress: ((raw?['progress'] as num?)?.toDouble() ?? 0).clamp(0.0, 1.0),
      outputPath: raw?['outputPath'] as String?,
      error: raw?['error'] as String?,
      savedToGallery: raw?['savedToGallery'] as bool? ?? false,
    );
  }

  static Future<void> cancelExport() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _channel.invokeMethod('cancelExport');
  }
}

/// Renders an [ElementType.video] layer on the canvas.
///
/// Uses optional [playingListenable] / [playheadListenable] so playback and
/// scrubbing never rebuild the surrounding editor tree. Coalesces platform
/// `seekTo` calls (latest-wins) so fast scrubbing stays smooth on Android and
/// web decoders, and lets the native player run uninterrupted during playback.
class VideoElementView extends StatefulWidget {
  const VideoElementView({
    super.key,
    required this.element,
    this.playingListenable,
    this.playheadListenable,
    this.onMetadataReady,
    this.isActive,
    this.playing = false,
    this.playheadMs = 0,
    this.exporting = false,
  });

  final EditorElement element;
  final ValueListenable<bool>? playingListenable;
  final ValueListenable<int>? playheadListenable;
  final void Function(int durationMs, int width, int height)? onMetadataReady;

  /// Optional predicate returning whether this clip should be visible at a
  /// given global timeline playhead (used to cut cleanly between sequential
  /// clips while keeping decoders warm).
  final bool Function(int playheadMs)? isActive;

  final bool playing;
  final int playheadMs;
  final bool exporting;

  @override
  State<VideoElementView> createState() => _VideoElementViewState();
}

class _VideoElementViewState extends State<VideoElementView> {
  static const int _playbackDriftThresholdMs = 450;
  static const int _scrubSeekThresholdMs = 50;

  VideoPlayerController? _controller;
  String? _loadedPath;
  bool _loading = false;
  bool _ready = false;
  bool _failed = false;
  String? _errorHint;

  // Latest-wins seek queue so overlapping decoder seeks never pile up.
  bool _seeking = false;
  int? _pendingSeekMs;
  int _lastSyncedPlayheadMs = -1;
  bool _lastSyncedPlaying = false;

  bool get _playing => widget.playingListenable?.value ?? widget.playing;
  int get _playheadMs => widget.playheadListenable?.value ?? widget.playheadMs;
  bool get _activeHere => widget.isActive?.call(_playheadMs) ?? true;

  @override
  void initState() {
    super.initState();
    _attachListeners(widget);
    if (!widget.exporting) {
      unawaited(_initController());
    }
  }

  void _attachListeners(VideoElementView w) {
    w.playingListenable?.addListener(_onPlaybackTick);
    w.playheadListenable?.addListener(_onPlaybackTick);
  }

  void _detachListeners(VideoElementView w) {
    w.playingListenable?.removeListener(_onPlaybackTick);
    w.playheadListenable?.removeListener(_onPlaybackTick);
  }

  @override
  void didUpdateWidget(covariant VideoElementView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playingListenable != widget.playingListenable ||
        oldWidget.playheadListenable != widget.playheadListenable) {
      _detachListeners(oldWidget);
      _attachListeners(widget);
    }
    if (widget.element.videoPath != _loadedPath && !widget.exporting) {
      unawaited(_initController());
      return;
    }
    if (_ready) {
      unawaited(_syncPlayback(oldWidget: oldWidget));
    }
  }

  void _onPlaybackTick() {
    if (!mounted || !_ready || widget.exporting) return;
    unawaited(_syncPlayback());
  }

  Future<void> _initController() async {
    final path = widget.element.videoPath;
    _loadedPath = path;
    _seeking = false;
    _pendingSeekMs = null;
    final old = _controller;
    _controller = null;
    if (old != null) {
      unawaited(old.dispose());
    }
    if (path == null || path.isEmpty) {
      if (mounted) {
        setState(() {
          _loading = false;
          _ready = false;
          _failed = false;
          _errorHint = null;
        });
      }
      return;
    }
    if (mounted) {
      setState(() {
        _loading = true;
        _ready = false;
        _failed = false;
        _errorHint = null;
      });
    }
    VideoPlayerController? next;
    try {
      next = kIsWeb
          ? VideoPlayerController.networkUrl(Uri.parse(path))
          : VideoPlayerController.file(File(path));
      await next.initialize().timeout(const Duration(seconds: 10));
      if (!mounted || _loadedPath != path) {
        await next.dispose();
        return;
      }
      _controller = next;
      _lastSyncedPlayheadMs = -1;
      _lastSyncedPlaying = false;
      final durMs = next.value.duration.inMilliseconds;
      final size = next.value.size;
      if (durMs > 0) {
        widget.onMetadataReady?.call(
          durMs,
          size.width.round(),
          size.height.round(),
        );
      }
      setState(() {
        _loading = false;
        _ready = true;
        _failed = false;
        _errorHint = null;
      });
      await _syncPlayback(forceSeek: true);
    } catch (e) {
      debugPrint('VideoElementView failed to load "$path": $e');
      await next?.dispose();
      if (!mounted || _loadedPath != path) return;
      final isBlob = path.startsWith('blob:');
      setState(() {
        _loading = false;
        _ready = false;
        _failed = true;
        _errorHint = isBlob && kIsWeb
            ? 'Re-pick video (session expired)'
            : (e is TimeoutException
                  ? 'Timed out loading video'
                  : 'Unsupported or missing video');
      });
    }
  }

  int _sourceMsFor(int globalMs) {
    final el = widget.element;
    final localMs = (globalMs - el.timelineStartMs).clamp(0, 1 << 30);
    final spd = el.videoSpeed.clamp(0.25, 4.0);
    final raw = el.videoTrimStartMs + (localMs * spd).round();
    final maxMs = _controller?.value.duration.inMilliseconds ?? 0;
    final endCap = el.effectiveVideoTrimEndMs > 0
        ? (maxMs > 0
              ? el.effectiveVideoTrimEndMs.clamp(0, maxMs)
              : el.effectiveVideoTrimEndMs)
        : maxMs;
    return endCap > 0 ? raw.clamp(0, endCap) : raw;
  }

  Future<void> _syncPlayback({
    VideoElementView? oldWidget,
    bool forceSeek = false,
  }) async {
    final c = _controller;
    if (c == null || !_ready || widget.exporting) return;
    final el = widget.element;
    final playing = _playing;
    final playheadMs = _playheadMs;
    final vol = el.videoMuted ? 0.0 : el.videoVolume.clamp(0.0, 1.0);
    if (oldWidget == null ||
        oldWidget.element.videoMuted != el.videoMuted ||
        oldWidget.element.videoVolume != el.videoVolume) {
      await c.setVolume(vol);
    }
    final spd = el.videoSpeed.clamp(0.25, 4.0);
    if (oldWidget == null || oldWidget.element.videoSpeed != el.videoSpeed) {
      await c.setPlaybackSpeed(spd);
    }

    final localMs = playheadMs - el.timelineStartMs;
    final durationMs = el.trimmedVideoDurationMs;
    final active =
        widget.isActive?.call(playheadMs) ??
        (localMs >= 0 && (durationMs <= 0 || localMs < durationMs));
    final shouldPlay =
        playing && active && (durationMs <= 0 || localMs < durationMs);
    final targetSourceMs = _sourceMsFor(playheadMs);

    final playStateChanged = shouldPlay != _lastSyncedPlaying;
    final trimChanged =
        oldWidget != null &&
        (oldWidget.element.videoTrimStartMs != el.videoTrimStartMs ||
            oldWidget.element.videoTrimEndMs != el.videoTrimEndMs ||
            oldWidget.element.timelineStartMs != el.timelineStartMs);

    if (forceSeek || trimChanged || (playStateChanged && shouldPlay)) {
      _enqueueSeek(targetSourceMs);
    } else if (shouldPlay) {
      // Only correct real decoder drift during playback to avoid stutter.
      final playerPosMs = c.value.position.inMilliseconds;
      if ((playerPosMs - targetSourceMs).abs() > _playbackDriftThresholdMs) {
        _enqueueSeek(targetSourceMs);
      }
    } else if ((playheadMs - _lastSyncedPlayheadMs).abs() >=
        _scrubSeekThresholdMs) {
      _enqueueSeek(targetSourceMs);
    }

    _lastSyncedPlayheadMs = playheadMs;
    _lastSyncedPlaying = shouldPlay;

    if (shouldPlay) {
      if (!c.value.isPlaying) await c.play();
    } else {
      if (c.value.isPlaying) await c.pause();
    }
  }

  void _enqueueSeek(int sourceMs) {
    _pendingSeekMs = sourceMs;
    if (_seeking) return;
    _seeking = true;
    unawaited(_drainSeeks());
  }

  Future<void> _drainSeeks() async {
    try {
      while (_pendingSeekMs != null && mounted) {
        final c = _controller;
        if (c == null) break;
        final next = _pendingSeekMs!;
        _pendingSeekMs = null;
        await c.seekTo(Duration(milliseconds: next));
      }
    } catch (_) {
      // Ignore transient seek cancellation on rapid scrubs / dispose.
    } finally {
      _seeking = false;
    }
  }

  @override
  void dispose() {
    _detachListeners(widget);
    _controller?.dispose();
    super.dispose();
  }

  Widget _buildFrame() {
    final el = widget.element;
    final c = _controller;
    if (_ready && c != null && !widget.exporting) {
      return ClipRect(
        child: FittedBox(
          fit: el.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
          child: SizedBox(
            width: c.value.size.width > 0 ? c.value.size.width : el.width,
            height: c.value.size.height > 0 ? c.value.size.height : el.height,
            child: VideoPlayer(c),
          ),
        ),
      );
    }
    final thumb = el.videoThumbPath;
    if (thumb != null && thumb.isNotEmpty) {
      return ElementImage(
        path: thumb,
        fit: el.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
        fallbackColor: const Color(0xFF18181B),
      );
    }
    return _VideoPlaceholder(
      loading: _loading,
      failed: _failed,
      errorHint: _errorHint,
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = _buildFrame();
    final playhead = widget.playheadListenable;
    if (widget.isActive == null || playhead == null || widget.exporting) {
      return widget.exporting ? child : Visibility(
        visible: _activeHere,
        maintainState: true,
        child: child,
      );
    }
    return ValueListenableBuilder<int>(
      valueListenable: playhead,
      child: child,
      builder: (context, ms, frame) => Visibility(
        visible: widget.isActive!(ms),
        maintainState: true,
        child: frame!,
      ),
    );
  }
}

class _VideoPlaceholder extends StatelessWidget {
  const _VideoPlaceholder({
    this.loading = false,
    this.failed = false,
    this.errorHint,
  });

  final bool loading;
  final bool failed;
  final String? errorHint;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF18181B),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: loading
                  ? const Padding(
                      padding: EdgeInsets.all(11),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : Icon(
                      failed
                          ? TablerIcons.videoOff
                          : TablerIcons.playerPlayFilled,
                      color: Colors.white,
                      size: 22,
                    ),
            ),
            if (failed && errorHint != null) ...[
              const SizedBox(height: 8),
              Text(
                errorHint!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
