import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 3 / 4;
const _center = Offset(0.46, 0.585);
const double _rad = math.pi / 180;

const _night = C(0xff01020a);
const _navy = C(0xff0a1250);
const _royal = C(0xff2236d0);
const _azure = C(0xff4f7dff);
const _sky = C(0xff8fd4ff);
const _ice = C(0xffeef4ff);
const _cyan = C(0xff9af4ff);
const _teal = C(0xff1d8aa6);
const _lilac = C(0xffc4acff);
const _violet = C(0xff8452ff);
const _pink = C(0xffff7cc0);
const _blush = C(0xffffc4e2);
const _mint = C(0xff78e8bc);

/// One ray: the way it points in degrees (0 is right, 90 is down), half
/// its width in degrees, how bright its core is, where it starts and where
/// it has died (in widths of the picture from the middle), and how far its
/// axis passes beside the middle. A ray with flank colors has a thin row of
/// each along its edges; a [bold] one also has a column either side of its
/// core that dims sooner, so a thin white streak runs down its middle. A
/// ray with neither is a soft streak. Rays on a higher [layer] are drawn
/// over the lower ones; on one layer, neighbors are far enough apart never
/// to touch.
class _Ray {
  const _Ray(
    this.deg,
    this.w,
    this.lum,
    this.start,
    this.end, {
    this.layer = 0,
    this.off = 0,
    this.mid = _sky,
    this.far = _azure,
    this.left,
    this.right,
    this.bold = false,
  });

  final double deg;
  final double w;
  final double lum;
  final double start;
  final double end;
  final double off;
  final Color mid;
  final Color far;
  final Color? left;
  final Color? right;
  final bool bold;
  final int layer;
}

/// The rays, in order around the middle.
const _all = <_Ray>[
  _Ray(8, 3, 1, 0.05, 0.38, off: 0.004, mid: _lilac, far: _violet),
  _Ray(
    54,
    10,
    2.2,
    0.045,
    0.65,
    off: -0.006,
    mid: _lilac,
    far: _violet,
    left: _violet,
    right: _pink,
    bold: true,
  ),
  _Ray(70, 3.5, 0.65, 0.05, 0.4, layer: 1),
  _Ray(101, 6, 1.5, 0.04, 0.85, off: 0.008, left: _mint, right: _pink),
  _Ray(108, 1.8, 1.1, 0.05, 0.6, layer: 1, mid: _cyan, far: _teal),
  _Ray(124, 1.8, 3.4, 0.01, 0.95, layer: 2, mid: _ice, far: _sky),
  _Ray(
    133,
    11,
    2.6,
    0.035,
    0.85,
    off: 0.005,
    mid: _lilac,
    far: _violet,
    left: _pink,
    right: _mint,
    bold: true,
  ),
  _Ray(148, 3.5, 0.65, 0.06, 0.38, layer: 1),
  _Ray(179, 5, 1.6, 0.05, 0.55, off: -0.01, left: _cyan, right: _violet),
  _Ray(193, 3, 0.75, 0.05, 0.32, layer: 1),
  _Ray(231, 6, 2.2, 0.03, 1.1, off: 0.004, left: _mint, right: _violet),
  _Ray(242, 2, 3.6, 0.015, 1.15, layer: 2, mid: _ice, far: _sky),
  _Ray(
    253,
    14,
    3,
    0.03,
    1.2,
    layer: 1,
    off: -0.004,
    mid: _blush,
    far: _violet,
    left: _cyan,
    right: _pink,
    bold: true,
  ),
  _Ray(283, 3.5, 0.45, 0.06, 0.36, far: _teal),
  _Ray(
    338,
    11,
    2.8,
    0.04,
    1.1,
    layer: 1,
    off: 0.006,
    far: _violet,
    left: _violet,
    right: _pink,
    bold: true,
  ),
  _Ray(348, 1.7, 3.2, 0.02, 0.8, layer: 2, mid: _ice, far: _sky),
];

/// The haze under the rays: how bright it is toward each direction, and
/// its color away from the middle.
const _haze = <(double, double, Color)>[
  (0, 0.6, _royal),
  (30, 0.25, _royal),
  (55, 0.7, _royal),
  (85, 0.3, _royal),
  (110, 0.8, _royal),
  (140, 0.6, _royal),
  (180, 0.6, _royal),
  (210, 0.3, _royal),
  (245, 0.9, _royal),
  (285, 0.2, _teal),
  (320, 0.3, _teal),
];

/// Light of a [tint] at a strength [i]: past 1 it burns out to white, and
/// as it dims it goes through sky and azure to navy, staying opaque down to
/// two thirds, so a fading ray turns a deeper blue instead of going grey.
Color _light(Color tint, double i) => i <= 1
    ? fade(ramp([_navy, _royal, _azure, _sky, tint], i), 1.5 * i)
    : mix(tint, white, i - 1);

/// A wave between 0 and 1 for a ray [id], at its own pace and phase.
double _wave(int id, int slot, double t, double pace) =>
    0.5 +
    0.5 *
        math.sin(
          t * pace * (0.75 + 0.5 * hash(id, slot)) + tau * hash(id, slot + 9),
        );

/// The slope at column [i] of a monotone cubic through the column angles
/// [turn] of a full ring.
///
/// surface() measures each ring's tangent from `at`, so the curve between
/// columns decides how a ring bends. Taking the slope as the harmonic mean
/// of the two gaps beside a column keeps every bezier handle shorter than
/// the nearer gap: a flank a degree from its core, beside a gap of thirty,
/// never loops back over the core, which a plain average slope would do.
double _slope(List<double> turn, int i) {
  final n = turn.length;
  final before = turn[i] - (i == 0 ? turn[n - 1] - 360 : turn[i - 1]);
  final after = (i == n - 1 ? turn[0] + 360 : turn[i + 1]) - turn[i];
  return before > 0 && after > 0 ? 2 * before * after / (before + after) : 0;
}

/// The angle on that monotone cubic at [x] columns around the ring.
double _along(List<double> turn, List<double> slopes, double x) {
  final n = turn.length;
  final f = x - x.floorToDouble();
  final i = x.floor() % n;
  final j = (i + 1) % n;
  final f2 = f * f;
  final f3 = f2 * f;
  return (2 * f3 - 3 * f2 + 1) * turn[i] +
      (f3 - 2 * f2 + f) * slopes[i] +
      (3 * f2 - 2 * f3) * (turn[j] + (j == 0 ? 360 : 0)) +
      (f3 - f2) * slopes[j];
}

/// One column of a round mesh: the way it points, how far beside the
/// middle its line passes, how far out each of its four rings sits, and its
/// color on each ring.
typedef _Column = (double, Offset, List<double>, List<Color>);

/// The columns of one ray at time [t].
List<_Column> _columns(_Ray ray, int id, double t, List<double> k) {
  final reach = k[0];
  final hollow = k[1];
  final fringe = k[2];
  // Each ray breathes on its own: brighter and dimmer, wider and narrower,
  // longer and shorter, and leaning a few degrees either way.
  final lum = ray.lum *
      (0.55 + 0.35 * _wave(id, 1, t, 0.6) + 0.25 * _wave(id, 2, t, 1.1));
  final w = ray.w * (0.88 + 0.24 * _wave(id, 3, t, 0.3));
  final deg = ray.deg + 2.5 * (2 * _wave(id, 4, t, 0.17) - 1);
  final grow = 0.8 + 0.35 * _wave(id, 5, t, 0.4);
  final r0 = 0.8 * ray.start * hollow;
  final r1 = r0 + 0.07;
  final r3 = math.max(r1 + 0.12, ray.end * reach * grow);
  final radii = [r0, r1, lerpD(r1, r3, 0.35), r3];
  final a = deg * _rad;
  // Across the ray, in widths of the picture.
  final across = Offset(-math.sin(a), math.cos(a) * _aspect);
  // A ray is already this wide where it starts, so it leaves the middle
  // as a soft beam instead of from a point.
  final root = 0.003 + 0.0022 * w;
  _Column at(double s, List<Color> colors) =>
      (deg + s * w, across * (ray.off + s * root), radii, colors);

  final core = [
    fade(_ice, 0),
    _light(_ice, lum),
    _light(ray.mid, math.min(0.9, lum * 0.3)),
    fade(ray.far, 0),
  ];
  final edge = [
    fade(_azure, 0),
    fade(_azure, 0),
    fade(_royal, 0),
    fade(_royal, 0),
  ];
  final left = ray.left;
  final right = ray.right;
  if (left == null || right == null) {
    return [at(-1.7, edge), at(0, core), at(1.7, edge)];
  }
  // A flank: whitish near the middle, its own hue further out.
  final sat = 0.45 + 0.5 * fringe;
  List<Color> flank(Color hue) => [
        fade(hue, 0),
        mix(_light(_ice, lum * 0.9), hue, 0.25 * sat),
        fade(mix(hue, white, 0.15), math.min(1, lum * 0.45) * sat),
        fade(hue, 0),
      ];
  if (!ray.bold) {
    final f = 0.45 + 0.15 * fringe;
    return [
      at(-1.3, edge),
      at(-f, flank(left)),
      at(0, core),
      at(f, flank(right)),
      at(1.3, edge),
    ];
  }
  final inner = [
    fade(_ice, 0),
    _light(_ice, lum * 0.6),
    _light(ray.mid, math.min(0.75, lum * 0.24)),
    fade(ray.far, 0),
  ];
  final i = 0.42 - 0.14 * fringe;
  return [
    at(-1.2, edge),
    at(-0.6, flank(left)),
    at(-i, inner),
    at(0, core),
    at(i, inner),
    at(0.6, flank(right)),
    at(1.2, edge),
  ];
}

/// A closed mesh of [columns] around the middle, four rings deep. Between
/// two columns the angle follows the monotone cubic and the rings and the
/// offset ease from one column's to the next.
OMeshRect _ring(List<_Column> columns, {Color? bg}) {
  final n = columns.length;
  final turn = [for (final c in columns) c.$1];
  final slopes = [for (var i = 0; i < n; i++) _slope(turn, i)];
  return surface(
    cols: n + 1,
    rows: columns.first.$3.length,
    closed: true,
    bg: bg,
    space: OMeshColorSpace.linear,
    at: (ring, u) {
      final x = u * n;
      final i = x.floor() % n;
      final j = (i + 1) % n;
      final ease = smooth(x - x.floorToDouble());
      final a = _along(turn, slopes, x) * _rad;
      final r = lerpD(columns[i].$3[ring], columns[j].$3[ring], ease);
      final off = Offset.lerp(columns[i].$2, columns[j].$2, ease)!;
      return _center + off + Offset(r * math.cos(a), r * math.sin(a) * _aspect);
    },
    color: (ring, col, _) => columns[col].$4[ring],
  );
}

/// The rays on one [layer]. The rays go in three meshes so that neighbors
/// can lean into each other and overlap; within one mesh a ray and the next
/// are far enough apart never to touch, however they lean and breathe. The
/// patches between two rays are clear at all four corners: near the middle,
/// where the wide roots of two rays cross, such a patch folds, which shows
/// nothing.
OMeshRect _rays(int layer, double t, List<double> k) => _ring([
      for (var i = 0; i < _all.length; i++)
        if (_all[i].layer == layer) ..._columns(_all[i], i, t, k),
    ]);

/// The haze: dark in the very middle, a bloom of blue just outside it, and
/// a wide glow under the rays that goes to black well before the edges.
OMeshRect _glow(double t, List<double> k) {
  final hollow = k[1];
  return _ring(
    [
      for (var i = 0; i < _haze.length; i++)
        () {
          final (deg, lum, hue) = _haze[i];
          final bloom = 0.07 * hollow * (0.8 + 0.4 * _wave(i, 6, t, 0.3));
          return (
            deg,
            Offset.zero,
            [0.0, bloom, 0.2, 0.6],
            [
              _night,
              fade(_azure, 0.3 + 0.7 * lum),
              fade(hue, 0.08 + 0.4 * lum),
              fade(hue, 0),
            ],
          );
        }(),
    ],
    bg: _night,
  );
}

final GalleryEntry starburstEntry = animatedLayers(
  'Nova',
  'Rays of light around a dark middle. Each ray is a few columns of a '
      'round mesh: a white core with a thin row of pink, green or violet on '
      'each flank, fading in near the middle and out at its own distance, '
      'over a blue haze.',
  (t, k) => [
    _glow(t, k),
    _rays(0, t, k),
    _rays(1, t, k),
    _rays(2, t, k),
  ],
  knobs: const [
    Knob('Reach', 1, min: 0.65, max: 1.3),
    Knob('Hollow', 1, min: 0.5, max: 1.25),
    Knob('Fringe', 0.5, max: 1),
  ],
  aspect: _aspect,
);
