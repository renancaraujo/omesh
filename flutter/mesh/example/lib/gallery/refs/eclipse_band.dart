import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 9 / 16;
const _ground = C(0xff18030a);

// Everything below is measured in picture widths: x runs 0..1 across and
// y runs 0..16/9 down, so a circle is a circle.
Offset _w(double x, double y) => Offset(x, y * _aspect);

// The band climbs at this angle from the horizontal, up and to the right.
const _bandAngle = 1.0385;

// The band's colours across its width, from its upper-left edge to its
// lower-right one, by distance from the orange line. The band's own
// background fills the rest of the picture with the ground.
const _spectrum = <(double, C)>[
  (-0.145, _ground),
  (-0.123, C(0xff5f0206)),
  (-0.105, C(0xff9f060b)),
  (-0.085, C(0xffb80a13)),
  (-0.064, C(0xffe7140e)),
  (-0.047, C(0xfffe3611)),
  (-0.023, C(0xfffd5e19)),
  (0, C(0xfffd8c34)),
  (0.018, C(0xfffda345)),
  (0.035, C(0xfff8be62)),
  (0.053, C(0xffd7d583)),
  (0.070, C(0xffa6dd96)),
  (0.088, C(0xff74dda5)),
  (0.105, C(0xff3fdbb8)),
  (0.125, C(0xff12d8cc)),
  (0.145, C(0xff03c6d1)),
  (0.163, C(0xff01a9be)),
  (0.180, C(0xff018baa)),
  (0.198, C(0xff026c9a)),
  (0.215, C(0xff01548e)),
  (0.233, C(0xff004080)),
  (0.268, C(0xff00236b)),
  (0.303, C(0xff001558)),
  (0.380, C(0xff020b3d)),
  (0.416, C(0xff10061c)),
  (0.455, _ground),
];

// A point on the band: [s] across it from the orange line (down and to the
// right), [t] along it (up and to the right). The band bows a little, like
// a beam seen through a lens, and its warm side swells out beside the disc.
Offset _onBand(double s, double t) {
  final dx = math.cos(_bandAngle);
  final dy = -math.sin(_bandAngle);
  final swell = 0.035 * bell(t + 0.68, 0.13) * (1 - smooth(s / 0.1));
  final b = s + 0.045 * (t + 0.45) * (t + 0.45) - 0.009 - swell;
  return _w(0.6264 - dy * b + dx * t, 0.4076 + dx * b + dy * t);
}

OMeshRect _band() => surface(
      cols: 5,
      rows: _spectrum.length,
      // Columns bunch up where the band swells.
      us: const [0, 0.311, 0.409, 0.507, 1],
      smoothColors: false,
      bg: _ground,
      at: (row, u) => _onBand(_spectrum[row].$1, lerpD(-1.6, 0.65, u)),
      color: (row, _, __) => _spectrum[row].$2,
    );

const _cx = 0.497;
const _cy = 0.897;

// [top] drawn over [bottom], as one colour.
Color _over(Color top, Color bottom) {
  final a = top.a + bottom.a * (1 - top.a);
  if (a == 0) return fade(top, 0);
  double ch(double t, double b) => (t * top.a + b * bottom.a * (1 - top.a)) / a;
  return Color.from(
    alpha: a,
    red: ch(top.r, bottom.r),
    green: ch(top.g, bottom.g),
    blue: ch(top.b, bottom.b),
  );
}

// The corona's colour going round the disc, every 30 degrees from 3
// o'clock, clockwise: next to the rim, cyan along the band and cream and
// mint where it meets the warm side of the band.
const _coronaInner = [
  C(0xff1ec8c0),
  C(0xff14c0b4),
  C(0xff10b8b8),
  C(0xff20c0b0),
  C(0xff06f4f0),
  C(0xfff0f8a8),
  C(0xff9cf0a8),
  C(0xff3ce0a8),
  C(0xff3cd8a8),
  C(0xffa2ecb4),
  C(0xff12f0e8),
  C(0xff22bca8),
];

// And where it fades out: blue over the navy on the right, warm over the
// band's warm side at 8 o'clock, teal over the dark at 9 to 11.
const _coronaOuter = [
  C(0xff0c63a8),
  C(0xff0a5c9c),
  C(0xff0a6aa0),
  C(0xff10c0c8),
  C(0xff06e0e0),
  C(0xfff8c878),
  C(0xff70d8a0),
  C(0xff10b48c),
  C(0xff10b48c),
  C(0xff9ce0a0),
  C(0xff06e0e0),
  C(0xff0c80a8),
];

OMeshRect _corona(double r, double reach) {
  const inside = C(0xff17040a);
  const cream = C(0xffe8fcc4);
  // The inner limb is lit from the lower left.
  double limb(double a) =>
      math.pow(math.max(0, math.cos(a - math.pi * 0.75)), 1.5).toDouble();
  // How far the halo reaches at each angle. It is lopsided: furthest at
  // about 8 o'clock, just to the warm side of the band's lower half, well
  // round to the right, and least at 10 to 11 o'clock.
  const down = math.pi - _bandAngle;
  final size = lerpD(0.3, 1.75, reach);
  double spread(double a) =>
      size *
      (0.55 +
          1.0 * bell(turn(a, down + 0.4), 0.55) +
          0.65 * bell(turn(a, down - 2.1), 1.2));
  // The halo's colour [f] of the way out, 0 at the rim and 1 at its edge.
  Color glow(double a, double f) =>
      mix(loop(_coronaInner, a / tau), loop(_coronaOuter, a / tau), f);
  // A strong corona keeps its light further out and burns towards cream.
  final burn = 0.6 + 0.8 * reach;
  final overexposed = 0.7 * smooth((reach - 0.4) / 0.6);
  const halo = [0.008, 0.03, 0.055, 0.085, 0.125, 0.18];
  const alpha = [0.95, 0.82, 0.48, 0.17, 0.04, 0.0];
  double haloAlpha(int i) => 1 - math.pow(1 - alpha[i], burn).toDouble();
  // From 9 to 11:30 the halo also hides the red side of the band behind
  // it, so it fades into dark there; above that the band's red edge runs
  // on down towards the rim. A faint corona hides little.
  final hide = smooth(reach / 0.5);
  double shadow(double a) =>
      hide * smooth((1 - turn(a, math.pi + 0.6).abs()) / 0.4);
  const depth = [1.0, 1.0, 0.95, 0.9, 0.5, 0.0];
  Color haze(int i, double a) => _over(
        fade(
          mix(glow(a, i / 5), cream, overexposed * (5 - i) / 5),
          haloAlpha(i),
        ),
        fade(_ground, depth[i] * shadow(a)),
      );

  return polar(
    segments: 24,
    rings: 13,
    start: 0.07,
    squash: _aspect,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    center: (_) => _w(_cx, _cy),
    radius: (ring, a) => switch (ring) {
      // The interior.
      0 => 0,
      1 => r - 0.05,
      // The inner limb light, then the hard rim: two rows a hair apart,
      // dark and then cream, and a short cream bloom.
      2 => r - 0.022,
      3 => r - 0.007,
      4 => r - 0.0015,
      5 => r + 0.003,
      6 => r + 0.007 + 0.006 * limb(a),
      // The halo, out to where it has faded away.
      _ => r + 0.014 + halo[ring - 7] * spread(a),
    },
    color: (ring, _, a) => switch (ring) {
      0 || 1 => inside,
      // Teal-navy where the limb is lit, black elsewhere.
      2 => mix(inside, const C(0xff013962), limb(a)),
      3 => mix(inside, const C(0xff0290ad), limb(a)),
      4 => mix(const C(0xff1d1313), const C(0xff15b3bf), limb(a)),
      // Overexposed cream.
      5 => const C(0xfffbfee0),
      6 => const C(0xffeefdc8),
      7 => fade(mix(glow(a, 0), cream, 0.6 + 0.3 * reach), haloAlpha(0)),
      _ => haze(ring - 7, a),
    },
  );
}

final GalleryEntry eclipseBandEntry = stillLayers(
  'Occultation',
  'A band of slanted rows, coloured red to blue across its width, and in '
      'front of it a round mesh: a black disc, a hairline rim, and a corona '
      'that reaches furthest down the band.',
  (k) {
    final r = 0.2 + k[0] * 0.08;
    return [
      _band(),
      _corona(r, k[1]),
    ];
  },
  knobs: const [
    Knob('Size', 0.53),
    Knob('Corona', 0.5),
  ],
  aspect: _aspect,
);
