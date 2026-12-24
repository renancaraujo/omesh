import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';

/// From the shadow out into the light: black, plum, hot pink, rose, pale.
const List<Color> _tones = [
  black,
  C(0xff250714),
  C(0xff5c1736),
  C(0xff962a5e),
  C(0xffd6407f),
  C(0xfffc5aa2),
  C(0xffff6dad),
  C(0xffff7eb8),
  C(0xffff95c7),
  C(0xffffaed4),
  C(0xffffc4e0),
  C(0xffffd2e7),
  C(0xffffd8ea),
];

/// A smooth curve through [_tones]: a cubic B-spline, so the slope of the
/// color never jumps and no stop shows up as a line.
Color _tone(double t) {
  final p = [_tones.first, _tones.first, ..._tones, _tones.last, _tones.last];
  final n = p.length - 3;
  final x = t.clamp(0.0, 1.0) * n;
  final i = math.min(x.floor(), n - 1);
  final u = x - i;
  final w = [
    (1 - u) * (1 - u) * (1 - u) / 6,
    (3 * u * u * u - 6 * u * u + 4) / 6,
    (-3 * u * u * u + 3 * u * u + 3 * u + 1) / 6,
    u * u * u / 6,
  ];
  double channel(double Function(Color c) of) => (w[0] * of(p[i]) +
          w[1] * of(p[i + 1]) +
          w[2] * of(p[i + 2]) +
          w[3] * of(p[i + 3]))
      .clamp(0.0, 1.0);
  return Color.from(
    alpha: 1,
    red: channel((c) => c.r),
    green: channel((c) => c.g),
    blue: channel((c) => c.b),
  );
}

/// The color [s] rings out from the shadow: black at 0, the hottest pink at
/// 2, then a climb to pale that slows all the way and never stops, so the
/// light field has no plateau to show an edge.
Color _glow(double s) {
  // Where the curve through [_tones] passes the hottest pink.
  const peak = 6 / 14;
  // How slowly the climb goes: it leaves the peak at the slope it came in.
  const tail = 2 * (1 - peak) / peak;
  if (s <= 2) return _tone(peak * math.max(s, 0) / 2);
  return _tone(peak + (1 - peak) * (1 - math.exp(-(s - 2) / tail)));
}

/// Where the rings sit, counted out from the shadow: close together where
/// the color turns fastest, then further apart as the climb to pale slows.
/// The last ring only has to lie past the far corner.
final List<double> _steps = [
  for (var i = 0; i <= 16; i++) i / 8,
  for (var i = 1; i <= 10; i++) 2 + i / 4,
  5.25,
  6.0,
  7.0,
  8.5,
  11.0,
  20.0,
];

/// Zero well below 0, [x] well above it, and a smooth bend between: how one
/// spacing of the rings gives way to the next without a crease.
double _ease(double x) => math.log(1 + math.exp(3 * x)) / 3;

final GalleryEntry quarterEntry = still(
  'Penumbra',
  'A fan of rings around the corner, one color each. Close together near '
      'the top they make a crisp black edge; further round they spread '
      'apart, so the same glow from black to hot pink to pale grows long '
      'and soft.',
  (k) {
    final radius = k[0];
    final softness = k[1];

    // 0 along the top edge, 1 down the left edge. Not capped at 1, so the
    // rings stay smooth across the left edge too.
    double side(double a) => math.max(0, a / (math.pi / 2));
    // How far apart the rings are, per step, in the three stretches of the
    // glow: across the edge of the black, across the dark halo beyond it,
    // and out over the light. Each widens towards the left edge.
    double edge(double a) =>
        0.04 +
        0.015 * softness +
        (0.09 + 0.04 * softness) * math.pow(side(a), 2.2);
    double halo(double a) =>
        0.04 +
        0.015 * softness +
        (0.37 + 0.16 * softness) * math.pow(side(a), 2.4);
    double light(double a) => 0.065 * (1 + 6 * math.pow(side(a), 4));

    double ringRadius(int ring, double a) {
      if (ring == 0) return 0;
      final s = _steps[ring - 1];
      final e = edge(a);
      final h = halo(a);
      // The ring 0.4 steps out, still all but black, sits on the circle of
      // [radius]; the eases add a little past that.
      return radius +
          e * (s - 0.4) +
          (h - e) * _ease(s - 1) +
          (light(a) - h) * _ease(s - 2);
    }

    // A column on each edge of the picture, and one just past it so no
    // border shows.
    const start = -0.08;
    const sweep = math.pi / 2 + 0.16;
    return polar(
      segments: 10,
      rings: _steps.length + 1,
      start: start,
      sweep: sweep,
      us: [
        0,
        for (var i = 0; i <= 8; i++) (i / 8 * math.pi / 2 - start) / sweep,
        1,
      ],
      smoothColors: false,
      center: (_) => Offset.zero,
      radius: ringRadius,
      color: (ring, _, __) => ring == 0 ? black : _glow(_steps[ring - 1]),
    );
  },
  knobs: const [
    Knob('Size', 0.65, min: 0.5, max: 0.8),
    Knob('Softness', 0.5),
  ],
);
