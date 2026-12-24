import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

final GalleryEntry duneSeaEntry = stillLayers(
  'Dune Sea',
  'A low sun behind a jagged rock. Streaks of light lie on the valley floor, '
      'and dunes from both sides taper out over them.',
  _build,
  knobs: const [
    Knob('Haze', 0.5),
    Knob('Path of light', 0.5),
    Knob('Valley', 0.5),
  ],
);

const duneSeaGrain = OMeshGrain(
  amount: 0.032,
  scatter: 3,
  shadows: 1.4,
  midtones: 0.8,
  highlights: 0.4,
);

/// The colors sand and rock take as they are lit, evenly from black to the
/// orange of the haze.
const _lit = [
  C(0xff020202),
  C(0xff040404),
  C(0xff110705),
  C(0xff260d07),
  C(0xff3a140a),
  C(0xff511b0d),
  C(0xff642111),
  C(0xff7a2815),
  C(0xff922f19),
  C(0xffa9371d),
  C(0xffbf4022),
  C(0xffd54b26),
  C(0xffe95c2b),
  C(0xfff96e33),
  C(0xfffd7d3c),
  C(0xfffc9a5e),
];

/// The color of sand or rock at a [heat], its lightness from 0 to 1.
Color _glow(double heat) => ramp(_lit, (heat - 0.05) / 0.75);

/// A curve through [ys] at [xs], with no corners.
double _through(List<double> xs, List<double> ys, double x) {
  var i = 0;
  while (i < xs.length - 2 && x > xs[i + 1]) {
    i++;
  }
  double slope(int k) {
    final a = math.max(k - 1, 0);
    final b = math.min(k + 1, xs.length - 1);
    return (ys[b] - ys[a]) / (xs[b] - xs[a]);
  }

  final w = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / w;
  final s = 1 - t;
  return s * s * (1 + 2 * t) * ys[i] +
      t * s * s * w * slope(i) +
      t * t * (3 - 2 * t) * ys[i + 1] -
      t * t * s * w * slope(i + 1);
}

// The sky, top to bottom: a height, then its colors at each of [_skyXs].
const _skyXs = [-0.01, 0.5, 1.01];
const _sky = [
  (-0.01, [C(0xff3d5969), C(0xff384e5d), C(0xff344753)]),
  (0.2, [C(0xff52525a), C(0xff504e55), C(0xff45464d)]),
  (0.27, [C(0xff6d4f4c), C(0xff6e4e4b), C(0xff584644)]),
  (0.35, [C(0xffa6533a), C(0xffa85138), C(0xff8b432f)]),
  (0.47, [C(0xfff06a32), C(0xfff36b32), C(0xffe35d2b)]),
  (0.58, [C(0xffc03e22), C(0xfffb9450), C(0xfffa783a)]),
  (0.68, [C(0xffb03a20), C(0xfff97031), C(0xfff27038)]),
];

OMeshRect _skyMesh() => grid(
      _skyXs.length,
      _sky.length,
      straight: true,
      space: OMeshColorSpace.linear,
      at: (c, r) => (_skyXs[c], _sky[r].$1),
      color: (c, r) => _sky[r].$2[c],
    );

/// The sun, half behind the slope: a small pale core and a glow that spreads
/// down along the slope. Only the side the rock leaves in view is drawn.
OMeshRect _sun() {
  const rings = [
    (0.0, C(0xfffcd9c6)),
    (0.012, C(0xfffabf9f)),
    (0.038, C(0x88faa06a)),
    (0.1, C(0x00fa9354)),
  ];
  return polar(
    segments: 3,
    rings: rings.length,
    start: -math.pi * 1.15,
    sweep: math.pi * 1.125,
    squash: 0.75,
    tilt: 0.72,
    center: (ring) =>
        const Offset(0.514, 0.541) + const Offset(0.4, 0.3) * rings[ring].$1,
    radius: (ring, _) => rings[ring].$1,
    color: (ring, _, __) => rings[ring].$2,
  );
}

// The corners of the rock's edge against the sky, as far down as it is
// jagged.
const _ridge = [
  Offset(-0.0100, 0.1305),
  Offset(0.0158, 0.1303),
  Offset(0.0250, 0.1340),
  Offset(0.0397, 0.1455),
  Offset(0.0508, 0.1343),
  Offset(0.0790, 0.1236),
  Offset(0.0852, 0.1266),
  Offset(0.0888, 0.1245),
  Offset(0.0983, 0.1292),
  Offset(0.1123, 0.1546),
  Offset(0.1237, 0.1686),
  Offset(0.1351, 0.1666),
  Offset(0.1452, 0.1782),
  Offset(0.1515, 0.1762),
  Offset(0.1628, 0.1953),
  Offset(0.1790, 0.1927),
  Offset(0.1862, 0.1898),
  Offset(0.1970, 0.2018),
  Offset(0.2070, 0.1984),
  Offset(0.2327, 0.2116),
  Offset(0.2523, 0.2070),
  Offset(0.2620, 0.2098),
  Offset(0.2750, 0.2252),
  Offset(0.2858, 0.2441),
  Offset(0.2969, 0.2526),
  Offset(0.3044, 0.2718),
  Offset(0.3271, 0.2978),
  Offset(0.3402, 0.3010),
  Offset(0.3515, 0.3172),
  Offset(0.3652, 0.3287),
  Offset(0.3760, 0.3274),
  Offset(0.3890, 0.3418),
  Offset(0.3955, 0.3372),
  Offset(0.4062, 0.3385),
  Offset(0.4167, 0.3694),
  Offset(0.4232, 0.3760),
  Offset(0.4245, 0.3906),
  Offset(0.4284, 0.3913),
  Offset(0.4368, 0.4134),
  Offset(0.4395, 0.4459),
];

/// A level row across the rock: its height, how far right it reaches, how
/// solid it is there, and how lit it is at four points from left to right.
typedef _Ledge = ({double y, double reach, double solid, List<double> heat});

// The rock from just under its skyline down to its foot.
const List<_Ledge> _rock = [
  (y: 0.1800, reach: 0.1270, solid: 1, heat: [0.162, 0.160, 0.158, 0.155]),
  (y: 0.2250, reach: 0.2560, solid: 1, heat: [0.170, 0.167, 0.160, 0.155]),
  (y: 0.3000, reach: 0.3120, solid: 1, heat: [0.212, 0.194, 0.188, 0.180]),
  (y: 0.3550, reach: 0.3920, solid: 1, heat: [0.290, 0.248, 0.274, 0.246]),
  (y: 0.4200, reach: 0.4265, solid: 1, heat: [0.424, 0.420, 0.426, 0.428]),
  (y: 0.4800, reach: 0.4610, solid: 1, heat: [0.514, 0.531, 0.554, 0.582]),
  (y: 0.5400, reach: 0.5145, solid: 1, heat: [0.556, 0.594, 0.642, 0.676]),
  (y: 0.5720, reach: 0.5600, solid: 0.8, heat: [0.556, 0.614, 0.668, 0.704]),
  (y: 0.5930, reach: 0.6030, solid: 0.3, heat: [0.540, 0.620, 0.688, 0.720]),
  (y: 0.6500, reach: 0.7600, solid: 0, heat: [0.500, 0.620, 0.690, 0.715]),
];

/// How far right the rock reaches at height [y].
double _reach(double y) => _through(
      [for (final ledge in _rock) ledge.y],
      [for (final ledge in _rock) ledge.reach],
      y,
    );

/// The value [s] steps along [values], eased between them the way a mesh
/// eases its colors.
double _eased(List<double> values, double s) {
  final i = s.floor().clamp(0, values.length - 2);
  final t = s - i;
  double slope(int k) {
    if (k == 0 || k == values.length - 1) return 0;
    final a = values[k] - values[k - 1];
    final b = values[k + 1] - values[k];
    if (a * b <= 0) return 0;
    final most = 3 * math.min(a.abs(), b.abs());
    return a.sign * math.min((a + b).abs() / 2, most);
  }

  final r = 1 - t;
  return r * r * (1 + 2 * t) * values[i] +
      t * r * r * slope(i) +
      t * t * (3 - 2 * t) * values[i + 1] -
      t * t * r * slope(i + 1);
}

/// How lit the rock is at ([x], [y]), blended between [ledges].
double _rockHeat(List<_Ledge> ledges, double x, double y) {
  final top = ledges.first.y;
  final bottom = ledges.last.y;
  final h = y.clamp(top, bottom);
  var r = 0;
  while (r < ledges.length - 2 && h > ledges[r + 1].y) {
    r++;
  }
  final s = r + (h - ledges[r].y) / (ledges[r + 1].y - ledges[r].y);
  final u = ((x + 0.01) / (_reach(h) + 0.01)).clamp(0.0, 1.0);
  return _eased(
    [
      for (var c = 0; c < 4; c++)
        _eased([for (final ledge in ledges) ledge.heat[c]], s),
    ],
    u * 3,
  );
}

/// The ledges of the rock with the haze [haze] higher up than usual, by a
/// different share at each of the four points, which keeps its top uneven.
List<_Ledge> _ledges(double haze) => [
      for (final (:y, :reach, :solid, heat: _) in _rock)
        (
          y: y,
          reach: reach,
          solid: solid,
          heat: [
            for (final (u, share) in const [
              (0.0, 1.0),
              (1 / 3, 0.72),
              (2 / 3, 0.95),
              (1.0, 0.6),
            ])
              _rockHeat(
                _rock,
                lerpD(-0.01, reach, u),
                y + haze * share * (1 - smooth((y - 0.48) / 0.12)),
              ),
          ],
        ),
    ];

/// The rock below its skyline: four lines that run down it, clear on the
/// right at the foot.
OMeshRect _rockBody(List<_Ledge> ledges) {
  final top = ledges.first.y;
  final height = ledges.last.y - top;
  return transpose(
    surface(
      cols: ledges.length,
      rows: 4,
      us: [for (final ledge in ledges) (ledge.y - top) / height],
      at: (line, u) {
        final y = top + height * u;
        return Offset(lerpD(-0.01, _reach(y), line / 3), y);
      },
      color: (line, r, _) => fade(
        _glow(ledges[r].heat[line]),
        line == 3 || r == ledges.length - 1 ? ledges[r].solid : 1,
      ),
    ),
  );
}

/// The jagged edge: a strip from the skyline to a line inside the rock. Its
/// colors are those of [_rockBody] at the same points, so that no seam shows
/// where the strip ends.
OMeshRect _rockEdge(List<_Ledge> ledges) {
  final n = _ridge.length;
  final low = [
    for (final p in _ridge)
      () {
        final t = smooth((p.dx - 0.25) / 0.1);
        final end = p == _ridge.last ? 0.0 : 1.0;
        return p + Offset(-0.014 * t, lerpD(0.062, 0.018, t)) * end;
      }(),
  ];
  Color lit(Offset p) => _glow(_rockHeat(ledges, p.dx, p.dy));
  return OMeshRect(
    width: n,
    height: 2,
    vertices: [
      for (final (row, other) in [(_ridge, low), (low, _ridge)])
        for (var i = 0; i < n; i++)
          () {
            // A third of the way to point [k], and on the skyline a little
            // out of the rock, which rounds the edge between two points.
            OVertex? toward(int k) {
              if (k < 0 || k >= n) return null;
              final way = row[k] - row[i];
              final out = Offset(way.dy, -way.dx) * (k > i ? _bulge : -_bulge);
              final h = row[i] + way / 3 + (row == low ? Offset.zero : out);
              return OVertex(h.dx, h.dy);
            }

            final p = row[i];
            final across = p + (other[i] - p) / 3;
            final v = OVertex(across.dx, across.dy);
            return BezierOVertex(
              p.dx,
              p.dy,
              east: toward(i + 1),
              west: toward(i - 1),
              north: row == low ? v : null,
              south: row == low ? null : v,
            );
          }(),
    ],
    colors: [
      for (final p in _ridge)
        mix(
          lit(p),
          _stone,
          0.25 * smooth(1.6 - 4 * p.dx),
        ),
      for (final p in low) lit(p),
    ],
  );
}

/// How far the skyline swells between two points, as a share of the way.
const _bulge = 0.02;

/// Bare rock under the sky, where the light is grey.
const _stone = C(0xff2a1c12);

// Where the sand has its columns, closest together on the valley floor.
const _sandXs = [-0.01, 0.16, 0.32, 0.44, 0.53, 0.63, 0.79, 1.01];

// The lie of the land: the height of the sand at each column, along lines
// that come down one flank, cross the valley floor and climb the other. In
// front of the valley the lines wander.
const _slopes = [
  [0.6, 0.621, 0.6425, 0.66, 0.6685, 0.657, 0.6245, 0.607],
  [0.609, 0.637, 0.659, 0.681, 0.691, 0.6815, 0.645, 0.628],
  [0.624, 0.651, 0.6795, 0.707, 0.72, 0.7145, 0.6705, 0.64],
  [0.648, 0.6765, 0.716, 0.7485, 0.7485, 0.7325, 0.6875, 0.652],
  [0.676, 0.712, 0.754, 0.7805, 0.7845, 0.776, 0.738, 0.686],
  [0.732, 0.758, 0.785, 0.808, 0.8125, 0.8095, 0.7835, 0.742],
  [0.775, 0.7935, 0.8115, 0.826, 0.837, 0.8285, 0.8025, 0.77],
  [0.8, 0.8265, 0.8485, 0.856, 0.862, 0.8585, 0.8445, 0.8155],
  [0.838, 0.878, 0.908, 0.904, 0.9105, 0.9125, 0.896, 0.882],
  [0.895, 0.9175, 0.946, 0.959, 0.9535, 0.9375, 0.922, 0.93],
  [1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02, 1.02],
];

// Which column of the sand is the middle of the valley.
const _middle = 4;

/// A line along the sand: its height in the middle of the valley, and how lit
/// it is at each column, in thousandths.
typedef _Ripple = ({double y, List<int> heat});

// The sand from far to near. The two lines close together are the crest that
// ends the valley floor.
const List<_Ripple> _ripples = [
  (y: 0.648, heat: [535, 604, 665, 700, 704, 693, 675, 640]),
  (y: 0.672, heat: [500, 550, 585, 625, 650, 600, 595, 590]),
  (y: 0.7375, heat: [425, 387, 391, 458, 570, 455, 409, 455]),
  (y: 0.7685, heat: [340, 325, 345, 560, 449, 370, 320, 305]),
  (y: 0.8, heat: [205, 212, 263, 535, 575, 385, 262, 205]),
  (y: 0.8335, heat: [155, 166, 175, 240, 550, 540, 235, 172]),
  (y: 0.8375, heat: [150, 156, 176, 210, 220, 206, 172, 150]),
  (y: 0.865, heat: [132, 128, 136, 150, 158, 150, 134, 126]),
  (y: 0.92, heat: [95, 88, 100, 108, 110, 128, 122, 90]),
  (y: 1.02, heat: [88, 86, 94, 98, 98, 98, 92, 86]),
];

/// The height of the ripple that is [middle] high in the middle of the
/// valley, at each column: it lies between the two [_slopes] around it.
List<double> _heights(double middle) {
  var i = 0;
  while (i < _slopes.length - 2 && middle > _slopes[i + 1][_middle]) {
    i++;
  }
  final above = _slopes[i];
  final below = _slopes[i + 1];
  final t = (middle - above[_middle]) / (below[_middle] - above[_middle]);
  return [
    for (var c = 0; c < above.length; c++) lerpD(above[c], below[c], t),
  ];
}

/// How far the sand drops at a point as the valley deepens.
typedef _Sink = double Function(double x, double y);

/// The ground of the whole valley, clear at the top. [light] is added to how
/// lit the valley floor is.
OMeshRect _sandMesh(_Sink sink, double light) {
  final ys = [for (final ripple in _ripples) _heights(ripple.y)];
  return surface(
    cols: _sandXs.length,
    rows: _ripples.length,
    us: [
      for (final x in _sandXs)
        (x - _sandXs.first) / (_sandXs.last - _sandXs.first),
    ],
    at: (r, u) {
      final x = lerpD(_sandXs.first, _sandXs.last, u);
      final y = _through(_sandXs, ys[r], x);
      return Offset(x, y + sink(x, y));
    },
    color: (r, c, _) {
      final (:y, :heat) = _ripples[r];
      final floor = bell(_sandXs[c] - 0.53, 0.1) * bell(y - 0.77, 0.05);
      return fade(_glow(heat[c] / 1000 + light * floor), r == 0 ? 0 : 1);
    },
  );
}

/// The point [u] of the way along a curve through points, evenly spaced in
/// [u], that are at [xs] and [ys] in thousandths.
Offset _along(List<double> xs, List<double> ys, double u) {
  final us = [for (var i = 0; i < xs.length; i++) i / (xs.length - 1)];
  return Offset(
    _through(us, [for (final x in xs) x / 1000], u),
    _through(us, [for (final y in ys) y / 1000], u),
  );
}

/// A streak of light or shade across the valley floor: four points along it
/// and how lit it is at the two in the middle, all in thousandths.
typedef _Streak = ({List<double> xs, List<double> ys, List<int> heat});

// The streaks on the valley floor, far to near. The first and the last are
// clear.
const List<_Streak> _streaks = [
  (xs: [430, 475, 530, 580], ys: [652, 654, 655, 653], heat: [675, 695]),
  (xs: [440, 482, 535, 590], ys: [659, 661.5, 662.5, 658], heat: [725, 655]),
  (xs: [460, 512, 558, 605], ys: [667, 669.5, 667.5, 663], heat: [685, 700]),
  (xs: [460, 512, 558, 605], ys: [671, 673.5, 671.5, 667], heat: [665, 600]),
  (xs: [465, 512, 560, 615], ys: [680, 683, 684, 678], heat: [745, 635]),
  (xs: [465, 512, 560, 615], ys: [684, 689, 687.5, 681], heat: [645, 700]),
  (xs: [480, 525, 572, 630], ys: [689, 692, 692.5, 687], heat: [595, 540]),
  (xs: [480, 532, 590, 655], ys: [699, 703, 703, 697], heat: [740, 715]),
  (xs: [480, 532, 590, 655], ys: [702, 706.5, 706.5, 700], heat: [590, 530]),
  (xs: [470, 530, 590, 655], ys: [706, 711, 710, 704], heat: [470, 530]),
  (xs: [500, 560, 615, 685], ys: [712, 714.5, 717.5, 708], heat: [755, 595]),
  (xs: [480, 550, 612, 680], ys: [715, 720, 721, 713], heat: [460, 540]),
  (xs: [425, 490, 560, 640], ys: [723, 729.5, 730, 726], heat: [700, 695]),
  (xs: [425, 488, 560, 640], ys: [727, 736, 734, 729.5], heat: [615, 510]),
  (xs: [440, 505, 562, 630], ys: [731, 739, 738, 734], heat: [580, 645]),
  (xs: [440, 500, 564, 630], ys: [735, 744.5, 744, 738.5], heat: [595, 405]),
  (xs: [380, 440, 510, 590], ys: [742, 749, 750.5, 746], heat: [400, 335]),
  (xs: [268, 370, 450, 520], ys: [747, 761, 761.5, 759], heat: [540, 685]),
  (xs: [285, 385, 462, 530], ys: [752, 765, 765, 762], heat: [530, 460]),
  (xs: [310, 415, 475, 540], ys: [758, 770, 769, 766], heat: [540, 625]),
  (xs: [365, 430, 485, 565], ys: [765.5, 772.5, 773, 768], heat: [525, 510]),
  (xs: [395, 475, 565, 685], ys: [774.5, 777, 777, 766.5], heat: [530, 645]),
  (xs: [410, 500, 585, 690], ys: [776, 779.5, 780, 769.5], heat: [505, 425]),
  (xs: [400, 475, 560, 660], ys: [779, 783.5, 784, 777], heat: [650, 380]),
  (xs: [400, 475, 560, 660], ys: [783, 787.5, 788, 783], heat: [425, 395]),
  (xs: [325, 425, 530, 640], ys: [792, 793.5, 795.5, 794], heat: [585, 685]),
  (xs: [332, 425, 530, 650], ys: [795.5, 799.5, 799, 800], heat: [540, 660]),
  (xs: [335, 425, 555, 660], ys: [799, 803.5, 804, 806], heat: [495, 615]),
  (xs: [345, 445, 595, 690], ys: [803, 808.5, 811.5, 811], heat: [670, 630]),
  (xs: [360, 440, 580, 700], ys: [807.5, 812.5, 814.5, 815], heat: [395, 510]),
  (xs: [385, 500, 560, 705], ys: [812.5, 816.5, 817, 817], heat: [625, 515]),
  (xs: [400, 475, 560, 705], ys: [815.5, 820, 822, 818], heat: [340, 460]),
  (xs: [430, 495, 575, 706], ys: [820, 824, 825, 819], heat: [440, 625]),
  (xs: [445, 510, 630, 702], ys: [823.5, 827, 827, 820.5], heat: [650, 540]),
  (xs: [455, 535, 590, 690], ys: [828, 830.5, 831, 823.5], heat: [540, 635]),
  (xs: [465, 520, 590, 690], ys: [831, 835, 834, 824], heat: [420, 330]),
];

/// The streaks as one mesh, a row each, clear at both ends. [glow] is how
/// much each stands out, [light] is added to how lit they all are and
/// [spread] is how far they reach to the sides.
OMeshRect _pathMesh(_Sink sink, double glow, double light, double spread) =>
    surface(
      cols: 4,
      rows: _streaks.length,
      smoothColors: false,
      at: (r, u) {
        final streak = _streaks[r];
        final p = _along(streak.xs, streak.ys, u);
        final x = 0.54 + (p.dx - 0.54) * spread;
        return Offset(x, p.dy + sink(x, p.dy));
      },
      color: (r, c, _) {
        final (xs: _, :ys, :heat) = _streaks[r];
        final lit = heat[c < 2 ? 0 : 1] / 1000;
        final near = smooth((ys[c] - 640) / 80);
        final clear = c == 0 || c == 3 || r == 0 || r == _streaks.length - 1;
        return fade(
          _glow(0.6 + light * near + (lit - 0.6) * glow),
          clear ? 0 : 1,
        );
      },
    );

/// A ridge in the sand: points along its crest, how lit it is and how solid
/// at each, how soft its upper edge is, and how far below the crest it ends.
/// A ridge with no drop runs on to the next one. Lengths are in thousandths.
typedef _Ridge = ({
  List<double> xs,
  List<double> ys,
  List<int> heat,
  List<double> solid,
  double lip,
  double drop,
});

// The ridges of both flanks, the left one first, far to near. All are shade but
// one thin glint low on the right.
const List<_Ridge> _dunes = [
  (
    xs: [-10, 160, 330, 500],
    ys: [608, 616, 638, 668],
    heat: [460, 540, 575, 620],
    solid: [0.3, 0.5, 0.6, 0],
    lip: 6,
    drop: 0,
  ),
  (
    xs: [170, 260, 350, 450],
    ys: [636, 647, 661, 674],
    heat: [485, 480, 515, 570],
    solid: [0, 0.7, 0.6, 0],
    lip: 3,
    drop: 0,
  ),
  (
    xs: [-10, 90, 200, 300],
    ys: [646, 652, 664, 684],
    heat: [385, 390, 360, 395],
    solid: [0.6, 0.6, 0.8, 0],
    lip: 5,
    drop: 0,
  ),
  (
    xs: [115, 220, 335, 450],
    ys: [668, 682, 703, 722],
    heat: [335, 320, 370, 510],
    solid: [0, 0.8, 0.7, 0],
    lip: 3,
    drop: 0,
  ),
  (
    xs: [230, 335, 425, 505],
    ys: [694, 711, 730, 739],
    heat: [310, 335, 360, 540],
    solid: [0, 0.7, 1, 0],
    lip: 3,
    drop: 0,
  ),
  (
    xs: [-10, 65, 130, 205],
    ys: [692, 699, 709, 721],
    heat: [210, 225, 245, 290],
    solid: [0.8, 1, 0.8, 0],
    lip: 4,
    drop: 0,
  ),
  (
    xs: [185, 285, 385, 490],
    ys: [742, 752, 773, 787],
    heat: [190, 220, 260, 505],
    solid: [0, 1, 1, 0],
    lip: 2.5,
    drop: 30,
  ),
  (
    xs: [-10, 90, 200, 310],
    ys: [720, 734, 754, 778],
    heat: [175, 160, 185, 230],
    solid: [0, 0.8, 0.6, 0],
    lip: 4,
    drop: 0,
  ),
  (
    xs: [270, 365, 450, 530],
    ys: [787, 803, 819.5, 836],
    heat: [165, 205, 330, 230],
    solid: [0, 1, 1, 0],
    lip: 2,
    drop: 22,
  ),
  (
    xs: [620, 710, 740, 800],
    ys: [609, 598, 595, 602],
    heat: [690, 695, 690, 670],
    solid: [0, 0.4, 0.6, 0],
    lip: 2,
    drop: 12,
  ),
  (
    xs: [785, 850, 912, 1010],
    ys: [609, 601.5, 596, 606],
    heat: [650, 645, 610, 600],
    solid: [0, 0.5, 0.8, 0.3],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [525, 680, 850, 1010],
    ys: [664, 638, 622, 618],
    heat: [650, 610, 570, 520],
    solid: [0, 0.6, 0.8, 0.9],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [640, 800, 920, 1010],
    ys: [658, 638, 633, 643],
    heat: [560, 520, 520, 485],
    solid: [0, 0.4, 0.7, 0.7],
    lip: 3,
    drop: 0,
  ),
  (
    xs: [620, 730, 840, 950],
    ys: [690, 670, 660, 656],
    heat: [525, 440, 425, 410],
    solid: [0, 0.9, 0.6, 0],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [780, 870, 940, 1010],
    ys: [690, 677, 671, 666],
    heat: [335, 330, 335, 340],
    solid: [0, 0.9, 1, 1],
    lip: 3,
    drop: 0,
  ),
  (
    xs: [470, 550, 640, 760],
    ys: [749, 747.5, 738, 722],
    heat: [410, 340, 320, 295],
    solid: [0, 1, 1, 0],
    lip: 2.5,
    drop: 0,
  ),
  (
    xs: [560, 625, 680, 760],
    ys: [764, 762, 756, 750],
    heat: [520, 445, 420, 340],
    solid: [0, 0.6, 1, 0],
    lip: 1.5,
    drop: 0,
  ),
  (
    xs: [520, 590, 690, 800],
    ys: [784, 780, 768, 752],
    heat: [490, 355, 295, 240],
    solid: [0, 1, 0.9, 0],
    lip: 2.5,
    drop: 24,
  ),
];

// Short ridges: shade on the right flank, then light on the near sand.
const List<_Ridge> _marks = [
  (
    xs: [690, 785, 900],
    ys: [744, 726, 715],
    heat: [285, 240, 215],
    solid: [0, 1, 0],
    lip: 1.5,
    drop: 0,
  ),
  (
    xs: [665, 755, 850],
    ys: [767, 758, 741],
    heat: [300, 215, 190],
    solid: [0, 1, 0],
    lip: 1.5,
    drop: 0,
  ),
  (
    xs: [820, 900, 1010],
    ys: [780, 762, 746],
    heat: [200, 170, 155],
    solid: [0, 1, 0.6],
    lip: 2,
    drop: 20,
  ),
  (
    xs: [120, 215, 310],
    ys: [798, 807, 817],
    heat: [190, 210, 210],
    solid: [0, 0.9, 0],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [-10, 20, 75],
    ys: [793, 803, 815],
    heat: [155, 205, 180],
    solid: [0.3, 1, 0],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [45, 160, 320],
    ys: [827, 835, 847],
    heat: [180, 180, 190],
    solid: [0, 0.8, 0],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [-10, 45, 150],
    ys: [833, 841, 850],
    heat: [165, 175, 155],
    solid: [0.6, 1, 0],
    lip: 2,
    drop: 10,
  ),
  (
    xs: [-10, 80, 180],
    ys: [852, 883, 902],
    heat: [160, 140, 135],
    solid: [0.1, 1, 0],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [80, 190, 310],
    ys: [905, 920, 931],
    heat: [115, 160, 160],
    solid: [0, 1, 0],
    lip: 2,
    drop: 0,
  ),
  (
    xs: [150, 215, 300],
    ys: [923, 932, 935],
    heat: [125, 145, 165],
    solid: [0, 0.8, 0],
    lip: 2,
    drop: 9,
  ),
  (
    xs: [490, 585, 645],
    ys: [870, 889, 891],
    heat: [165, 200, 165],
    solid: [0, 0.9, 0],
    lip: 1,
    drop: 9,
  ),
  (
    xs: [375, 430, 545],
    ys: [909, 902.5, 914],
    heat: [165, 185, 160],
    solid: [0, 1, 0],
    lip: 1,
    drop: 0,
  ),
  (
    xs: [325, 400, 470],
    ys: [913, 918, 921],
    heat: [165, 180, 160],
    solid: [0, 1, 0],
    lip: 1,
    drop: 8,
  ),
  (
    xs: [748, 784, 838],
    ys: [903, 901, 909],
    heat: [165, 185, 175],
    solid: [0, 1, 0],
    lip: 1,
    drop: 0,
  ),
  (
    xs: [645, 698, 752],
    ys: [920, 911, 916],
    heat: [170, 195, 165],
    solid: [0, 1, 0],
    lip: 1,
    drop: 0,
  ),
  (
    xs: [694, 745, 805],
    ys: [927, 921, 923],
    heat: [170, 190, 165],
    solid: [0, 0.9, 0],
    lip: 1,
    drop: 0,
  ),
  (
    xs: [580, 632, 692],
    ys: [953, 941, 936],
    heat: [165, 195, 170],
    solid: [0, 1, 0],
    lip: 1,
    drop: 8,
  ),
];

/// Ridges as one mesh. Each is a clear row close above a solid one, which
/// fades out down to the next clear row.
OMeshRect _ridgeMesh(List<_Ridge> ridges, _Sink sink) {
  final rows = [
    for (final ridge in ridges) ...[
      (ridge, -ridge.lip, 0.0),
      (ridge, 0.0, 1.0),
      if (ridge.drop > 0) (ridge, ridge.drop, 0.0),
    ],
  ];
  return surface(
    cols: ridges.first.xs.length,
    rows: rows.length,
    smoothColors: false,
    at: (r, u) {
      final (ridge, below, _) = rows[r];
      final p = _along(ridge.xs, ridge.ys, u);
      return Offset(p.dx, p.dy + below / 1000 + sink(p.dx, p.dy));
    },
    color: (r, c, _) {
      final (ridge, _, solid) = rows[r];
      return fade(_glow(ridge.heat[c] / 1000), ridge.solid[c] * solid);
    },
  );
}

List<OMeshRect> _build(List<double> k) {
  final ledges = _ledges((k[0] - 0.5) * (k[0] > 0.5 ? 0.1 : 0.15));
  final glow = k[1] < 0.5 ? lerpD(0.4, 1, k[1] * 2) : lerpD(0.7, 1.3, k[1]);
  final light = (k[1] - 0.5) * (k[1] > 0.5 ? 0.12 : 0.34);
  final spread = lerpD(0.94, 1.06, k[1]);
  final depth = (k[2] - 0.5) * (k[2] > 0.5 ? 0.08 : 0.06);

  // Most at the crest of the near dune in the middle of the valley, and up
  // its sides the other way.
  double sink(double x, double y) =>
      depth *
      (bell(x - 0.53, 0.2) - 0.4) *
      (y < 0.84 ? smooth((y - 0.6) / 0.24) : lerpD(1, 0.4, (y - 0.84) / 0.16));

  return [
    _skyMesh(),
    _sun(),
    _rockBody(ledges),
    _rockEdge(ledges),
    _sandMesh(sink, light),
    _pathMesh(sink, glow, light, spread),
    _ridgeMesh(_dunes, sink),
    _ridgeMesh(_marks, sink),
  ];
}
