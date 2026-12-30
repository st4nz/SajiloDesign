import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

/// An image or video shared into the app from Android's system share sheet.
class SharedMedia {
  const SharedMedia({
    required this.path,
    required this.isVideo,
    required this.title,
    this.width = 0,
    this.height = 0,
  });

  final String path;
  final bool isVideo;
  final String title;
  final int width;
  final int height;
}

/// Receives `ACTION_SEND` images/videos shared from the gallery or other apps.
class SharedMediaService {
  SharedMediaService._();

  static const _channel = MethodChannel('com.sajilodesign.app/shared_media');
  static const _videoExts = {'mp4', 'mov', 'm4v', 'webm', 'mkv'};

  static bool get _supported => !kIsWeb && Platform.isAndroid;

  /// Registers the handler for media shared while the app is running.
  static void listen(Future<void> Function(List<SharedMedia>) onShared) {
    if (!_supported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'onSharedMedia') return;
      final items = _parse(call.arguments);
      if (items.isNotEmpty) unawaited(onShared(items));
    });
  }

  /// Returns media that launched the app (cold start), or an empty list.
  static Future<List<SharedMedia>> takeInitial() async {
    if (!_supported) return const [];
    final raw = await _channel.invokeMethod<dynamic>('getSharedMedia');
    return _parse(raw);
  }

  static List<SharedMedia> _parse(dynamic raw) {
    if (raw is! List) return const [];
    final items = <SharedMedia>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      final path = entry['path'];
      if (path is! String || path.isEmpty) continue;
      final mime = (entry['mimeType'] as String? ?? '').toLowerCase();
      final name = path.split(Platform.pathSeparator).last;
      final dot = name.lastIndexOf('.');
      final ext = dot >= 0 ? name.substring(dot + 1).toLowerCase() : '';
      final isVideo = mime.startsWith('video/') || _videoExts.contains(ext);
      final stem = (dot >= 0 ? name.substring(0, dot) : name).trim();
      items.add(
        SharedMedia(
          path: path,
          isVideo: isVideo,
          title: stem.isEmpty ? (isVideo ? 'Video' : 'Photo design') : stem,
          width: (entry['width'] as num?)?.toInt() ?? 0,
          height: (entry['height'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return items;
  }
}
