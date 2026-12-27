import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// A CC / public-domain photo result from Wikipedia, Openverse, or Wikimedia
/// Commons.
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

/// Keyless photo search combining Wikipedia page portraits (best for people
/// and public figures like prime ministers) with Openverse, falling back to
/// Wikimedia Commons. Selected photos are saved locally into `uploads/` so
/// drafts stay offline-readable.
class PhotoSearchService {
  PhotoSearchService({http.Client? client}) : _client = client ?? http.Client();

  static const _userAgent =
      'SajiloDesign/0.7 (+https://github.com/st4nz/SajiloDesign)';
  static const _timeout = Duration(seconds: 12);
  static const _openverseCooldown = Duration(seconds: 60);
  static final _devanagariRe = RegExp(r'[\u0900-\u097F]');

  // Browsers forbid setting User-Agent and may trigger CORS errors if sent.
  static Map<String, String>? get _requestHeaders =>
      kIsWeb ? null : const {'User-Agent': _userAgent};

  final http.Client _client;
  DateTime? _openverseCooldownUntil;

  /// Releases the underlying HTTP client. Call when the caller owns the
  /// service (i.e. did not inject its own client).
  void close() => _client.close();

  /// Picks Nepali Wikipedia for Devanagari queries, English otherwise.
  static String wikipediaHostFor(String query) =>
      _devanagariRe.hasMatch(query) ? 'ne.wikipedia.org' : 'en.wikipedia.org';

  Future<List<RemotePhoto>> search(String query, {int limit = 20}) async {
    final q = query.trim();
    if (q.isEmpty) return const <RemotePhoto>[];

    // Query Wikipedia portraits (top exact matches for public figures) and
    // Openverse in parallel; Commons serves as a fallback since its search
    // endpoint frequently returns cirrussearch-too-busy-error.
    final results = await Future.wait<List<RemotePhoto>>([
      _searchWikipedia(q, limit: limit, host: wikipediaHostFor(q)),
      _searchOpenverse(q, limit: limit),
    ]);
    final merged = _mergeUnique(results[0], results[1], limit: limit);
    if (merged.isNotEmpty) return merged;

    return _searchWikimedia(q, limit: limit);
  }

  static List<RemotePhoto> _mergeUnique(
    List<RemotePhoto> primary,
    List<RemotePhoto> secondary, {
    required int limit,
  }) {
    final seen = <String>{};
    final out = <RemotePhoto>[];
    for (final list in [primary, secondary]) {
      for (final p in list) {
        final key = _canonicalUrl(p.imageUrl);
        if (!seen.add(key)) continue;
        out.add(p);
        if (out.length >= limit) return out;
      }
    }
    return out;
  }

  static String _canonicalUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url.toLowerCase();
    return uri.replace(query: '', fragment: '').toString().toLowerCase();
  }

  static bool _isSupportedRasterUrl(String url) {
    final path = (Uri.tryParse(url)?.path ?? url).toLowerCase();
    return !(path.endsWith('.svg') ||
        path.endsWith('.tif') ||
        path.endsWith('.tiff') ||
        path.endsWith('.pdf') ||
        path.endsWith('.gif') ||
        path.endsWith('.webm') ||
        path.endsWith('.ogv'));
  }

  Future<List<RemotePhoto>> _searchWikipedia(
    String query, {
    required int limit,
    required String host,
  }) async {
    final uri = Uri.https(host, '/w/api.php', {
      'action': 'query',
      'generator': 'search',
      'gsrsearch': query,
      'gsrlimit': '$limit',
      'prop': 'pageimages',
      'piprop': 'thumbnail|original',
      'pithumbsize': '640',
      'format': 'json',
      'origin': '*',
    });

    try {
      final res = await _client
          .get(uri, headers: _requestHeaders)
          .timeout(_timeout);
      if (res.statusCode != 200) return const <RemotePhoto>[];
      return parseWikipediaResponse(res.body);
    } catch (_) {
      return const <RemotePhoto>[];
    }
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
          .get(uri, headers: _requestHeaders)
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
    final cooldownUntil = _openverseCooldownUntil;
    if (cooldownUntil != null && DateTime.now().isBefore(cooldownUntil)) {
      return const <RemotePhoto>[];
    }
    final uri = Uri.https('api.openverse.org', '/v1/images/', {
      'q': query,
      'page_size': '$limit',
      'format': 'json',
    });

    try {
      final res = await _client
          .get(uri, headers: _requestHeaders)
          .timeout(_timeout);
      if (res.statusCode == 429) {
        _openverseCooldownUntil = DateTime.now().add(_openverseCooldown);
        return const <RemotePhoto>[];
      }
      if (res.statusCode != 200) return const <RemotePhoto>[];
      return parseOpenverseResponse(res.body);
    } catch (_) {
      return const <RemotePhoto>[];
    }
  }

  /// Parses Wikipedia `pageimages` search results ordered by relevance index.
  static List<RemotePhoto> parseWikipediaResponse(String body) {
    final json = jsonDecode(body);
    if (json is! Map<String, dynamic>) return const <RemotePhoto>[];
    final query = json['query'];
    if (query is! Map<String, dynamic>) return const <RemotePhoto>[];
    final pagesMap = query['pages'];
    if (pagesMap is! Map<String, dynamic>) return const <RemotePhoto>[];

    final pages = pagesMap.values.whereType<Map<String, dynamic>>().toList()
      ..sort(
        (a, b) => ((a['index'] as num?)?.toInt() ?? 999999).compareTo(
          (b['index'] as num?)?.toInt() ?? 999999,
        ),
      );

    final results = <RemotePhoto>[];
    for (final page in pages) {
      final thumbMap = page['thumbnail'];
      final origMap = page['original'];
      final thumb = thumbMap is Map<String, dynamic>
          ? (thumbMap['source'] as String? ?? '').trim()
          : '';
      final full = origMap is Map<String, dynamic>
          ? (origMap['source'] as String? ?? '').trim()
          : '';
      final imageUrl = full.isNotEmpty ? full : thumb;
      final thumbUrl = thumb.isNotEmpty ? thumb : full;
      if (imageUrl.isEmpty || thumbUrl.isEmpty) continue;
      if (!_isSupportedRasterUrl(imageUrl)) continue;
      final title = (page['title'] as String? ?? 'Photo').trim();
      final sizeMap = origMap is Map<String, dynamic> ? origMap : thumbMap;
      results.add(
        RemotePhoto(
          id: 'wiki_page_${page['pageid'] ?? results.length}',
          title: title.isEmpty ? 'Photo' : title,
          thumbnailUrl: thumbUrl,
          imageUrl: imageUrl,
          source: 'Wikipedia',
          width: sizeMap is Map<String, dynamic>
              ? (sizeMap['width'] as num?)?.toInt()
              : null,
          height: sizeMap is Map<String, dynamic>
              ? (sizeMap['height'] as num?)?.toInt()
              : null,
        ),
      );
    }
    return results;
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
      final rawThumb = (item['thumbnail'] as String? ?? '').trim();
      if (full.isEmpty) continue;
      // Openverse's /thumb/ proxy frequently returns HTTP 424 (Failed
      // Dependency); use the direct source URL instead.
      final isBrokenProxy =
          rawThumb.contains('api.openverse.org/') &&
          rawThumb.contains('/thumb/');
      final thumb = (rawThumb.isEmpty || isBrokenProxy) ? full : rawThumb;
      final title = (item['title'] as String? ?? 'Photo').trim();
      results.add(
        RemotePhoto(
          id: 'ov_${item['id'] ?? results.length}',
          title: title.isEmpty ? 'Photo' : title,
          thumbnailUrl: thumb,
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
