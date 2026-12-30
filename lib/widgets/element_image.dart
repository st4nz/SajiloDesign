import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';


/// Shared image resolver for design layers, previews, and recent thumbnails.
/// Supports bundled `asset:` paths, remote `http(s)://` URLs, and local files
/// with a safe fallback when a file or asset is missing.
class ElementImage extends StatelessWidget {
  const ElementImage({
    super.key,
    required this.path,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.cacheWidth,
    this.fallbackColor = const Color(0xFFD9DEE3),
    this.fallbackIconSize = 24,
  });

  final String? path;
  final BoxFit fit;
  final double? width;
  final double? height;
  final int? cacheWidth;
  final Color fallbackColor;
  final double fallbackIconSize;

  Widget _fallback() => Container(
    width: width,
    height: height,
    color: fallbackColor,
    alignment: Alignment.center,
    child: Icon(
      TablerIcons.photo,
      size: fallbackIconSize,
      color: const Color(0xFF171513).withValues(alpha: 0.38),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = path;
    if (p == null || p.isEmpty) return _fallback();

    if (p.startsWith('asset:')) {
      final assetPath = p.substring(6);
      if (assetPath.toLowerCase().endsWith('.svg')) {
        return SvgPicture.asset(
          assetPath,
          width: width,
          height: height,
          fit: fit,
          placeholderBuilder: (_) => _fallback(),
        );
      }
      return Image.asset(
        assetPath,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    if (p.startsWith('http://') || p.startsWith('https://')) {
      return Image.network(
        p,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _fallback(),
      );
    }

    if (p.startsWith('data:image/')) {
      final comma = p.indexOf(',');
      if (comma > 0) {
        return Image.memory(
          base64Decode(p.substring(comma + 1)),
          width: width,
          height: height,
          fit: fit,
          cacheWidth: cacheWidth,
          gaplessPlayback: true,
          errorBuilder: (_, _, _) => _fallback(),
        );
      }
    }

    if (kIsWeb) return _fallback();

    return Image.file(
      File(p),
      width: width,
      height: height,
      fit: fit,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => _fallback(),
    );
  }
}
