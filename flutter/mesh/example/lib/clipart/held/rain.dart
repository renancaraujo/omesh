import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Where the beam the rain falls through is hottest.
const _spotX = 0.5;
const _spotY = 0.58;

/// The picture opens a while into the rain.
const _start = 40.0;

/// From a dim streak to the overexposed head of a hot one.
const _palette = [
  C(0xff0b4a12),
  C(0xff1bb028),
  C(0xff4cf03e),
  C(0xffb8ff7c),
  C(0xfffffbd6),
];

/// The green every glow is made of.
const _green = C(0xff1fc02c);

/// How many streaks of each kind: faint far hairlines, nearer ones, soft
/// streaks with a halo, and the hot ones that linger in the beam.
const _far = 11;
const _near = 20;
const _soft = 3;
const _hot = 6;

/// One streak: a height, a half width and a color for each of its rows, top
/// to bottom. One with a halo also has the half width and the color of the
/// halo.
typedef _Streak = ({
  double x,
  List<double> ys,
  List<double> halves,
  List<C> colors,
  List<double> blooms,
  List<C> glows,
});

final GalleryEntry rainEntry = animatedLayers(
  'Phosphor',
  'Hairline streaks, each a bright column between two clear ones a hair '
      'apart, fading up the tail. A soft column of haze sets how bright each '
      'one is, and the ones that cross the middle overexpose and bloom.',
  (time, k) {
    final t = time + _start;
    final hot = [for (var i = 0; i < _hot; i++) _glint(i, t, k)];
    // A mesh is at most 40 columns wide and a hairline takes three, so the
    // near hairlines come in two meshes of ten.
    return [
      _haze(t),
      _rain([for (var i = 0; i < _far; i++) _hairline(i, t, k, far: true)]),
      _rain([for (var i = 0; i < _soft; i++) _softStreak(i, t, k)], halo: true),
      for (final from in const [0, 10])
        _rain([
          for (var i = from; i < from + 10; i++) _hairline(i, t, k, far: false),
        ]),
      _glow(t, hot, k),
      _rain(hot),
    ];
  },
  knobs: const [Knob('Heat', 0.6), Knob('Length', 0.6)],
  aspect: 9 / 16,
  tessellation: 3,
);

/// How long a tail is: the Length knob takes it from a drizzle of short
/// dashes to a curtain of long streaks.
double _length(List<double> k, int seed) =>
    lerpD(0.2, 1.2, k[1]) * lerpD(0.6, 1.3, hash(seed, 1));

/// How much of the beam falls on a streak with its head at ([x], [y]): a
/// broad column down the middle, brightest a little below the centre.
double _light(double x, double y) =>
    (0.15 + 0.85 * bell(x - _spotX, 0.2)) *
    (0.55 + 0.45 * bell(y - _spotY, 0.3));

/// How overexposed a head at ([x], [y]) gets. Heat widens the hot spot:
/// none at all at the bottom of the range, a wide blown-out core at the top.
double _heat(double x, double y, List<double> k) =>
    smooth(k[0] / 0.25) *
    bell(x - _spotX, lerpD(0.02, 0.08, k[0])) *
    bell(y - _spotY, lerpD(0.04, 0.12, k[0]));

/// A lane across the picture for [u] in -1..1, bunched towards the middle.
double _lane(double u, double spread) =>
    _spotX + spread * u.sign * math.pow(u.abs(), 1.35);

/// How far streak [id] is through a fall that takes [period] seconds, from
/// 0 to 1, and a seed that is new every fall.
(double, int) _fall(int id, double t, double period, double at) {
  final phase = t / period + at;
  final cycle = phase.floor();
  return (phase - cycle, id * 1009 + cycle);
}

/// A hairline that falls the whole way down at its own speed. It fades in
/// near the top, and leaves at the bottom or fades out before it gets
/// there. Far ones are fainter, slower and some are wide and soft.
_Streak _hairline(int i, double t, List<double> k, {required bool far}) {
  final n = far ? _far : _near;
  final id = far ? i : i + 100;
  final period = far ? lerpD(9, 13, hash(id, 2)) : lerpD(6, 9, hash(id, 2));
  final (p, seed) = _fall(id, t, period, hash(id, 3));
  final show = smooth(p / 0.12) * smooth((1 - p) / 0.15);
  final length = _length(k, seed);
  // Every hairline keeps to its own lane while it shows.
  final u = ((i * 7 % n) + 0.15 + 0.7 * hash(seed, 4)) / n * 2 - 1;
  final x = _lane(u, far ? 0.46 : 0.42);
  final from = lerpD(-0.1, 0.45, hash(seed, 6));
  final head = from + p * (lerpD(0.8, 1.1, hash(seed, 7)) + 0.5 * length);
  final own = hash(seed, 5);
  final lit = _light(x, head) * (0.45 + 0.55 * own);
  final heat = _heat(x, head, k);
  final color = ramp(_palette, 0.42 + 0.36 * lit + 0.12 * heat);
  final wide = far && i.isOdd;
  final alpha = show * lerpD(0.45, 1, lit) * (wide ? 0.4 : (far ? 0.7 : 1));
  final half = wide
      ? 0.004 + 0.004 * own
      : (far ? 0.001 + 0.0007 * own : 0.0013 + 0.0014 * own);
  return (
    x: x,
    ys: [head - length, head],
    halves: [half * 0.8, half],
    colors: [fade(color, 0), fade(color, alpha)],
    blooms: const [],
    glows: const [],
  );
}

/// A soft streak: a brighter core inside a wide, dim halo, as if it were
/// nearer and a little out of focus. Its head ends in a soft point.
_Streak _softStreak(int i, double t, List<double> k) {
  final id = i + 300;
  final (p, seed) = _fall(id, t, lerpD(6, 8, hash(id, 2)), i / _soft);
  final show = smooth(p / 0.15) * smooth((1 - p) / 0.2);
  final length = _length(k, seed) * 0.9;
  final u = (i + 0.2 + 0.6 * hash(seed, 4)) / _soft * 2 - 1;
  final x = _lane(u, 0.3);
  final from = lerpD(0, 0.3, hash(seed, 6));
  final head = from + p * (lerpD(0.8, 1, hash(seed, 7)) + 0.5 * length);
  final lit = _light(x, head);
  final color = ramp(_palette, 0.4 + 0.35 * lit);
  final alpha = show * lerpD(0.4, 0.9, lit);
  final core = lerpD(0.002, 0.0035, hash(seed, 5));
  final halo = core * lerpD(4, 6, hash(seed, 8));
  return (
    x: x,
    ys: [head - length, head, head + halo * 3],
    halves: [core * 0.7, core, core * 0.3],
    colors: [fade(color, 0), fade(color, alpha), fade(color, 0)],
    blooms: [halo * 0.7, halo, halo * 0.5],
    glows: [fade(_green, 0), fade(_green, alpha * 0.3), fade(_green, 0)],
  );
}

/// A streak that falls slowly through the hot spot, slowest in the middle,
/// so that a handful of them are always lit there. Its head overexposes and
/// ends in a point; the neck keeps the long tail green.
_Streak _glint(int i, double t, List<double> k) {
  final id = i + 200;
  final (p, seed) = _fall(id, t, 5.5, (i + 0.4 * hash(id, 3)) / _hot);
  final show = smooth(p / 0.12) * smooth((1 - p) / 0.15);
  final x = _spotX +
      ((i * 5 % _hot + 0.15 + 0.7 * hash(seed, 4)) / _hot - 0.5) *
          lerpD(0.07, 0.14, k[0]);
  final eased = p + 0.6 / tau * math.sin(tau * p);
  final head = _spotY +
      0.04 * (hash(seed, 9) - 0.5) +
      (eased - 0.5) * lerpD(0.22, 0.32, hash(seed, 6));
  final length = _length(k, seed) * 1.1;
  final own = 0.7 + 0.3 * hash(seed, 5);
  final heat = _heat(x, head, k) * own;
  final hot = ramp(_palette, 0.55 + 0.6 * heat);
  final neck = head - math.min(length * 0.5, lerpD(0.08, 0.14, hash(seed, 8)));
  return (
    x: x,
    ys: [head - length, neck, head, head + 0.012 + 0.018 * heat],
    halves: [0.0008, 0.0014, 0.002 + 0.0032 * heat, 0.0003],
    colors: [
      fade(_green, 0),
      fade(ramp(_palette, 0.45 + 0.1 * heat), show * 0.8),
      fade(hot, show),
      fade(hot, 0),
    ],
    blooms: const [],
    glows: const [],
  );
}

/// Streaks side by side in one mesh. Each is a bright column between two
/// clear ones a hair apart, or five columns with a [halo], and the patches
/// that join one streak to the next are clear all over. Colors run
/// straight across each patch, so a tail fades evenly up its length.
OMeshRect _rain(List<_Streak> all, {bool halo = false}) {
  final streaks = [...all]..sort((a, b) => a.x.compareTo(b.x));
  assert(
    streaks.every(
      (s) => s.ys.length == streaks.first.ys.length && s.blooms.isEmpty != halo,
    ),
    'streaks in one mesh share their rows and their kind',
  );
  final each = halo ? 5 : 3;
  final mid = each ~/ 2;
  return grid(
    each * streaks.length,
    streaks.first.ys.length,
    straight: true,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (c, r) {
      final s = streaks[c ~/ each];
      final side = c % each - mid;
      final off = side.abs() == 2 ? s.blooms[r] : s.halves[r];
      return (s.x + side.sign * off, s.ys[r]);
    },
    color: (c, r) {
      final s = streaks[c ~/ each];
      final side = (c % each - mid).abs();
      if (side == 0) return s.colors[r];
      if (side == 1 && halo) return s.glows[r];
      return fade(s.colors[r], 0);
    },
  );
}

/// The beam itself, seen on the rain that is out of focus: one smooth rise
/// to a peak a little below the middle, from black at the sides.
OMeshRect _haze(double t) {
  const xs = [0.02, _spotX, 0.98];
  const ys = [-0.05, _spotY, 1.05];
  const height = [0.22, 1.0, 0.5];
  final breath = 0.85 + 0.15 * noise(t * 0.2, 7);
  return grid(
    3,
    3,
    straight: true,
    bg: black,
    space: OMeshColorSpace.linear,
    at: (c, r) => (xs[c], ys[r]),
    color: (c, r) => fade(_green, c == 1 ? 0.3 * height[r] * breath : 0),
  );
}

/// The glow of the beam around the hot heads, in four rings: a yellow-white
/// point where the heads are, as bright as they are hot together, then pale
/// green, then the green of the beam, smeared up the way the rain falls.
/// Colors run straight from ring to ring, so the rings never show.
OMeshRect _glow(double t, List<_Streak> hot, List<double> k) {
  var weight = 0.0;
  var y = 0.0;
  var x = 0.0;
  for (final s in hot) {
    final w = s.colors[2].a * _heat(s.x, s.ys[2], k);
    weight += w;
    x += s.x * w;
    y += s.ys[2] * w;
  }
  final core = weight > 0.01
      ? Offset(x / weight, y / weight)
      : const Offset(_spotX, _spotY);
  final beam = Offset(
    _spotX + 0.02 * (noise(t * 0.17, 3) - 0.5),
    _spotY - 0.05 + 0.03 * (noise(t * 0.13, 4) - 0.5),
  );
  final burn = smooth(k[0] / 0.25) * math.min(1, weight / 2.5);
  final radii = [0.0, lerpD(0.012, 0.035, k[0]), 0.09, lerpD(0.16, 0.24, k[0])];
  final centers = [
    core,
    core.translate(0, -0.03),
    Offset.lerp(core, beam, 0.6)!.translate(0, -0.04),
    beam,
  ];
  const green = [0.42, 0.4, 0.3, 0.0];
  const white = [0.9, 0.5, 0.0, 0.0];
  return polar(
    segments: 8,
    rings: 4,
    squash: 0.5625 * 1.8,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    center: (ring) => centers[ring],
    radius: (ring, _) => radii[ring],
    color: (ring, _, __) => Color.lerp(
      fade(_green, green[ring] * (0.55 + 0.45 * k[0])),
      fade(ring == 0 ? _palette[4] : _palette[3], white[ring]),
      burn,
    )!,
  );
}
