import 'package:flutter/widgets.dart';

/// Phosphor icon constants backed by the vendored fonts in `assets/fonts/`.
///
/// The `phosphor_flutter` package (2.1.0) no longer compiles on current
/// Flutter because it extends the now-final `IconData` class, so we bundle
/// the MIT-licensed Phosphor fonts ourselves and reference them with plain
/// `IconData` values. Codepoints match upstream Phosphor 2.x. Add new icons
/// by copying the codepoint from the Phosphor icon set.
abstract final class PhosphorIconsRegular {
  static const house = IconData(
    0xe2c2,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const magnifyingGlass = IconData(
    0xe30c,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const images = IconData(
    0xe836,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const folder = IconData(
    0xe24a,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const folderOpen = IconData(
    0xe256,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const plus = IconData(
    0xe3d4,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const image = IconData(
    0xe2ca,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const imageSquare = IconData(
    0xe2cc,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const trash = IconData(
    0xe4a6,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const caretRight = IconData(
    0xe13a,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const deviceMobile = IconData(
    0xe1e0,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const article = IconData(
    0xe0a8,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const presentation = IconData(
    0xe654,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const forkKnife = IconData(
    0xe262,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const square = IconData(
    0xe45e,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const squaresFour = IconData(
    0xe464,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const sticker = IconData(
    0xe5ac,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const textAa = IconData(
    0xe6ee,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
  static const uploadSimple = IconData(
    0xe4c0,
    fontFamily: 'PhosphorRegular',
    matchTextDirection: true,
  );
}

abstract final class PhosphorIconsBold {
  static const house = IconData(
    0xe2c2,
    fontFamily: 'PhosphorBold',
    matchTextDirection: true,
  );
  static const magnifyingGlass = IconData(
    0xe30c,
    fontFamily: 'PhosphorBold',
    matchTextDirection: true,
  );
  static const images = IconData(
    0xe836,
    fontFamily: 'PhosphorBold',
    matchTextDirection: true,
  );
  static const folder = IconData(
    0xe24a,
    fontFamily: 'PhosphorBold',
    matchTextDirection: true,
  );
  static const plus = IconData(
    0xe3d4,
    fontFamily: 'PhosphorBold',
    matchTextDirection: true,
  );
}

abstract final class PhosphorIconsFill {
  static const playCircle = IconData(
    0xe3d2,
    fontFamily: 'PhosphorFill',
    matchTextDirection: true,
  );
}
