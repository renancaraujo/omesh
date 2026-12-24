import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const _paper = C(0xfff1eadb);
const _ink = C(0xff121310);
const _red = C(0xffe3351a);
const _coral = C(0xffec5130);
const _salmon = C(0xffee6e50);

/// Unit squircle radius at [a]; [p] blends from a circle (0) to a square-ish
/// shape (1).
double _squircle(double a, double p) {
  final c = math.cos(a);
  final s = math.sin(a);
  final r = math.pow(c * c * c * c + s * s * s * s, -0.25).toDouble();
  return lerpD(1, r, p);
}

/// A closed blob of [color]: rings of a squircle around [center], scaled by
/// [scales]. The last ring is clear, so the blob fades out to it.
OMeshRect _blob({
  required Offset center,
  required double hw,
  required double up,
  required double down,
  required List<double> scales,
  required Color color,
  double lean = 0,
  double square = 0.3,
  Color? bg,
}) {
  return surface(
    cols: 17,
    rows: scales.length,
    closed: true,
    bg: bg,
    space: OMeshColorSpace.linear,
    at: (ring, u) {
      final a = tau * u;
      final r = _squircle(a, square) * scales[ring];
      final s = math.sin(a);
      final y = center.dy + r * s * (s < 0 ? up : down);
      return Offset(
        center.dx + r * math.cos(a) * hw + lean * (y - center.dy),
        y,
      );
    },
    color: (ring, _, __) => ring == scales.length - 1 ? fade(color, 0) : color,
  );
}

/// A shadow shaped like a long drop around a [spine] from the first of [ys]
/// to the last.
///
/// Four rings go around its outline: the spine, an inner ring as dark as the
/// spine, a ring a hair inside the outline, and the outline. Down the right
/// side and round the bottom of the tip the third ring keeps the darkness
/// ([crisp] of it), which makes a crisp edge; everywhere else it is clear,
/// so the shadow fades out across its width. The two halves overlap a hair
/// along the spine, where both are fully dark, so no seam opens there.
OMeshRect _shadow({
  required double Function(double y) spine,
  required double Function(double y) right,
  required double Function(double y) left,
  required double Function(double y) crisp,
  required double Function(double y) core,
  required List<double> ys,
  required double tip,
  required double drip,
  required double crown,
  double dip = 0.012,
  double near = 0.5,
  double alpha = 1,
}) {
  final top = ys.first;
  final bottom = ys.last;
  const overlap = 0.003;
  Offset along(double y) {
    const d = 0.001;
    return Offset((spine(y + d) - spine(y - d)) / (2 * d), 1);
  }

  // The four parts of the outline get shares of u that keep it moving at
  // about the same speed across each join, so it does not kink there. The
  // rounded end turns quickly at first (the tight crisp quarter) and slowly
  // at the end (the wide soft sweep).
  final turn = 2 * drip / (tip + drip);
  final length = (bottom - top) * 1.1;
  final side = 1 / (2 + math.pi * (tip * turn + crown) / length);
  final knots = [
    0.0,
    side,
    side * (1 + math.pi * tip * turn / length),
    1 - side * math.pi * crown / length,
    1.0,
  ];
  double toS(double u) {
    final w = u - u.floorToDouble();
    for (var i = 0; i < 4; i++) {
      if (w <= knots[i + 1]) {
        return i + (w - knots[i]) / (knots[i + 1] - knots[i]);
      }
    }
    return 4;
  }

  double toU(double s) {
    final i = math.min(s.floor(), 3);
    return knots[i] + (s - i) * (knots[i + 1] - knots[i]);
  }

  // Station s runs 0..4 clockwise from the top: right side, rounded end,
  // left side, crown. Each gives the outline, the inner end of the patch
  // (on the spine), how far towards the outline the inner ring sits, and
  // how much darkness the outline keeps.
  (Offset, Offset, double, double) station(double u) {
    final s = toS(u);
    if (s <= 1) {
      final y = lerpD(top, bottom, s);
      final p = Offset(spine(y), y);
      final q = p - const Offset(overlap, 0);
      return (p + Offset(right(y), 0), q, near, crisp(y));
    }
    if (s <= 3 && s > 2) {
      final y = lerpD(bottom, top, s - 2);
      final p = Offset(spine(y), y);
      final q = p + const Offset(overlap, 0);
      return (p - Offset(left(y), 0), q, core(y), 0.0);
    }
    final end = s <= 2;
    final y = end ? bottom : top;
    final p = Offset(spine(y), y);
    final double r;
    final double h;
    final double inner;
    final double phi;
    final double keep;
    if (end) {
      // A tight quarter turn on the crisp side, then a wide soft sweep.
      final t = s - 1;
      final g = turn * t + (1 - turn) * t * t;
      final f = smooth((g - 0.5) / 0.5);
      phi = math.pi * g;
      r = lerpD(right(y), left(y), f);
      h = lerpD(tip, drip, f);
      inner = lerpD(near, core(y), f);
      // Past the bottom of the tip the edge lets go.
      keep = crisp(y) * (1 - smooth((g - 0.5) / 0.3));
    } else {
      // The crown fades straight from the end of the spine.
      final f = smooth(s - 3);
      phi = math.pi * (s - 2);
      r = lerpD(left(y), right(y), f);
      h = crown;
      final sin = math.sin(phi);
      inner = lerpD(core(y), near, f) * (1 - 0.6 * sin * sin);
      keep = 0;
    }
    final down = along(y) * math.sin(phi);
    final o = p + Offset(math.cos(phi) * r, 0) + down * h;
    // The spine runs on a little into each end and back, so that no patch
    // has to shrink to a point.
    final q =
        p - Offset(overlap * math.cos(phi), 0) + down * math.min(h * 0.5, dip);
    return (o, q, inner, keep);
  }

  final span = bottom - top;
  return surface(
    cols: ys.length * 2 + 9,
    rows: 4,
    closed: true,
    us: [
      for (final y in ys) toU((y - top) / span),
      for (final t in const [0.25, 0.5, 0.62, 0.75, 0.88]) toU(1 + t),
      for (final y in ys.reversed) toU(2 + (bottom - y) / span),
      for (final t in const [0.25, 0.5, 0.75]) toU(3 + t),
      1,
    ],
    space: OMeshColorSpace.linear,
    at: (ring, u) {
      final (o, p, inner, keep) = station(u);
      // Where the edge is not crisp, the third ring stands further off the
      // outline, so the two never cross.
      final rim = (0.004 + 0.012 * (1 - keep)) / (p - o).distance;
      return switch (ring) {
        0 => p,
        1 => Offset.lerp(p, o, inner)!,
        2 => Offset.lerp(o, p, math.min(rim, 0.5 * (1 - inner)))!,
        _ => o,
      };
    },
    color: (ring, _, u) {
      final (_, _, _, keep) = station(u);
      final k = switch (ring) { 0 || 1 => 1.0, 2 => keep, _ => 0.0 };
      return fade(_ink, alpha * k);
    },
  );
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

final GalleryEntry inkBloomEntry = stillLayers(
  'Ink Bloom',
  'Soft red blobs on cream under a black shadow made of rings around an '
      'S-shaped spine. Down one side the last two rings sit a hair apart, so '
      'the edge is crisp; on the other they spread wide and it fades.',
  (k) {
    final amp = 0.05 + 0.07 * k[0];
    final feather = 0.7 + k[1] * 0.6;

    // The crisp edge of the shadow.
    double edge(double y) {
      final x = 0.555 - 0.3 * (y - 0.52) - amp * _tanh((y - 0.52) / 0.06);
      return 0.5 + (x - 0.5) * 0.85;
    }

    // The darkest line runs just inside the edge.
    const inset = 0.025;
    double spine(double y) => edge(y) - inset;
    double reach(double y) =>
        (0.16 + 0.11 * smooth((y - 0.45) / 0.35)) *
        feather *
        (1 - 0.4 * smooth((y - 0.74) / 0.12));
    // Lower down, more of that reach is solid black.
    double core(double y) => 0.08 + 0.07 * smooth((y - 0.6) / 0.2);

    const ys = [0.42, 0.47, 0.51, 0.55, 0.59, 0.64, 0.7, 0.77, 0.84];
    final shadow = _shadow(
      spine: spine,
      right: (_) => inset,
      left: reach,
      crisp: (y) => smooth((y - 0.42) / 0.07),
      core: core,
      ys: ys,
      tip: 0.035,
      drip: 0.09,
      crown: 0.18,
    );
    final haze = _shadow(
      spine: spine,
      right: (y) => inset + 0.02 + 0.14 * smooth((y - 0.55) / 0.25),
      left: (y) => reach(y) + 0.04 + 0.14 * (1 - smooth((y - 0.6) / 0.2)),
      crisp: (_) => 0,
      core: (_) => 0.08,
      ys: ys,
      tip: 0.07,
      drip: 0.1,
      crown: 0.16,
      // Its spine stays under the black of the main shadow.
      dip: 0.003,
      near: 0.2,
      alpha: 0.55,
    );

    return [
      // A wide coral glow under the tall bloom.
      _blob(
        center: const Offset(0.43, 0.42),
        hw: 0.21,
        up: 0.28,
        down: 0.3,
        lean: -0.08,
        scales: const [0, 0.85, 1.5],
        square: 0.6,
        bg: _paper,
        color: _coral,
      ),
      // The tall bloom.
      _blob(
        center: const Offset(0.4, 0.46),
        hw: 0.17,
        up: 0.26,
        down: 0.28,
        lean: -0.08,
        scales: const [0, 0.45, 1.1],
        square: 0.6,
        color: _red,
      ),
      // The lobe on the far side of the edge.
      _blob(
        center: const Offset(0.62, 0.58),
        hw: 0.2,
        up: 0.25,
        down: 0.13,
        lean: -0.3,
        scales: const [0, 0.45, 1.4],
        color: _salmon,
      ),
      _blob(
        center: const Offset(0.64, 0.61),
        hw: 0.13,
        up: 0.13,
        down: 0.09,
        lean: -0.3,
        scales: const [0, 0.4, 1.2],
        color: _red,
      ),
      haze,
      shadow,
    ];
  },
  aspect: 9 / 16,
  knobs: const [Knob('Sway', 0.65), Knob('Feather', 0.5)],
);
