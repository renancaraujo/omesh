import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// No film grain; the dither of the library keeps the dark blends smooth.
const OMeshGrain thinAirGrain = OMeshGrain.none;

/// Width over height of the picture.
const double _aspect = 1232 / 928;

final GalleryEntry thinAirEntry = stillLayers(
  'Thin Air',
  'Sky and ground are one mesh with two rows a hair apart for the crisp '
      'edge; a thin crescent over it turns that edge back up into the sky.',
  (k) => [_night(k[0]), _air(k[0], k[1], k[2]), _hook(k[0], k[1])],
  aspect: _aspect,
  knobs: const [Knob('Glow', 0.3), Knob('Reach', 0.5), Knob('Fork', 0.5)],
);

/// A row of the big mesh: its height and its color at each column.
typedef _Row = (List<double> y, List<int> rgb);

/// Where the columns of the big mesh stand.
const _x = [
  -0.02, 0.1, 0.2, 0.3, 0.39, 0.46, 0.53, 0.6, 0.76, 1.04, //
];

/// The sky, from black down to the crisp edge.
const List<_Row> _sky = [
  (
    [0.44, 0.44, 0.43, 0.42, 0.41, 0.405, 0.4, 0.395, 0.39, 0.395],
    [0x09090b],
  ),
  (
    [0.545, 0.52, 0.505, 0.49, 0.476, 0.467, 0.462, 0.455, 0.4491, 0.453],
    [0x141521],
  ),
  (
    [0.608, 0.578, 0.565, 0.55, 0.533, 0.518, 0.51, 0.503, 0.4964, 0.508],
    [0x20254e],
  ),
  (
    [0.674, 0.65, 0.62, 0.595, 0.576, 0.566, 0.555, 0.547, 0.54, 0.554],
    [0x3b4292],
  ),
  (
    [0.735, 0.705, 0.675, 0.648, 0.623, 0.608, 0.597, 0.585, 0.5791, 0.601],
    [
      0x5d68bb, 0x5e6cbf, 0x5e6ec3, 0x5d6dc6, 0x5c6cc8, //
      0x5c6cc9, 0x5c6cc9, 0x5c6cc9, 0x5b6bc8, 0x5b6ac7, //
    ],
  ),
  (
    [0.808, 0.765, 0.728, 0.697, 0.67, 0.656, 0.643, 0.63, 0.6276, 0.656],
    [
      0x8391da, 0x8b98e1, 0x8b9be5, 0x8a9ce3, 0x899ce6, //
      0x8ea1eb, 0x95a9ee, 0x90a3ed, 0x8c9eec, 0x8e9fe9, //
    ],
  ),
  (
    [0.838, 0.82, 0.785, 0.75, 0.716, 0.7, 0.686, 0.67, 0.6689, 0.7],
    [
      0x8b9ce6, 0xa3aeec, 0xb4bbf2, 0xb7c0f8, 0xb1bdf9, //
      0xb1bffc, 0xb5c1fd, 0xb6c3fd, 0xb1bdfd, 0xb6bbf2, //
    ],
  ),
  (
    [0.856, 0.84, 0.822, 0.805, 0.788, 0.765, 0.72, 0.695, 0.696, 0.72],
    [
      0x90a2ed, 0xa1adf2, 0xbebdf4, 0xd1cdf4, 0xdedaf6, //
      0xdadafa, 0xcad1fd, 0xc8d1fd, 0xc0cbfd, 0xc4c2f2, //
    ],
  ),
  (
    [0.868, 0.862, 0.856, 0.8455, 0.8315, 0.803, 0.752, 0.711, 0.7156, 0.738],
    [
      0x98a7f4, 0xa3aff7, 0xb5b7f7, 0xd1c2ee, 0xe5cfe8, //
      0xe8dbf0, 0xd7ddfa, 0xcfd8fc, 0xcbd3fd, 0xcec8ed, //
    ],
  ),
  (
    [0.8755, 0.871, 0.8638, 0.853, 0.8395, 0.816, 0.774, 0.742, 0.7491, 0.762],
    [
      0xb4c7ff, 0xb2c2ff, 0xbac3ff, 0xd3cdfc, 0xe2d3f5, //
      0xeadcee, 0xe4e2fa, 0xe4e8fd, 0xd9d9f8, 0xd8c8e7, //
    ],
  ),
];

/// Everything under the crisp edge: the wedge, the streak and the fall into
/// the dark.
const List<_Row> _ground = [
  (
    [0.8778, 0.8733, 0.8661, 0.8553, 0.8418, 0.819, 0.78, 0.755, 0.7711, 0.782],
    [
      0x5a66c8, 0x6c71cd, 0x8283cb, 0x9f98cb, 0xbfbce7, //
      0xece6f9, 0xe8e6fb, 0xebedfd, 0xdcd3ea, 0xdbc3d6, //
    ],
  ),
  (
    [0.898, 0.89, 0.881, 0.866, 0.8455, 0.8205, 0.784, 0.77, 0.785, 0.794],
    [
      0x464996, 0x5253a0, 0x6464a5, 0x8e8abb, 0xb9b5e1, //
      0xeeeafa, 0xececfe, 0xe6e5fa, 0xdbc9df, 0xdcbecb, //
    ],
  ),
  (
    [0.934, 0.919, 0.903, 0.8775, 0.852, 0.8228, 0.788, 0.783, 0.799, 0.807],
    [
      0x37387a, 0x494b93, 0x6869aa, 0x8f91c1, 0xbcb9e4, //
      0xf0eefb, 0xf0f0fd, 0xdddaf0, 0xd5bbcc, 0xd8b0b9, //
    ],
  ),
  (
    [0.9595, 0.9425, 0.9205, 0.889, 0.858, 0.825, 0.796, 0.796, 0.8129, 0.82],
    [
      0x4a4da1, 0x656ac1, 0x8690d5, 0xb4b2e8, 0xd3d1f5, //
      0xf0eefd, 0xf3f2fd, 0xd8c9e7, 0xcca6b3, 0xd59a99, //
    ],
  ),
  (
    [0.972, 0.957, 0.935, 0.905, 0.873, 0.845, 0.83, 0.826, 0.838, 0.844],
    [
      0x3b3e89, 0x42468a, 0x4b4c85, 0x606292, 0x7a7ba3, //
      0xa09ac6, 0xa99bbd, 0xa495aa, 0xaa7a80, 0xbd706b, //
    ],
  ),
  (
    [0.985, 0.972, 0.951, 0.922, 0.888, 0.862, 0.849, 0.846, 0.86, 0.87],
    [
      0x2b2e61, 0x27284b, 0x292a43, 0x343249, 0x4e4a67, //
      0x6b6480, 0x776a82, 0x776678, 0x744b4f, 0x873f38, //
    ],
  ),
  (
    [0.994, 0.98, 0.96, 0.932, 0.904, 0.88, 0.868, 0.866, 0.879, 0.89],
    [
      0x25274d, 0x1e2037, 0x202134, 0x282839, 0x353446, //
      0x474159, 0x504457, 0x504150, 0x4c3034, 0x552620, //
    ],
  ),
  (
    [1.008, 0.994, 0.976, 0.95, 0.923, 0.901, 0.891, 0.89, 0.901, 0.912],
    [
      0x1c1e35, 0x171927, 0x191a25, 0x1c1c27, 0x232230, //
      0x2b2835, 0x302c36, 0x2f2a31, 0x2a1f21, 0x2a1513, //
    ],
  ),
  (
    [1.03, 1.015, 1, 0.985, 0.955, 0.938, 0.93, 0.93, 0.935, 0.942],
    [
      0x13141f, 0x101118, 0x0e0e13, 0x0f0e12, 0x141216, //
      0x18161c, 0x18161a, 0x161416, 0x110f0f, 0x0f0b0a, //
    ],
  ),
  (
    [1.12, 1.1, 1.07, 1.05, 1.03, 1.01, 1.005, 1.005, 1.005, 1.005],
    [0x030303],
  ),
];

/// The row of [_ground] along the streak.
const _streak = 3;

/// One point along the crescent.
class _Bend {
  const _Bend(
    this.at,
    this.shade,
    this.light,
    this.alpha, {
    required this.step,
    required this.bloom,
  });

  final Offset at;

  /// The colors just inside and just outside the turn.
  final int shade;
  final int light;

  /// How solid both are.
  final double alpha;

  /// Half the width of the blend from [shade] to [light].
  final double step;

  /// How far the light reaches outside.
  final double bloom;
}

/// Where the crescent turns back.
const _tip = Offset(0.588, 0.71);

/// The crescent, from the streak, around the tip and back up into the sky.
const _crescent = [
  _Bend(Offset(0.445, 0.8285), 0xe4dbf3, 0xeeecfc, 0, step: .002, bloom: .015),
  _Bend(Offset(0.485, 0.805), 0xe8e0f7, 0xf3f1fd, .7, step: .003, bloom: .02),
  _Bend(Offset(0.558, 0.761), 0xd8dffc, 0xf2f2fe, 1, step: .006, bloom: .045),
  _Bend(Offset(0.58, 0.736), 0xd0d9fd, 0xeff0fe, 1, step: .009, bloom: .06),
  _Bend(_tip, 0xc7d2fc, 0xdbe2fd, 1, step: .012, bloom: .075),
  _Bend(Offset(0.583, 0.689), 0xbecafc, 0xc6d0fc, .5, step: .013, bloom: .06),
  _Bend(Offset(0.537, 0.65), 0x97aaf2, 0xa2b4f7, .27, step: .013, bloom: .03),
  _Bend(Offset(0.49, 0.637), 0x8194e2, 0x8194e2, 0, step: .013, bloom: .03),
];

/// Slides [x] sideways with the tip of the crescent: by the full amount
/// there, by less and less towards the sides of the picture.
double _slide(double x, double reach) {
  final near =
      x < _tip.dx ? smooth(x / _tip.dx) : smooth((1.2 - x) / (1.2 - _tip.dx));
  return x + 0.2 * (reach - 0.5) * near;
}

/// How far up the glow moves the top of the sky.
double _lift(double glow) => 0.2 * (glow - 0.3);

/// The black at the top, two patches. It ends just behind the first row of
/// the sky, in the same color.
OMeshRect _night(double glow) {
  final (heights, colors) = _sky.first;
  return grid(
    2,
    3,
    straight: true,
    at: (c, r) {
      final foot = c == 0 ? heights.first : heights.last;
      final y = [-0.05, 0.27 - _lift(glow), foot + 0.01 - _lift(glow)][r];
      return (c == 0 ? _x.first : _x.last, y);
    },
    color: (c, r) => C(0xff000000 | [0, 0x030303, colors.first][r]),
  );
}

/// The sky and the ground. [glow] lifts the sky, [reach] moves the tip, and
/// [fork] opens the wedge between the crisp edge and the streak.
OMeshRect _air(double glow, double reach, double fork) {
  // The lift fades from the top of the sky to the two rows by the edge.
  double skyY(int r, int c) =>
      _sky[r].$1[c] -
      _lift(glow) * ((_sky.length - 2 - r) / (_sky.length - 4)).clamp(0, 1);

  double groundY(int r, int c) {
    final (heights, _) = _ground[r];
    if (_x[c] > _tip.dx) return heights[c];
    final edge = _ground.first.$1[c];
    final streak = _ground[_streak].$1[c];
    // The full shift at the streak, and none at the first and last rows.
    final share = r <= _streak
        ? (heights[c] - edge) / (streak - edge)
        : (_ground.length - 1 - r) / (_ground.length - 1 - _streak);
    return heights[c] + 0.8 * (fork - 0.5) * (streak - edge) * share;
  }

  final rows = [..._sky, ..._ground];
  return _curved(
    [
      for (var r = 0; r < rows.length; r++)
        [
          for (var c = 0; c < _x.length; c++)
            Offset(
              _slide(_x[c], reach),
              r < _sky.length ? skyY(r, c) : groundY(r - _sky.length, c),
            ),
        ],
    ],
    [
      for (final (_, rgb) in rows)
        [
          for (var c = 0; c < _x.length; c++)
            C(0xff000000 | rgb[c % rgb.length]),
        ],
    ],
  );
}

/// The crescent: across it, a soft shade inside the turn, a crisp step to
/// the light, and a wide bloom outside. Its upper end rises with the glow.
OMeshRect _hook(double glow, double reach) {
  final last = _crescent.length - 1;
  // The point [d] outside the crescent, square to it.
  Offset side(int c, double d) {
    final along =
        _crescent[c < last ? c + 1 : c].at - _crescent[c > 0 ? c - 1 : c].at;
    // The picture is wider than tall.
    final t = Offset(along.dx * _aspect, along.dy);
    final q = _crescent[c].at + Offset(-t.dy / _aspect, t.dx) / t.distance * d;
    final rise = 0.45 * _lift(glow) * smooth((_tip.dy - q.dy) / 0.07);
    return Offset(_slide(q.dx, reach), q.dy - rise);
  }

  List<Offset> line(double Function(_Bend b) d) =>
      [for (var c = 0; c <= last; c++) side(c, d(_crescent[c]))];
  List<Color> paint(int Function(_Bend b) rgb, double solid) => [
        for (final b in _crescent)
          fade(C(0xff000000 | rgb(b)), b.alpha * solid),
      ];

  return _curved(
    [
      line((b) => -0.02),
      line((b) => -b.step),
      line((b) => b.step),
      line((b) => b.bloom),
    ],
    [
      paint((b) => b.shade, 0),
      paint((b) => b.shade, 1),
      paint((b) => b.light, 1),
      paint((b) => b.light, 0),
    ],
  );
}

/// A mesh through [points], given row by row, whose rows and columns are
/// smooth curves.
OMeshRect _curved(List<List<Offset>> points, List<List<Color>> colors) {
  final rows = points.length;
  final cols = points.first.length;

  // The direction of the curve at [p], between its neighbors [a] and [b]. The
  // nearer neighbor counts for more.
  Offset heading(Offset? a, Offset p, Offset? b) {
    if (a == null) return (b! - p) / (b - p).distance;
    if (b == null) return (p - a) / (p - a).distance;
    final before = (p - a).distance;
    final after = (b - p).distance;
    return ((p - a) / before * after + (b - p) / after * before) /
        (before + after);
  }

  Offset? at(int r, int c) =>
      r < 0 || r >= rows || c < 0 || c >= cols ? null : points[r][c];

  OVertex? handle(Offset p, Offset? to, Offset heading) {
    if (to == null) return null;
    final h = p + heading * ((to - p).distance / 3);
    return OVertex(h.dx, h.dy);
  }

  return OMeshRect(
    width: cols,
    height: rows,
    smoothColors: false,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++)
          () {
            final p = points[r][c];
            final along = heading(at(r, c - 1), p, at(r, c + 1));
            final down = heading(at(r - 1, c), p, at(r + 1, c));
            return BezierOVertex(
              p.dx,
              p.dy,
              north: handle(p, at(r - 1, c), -down),
              east: handle(p, at(r, c + 1), along),
              south: handle(p, at(r + 1, c), down),
              west: handle(p, at(r, c - 1), -along),
            );
          }(),
    ],
    colors: [for (final row in colors) ...row],
  );
}
