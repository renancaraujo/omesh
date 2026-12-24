import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Width over height of the picture.
const double _aspect = 9 / 16;

/// The hue of the light across the picture, left to right: a hint of teal
/// at the far left, then indigo, violet and purple.
const _hues = [
  C(0xff0a28e6),
  C(0xff2806ff),
  C(0xff6408ff),
  C(0xff8c06fa),
  C(0xffa008dc),
];

/// A level of light in a hue: black at 0, the pure hue at 0.5, white once
/// it burns out at 1.
Color _light(Color hue, double level) => ramp([black, hue, white], level);

/// Rings inside the rim, deepest first: their depth in picture widths, how
/// much of the light at the rim is left there, and how strongly Glow moves
/// them. The rings near the rim move most, so Glow widens the rim light
/// without pushing the faint tail much further in.
const _depths = [0.52, 0.38, 0.25, 0.14, 0.07, 0.03, 0.014];
const _glowAt = [0.0, 0.05, 0.12, 0.26, 0.45, 0.7, 0.95];
const _stretch = [0.15, 0.4, 0.6, 0.75, 0.9, 1.0, 1.0];

/// The lit rim of one sphere: the glow rings, the rim itself (two rows a
/// hair apart), then light spilling outwards over three more rows.
///
/// [kiss] is the turn from [facing] to where the rims cross. [reach] is how
/// far the light carries in from the rim; a [tail] under 1 pulls the faint
/// deep rings in, the deepest most. [heat] is how far the white runs along
/// the rim from each crossing.
OMeshRect _sphere({
  required Offset center,
  required double radius,
  required double facing,
  required double kiss,
  required double reach,
  double tail = 1,
  double heat = 1,
  Color? bg,
}) {
  // Distance along the rim from the nearer crossing, in picture widths:
  // negative in the lens between the two crossings, positive outside it.
  double along(double angle) => (turn(angle, facing).abs() - kiss) * radius;
  // The rim burns white for about a tenth of the width each side of a
  // crossing (less with less heat), and thickens right at it.
  double hot(double s) => 1 - smooth((s.abs() - 0.05 * heat) / 0.065);
  double core(double s) => bell(s, 0.03);
  // Light spills outwards across the lens, and in a short halo round each
  // crossing.
  double spread(double s) => s <= 0 ? 1 : 1 - smooth(s / 0.03);
  // Outside the lens the light dies away round the sphere, more slowly on
  // the violet side.
  double fall(double s, double x) => s <= 0
      ? 1
      : 0.2 * bell(s, 0.42) +
          0.8 * bell(s, lerpD(0.16, 0.27, x.clamp(0.0, 1.0)));

  double radiusOf(int ring, double angle) {
    final s = along(angle);
    final w = spread(s);
    return radius -
        switch (ring - _depths.length) {
          < 0 => _depths[ring] *
              (1 - (1 - tail) * _depths[ring] / _depths.first) *
              math.pow(reach, _stretch[ring]),
          0 => 0.0035 + 0.001 * core(s),
          1 => 0.0,
          2 => -0.0012 - 0.0006 * w,
          3 => -0.0025 - 0.0035 * w,
          _ => -0.004 - 0.016 * w,
        };
  }

  Color colorOf(int ring, double angle) {
    final s = along(angle);
    final x = center.dx + radius * math.cos(angle);
    final hue = ramp(_hues, (x + 0.1) / 1.2);
    final f = fall(s, x);
    final h = hot(s);
    final c = core(s);
    final inLens = s <= 0;
    if (ring < _depths.length) {
      final level = 0.5 * f * _glowAt[ring];
      // The ring nearest the rim warms up round a crossing as well.
      return _light(
        hue,
        ring < _depths.length - 1 ? level : lerpD(level, 0.52 + 0.16 * c, h),
      );
    }
    // The row just inside the hairline, the hairline, and what spills out
    // past it: all of them burn towards white near a crossing.
    final under = lerpD(
      inLens ? 0.68 : 0.5 * f,
      0.62 + 0.2 * heat + 0.12 * c,
      h,
    );
    final rim = lerpD(inLens ? 0.9 : 0.56 * f, 1, h);
    final spill = _light(
      hue,
      lerpD(inLens ? 0.62 : 0.56 * f, 0.7 + 0.15 * c, h),
    );
    final w = spread(s);
    return switch (ring - _depths.length) {
      0 => _light(hue, under),
      1 => _light(hue, rim),
      2 => fade(spill, 0.45 + 0.1 * w),
      3 => fade(spill, 0.06 + 0.1 * w),
      _ => fade(spill, 0),
    };
  }

  // Columns, as turns away from the seam: close together around the point
  // where the rims cross, wide apart round the back.
  double turnAt(double s) => kiss + s / radius;
  final lens = kiss * radius;
  final side = [
    turnAt(-math.min(0.085, 0.55 * lens)),
    turnAt(-math.min(0.03, 0.22 * lens)),
    kiss,
    for (final s in const [0.03, 0.065, 0.1, 0.15, 0.24, 0.4]) turnAt(s),
    math.max(1.45, turnAt(0.6)),
    math.pi * 0.75,
  ];
  final turns = [for (final a in side.reversed) -a, 0.0, ...side];

  return polar(
    segments: turns.length - 1,
    rings: _depths.length + 5,
    start: facing - math.pi * 0.75,
    sweep: math.pi * 1.5,
    us: [for (final a in turns) (a + math.pi * 0.75) / (math.pi * 1.5)],
    squash: _aspect,
    bg: bg,
    // Plain blends between rings, so the glow falls off along straight
    // segments instead of resting flat at each ring; and in plain RGB, so
    // the spill fades to clear without darkening what is under it.
    smoothColors: false,
    space: OMeshColorSpace.linear,
    center: (_) => center,
    radius: radiusOf,
    color: (ring, _, angle) => colorOf(ring, angle),
  );
}

final GalleryEntry kissEntry = stillLayers(
  'Kiss',
  'Two polar meshes, a sphere above and a sphere below drawn over it. Each '
      'rim is a hairline that burns white where the two cross, with light '
      'fading inwards from it.',
  (k) {
    const seam = 0.5;
    final overlap = 0.012 + k[0] * 0.036;
    final rTop = 0.66 * k[2];
    final rBottom = 0.74 * k[2];
    final cTop = seam + overlap / 2 - rTop * _aspect;
    final cBottom = seam - overlap / 2 + rBottom * _aspect;

    // Where the rims cross, in picture widths from the centre line.
    final gap = (cBottom - cTop) / _aspect;
    final along = (gap * gap + rTop * rTop - rBottom * rBottom) / (2 * gap);
    final half = math.sqrt(math.max(0.0, rTop * rTop - along * along));
    final reach = 0.4 + 0.9 * k[1];

    return [
      _sphere(
        center: Offset(0.5, cTop),
        radius: rTop,
        facing: math.pi / 2,
        kiss: math.asin(half / rTop),
        reach: reach,
        tail: 0.7,
        bg: black,
      ),
      _sphere(
        center: Offset(0.5, cBottom),
        radius: rBottom,
        facing: -math.pi / 2,
        kiss: math.asin(half / rBottom),
        reach: reach,
        heat: 0.4,
      ),
    ];
  },
  knobs: const [
    Knob('Overlap', 0.4),
    Knob('Glow', 0.65),
    Knob('Size', 1, min: 0.85, max: 1.5),
  ],
  aspect: _aspect,
);
