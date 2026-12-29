import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/editor_element.dart';
import '../widgets/shape_painter.dart';

/// Visual frame treatment applied around an image/placeholder slot.
enum FrameStyle {
  shape,
  polaroid,
  filmStrip,
  tripleStrip,
  phone,
  monitor,
  tablet,
  laptop,
  tornTopBottom,
  tornStrip,
  tornBottom,
  deckle,
}

class FrameDefinition {
  const FrameDefinition({
    required this.id,
    required this.label,
    required this.group,
    this.shape = ShapeType.rectangle,
    this.style = FrameStyle.shape,
    this.aspectRatio = 1.0,
    this.keywords = const <String>[],
  });

  final String id;
  final String label;
  final String group;
  final ShapeType shape;
  final FrameStyle style;
  final double aspectRatio;
  final List<String> keywords;

  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return label.toLowerCase().contains(q) ||
        id.toLowerCase().contains(q) ||
        group.toLowerCase().contains(q) ||
        keywords.any((k) => k.toLowerCase().contains(q));
  }
}

/// Ordered categories shown inside Elements → Frames.
const frameGroups = <String>[
  'Basic shapes',
  'Film and photo',
  'Devices',
  'Paper',
];

const elementFrames = <FrameDefinition>[
  // ── Basic shapes ───────────────────────────────────────────────────────────
  FrameDefinition(
    id: 'square',
    label: 'Square',
    group: 'Basic shapes',
    shape: ShapeType.rectangle,
    keywords: ['box', 'rect', 'photo'],
  ),
  FrameDefinition(
    id: 'rounded',
    label: 'Rounded',
    group: 'Basic shapes',
    shape: ShapeType.roundedRect,
    keywords: ['card', 'soft', 'rect'],
  ),
  FrameDefinition(
    id: 'circle',
    label: 'Circle',
    group: 'Basic shapes',
    shape: ShapeType.circle,
    keywords: ['round', 'avatar', 'profile'],
  ),
  FrameDefinition(
    id: 'triangle',
    label: 'Triangle',
    group: 'Basic shapes',
    shape: ShapeType.triangle,
    keywords: ['pyramid', 'polygon'],
  ),
  FrameDefinition(
    id: 'diamond',
    label: 'Diamond',
    group: 'Basic shapes',
    shape: ShapeType.diamond,
    keywords: ['rhombus', 'gem'],
  ),
  FrameDefinition(
    id: 'hexagon',
    label: 'Hexagon',
    group: 'Basic shapes',
    shape: ShapeType.hexagon,
    keywords: ['polygon', 'honeycomb'],
  ),
  FrameDefinition(
    id: 'arch',
    label: 'Arch',
    group: 'Basic shapes',
    shape: ShapeType.arch,
    aspectRatio: 0.78,
    keywords: ['dome', 'window', 'door'],
  ),
  FrameDefinition(
    id: 'star',
    label: 'Star',
    group: 'Basic shapes',
    shape: ShapeType.star,
    keywords: ['rating', 'spark'],
  ),
  FrameDefinition(
    id: 'heart',
    label: 'Heart',
    group: 'Basic shapes',
    shape: ShapeType.heart,
    keywords: ['love', 'valentine'],
  ),
  FrameDefinition(
    id: 'blob',
    label: 'Blob',
    group: 'Basic shapes',
    shape: ShapeType.blob1,
    keywords: ['organic', 'wave'],
  ),

  // ── Film and photo ─────────────────────────────────────────────────────────
  FrameDefinition(
    id: 'polaroid',
    label: 'Polaroid',
    group: 'Film and photo',
    style: FrameStyle.polaroid,
    aspectRatio: 0.84,
    keywords: ['instant', 'photo', 'print', 'vintage'],
  ),
  FrameDefinition(
    id: 'film_strip',
    label: 'Film strip',
    group: 'Film and photo',
    style: FrameStyle.filmStrip,
    aspectRatio: 1.55,
    keywords: ['film', 'cinema', 'movie', 'retro', 'strip'],
  ),
  FrameDefinition(
    id: 'triple_strip',
    label: 'Triple strip',
    group: 'Film and photo',
    style: FrameStyle.tripleStrip,
    aspectRatio: 1.48,
    keywords: ['photo', 'collage', 'strip', '3'],
  ),
  FrameDefinition(
    id: 'torn_wide',
    label: 'Wide film',
    group: 'Film and photo',
    style: FrameStyle.filmStrip,
    aspectRatio: 1.9,
    keywords: ['film', 'panoramic', 'cinema', 'wide'],
  ),

  // ── Devices ────────────────────────────────────────────────────────────────
  FrameDefinition(
    id: 'phone',
    label: 'Phone',
    group: 'Devices',
    style: FrameStyle.phone,
    aspectRatio: 0.52,
    keywords: ['iphone', 'mobile', 'smartphone', 'device'],
  ),
  FrameDefinition(
    id: 'monitor',
    label: 'Monitor',
    group: 'Devices',
    style: FrameStyle.monitor,
    aspectRatio: 1.24,
    keywords: ['desktop', 'imac', 'computer', 'screen', 'device'],
  ),
  FrameDefinition(
    id: 'tablet',
    label: 'Tablet',
    group: 'Devices',
    style: FrameStyle.tablet,
    aspectRatio: 0.78,
    keywords: ['ipad', 'tab', 'device', 'screen'],
  ),
  FrameDefinition(
    id: 'laptop',
    label: 'Laptop',
    group: 'Devices',
    style: FrameStyle.laptop,
    aspectRatio: 1.46,
    keywords: ['macbook', 'notebook', 'computer', 'device'],
  ),

  // ── Paper ──────────────────────────────────────────────────────────────────
  FrameDefinition(
    id: 'torn_both',
    label: 'Torn edges',
    group: 'Paper',
    style: FrameStyle.tornTopBottom,
    aspectRatio: 1.18,
    keywords: ['paper', 'ripped', 'collage', 'note'],
  ),
  FrameDefinition(
    id: 'torn_strip',
    label: 'Torn strip',
    group: 'Paper',
    style: FrameStyle.tornStrip,
    aspectRatio: 2.0,
    keywords: ['paper', 'ripped', 'banner', 'strip'],
  ),
  FrameDefinition(
    id: 'torn_bottom',
    label: 'Torn bottom',
    group: 'Paper',
    style: FrameStyle.tornBottom,
    aspectRatio: 1.05,
    keywords: ['paper', 'ripped', 'edge'],
  ),
  FrameDefinition(
    id: 'deckle',
    label: 'Deckle',
    group: 'Paper',
    style: FrameStyle.deckle,
    aspectRatio: 1.15,
    keywords: ['paper', 'border', 'photo', 'print', 'white'],
  ),
];

final Map<String, FrameDefinition> _framesById = {
  for (final f in elementFrames) f.id: f,
};

FrameDefinition? findFrameDefinition(String id) => _framesById[id];

/// Renders [child] (a photo or placeholder) masked inside [frame].
class FrameGraphic extends StatelessWidget {
  const FrameGraphic({
    super.key,
    required this.frame,
    required this.child,
  });

  final FrameDefinition frame;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return switch (frame.style) {
      FrameStyle.shape => ClipPath(
        clipper: _ShapeFrameClipper(frame.shape),
        child: child,
      ),
      FrameStyle.polaroid => ColoredBox(
        color: Colors.white,
        child: LayoutBuilder(
          builder: (context, c) {
            final pad = (c.maxWidth * 0.075).clamp(2.0, 24.0);
            final bot = (c.maxHeight * 0.2).clamp(6.0, 64.0);
            return Padding(
              padding: EdgeInsets.fromLTRB(pad, pad, pad, bot),
              child: ClipRect(child: SizedBox.expand(child: child)),
            );
          },
        ),
      ),
      FrameStyle.filmStrip => ColoredBox(
        color: const Color(0xFF141518),
        child: LayoutBuilder(
          builder: (context, c) {
            final h = c.maxHeight;
            final padY = (h * 0.14).clamp(2.0, 18.0);
            final gap = (c.maxWidth * 0.04).clamp(2.0, 14.0);
            return Padding(
              padding: EdgeInsets.symmetric(vertical: padY, horizontal: gap / 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 4,
                    child: ClipRect(child: SizedBox.expand(child: child)),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    flex: 6,
                    child: ClipRect(child: SizedBox.expand(child: child)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      FrameStyle.tripleStrip => LayoutBuilder(
        builder: (context, c) {
          final gap = (c.maxWidth * 0.035).clamp(1.5, 10.0);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < 3; i++) ...[
                Expanded(
                  child: ClipRect(child: SizedBox.expand(child: child)),
                ),
                if (i < 2) SizedBox(width: gap),
              ],
            ],
          );
        },
      ),
      FrameStyle.phone => LayoutBuilder(
        builder: (context, c) {
          final bezel = (c.maxWidth * 0.055).clamp(1.5, 12.0);
          final outerR = (c.maxWidth * 0.16).clamp(4.0, 32.0);
          final innerR = (outerR - bezel * 0.8).clamp(2.0, 28.0);
          final islandW = c.maxWidth * 0.34;
          final islandH = (c.maxHeight * 0.032).clamp(2.0, 12.0);
          return Container(
            padding: EdgeInsets.all(bezel),
            decoration: BoxDecoration(
              color: const Color(0xFF18191D),
              borderRadius: BorderRadius.circular(outerR),
              border: Border.all(color: const Color(0xFF6B7280), width: 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(innerR),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  child,
                  Positioned(
                    top: (c.maxHeight * 0.025).clamp(2.0, 10.0),
                    left: (c.maxWidth - bezel * 2 - islandW) / 2,
                    child: Container(
                      width: islandW,
                      height: islandH,
                      decoration: BoxDecoration(
                        color: const Color(0xFF111214),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      FrameStyle.monitor => LayoutBuilder(
        builder: (context, c) {
          final h = c.maxHeight;
          final w = c.maxWidth;
          final bezel = (w * 0.03).clamp(1.5, 10.0);
          final chinH = (h * 0.12).clamp(4.0, 28.0);
          final standH = (h * 0.13).clamp(4.0, 30.0);
          return Column(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5E7EB),
                    borderRadius: BorderRadius.circular((w * 0.045).clamp(3.0, 14.0)),
                  ),
                  child: Column(
                    children: [
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.all(bezel),
                          decoration: BoxDecoration(
                            color: const Color(0xFF18191D),
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular((w * 0.045).clamp(3.0, 14.0)),
                            ),
                          ),
                          child: ClipRect(child: child),
                        ),
                      ),
                      SizedBox(height: chinH),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: standH,
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: w * 0.18,
                        color: const Color(0xFFD1D5DB),
                      ),
                    ),
                    Container(
                      width: w * 0.36,
                      height: (standH * 0.24).clamp(2.0, 8.0),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9CA3AF),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
      FrameStyle.tablet => LayoutBuilder(
        builder: (context, c) {
          final bezel = (c.maxWidth * 0.045).clamp(1.5, 14.0);
          final outerR = (c.maxWidth * 0.08).clamp(4.0, 22.0);
          return Container(
            padding: EdgeInsets.all(bezel),
            decoration: BoxDecoration(
              color: const Color(0xFF18191D),
              borderRadius: BorderRadius.circular(outerR),
              border: Border.all(color: const Color(0xFF6B7280), width: 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular((outerR - bezel * 0.5).clamp(2.0, 16.0)),
              child: child,
            ),
          );
        },
      ),
      FrameStyle.laptop => LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          final bezel = (w * 0.03).clamp(1.5, 10.0);
          final baseH = (c.maxHeight * 0.08).clamp(3.0, 16.0);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: w * 0.08),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.fromLTRB(bezel, bezel, bezel, bezel * 1.4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF18191D),
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular((w * 0.04).clamp(3.0, 14.0)),
                      ),
                      border: Border.all(color: const Color(0xFF6B7280), width: 0.8),
                    ),
                    child: ClipRect(child: SizedBox.expand(child: child)),
                  ),
                ),
              ),
              Container(
                height: baseH,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(2),
                    bottom: Radius.circular(baseH),
                  ),
                ),
              ),
            ],
          );
        },
      ),
      FrameStyle.tornTopBottom => ClipPath(
        clipper: const _TornClipper(top: true, bottom: true),
        child: child,
      ),
      FrameStyle.tornStrip => ClipPath(
        clipper: const _TornClipper(top: true, bottom: false),
        child: child,
      ),
      FrameStyle.tornBottom => ClipPath(
        clipper: const _TornClipper(top: false, bottom: true),
        child: child,
      ),
      FrameStyle.deckle => ClipPath(
        clipper: const _DeckleClipper(),
        child: ColoredBox(
          color: Colors.white,
          child: LayoutBuilder(
            builder: (context, c) {
              final pad = (math.min(c.maxWidth, c.maxHeight) * 0.09).clamp(3.0, 22.0);
              return Padding(
                padding: EdgeInsets.all(pad),
                child: ClipRect(child: SizedBox.expand(child: child)),
              );
            },
          ),
        ),
      ),
    };
  }
}

class _ShapeFrameClipper extends CustomClipper<Path> {
  const _ShapeFrameClipper(this.shape);

  final ShapeType shape;

  @override
  Path getClip(Size size) {
    if (shape == ShapeType.roundedRect) {
      return Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Offset.zero & size,
            Radius.circular(math.min(size.width, size.height) * 0.2),
          ),
        );
    }
    if (shape == ShapeType.circle) {
      return Path()..addOval(Offset.zero & size);
    }
    return buildShapePath(shape, size);
  }

  @override
  bool shouldReclip(covariant _ShapeFrameClipper oldClipper) =>
      oldClipper.shape != shape;
}

class _TornClipper extends CustomClipper<Path> {
  const _TornClipper({required this.top, required this.bottom});

  final bool top;
  final bool bottom;

  static const _wave = [0.0, 0.055, 0.015, 0.07, 0.025, 0.06, 0.01, 0.065, 0.02, 0.05, 0.0];

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final p = Path();
    if (top) {
      p.moveTo(0, h * _wave.first);
      for (var i = 1; i < _wave.length; i++) {
        p.lineTo(w * (i / (_wave.length - 1)), h * _wave[i]);
      }
    } else {
      p.moveTo(0, 0);
      p.lineTo(w, 0);
    }
    if (bottom) {
      for (var i = _wave.length - 1; i >= 0; i--) {
        final offset = _wave[(_wave.length - 1 - i) % _wave.length];
        p.lineTo(w * (i / (_wave.length - 1)), h * (1.0 - offset));
      }
    } else {
      p.lineTo(w, h);
      p.lineTo(0, h);
    }
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant _TornClipper oldClipper) =>
      oldClipper.top != top || oldClipper.bottom != bottom;
}

class _DeckleClipper extends CustomClipper<Path> {
  const _DeckleClipper();

  static const _jags = [0.0, 0.03, 0.008, 0.026, 0.005, 0.032, 0.012, 0.024, 0.0];

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final n = _jags.length - 1;
    final p = Path()..moveTo(0, h * _jags[0]);
    for (var i = 1; i <= n; i++) {
      p.lineTo(w * (i / n), h * _jags[i]);
    }
    for (var i = 1; i <= n; i++) {
      p.lineTo(w * (1 - _jags[i]), h * (i / n));
    }
    for (var i = n - 1; i >= 0; i--) {
      p.lineTo(w * (i / n), h * (1 - _jags[n - i]));
    }
    for (var i = n - 1; i >= 0; i--) {
      p.lineTo(w * _jags[n - i], h * (i / n));
    }
    p.close();
    return p;
  }

  @override
  bool shouldReclip(covariant _DeckleClipper oldClipper) => false;
}
