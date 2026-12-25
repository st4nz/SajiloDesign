/// Popular countries shown in the Flags section and grid (in display order).
const popularFlagCodes = <String>[
  'np', // Nepal
  'in', // India
  'us', // United States
  'gb', // United Kingdom
  'au', // Australia
  'ca', // Canada
  'ae', // United Arab Emirates
  'qa', // Qatar
  'sa', // Saudi Arabia
  'jp', // Japan
  'kr', // South Korea
  'cn', // China
  'my', // Malaysia
  'sg', // Singapore
  'th', // Thailand
  'bd', // Bangladesh
  'pk', // Pakistan
  'lk', // Sri Lanka
  'bt', // Bhutan
  'mv', // Maldives
  'de', // Germany
  'fr', // France
  'it', // Italy
  'es', // Spain
  'br', // Brazil
  'ar', // Argentina
  'pt', // Portugal
  'nl', // Netherlands
  'ch', // Switzerland
  'nz', // New Zealand
];

final _popularRank = <String, int>{
  for (var i = 0; i < popularFlagCodes.length; i++) popularFlagCodes[i]: i,
};

/// Country flag codes mapped to readable names.
const flagNames = <String, String>{
  'np': 'Nepal',
  'in': 'India',
  'us': 'United States',
  'gb': 'United Kingdom',
  'au': 'Australia',
  'ca': 'Canada',
  'ae': 'United Arab Emirates',
  'qa': 'Qatar',
  'sa': 'Saudi Arabia',
  'jp': 'Japan',
  'kr': 'South Korea',
  'cn': 'China',
  'my': 'Malaysia',
  'sg': 'Singapore',
  'th': 'Thailand',
  'bd': 'Bangladesh',
  'pk': 'Pakistan',
  'lk': 'Sri Lanka',
  'bt': 'Bhutan',
  'mv': 'Maldives',
  'de': 'Germany',
  'fr': 'France',
  'it': 'Italy',
  'es': 'Spain',
  'br': 'Brazil',
  'ar': 'Argentina',
  'pt': 'Portugal',
  'nl': 'Netherlands',
  'ch': 'Switzerland',
  'nz': 'New Zealand',
};

/// Extracts the lowercase code stem from `assets/flags/np.svg` → `np`.
String flagCodeFromPath(String assetPath) {
  final file = assetPath.split('/').last;
  final dot = file.lastIndexOf('.');
  return (dot > 0 ? file.substring(0, dot) : file).toLowerCase();
}

/// Returns the readable country name for a flag asset, falling back to the
/// uppercase code.
String flagDisplayName(String assetPath) {
  final code = flagCodeFromPath(assetPath);
  return flagNames[code] ?? code.toUpperCase();
}

/// Sorts flag asset paths with [popularFlagCodes] first in pinned order,
/// followed by any extra countries alphabetically by display name.
List<String> sortFlagAssets(Iterable<String> assets) {
  final list = assets.toList();
  list.sort((a, b) {
    final codeA = flagCodeFromPath(a);
    final codeB = flagCodeFromPath(b);
    final rankA = _popularRank[codeA];
    final rankB = _popularRank[codeB];
    if (rankA != null && rankB != null) return rankA.compareTo(rankB);
    if (rankA != null) return -1;
    if (rankB != null) return 1;
    return flagDisplayName(a)
        .toLowerCase()
        .compareTo(flagDisplayName(b).toLowerCase());
  });
  return list;
}
