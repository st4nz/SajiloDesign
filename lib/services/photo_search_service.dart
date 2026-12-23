import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// A CC / public-domain photo result from Wikimedia Commons or Openverse.
class RemotePhoto {
  const RemotePhoto({
    required this.id,
    required this.title,
    required this.thumbnailUrl,
    required this.imageUrl,
    required this.source,
    this.width,
    this.height,
  });

  final String id;
  final String title;
  final String thumbnailUrl;
  final String imageUrl;
  final String source;
  final int? width;
  final int? height;
}

/// Keyless stock photo search backed by Wikimedia Commons with Openverse
/// fallback. Selected photos are saved locally into `uploads/` on device so
/// drafts stay offline-readable.
class PhotoSearchService {
  PhotoSearchService({http.Client? client}) : _client = client ?? http.Client();

  static const _userAgent =
      'SajiloDesign/0.2 (+https://github.com/st4nz/SajiloDesign)';
  static const _timeout = Duration(seconds: 12);

  final http.Client _client;

  /// Releases the underlying HTTP client. Call when the caller owns the
  /// service (i.e. did not inject its own client).
  void close() => _client.close();

  Future<List<RemotePhoto>> search(String query, {int limit = 20}) async {
    final q = query.trim();
    if (q.isEmpty) return const <RemotePhoto>[];

    final commons = await _searchWikimedia(q, limit: limit);
    if (commons.isNotEmpty) return commons;

    return _searchOpenverse(q, limit: limit);
  }

  Future<List<RemotePhoto>> _searchWikimedia(
    String query, {
    required int limit,
  }) async {
    final uri = Uri.https('commons.wikimedia.org', '/w/api.php', {
      'action': 'query',
      'generator': 'search',
      'gsrnamespace': '6',
      'gsrsearch': '$query filetype:bitmap',
      'gsrlimit': '$limit',
      'prop': 'imageinfo',
      'iiprop': 'url|size|mime',
      'iiurlwidth': '640',
      'format': 'json',
      'origin': '*',
    });

    try {
      final res = await _client
          .get(uri, headers: const {'User-Agent': _userAgent})
          .timeout(_timeout);
      if (res.statusCode != 200) return const <RemotePhoto>[];
      return parseWikimediaResponse(res.body);
    } catch (_) {
      return const <RemotePhoto>[];
    }
  }

  Future<List<RemotePhoto>> _searchOpenverse(
    String query, {
    required int limit,
  }) async {
    final uri = Uri.https('api.openverse.org', '/v1/images/', {
      'q': query,
      'page_size': '$limit',
      'format': 'json',
    });

    try {
      final res = await _client
          .get(uri, headers: const {'User-Agent': _userAgent})
          .timeout(_timeout);
      if (res.statusCode != 200) return const <RemotePhoto>[];
      return parseOpenverseResponse(res.body);
    } catch (_) {
      return const <RemotePhoto>[];
    }
  }

  /// Parses Wikimedia Commons JSON search results into [RemotePhoto] entries.
  static List<RemotePhoto> parseWikimediaResponse(String body) {
    final json = jsonDecode(body);
    if (json is! Map<String, dynamic>) return const <RemotePhoto>[];
    final query = json['query'];
    if (query is! Map<String, dynamic>) return const <RemotePhoto>[];
    final pages = query['pages'];
    if (pages is! Map<String, dynamic>) return const <RemotePhoto>[];

    final results = <RemotePhoto>[];
    for (final entry in pages.entries) {
      final page = entry.value;
      if (page is! Map<String, dynamic>) continue;
      final infos = page['imageinfo'];
      if (infos is! List || infos.isEmpty) continue;
      final info = infos.first;
      if (info is! Map<String, dynamic>) continue;
      final mime = (info['mime'] as String? ?? '').toLowerCase();
      if (!mime.startsWith('image/') ||
          mime.contains('svg') ||
          mime.contains('tiff')) {
        continue;
      }
      final thumb = info['thumburl'] as String? ?? info['url'] as String? ?? '';
      final full = info['url'] as String? ?? thumb;
      if (thumb.isEmpty || full.isEmpty) continue;
      final rawTitle = (page['title'] as String? ?? 'Photo')
          .replaceFirst(RegExp(r'^File:'), '')
          .replaceAll(RegExp(r'\.[a-zA-Z0-9]+$'), '')
          .replaceAll('_', ' ')
          .trim();
      results.add(
        RemotePhoto(
          id: 'wiki_${page['pageid'] ?? entry.key}',
          title: rawTitle.isEmpty ? 'Photo' : rawTitle,
          thumbnailUrl: thumb,
          imageUrl: full,
          source: 'Wikimedia Commons',
          width: (info['width'] as num?)?.toInt(),
          height: (info['height'] as num?)?.toInt(),
        ),
      );
    }
    return results;
  }

  /// Parses Openverse image search results into [RemotePhoto] entries.
  static List<RemotePhoto> parseOpenverseResponse(String body) {
    final json = jsonDecode(body);
    if (json is! Map<String, dynamic>) return const <RemotePhoto>[];
    final rawList = json['results'];
    if (rawList is! List) return const <RemotePhoto>[];

    final results = <RemotePhoto>[];
    for (final item in rawList) {
      if (item is! Map<String, dynamic>) continue;
      final full = (item['url'] as String? ?? '').trim();
      final thumb = (item['thumbnail'] as String? ?? full).trim();
      if (full.isEmpty) continue;
      final title = (item['title'] as String? ?? 'Photo').trim();
      results.add(
        RemotePhoto(
          id: 'ov_${item['id'] ?? results.length}',
          title: title.isEmpty ? 'Photo' : title,
          thumbnailUrl: thumb.isEmpty ? full : thumb,
          imageUrl: full,
          source: 'Openverse',
          width: (item['width'] as num?)?.toInt(),
          height: (item['height'] as num?)?.toInt(),
        ),
      );
    }
    return results;
  }

  /// Downloads [photo] into the local `uploads/` folder so drafts keep working
  /// offline. On web (no filesystem), returns the thumbnail/full URL directly.
  Future<String> downloadToUploads(RemotePhoto photo) async {
    // Prefer the full-size original so saved photos stay sharp; the thumbnail
    // is only a fallback for sources that omit a full URL.
    final downloadUrl = photo.imageUrl.isNotEmpty
        ? photo.imageUrl
        : photo.thumbnailUrl;
    if (kIsWeb) return downloadUrl;

    final res = await _client
        .get(Uri.parse(downloadUrl), headers: const {'User-Agent': _userAgent})
        .timeout(_timeout);
    if (res.statusCode != 200 || res.bodyBytes.isEmpty) {
      throw HttpException('Failed to download image (${res.statusCode}).');
    }

    final docs = await getApplicationDocumentsDirectory();
    final folder = Directory('${docs.path}/uploads');
    await folder.create(recursive: true);
    final ext = _extensionFromUrl(downloadUrl, res.headers['content-type']);
    final file = File(
      '${folder.path}/stock_${DateTime.now().microsecondsSinceEpoch}.$ext',
    );
    await file.writeAsBytes(res.bodyBytes, flush: true);
    return file.path;
  }

  static String _extensionFromUrl(String url, String? contentType) {
    final ct = (contentType ?? '').toLowerCase();
    if (ct.contains('png')) return 'png';
    if (ct.contains('webp')) return 'webp';
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    if (path.endsWith('.png')) return 'png';
    if (path.endsWith('.webp')) return 'webp';
    return 'jpg';
  }
}
