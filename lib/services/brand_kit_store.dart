import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A named group of brand colors (e.g. "Primary", "Accent", "Neutrals").
class BrandPalette {
  const BrandPalette({
    required this.id,
    required this.name,
    this.colors = const [],
  });

  final String id;
  final String name;
  final List<Color> colors;

  BrandPalette copyWith({String? id, String? name, List<Color>? colors}) =>
      BrandPalette(
        id: id ?? this.id,
        name: name ?? this.name,
        colors: colors ?? this.colors,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'colors': [for (final c in colors) c.toARGB32()],
  };

  factory BrandPalette.fromJson(Map<String, dynamic> json) => BrandPalette(
    id: (json['id'] as String?)?.isNotEmpty == true
        ? json['id'] as String
        : 'palette_${DateTime.now().microsecondsSinceEpoch}',
    name: (json['name'] as String?)?.trim().isNotEmpty == true
        ? (json['name'] as String).trim()
        : 'Brand colors',
    colors: json['colors'] is List
        ? [
            for (final v in json['colors'] as List)
              if (v is int) Color(v),
          ]
        : const [],
  );
}

/// Curated 1-tap offline starter palettes shown when creating or starting a
/// Brand Kit so users can get a cohesive palette instantly.
const starterBrandPalettes = <BrandPalette>[
  BrandPalette(
    id: 'starter_editorial',
    name: 'Editorial Crimson',
    colors: [
      Color(0xFFD62828),
      Color(0xFF111214),
      Color(0xFFFAF7F2),
      Color(0xFFE9C46A),
      Color(0xFF475569),
    ],
  ),
  BrandPalette(
    id: 'starter_slate',
    name: 'Modern Slate',
    colors: [
      Color(0xFF0F172A),
      Color(0xFF2563EB),
      Color(0xFFF1F5F9),
      Color(0xFF38BDF8),
      Color(0xFF64748B),
    ],
  ),
  BrandPalette(
    id: 'starter_earth',
    name: 'Warm Earth',
    colors: [
      Color(0xFF7C2D12),
      Color(0xFFD97706),
      Color(0xFFFEF3C7),
      Color(0xFF3F6212),
      Color(0xFF292524),
    ],
  ),
  BrandPalette(
    id: 'starter_teal',
    name: 'Fresh Teal',
    colors: [
      Color(0xFF0F766E),
      Color(0xFF14B8A6),
      Color(0xFFF0FDFA),
      Color(0xFF1E293B),
      Color(0xFFF43F5E),
    ],
  ),
];

/// Saved logo entry with an optional variant label (Primary, Dark, Light, Icon).
class BrandLogo {
  const BrandLogo({
    required this.id,
    required this.path,
    this.label = 'Primary',
  });

  final String id;
  final String path;
  final String label;

  BrandLogo copyWith({String? id, String? path, String? label}) => BrandLogo(
    id: id ?? this.id,
    path: path ?? this.path,
    label: label ?? this.label,
  );

  Map<String, dynamic> toJson() => {'id': id, 'path': path, 'label': label};

  factory BrandLogo.fromJson(Map<String, dynamic> json) => BrandLogo(
    id: (json['id'] as String?)?.isNotEmpty == true
        ? json['id'] as String
        : 'logo_${json['path']}',
    path: (json['path'] as String?) ?? '',
    label: (json['label'] as String?)?.trim().isNotEmpty == true
        ? (json['label'] as String).trim()
        : 'Primary',
  );
}

/// Six-tier Canva-style typography hierarchy slots.
enum BrandTextRole {
  title('Title', 64, 700),
  subtitle('Subtitle', 38, 600),
  heading('Heading', 48, 700),
  subheading('Subheading', 30, 600),
  body('Body', 24, 400),
  caption('Caption', 16, 500);

  const BrandTextRole(this.label, this.defaultSize, this.defaultWeight);
  final String label;
  final double defaultSize;
  final int defaultWeight;
}

/// Configured font family, weight, and size for a [BrandTextRole].
class BrandTextStyleSpec {
  const BrandTextStyleSpec({
    this.family,
    required this.fontSize,
    required this.fontWeight,
  });

  final String? family;
  final double fontSize;
  final int fontWeight;

  FontWeight get weight => switch (fontWeight) {
    <= 400 => FontWeight.w400,
    500 => FontWeight.w500,
    600 => FontWeight.w600,
    _ => FontWeight.w700,
  };

  BrandTextStyleSpec copyWith({
    String? family,
    bool clearFamily = false,
    double? fontSize,
    int? fontWeight,
  }) => BrandTextStyleSpec(
    family: clearFamily ? null : family ?? this.family,
    fontSize: fontSize ?? this.fontSize,
    fontWeight: fontWeight ?? this.fontWeight,
  );

  Map<String, dynamic> toJson() => {
    if (family != null && family!.isNotEmpty) 'family': family,
    'fontSize': fontSize,
    'fontWeight': fontWeight,
  };

  factory BrandTextStyleSpec.fromJson(
    Map<String, dynamic> json,
    BrandTextRole role,
  ) => BrandTextStyleSpec(
    family: (json['family'] as String?)?.isNotEmpty == true
        ? json['family'] as String
        : null,
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? role.defaultSize,
    fontWeight: (json['fontWeight'] as num?)?.toInt() ?? role.defaultWeight,
  );
}

/// Local-only Canva-level Brand Kit: name, tagline, voice guidelines, multiple
/// named color palettes, 6-tier typography hierarchy, labeled logos, and
/// reusable brand graphics/photos stored in `shared_preferences`.
class BrandKit {
  const BrandKit({
    this.id = 'default',
    this.name = 'My Brand',
    this.tagline = '',
    this.guidelines = '',
    List<Color>? colors,
    List<BrandPalette>? palettes,
    String? headingFont,
    String? bodyFont,
    Map<BrandTextRole, BrandTextStyleSpec>? textStyles,
    List<String>? logoPaths,
    List<BrandLogo>? logos,
    this.graphicsPaths = const [],
  }) : _explicitPalettes = palettes,
       _legacyColors = colors,
       _explicitTextStyles = textStyles,
       _legacyHeadingFont = headingFont,
       _legacyBodyFont = bodyFont,
       _explicitLogos = logos,
       _legacyLogoPaths = logoPaths;

  final String id;
  final String name;
  final String tagline;
  final String guidelines;
  final List<BrandPalette>? _explicitPalettes;
  final List<Color>? _legacyColors;
  final Map<BrandTextRole, BrandTextStyleSpec>? _explicitTextStyles;
  final String? _legacyHeadingFont;
  final String? _legacyBodyFont;
  final List<BrandLogo>? _explicitLogos;
  final List<String>? _legacyLogoPaths;
  final List<String> graphicsPaths;

  static const defaultPaletteId = 'primary';

  /// Named color palettes (always non-empty if legacy `colors` were provided).
  List<BrandPalette> get palettes {
    if (_explicitPalettes != null && _explicitPalettes.isNotEmpty) {
      return _explicitPalettes;
    }
    if (_legacyColors != null && _legacyColors.isNotEmpty) {
      return [
        BrandPalette(
          id: defaultPaletteId,
          name: 'Brand colors',
          colors: _legacyColors,
        ),
      ];
    }
    return const [BrandPalette(id: defaultPaletteId, name: 'Primary palette')];
  }

  /// Flattened, deduplicated list of all colors across all palettes.
  List<Color> get colors {
    final seen = <int>{};
    final out = <Color>[];
    for (final p in palettes) {
      for (final c in p.colors) {
        if (seen.add(c.toARGB32())) out.add(c);
      }
    }
    return out;
  }

  /// Labeled logo items (migrates legacy `logoPaths` seamlessly).
  List<BrandLogo> get logos {
    if (_explicitLogos != null) return _explicitLogos;
    if (_legacyLogoPaths != null) {
      return [
        for (var i = 0; i < _legacyLogoPaths.length; i++)
          BrandLogo(
            id: 'logo_$i',
            path: _legacyLogoPaths[i],
            label: i == 0 ? 'Primary' : 'Variant ${i + 1}',
          ),
      ];
    }
    return const [];
  }

  /// Backwards-compatible flat list of logo paths.
  List<String> get logoPaths => [for (final l in logos) l.path];

  /// Complete map of all 6 typography hierarchy roles.
  Map<BrandTextRole, BrandTextStyleSpec> get textStyles {
    final out = <BrandTextRole, BrandTextStyleSpec>{};
    for (final role in BrandTextRole.values) {
      final explicit = _explicitTextStyles?[role];
      if (explicit != null) {
        out[role] = explicit;
      } else {
        final legacyFamily = switch (role) {
          BrandTextRole.title || BrandTextRole.heading => _legacyHeadingFont,
          BrandTextRole.subtitle || BrandTextRole.subheading =>
            _legacyHeadingFont,
          BrandTextRole.body || BrandTextRole.caption => _legacyBodyFont,
        };
        out[role] = BrandTextStyleSpec(
          family: legacyFamily,
          fontSize: role.defaultSize,
          fontWeight: role.defaultWeight,
        );
      }
    }
    return out;
  }

  BrandTextStyleSpec styleFor(BrandTextRole role) => textStyles[role]!;

  /// Backwards-compatible heading font family getter.
  String? get headingFont =>
      _explicitTextStyles?[BrandTextRole.heading]?.family ?? _legacyHeadingFont;

  /// Backwards-compatible body font family getter.
  String? get bodyFont =>
      _explicitTextStyles?[BrandTextRole.body]?.family ?? _legacyBodyFont;

  bool get isEmpty =>
      colors.isEmpty &&
      textStyles.values.every((s) => s.family == null || s.family!.isEmpty) &&
      logos.isEmpty &&
      graphicsPaths.isEmpty &&
      tagline.trim().isEmpty &&
      guidelines.trim().isEmpty;

  BrandKit copyWith({
    String? id,
    String? name,
    String? tagline,
    String? guidelines,
    List<Color>? colors,
    List<BrandPalette>? palettes,
    String? headingFont,
    bool clearHeadingFont = false,
    String? bodyFont,
    bool clearBodyFont = false,
    Map<BrandTextRole, BrandTextStyleSpec>? textStyles,
    List<String>? logoPaths,
    List<BrandLogo>? logos,
    List<String>? graphicsPaths,
  }) {
    final nextStyles = Map<BrandTextRole, BrandTextStyleSpec>.from(
      textStyles ?? this.textStyles,
    );
    if (clearHeadingFont) {
      nextStyles[BrandTextRole.heading] = nextStyles[BrandTextRole.heading]!
          .copyWith(clearFamily: true);
    } else if (headingFont != null) {
      nextStyles[BrandTextRole.heading] = nextStyles[BrandTextRole.heading]!
          .copyWith(family: headingFont);
    }
    if (clearBodyFont) {
      nextStyles[BrandTextRole.body] = nextStyles[BrandTextRole.body]!.copyWith(
        clearFamily: true,
      );
    } else if (bodyFont != null) {
      nextStyles[BrandTextRole.body] = nextStyles[BrandTextRole.body]!.copyWith(
        family: bodyFont,
      );
    }

    List<BrandPalette> nextPalettes;
    if (palettes != null) {
      nextPalettes = palettes;
    } else if (colors != null) {
      final first = this.palettes.first;
      nextPalettes = [
        first.copyWith(colors: colors),
        ...this.palettes.skip(1),
      ];
    } else {
      nextPalettes = this.palettes;
    }

    List<BrandLogo> nextLogos;
    if (logos != null) {
      nextLogos = logos;
    } else if (logoPaths != null) {
      final existingByPath = {for (final l in this.logos) l.path: l};
      nextLogos = [
        for (var i = 0; i < logoPaths.length; i++)
          existingByPath[logoPaths[i]] ??
              BrandLogo(
                id: 'logo_${DateTime.now().microsecondsSinceEpoch}_$i',
                path: logoPaths[i],
                label: i == 0 ? 'Primary' : 'Variant ${i + 1}',
              ),
      ];
    } else {
      nextLogos = this.logos;
    }

    return BrandKit(
      id: id ?? this.id,
      name: name ?? this.name,
      tagline: tagline ?? this.tagline,
      guidelines: guidelines ?? this.guidelines,
      palettes: nextPalettes,
      textStyles: nextStyles,
      logos: nextLogos,
      graphicsPaths: graphicsPaths ?? this.graphicsPaths,
    );
  }

  Map<String, dynamic> toJson({bool portable = false}) {
    final styles = textStyles;
    return {
      'id': id,
      'name': name,
      if (tagline.isNotEmpty) 'tagline': tagline,
      if (guidelines.isNotEmpty) 'guidelines': guidelines,
      'palettes': [for (final p in palettes) p.toJson()],
      // Also write flat legacy fields for readable backups / compatibility.
      'colors': [for (final c in colors) c.toARGB32()],
      if (headingFont != null) 'headingFont': headingFont,
      if (bodyFont != null) 'bodyFont': bodyFont,
      'textStyles': {for (final r in BrandTextRole.values) r.name: styles[r]!.toJson()},
      if (!portable && logos.isNotEmpty)
        'logos': [for (final l in logos) l.toJson()],
      if (!portable && graphicsPaths.isNotEmpty) 'graphicsPaths': graphicsPaths,
    };
  }

  factory BrandKit.fromJson(Map<String, dynamic> json) {
    final palettes = <BrandPalette>[];
    if (json['palettes'] is List) {
      for (final raw in json['palettes'] as List) {
        if (raw is Map<String, dynamic>) {
          palettes.add(BrandPalette.fromJson(raw));
        }
      }
    }
    if (palettes.isEmpty && json['colors'] is List) {
      palettes.add(
        BrandPalette(
          id: defaultPaletteId,
          name: 'Brand colors',
          colors: [
            for (final v in json['colors'] as List)
              if (v is int) Color(v),
          ],
        ),
      );
    }

    final legacyHeading = json['headingFont'] as String?;
    final legacyBody = json['bodyFont'] as String?;
    final styles = <BrandTextRole, BrandTextStyleSpec>{};
    if (json['textStyles'] is Map<String, dynamic>) {
      final rawStyles = json['textStyles'] as Map<String, dynamic>;
      for (final role in BrandTextRole.values) {
        final raw = rawStyles[role.name];
        if (raw is Map<String, dynamic>) {
          styles[role] = BrandTextStyleSpec.fromJson(raw, role);
        }
      }
    }

    final logos = <BrandLogo>[];
    if (json['logos'] is List) {
      for (final raw in json['logos'] as List) {
        if (raw is Map<String, dynamic>) {
          final logo = BrandLogo.fromJson(raw);
          if (logo.path.isNotEmpty) logos.add(logo);
        }
      }
    } else if (json['logoPaths'] is List) {
      var i = 0;
      for (final p in json['logoPaths'] as List) {
        if (p is String && p.isNotEmpty) {
          logos.add(
            BrandLogo(
              id: 'logo_$i',
              path: p,
              label: i == 0 ? 'Primary' : 'Variant ${i + 1}',
            ),
          );
          i++;
        }
      }
    }

    return BrandKit(
      id: (json['id'] as String?)?.isNotEmpty == true
          ? json['id'] as String
          : 'default',
      name: (json['name'] as String?)?.trim().isNotEmpty == true
          ? (json['name'] as String).trim()
          : 'My Brand',
      tagline: (json['tagline'] as String?) ?? '',
      guidelines: (json['guidelines'] as String?) ?? '',
      palettes: palettes.isNotEmpty ? palettes : null,
      headingFont: legacyHeading,
      bodyFont: legacyBody,
      textStyles: styles.isNotEmpty ? styles : null,
      logos: logos,
      graphicsPaths: json['graphicsPaths'] is List
          ? [
              for (final p in json['graphicsPaths'] as List)
                if (p is String && p.isNotEmpty) p,
            ]
          : const [],
    );
  }
}

/// Snapshot of all locally saved Brand Kits and the active selection.
class BrandKitsState {
  const BrandKitsState({required this.kits, required this.activeId});

  final List<BrandKit> kits;
  final String activeId;

  BrandKit get active {
    for (final k in kits) {
      if (k.id == activeId) return k;
    }
    return kits.first;
  }
}

class BrandKitStore {
  static const _legacyKey = 'brand_kit_v1';
  static const _v2Key = 'brand_kits_v2';

  static final ValueNotifier<BrandKit> notifier = ValueNotifier<BrandKit>(
    const BrandKit(),
  );

  static final ValueNotifier<BrandKitsState> kitsNotifier =
      ValueNotifier<BrandKitsState>(
        const BrandKitsState(kits: [BrandKit()], activeId: 'default'),
      );

  static BrandKit get current => notifier.value;
  static List<BrandKit> get kits => kitsNotifier.value.kits;
  static String get activeId => kitsNotifier.value.activeId;

  static int _idSeq = 0;
  static String _newId(String prefix) =>
      '${prefix}_${DateTime.now().microsecondsSinceEpoch}_${_idSeq++}';

  static void _publish(List<BrandKit> nextKits, String nextActiveId) {
    final safeKits = nextKits.isEmpty ? const [BrandKit()] : nextKits;
    final resolvedActive = safeKits.any((k) => k.id == nextActiveId)
        ? nextActiveId
        : safeKits.first.id;
    final state = BrandKitsState(kits: safeKits, activeId: resolvedActive);
    kitsNotifier.value = state;
    notifier.value = state.active;
  }

  static Future<void> _persist() async {
    final state = kitsNotifier.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _v2Key,
      jsonEncode({
        'activeId': state.activeId,
        'kits': [for (final k in state.kits) k.toJson()],
      }),
    );
    // Keep legacy key mirrored with active kit for smooth downgrade safety.
    await prefs.setString(_legacyKey, jsonEncode(state.active.toJson()));
  }

  static Future<BrandKit> load() async {
    final prefs = await SharedPreferences.getInstance();
    final rawV2 = prefs.getString(_v2Key);
    if (rawV2 != null && rawV2.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawV2);
        if (decoded is Map<String, dynamic> && decoded['kits'] is List) {
          final parsed = <BrandKit>[
            for (final item in decoded['kits'] as List)
              if (item is Map<String, dynamic>) BrandKit.fromJson(item),
          ];
          if (parsed.isNotEmpty) {
            final active = (decoded['activeId'] as String?) ?? parsed.first.id;
            _publish(parsed, active);
            return current;
          }
        }
      } catch (_) {
        // Fall through to legacy migration.
      }
    }

    // Migrate brand_kit_v1 if present.
    final rawV1 = prefs.getString(_legacyKey);
    if (rawV1 != null && rawV1.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawV1);
        if (decoded is Map<String, dynamic>) {
          final migrated = BrandKit.fromJson(decoded);
          _publish([migrated], migrated.id);
          await _persist();
          return current;
        }
      } catch (_) {
        // Fall through to clean default.
      }
    }

    _publish(const [BrandKit()], 'default');
    return current;
  }

  /// Replaces the active Brand Kit and persists all kits.
  static Future<void> save(BrandKit kit) async {
    final existing = kitsNotifier.value.kits;
    var replaced = false;
    final next = <BrandKit>[
      for (final k in existing)
        if (k.id == kit.id) () { replaced = true; return kit; }() else k,
    ];
    if (!replaced) {
      next.add(kit);
    }
    _publish(next, kit.id);
    await _persist();
  }

  /// Creates and activates a new Brand Kit.
  static Future<BrandKit> createKit({
    String name = 'New Brand',
    BrandPalette? starterPalette,
  }) async {
    final kit = BrandKit(
      id: _newId('kit'),
      name: name.trim().isEmpty ? 'New Brand' : name.trim(),
      palettes: starterPalette != null
          ? [starterPalette.copyWith(id: _newId('pal'))]
          : null,
    );
    _publish([...kits, kit], kit.id);
    await _persist();
    return kit;
  }

  /// Switches the active Brand Kit.
  static Future<void> selectKit(String id) async {
    if (!kits.any((k) => k.id == id)) return;
    _publish(kits, id);
    await _persist();
  }

  /// Duplicates [id] and activates the copy.
  static Future<BrandKit> duplicateKit(String id) async {
    final source = kits.firstWhere((k) => k.id == id, orElse: () => current);
    final copy = BrandKit.fromJson(source.toJson()).copyWith(
      id: _newId('kit'),
      name: '${source.name} copy',
    );
    _publish([...kits, copy], copy.id);
    await _persist();
    return copy;
  }

  /// Deletes [id]. Keeps at least one default kit so editors always have one.
  static Future<void> deleteKit(String id) async {
    final remaining = kits.where((k) => k.id != id).toList();
    if (remaining.isEmpty) {
      _publish(const [BrandKit()], 'default');
    } else {
      _publish(
        remaining,
        activeId == id ? remaining.first.id : activeId,
      );
    }
    await _persist();
  }

  // ── Palette operations (active kit) ─────────────────────────────────────────

  static Future<void> addColor(Color color, {String? paletteId}) async {
    final targetId = paletteId ?? current.palettes.first.id;
    final argb = color.toARGB32();
    final nextPalettes = [
      for (final p in current.palettes)
        if (p.id == targetId)
          p.copyWith(
            colors: p.colors.any((c) => c.toARGB32() == argb)
                ? p.colors
                : [...p.colors, color],
          )
        else
          p,
    ];
    await save(current.copyWith(palettes: nextPalettes));
  }

  static Future<void> updateColorInPalette(
    String paletteId,
    Color oldColor,
    Color newColor,
  ) async {
    final oldArgb = oldColor.toARGB32();
    final nextPalettes = [
      for (final p in current.palettes)
        if (p.id == paletteId)
          p.copyWith(
            colors: [
              for (final c in p.colors)
                if (c.toARGB32() == oldArgb) newColor else c,
            ],
          )
        else
          p,
    ];
    await save(current.copyWith(palettes: nextPalettes));
  }

  static Future<void> removeColor(Color color, {String? paletteId}) async {
    final argb = color.toARGB32();
    final nextPalettes = [
      for (final p in current.palettes)
        if (paletteId == null || p.id == paletteId)
          p.copyWith(
            colors: p.colors.where((c) => c.toARGB32() != argb).toList(),
          )
        else
          p,
    ];
    await save(current.copyWith(palettes: nextPalettes));
  }

  static Future<void> addColorsBatch(
    Iterable<Color> colors, {
    String? paletteId,
    String? newPaletteName,
  }) async {
    final uniqueNew = <Color>[];
    final seen = <int>{};
    for (final c in colors) {
      if (seen.add(c.toARGB32())) uniqueNew.add(c);
    }
    if (uniqueNew.isEmpty) return;
    if (newPaletteName != null && newPaletteName.trim().isNotEmpty) {
      final pal = BrandPalette(
        id: _newId('pal'),
        name: newPaletteName.trim(),
        colors: uniqueNew,
      );
      await save(current.copyWith(palettes: [...current.palettes, pal]));
      return;
    }
    final targetId = paletteId ?? current.palettes.first.id;
    final nextPalettes = [
      for (final p in current.palettes)
        if (p.id == targetId)
          () {
            final existing = {for (final c in p.colors) c.toARGB32()};
            return p.copyWith(
              colors: [
                ...p.colors,
                for (final c in uniqueNew)
                  if (existing.add(c.toARGB32())) c,
              ],
            );
          }()
        else
          p,
    ];
    await save(current.copyWith(palettes: nextPalettes));
  }

  static Future<BrandPalette> addPalette(
    String name, {
    List<Color> colors = const [],
  }) async {
    final palette = BrandPalette(
      id: _newId('pal'),
      name: name.trim().isEmpty ? 'Palette' : name.trim(),
      colors: colors,
    );
    await save(current.copyWith(palettes: [...current.palettes, palette]));
    return palette;
  }

  static Future<void> renamePalette(String paletteId, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await save(
      current.copyWith(
        palettes: [
          for (final p in current.palettes)
            if (p.id == paletteId) p.copyWith(name: trimmed) else p,
        ],
      ),
    );
  }

  static Future<void> removePalette(String paletteId) async {
    final remaining = current.palettes.where((p) => p.id != paletteId).toList();
    if (remaining.isEmpty) {
      await save(
        current.copyWith(
          palettes: const [
            BrandPalette(id: BrandKit.defaultPaletteId, name: 'Primary palette'),
          ],
        ),
      );
      return;
    }
    await save(current.copyWith(palettes: remaining));
  }

  // ── Typography operations (active kit) ──────────────────────────────────────

  static Future<void> setTextStyle(
    BrandTextRole role,
    BrandTextStyleSpec spec,
  ) async {
    final next = Map<BrandTextRole, BrandTextStyleSpec>.from(
      current.textStyles,
    )..[role] = spec;
    await save(current.copyWith(textStyles: next));
  }

  // ── Logo & graphic operations (active kit) ──────────────────────────────────

  static Future<void> addLogo(String path, {String? label}) async {
    if (path.isEmpty || current.logos.any((l) => l.path == path)) return;
    final logo = BrandLogo(
      id: _newId('logo'),
      path: path,
      label: label?.trim().isNotEmpty == true
          ? label!.trim()
          : (current.logos.isEmpty
                ? 'Primary'
                : 'Variant ${current.logos.length + 1}'),
    );
    await save(current.copyWith(logos: [...current.logos, logo]));
  }

  static Future<void> renameLogo(String id, String label) async {
    final trimmed = label.trim();
    if (trimmed.isEmpty) return;
    await save(
      current.copyWith(
        logos: [
          for (final l in current.logos)
            if (l.id == id) l.copyWith(label: trimmed) else l,
        ],
      ),
    );
  }

  static Future<void> removeLogo(String pathOrId) async {
    await save(
      current.copyWith(
        logos: current.logos
            .where((l) => l.path != pathOrId && l.id != pathOrId)
            .toList(),
      ),
    );
  }

  static Future<void> addGraphic(String path) async {
    if (path.isEmpty || current.graphicsPaths.contains(path)) return;
    await save(
      current.copyWith(graphicsPaths: [...current.graphicsPaths, path]),
    );
  }

  static Future<void> removeGraphic(String path) async {
    await save(
      current.copyWith(
        graphicsPaths: current.graphicsPaths.where((p) => p != path).toList(),
      ),
    );
  }

  // ── Portable JSON export / import ───────────────────────────────────────────

  /// Encodes [kit] into portable JSON (omits device-local file paths).
  static String exportKitJson(BrandKit kit) =>
      const JsonEncoder.withIndent('  ').convert(kit.toJson(portable: true));

  /// Parses portable JSON and adds it as the active Brand Kit. Returns `null`
  /// on invalid JSON.
  static Future<BrandKit?> importKitJson(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final imported = BrandKit.fromJson(decoded).copyWith(id: _newId('kit'));
      _publish([...kits, imported], imported.id);
      await _persist();
      return imported;
    } catch (_) {
      return null;
    }
  }

  static Future<void> reset() async {
    _publish(const [BrandKit()], 'default');
    await _persist();
  }
}
