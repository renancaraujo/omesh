import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 2 / 3;

// Everything is measured in units of the picture's width, so y runs to 1.5.
// The rings of the light go around a centre off the left edge. The whole
// picture sits [_drop] lower than the reference had it, so that the rim and
// the root of the flame come into the square tile.
const _ox = -0.25;
const _drop = 0.09;
const double _oy = 0.62 + _drop;

/// A smooth curve through [knots] (x ascending), straight past either end.
double _spline(List<(double, double)> knots, double x) {
  final n = knots.length;
  if (x <= knots.first.$1) {
    final (x0, y0) = knots[0];
    final (x1, y1) = knots[1];
    return y0 + (x - x0) * (y1 - y0) / (x1 - x0);
  }
  if (x >= knots.last.$1) {
    final (x0, y0) = knots[n - 2];
    final (x1, y1) = knots[n - 1];
    return y1 + (x - x1) * (y1 - y0) / (x1 - x0);
  }
  var i = 0;
  while (knots[i + 1].$1 < x) {
    i++;
  }
  double slope(int j) {
    final a = knots[math.max(j - 1, 0)];
    final b = knots[math.min(j + 1, n - 1)];
    return (b.$2 - a.$2) / (b.$1 - a.$1);
  }

  final (x0, y0) = knots[i];
  final (x1, y1) = knots[i + 1];
  final h = x1 - x0;
  final t = (x - x0) / h;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * y0 +
      (t3 - 2 * t2 + t) * h * slope(i) +
      (-2 * t3 + 3 * t2) * y1 +
      (t3 - t2) * h * slope(i + 1);
}

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

/// How far out along the ray at angle [a] it gets to where [outside] of the
/// point turns positive. Every ray here leaves each outline once, so
/// bisection finds that crossing. Rays that never cross are capped, smoothly,
/// at 3.
double _march(double a, double Function(double x, double y) outside) {
  final c = math.cos(a);
  final s = math.sin(a);
  double f(double t) => outside(_ox + t * c, _oy + t * s);

  var lo = 0.0;
  var hi = 20.0;
  if (f(hi) < 0) return 3;
  for (var i = 0; i < 25; i++) {
    final mid = (lo + hi) / 2;
    if (f(mid) < 0) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  final t = (lo + hi) / 2;
  return t <= 1.5 ? t : 1.5 + 1.5 * _tanh((t - 1.5) / 1.5);
}

/// How far the point ([x], [y]) is below [curve], measured across it.
double _below(double Function(double x) curve, double x, double y) {
  const e = 1e-4;
  final slope = (curve(x + e) - curve(x - e)) / (2 * e);
  return (y - curve(x)) / math.sqrt(1 + slope * slope);
}

/// The smaller of [a] and [b], rounded off where they are within [k].
double _smin(double a, double b, double k) {
  final h = math.max(k - (a - b).abs(), 0) / k;
  return math.min(a, b) - h * h * k / 4;
}

/// The larger of [a] and [b], rounded off where they are within [k].
double _smax(double a, double b, double k) => -_smin(-a, -b, k);

/// The lower edge of the band, where the dark ground begins.
double _edgeY(double x) => _drop + 0.69 + 0.72 * math.exp(-1.85 * x);

// The palette. Blues for the dome and the band, warm whites and oranges for
// the flame; blue only ever meets orange through white or pale yellow.
const _void = C(0xff05060f);
const _night = C(0xff060a1e);
const _dim = C(0xff0a1240);
const _deep = C(0xff0c1a5e);
const _navy = C(0xff142680);
const _blue = C(0xff1d40c4);
const _bright = C(0xff3f7fd8);
const _sky = C(0xff7fb0ea);
const _light = C(0xffb4d0f0);
const _ice = C(0xffe2edfa);
const _hot = C(0xfffffdf6);
const _cream = C(0xfffff0c4);
const _gold = C(0xfffcc84a);
const _orange = C(0xfff79a18);
const _core = C(0xffec6e0a);
const _amber = C(0xffdc5a06);
const _yellow = C(0xffeeb440);
const _pale = C(0xffd2cdb4);
const _mist = C(0xff98b2e2);
const _haze = C(0xff3e68cc);
const _dusk = C(0xff18307e);
const _soil = C(0xff020309);

final GalleryEntry swooshEntry = stillLayers(
  'Reentry',
  'Rings around a point off the left edge, each traced along two curves and '
      'rounded where they meet into a white nose; past the nose they run '
      'through gold and orange into blue haze. A second mesh along the '
      "band's lower edge falls through blue to black.",
  aspect: _aspect,
  (k) => [_glow(k), _ground()],
  knobs: const [
    Knob('Reach', 0.5),
    Knob('Flame', 0.5),
    Knob('Bloom', 0.5),
  ],
);

// How round the nose is: the two arms are blended over this much.
const _round = 0.14;

// The share of the flame's depth at which each flame ring sits, and the
// most it may be past the rim, which keeps the white to orange turn about a
// tenth of the picture wide however deep the flame gets.
const _flameAt = [
  (0.06, 0.025),
  (0.15, 0.06),
  (0.3, 0.12),
  (0.52, 1.0),
  (0.78, 1.0),
  (1.0, 1.0),
];

OMeshRect _glow(List<double> k) {
  final reach = (k[0] - 0.5) * 0.26;
  final rise = (k[1] - 0.5) * 0.12;
  // How far in from the nose the white and the bright blue reach.
  final bloom = lerpD(0.55, 1.6, k[2]);

  // The upper arm: the rim of the dark dome, running on down to the nose.
  double topY(double x) =>
      _drop +
      _spline(
        const [
          (-0.3, 0.36),
          (-0.12, 0.22),
          (0.0, 0.16),
          (0.1, 0.138),
          (0.2, 0.152),
          (0.3, 0.2),
          (0.42, 0.275),
          (0.55, 0.36),
          (0.65, 0.44),
          (0.76, 0.53),
          (0.85, 0.65),
          (0.93, 0.8),
          (1.03, 1.0),
          (1.3, 1.6),
        ],
        x - reach * smooth((x - 0.3) / 0.4),
      );

  // The lower arm: just under the band's lower edge, where the ground covers
  // it, lifting off the edge towards the nose.
  double lowY(double x) =>
      _edgeY(x) + 0.012 - 0.14 * smooth((x - 0.58 - reach) / 0.28);

  // The top of the flame: nearly level on the right, and tucked just under
  // the rim on the left, where there is no flame.
  double ceilY(double x) {
    final left = math.max(0.25 - x, 0);
    final level = _drop +
        0.33 -
        rise -
        0.075 * (1 - smooth((x - 0.4) / 0.6)) +
        2 * left * left;
    return _smin(level, topY(x) + 0.04, 0.06);
  }

  // One contour: the two arms moved [inTop] and [inLow] in towards the dome,
  // as distances across each arm, and joined around the nose with a
  // rounding of [round]. Measured across the arms, the rounding is as wide
  // on the steep upper arm as on the shallow lower one. [spread] widens the
  // band towards the left edge.
  double contour(
    double a,
    double inTop,
    double inLow,
    double round, {
    double spread = 0.3,
  }) =>
      _march(
        a,
        (x, y) => _smax(
          inTop - _below(topY, x, y),
          inLow * (1 + spread * smooth((0.45 - x) / 0.45)) + _below(lowY, x, y),
          round,
        ),
      );

  // The glow inside the rim: four contours set in from the arms by these
  // amounts, but never further out than a flattened ellipse around the
  // centre, which rounds the inner edge of the white nose.
  const inTop = [0.2, 0.13, 0.065, 0.025];
  const inLow = [0.36, 0.2, 0.11, 0.05];
  final tip = contour(0.07, 0, 0, _round);
  double cap(int i, double a) {
    // As far out as the nose, less a share of the bloom.
    final far = tip - const [0.5, 0.33, 0.19, 0.085][i] * bloom;
    final across = far * 0.6;
    final c = math.cos(a - 0.04) * across;
    final s = math.sin(a - 0.04) * far;
    return far * across / math.sqrt(c * c + s * s);
  }

  // The glow under the upper arm: thin over the crest, full from the root of
  // the flame on.
  double under(double a) => lerpD(0.15, 1, smooth((a + 0.7) / 0.5));

  // The rings, from the centre out:
  //   0         the centre, deep in the dark of the dome;
  //   1 to 4    the dome's glow, brightening towards the rim and the nose;
  //   5         the rim: the lit edge of the dome, and the white nose;
  //   6 to 11   the flame, from pale gold at the rim through a deep orange
  //             core to a yellow top edge (lying on the rim where there is
  //             no flame);
  //   12 to 15  the haze past the flame, pale, then blue, then navy;
  //   16        far outside the picture.
  // Each ray also notes how far the flame's top is past the rim ([over]) and
  // how deep the flame is drawn ([depth]).
  final cache = <double, ({List<double> r, double over, double depth})>{};
  ({List<double> r, double over, double depth}) ray(double a) =>
      cache.putIfAbsent(a, () {
        final rim = contour(a, 0, 0, _round);
        final over = _march(a, (x, y) => ceilY(x) - y) - rim;
        // Started smoothly, so the flame tapers into the rim without a kink,
        // and capped where the flame's top is out of the picture.
        final depth = _smin(_smax(over, 0, 0.08), 0.45, 0.15);
        final wide = smooth(depth / 0.2);
        final glow = [
          for (var i = 0; i < 4; i++)
            _smin(
              contour(
                a,
                inTop[i] * (i == 0 ? 1 : under(a)),
                inLow[i],
                0.2,
                spread: i == 0 ? 0 : 0.3,
              ),
              cap(i, a),
              0.2,
            ),
        ];
        // Keep the glow inside the rim, and in order.
        for (var i = 3; i >= 0; i--) {
          glow[i] = _smin(glow[i], (i == 3 ? rim : glow[i + 1]) - 0.006, 0.02);
        }
        final past = [
          lerpD(0.006, 0.04, wide),
          lerpD(0.02, 0.1, wide),
          lerpD(0.05, 0.21, wide),
          lerpD(0.14, 0.5, wide),
        ];
        final haze = [for (final p in past) rim + depth + 0.004 + p];
        return (
          r: [
            0,
            ...glow,
            rim,
            for (final (i, (share, most)) in _flameAt.indexed)
              rim + 0.0006 * (i + 1) + math.min(share * depth, most),
            ...haze,
            haze.last + 1.2,
          ],
          over: over,
          depth: depth,
        );
      });

  // The colour of every ring along the ray at angle [a].
  List<Color> colors(double a) {
    final (:r, :over, :depth) = ray(a);
    // How much flame there is along this ray, from none to a full one.
    final f = smooth((over + 0.01) / 0.05);
    final wide = smooth(depth / 0.2);
    // How lit the dome is on this side: dark under the crest, lit on the
    // right and along the band.
    final glow = smooth((a + 0.95) / 0.7);
    // Brighter blue from the nose on round the band than under the rim.
    final band = smooth((a + 0.15) / 0.3);
    // Overexposed around the nose.
    final nose = bell(a - 0.07, 0.15);
    // Along the band, light blue, whitening towards the nose.
    final near = smooth((0.8 - a) / 0.65);
    // The rim: faint over the crest, then blue, white from the root of the
    // flame to the nose, and light blue along the band.
    final rimT = smooth((a + 0.88) / 0.38);
    final rim = mix(
      ramp(const [_dim, _deep, _blue, _sky, _ice, _hot], rimT),
      mix(_light, _ice, near),
      smooth((a - 0.12) / 0.3) * (1 - nose),
    );
    // The deepest orange sits towards the right edge.
    final core = mix(_core, _amber, smooth((a + 0.3) / 0.25));
    // The haze past the rim: none over the crest, coming in before the
    // flame does, and brighter towards the top right corner.
    final hz = smooth((a + 0.85) / 0.45);
    final corner = smooth((a + 0.64) / 0.2);
    return [
      _night,
      // The glow. Under an unlit stretch of rim it is a thin blue, not grey.
      mix(_night, _deep, glow * (0.4 + 0.5 * band)),
      mix(_night, mix(_navy, _blue, band * (0.55 + 0.45 * nose)), glow),
      mix(mix(_night, _blue, 0.4 * rimT), _bright, glow),
      mix(
        mix(_night, mix(_blue, rim, 0.5), rimT),
        ramp(const [_sky, _light, _ice], math.max(nose, 0.5 * near)),
        glow,
      ),
      rim,
      // The flame.
      for (final c in [
        _cream,
        _gold,
        _orange,
        core,
        mix(core, _orange, 0.55),
        _yellow,
      ])
        mix(rim, c, f),
      // Past the flame: thin and close where the flame is thin, but always
      // through light blue, so the yellow never meets the dark directly.
      mix(mix(_void, _blue, 0.7 * rimT), mix(_mist, _pale, wide), f),
      mix(_void, mix(_haze, _mist, wide), hz),
      mix(_void, mix(_dusk, _haze, wide), hz),
      mix(_void, mix(_navy, _dusk, wide), hz * (0.5 + 0.5 * corner)),
      mix(_void, _navy, 0.8 * corner),
    ];
  }

  // Closest together through the root of the flame and round the nose.
  const angles = [
    -1.62, -1.3, -1.06, -0.88, -0.75, -0.65, -0.58, -0.52, -0.465, -0.41, //
    -0.355, -0.3, -0.245, -0.19, -0.135, -0.08, -0.03, 0.015, 0.055, 0.09,
    0.125, 0.165, 0.215, 0.285, 0.39, 0.56, 0.85, 1.2, 1.62,
  ];
  const start = -1.62;
  const sweep = 3.24;

  return polar(
    segments: angles.length - 1,
    rings: 17,
    start: start,
    sweep: sweep,
    us: [for (final a in angles) (a - start) / sweep],
    squash: _aspect,
    bg: _soil,
    space: OMeshColorSpace.lab,
    smoothColors: false,
    center: (_) => const Offset(_ox, _oy * _aspect),
    radius: (ring, a) => ray(a).r[ring],
    color: (ring, _, a) => colors(a)[ring],
  );
}

/// The band's lower edge and the dark ground under it: columns along the
/// edge, rows stepping down across it along its normal.
OMeshRect _ground() {
  const xs = [-0.15, 0.05, 0.25, 0.45, 0.62, 0.74, 0.84, 0.94, 1.15];
  const steps = [-0.025, 0.0, 0.016, 0.038, 0.064, 0.096, 0.14, 1.3];
  const from = -0.15;
  const to = 1.15;
  return surface(
    cols: xs.length,
    rows: steps.length,
    us: [for (final x in xs) (x - from) / (to - from)],
    // Linear, so that the fade in over the light stays clean: colours are
    // premultiplied, and a fade from clear in lab passes through grey.
    space: OMeshColorSpace.linear,
    smoothColors: false,
    at: (row, u) {
      final x = lerpD(from, to, u);
      final slope = (_edgeY(x + 1e-4) - _edgeY(x - 1e-4)) / 2e-4;
      final len = math.sqrt(1 + slope * slope);
      final s = steps[row];
      return Offset(x - slope / len * s, (_edgeY(x) + s / len) * _aspect);
    },
    color: (row, _, u) {
      final x = lerpD(from, to, u);
      // Under the nose the edge is lit by the flame; elsewhere by the band.
      final warm = smooth((x - 0.7) / 0.2);
      return switch (row) {
        // Clear above the edge, fading in over the light.
        0 => fade(_ice, 0),
        // A light hairline on the edge itself.
        1 => mix(const C(0xff98c0f2), const C(0xfffae0aa), warm),
        // Then falling off through blue to black.
        _ => const [
            C(0xff264ec6),
            C(0xff112278),
            C(0xff080e3a),
            C(0xff040616),
            _soil,
            _soil,
          ][row - 2],
      };
    },
  );
}
