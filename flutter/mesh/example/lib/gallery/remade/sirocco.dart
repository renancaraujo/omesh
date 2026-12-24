import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const siroccoGrain = OMeshGrain(
  amount: 0.03,
  scatter: 1,
  shadows: 0.5,
  highlights: 0.6,
);

/// A smooth curve through [points], which run left to right. Its slope at a
/// point leans towards the nearer neighbor, so tight corners stay tight.
double Function(double x) _curve(List<(double, double)> points) {
  final last = points.length - 1;
  double chord(int i) =>
      (points[i + 1].$2 - points[i].$2) / (points[i + 1].$1 - points[i].$1);
  double gap(int i) => points[i + 1].$1 - points[i].$1;
  final slopes = [
    for (var i = 0; i <= last; i++)
      if (i == 0)
        chord(0)
      else if (i == last)
        chord(last - 1)
      else
        (chord(i - 1) * gap(i) + chord(i) * gap(i - 1)) / (gap(i - 1) + gap(i)),
  ];
  return (x) {
    if (x <= points.first.$1) {
      return points.first.$2 + slopes.first * (x - points.first.$1);
    }
    if (x >= points.last.$1) {
      return points.last.$2 + slopes.last * (x - points.last.$1);
    }
    var i = 0;
    while (x > points[i + 1].$1) {
      i++;
    }
    final h = gap(i);
    final t = (x - points[i].$1) / h;
    final s = smooth(t);
    return lerpD(points[i].$2, points[i + 1].$2, s) +
        h * t * (1 - t) * ((1 - t) * slopes[i] - t * slopes[i + 1]);
  };
}

C _solid(int rgb) => C(0xff000000 | rgb);

/// The outline of the black ridge.
const _ridge = [
  (0.0, 0.6587), (0.0234, 0.6533), (0.0469, 0.6474), (0.0625, 0.644), //
  (0.1016, 0.6335), (0.2109, 0.6061), (0.2578, 0.5938), (0.3203, 0.5731),
  (0.3516, 0.5584), (0.3672, 0.5537), (0.4141, 0.5453), (0.4215, 0.5462),
  (0.4263, 0.5533), (0.4341, 0.5679), (0.4375, 0.573), (0.4453, 0.5789),
  (0.4497, 0.5833), (0.4536, 0.5904), (0.4614, 0.6002), (0.4692, 0.6123),
  (0.4731, 0.6164), (0.4927, 0.6287), (0.4966, 0.6318), (0.5122, 0.6487),
  (0.5161, 0.6513), (0.5317, 0.6703), (0.5391, 0.6763), (0.598, 0.7158),
  (0.6172, 0.7269), (0.6406, 0.7369), (0.6953, 0.7551), (0.757, 0.7715),
  (0.7734, 0.7764), (0.8594, 0.8002), (0.8672, 0.8023), (0.8828, 0.8073),
  (0.8906, 0.8094), (1.0, 0.8385),
];

/// Where the night turns into the haze.
final double Function(double x) _horizon = _curve(const [
  (0, 0.3525), (0.1, 0.3463), (0.2, 0.3404), (0.3, 0.3345), (0.4, 0.3305), //
  (0.5, 0.3274), (0.6, 0.324), (0.75, 0.3216), (0.9, 0.3232), (1, 0.3255),
]);

/// A line that stays a little under the ridge.
final double Function(double x) _floor = _curve(const [
  (0, 0.69), (0.2, 0.65), (0.42, 0.62), (0.6, 0.745), (0.8, 0.81), //
  (1, 0.865),
]);

const _skyXs = [0.0, 0.2, 0.42, 0.62, 1.0];

/// How far the rows of the sky that follow the horizon sit from it.
const _skyRows = [
  -0.13, -0.075, -0.04, -0.022, -0.01, 0.0, 0.01, 0.022, 0.04, 0.082, 0.185, //
];

/// The colors of the sky, a line for each row from the top down.
const _skyColors = [
  [0x04130c, 0x031511, 0x041416, 0x041519, 0x041214],
  [0x03161d, 0x051622, 0x051724, 0x041926, 0x041926],
  [0x031b27, 0x031c2f, 0x051c35, 0x071c37, 0x091c3a],
  [0x071a37, 0x0f1e3f, 0x131f46, 0x141e4a, 0x18224d],
  [0x241e3a, 0x262146, 0x29244f, 0x2d2753, 0x302752],
  [0x542439, 0x4f2548, 0x532854, 0x552a57, 0x582857],
  [0x8f2b33, 0x8d2c43, 0x8e2e4f, 0x882e56, 0x8c2e52],
  [0xb7322e, 0xc33c3c, 0xc73e45, 0xc33b4a, 0xc43c4a],
  [0xd3422a, 0xe35737, 0xe95e3b, 0xe85b3f, 0xeb5d3d],
  [0xe34e29, 0xf46e35, 0xf87a3b, 0xfa7b3b, 0xfa7c3c],
  [0xe5522a, 0xf57535, 0xfc8a3d, 0xfb9643, 0xfc9b45],
  [0xd03d26, 0xed602f, 0xfa823a, 0xfb9d45, 0xfea647],
  [0xc33522, 0xdc4a28, 0xfb8238, 0xfb9240, 0xfc9b44],
  [0xc43620, 0xdc4c28, 0xfb7c34, 0xfb7f36, 0xf8662e],
];

/// The night above and the haze below, down to just under the ridge.
OMeshRect _sky() {
  return surface(
    cols: _skyXs.length,
    rows: _skyColors.length,
    us: _skyXs,
    smoothColors: false,
    at: (row, x) {
      // The last two rows run down to just under the ridge.
      final y = switch (row) {
        0 => 0.0,
        12 => lerpD(_horizon(x) + _skyRows.last, _floor(x), 0.6),
        13 => _floor(x),
        _ => _horizon(x) + _skyRows[row - 1],
      };
      return Offset(x, y);
    },
    color: (row, col, _) => _solid(_skyColors[row][col]),
  );
}

/// The columns of the far dune: where each stands, the heights of its five
/// rows, and its colors at the crest, the middle and the foot.
///
/// The first row is the haze just over the crest. From x 0.6 on the crest
/// climbs to a small peak, and the third and fourth rows close up into the
/// sharp edge of a second dune in front of it.
const _duneColumns = [
  (0.0, [0.5, 0.592, 0.61, 0.63, 0.7], [0xc43622, 0xc33522, 0xc43622]),
  (0.16, [0.508, 0.562, 0.582, 0.605, 0.66], [0xcd3c27, 0xcd3e28, 0xd64326]),
  (0.24, [0.511, 0.545, 0.563, 0.59, 0.64], [0xc93a27, 0xcb3a27, 0xd64128]),
  (0.32, [0.501, 0.526, 0.546, 0.57, 0.62], [0xc93927, 0xc33322, 0xc83726]),
  (0.39, [0.487, 0.514, 0.531, 0.552, 0.6], [0xc83826, 0xc13122, 0xc53424]),
  (0.44, [0.478, 0.511, 0.533, 0.555, 0.58], [0xe04c2d, 0xd6402a, 0xdd4a2b]),
  (0.48, [0.466, 0.504, 0.526, 0.542, 0.568], [0xec5f32, 0xea5930, 0xee6033]),
  (0.52, [0.461, 0.488, 0.51, 0.527, 0.557], [0xf87335, 0xf66d34, 0xf87336]),
  (0.57, [0.4525, 0.459, 0.468, 0.485, 0.54], [0xfa7c38, 0xfa7a38, 0xfa7b38]),
  (0.605, [0.438, 0.441, 0.4423, 0.4435, 0.52], [0xf98138, 0xf97f37, 0xf97f37]),
  (
    0.639,
    [0.411, 0.4132, 0.4293, 0.4311, 0.51],
    [0xf8883c, 0xfc9343, 0xfb853a]
  ),
  (
    0.6575,
    [0.3965, 0.3983, 0.4343, 0.4361, 0.5],
    [0xf6843b, 0xfc9444, 0xfc8d3f]
  ),
  (
    0.671,
    [0.4025, 0.4045, 0.4385, 0.4405, 0.48],
    [0xf88d3f, 0xfc9643, 0xfb913f]
  ),
  (
    0.703,
    [0.4245, 0.4265, 0.4485, 0.4505, 0.465],
    [0xfa9541, 0xfb9944, 0xfb9743]
  ),
  (0.76, [0.44, 0.442, 0.456, 0.458, 0.462], [0xfb9d45, 0xfb9d45, 0xfb9d45]),
];

/// The far dune: blurred into the haze at the left, crisp at its tip.
OMeshRect _dune() {
  final rows = [
    for (var row = 0; row < 5; row++)
      _curve([for (final (x, ys, _) in _duneColumns) (x, ys[row])]),
  ];
  return surface(
    cols: _duneColumns.length,
    rows: rows.length,
    us: [for (final (x, _, _) in _duneColumns) x],
    at: (row, x) => Offset(x, rows[row](x)),
    color: (row, col, _) {
      final (_, _, colors) = _duneColumns[col];
      final clear =
          row == 0 || row == rows.length - 1 || col == _duneColumns.length - 1;
      return fade(_solid(colors[const [0, 0, 1, 2, 2][row]]), clear ? 0 : 1);
    },
  );
}

/// Where the ripples start, along the crest of the far dune.
final double Function(double x) _rippleTop = _curve(const [
  (0.2, 0.548), (0.25, 0.538), (0.32, 0.522), (0.39, 0.509), (0.44, 0.5), //
  (0.48, 0.491), (0.52, 0.478), (0.56, 0.464), (0.6, 0.45),
]);

/// How far down a ripple runs before it is gone.
final double Function(double x) _rippleLength = _curve(const [
  (0.2, 0.058), (0.26, 0.068), (0.32, 0.078), (0.39, 0.083), (0.44, 0.08),
  (0.5, 0.078), //
  (0.56, 0.077), (0.6, 0.065),
]);

/// How far a ripple runs left for each step down, at its top and at its foot.
final double Function(double x) _leanTop = _curve(const [
  (0.2, 1.4), (0.26, 1.15), (0.32, 0.75), (0.38, 0.42), (0.43, 0.24), //
  (0.47, 0.08), (0.51, 0), (0.6, -0.04),
]);
final double Function(double x) _leanFoot = _curve(const [
  (0.2, 1.6), (0.26, 1.42), (0.32, 1.25), (0.38, 1.12), (0.43, 1.05), //
  (0.47, 0.76), (0.51, 0.4), (0.55, 0.1), (0.6, -0.02),
]);

/// How deep the ripples are along the dune: they come up slowly out of the
/// smooth sand at the left and fade where the dune turns to the light.
final double Function(double x) _rippleDepth = _curve(const [
  (0.21, 0.15), (0.25, 0.42), (0.31, 0.7), (0.37, 0.8), (0.42, 0.8), //
  (0.46, 0.6), (0.5, 0.32), (0.54, 0.16), (0.57, 0.07),
]);

/// The columns in one stretch of ripples.
const _stretch = 40;

/// Where the columns of all four stretches stand on the crest. They are
/// closest together just right of the peak of the ridge.
final List<double> _rippleXs = () {
  final step = _curve(const [
    (0.2, 1.3), (0.3, 1.08), (0.38, 1), (0.43, 0.88), (0.47, 0.84), //
    (0.52, 1), (0.585, 1.25),
  ]);
  final xs = [0.21];
  for (var i = 0; i < 4 * (_stretch - 1); i++) {
    xs.add(xs.last + 0.00226 * step(xs.last) * lerpD(0.95, 1.05, hash(3, i)));
  }
  return xs;
}();

const _lit = C(0xffff8050);
const _shaded = C(0xff9c1410);

/// One of the four stretches of wind ripples on the far dune: a lit column, a
/// shaded one, and so on. A stretch starts on the column where the one before
/// it ends.
///
/// [solid] says how strong a ripple is on each row, from its top to its foot,
/// and [depth] is the strength of them all.
OMeshRect _ripples(int stretch, double depth, List<double> solid) {
  final vertices = <OVertex>[];
  final colors = <Color?>[];
  for (var row = 0; row < solid.length; row++) {
    final t = row / (solid.length - 1);
    for (var col = 0; col < _stretch; col++) {
      final i = stretch * (_stretch - 1) + col;
      final x = _rippleXs[i];
      final length = _rippleLength(x);

      // The lean turns evenly from top to foot, which bends the ripple.
      double lean(double t) => lerpD(_leanTop(x), _leanFoot(x), t);
      // Some start a little further up their own line than others.
      final late = 0.008 * (hash(5, i) - 0.5) * (1 - t);
      final p = Offset(
        x - (lean(0) + lean(t)) / 2 * t * length - lean(0) * late,
        _rippleTop(x) + t * length + late,
      );
      // A third of the way to the rows above and below, along the ripple.
      final third = Offset(-lean(t), 1) * (length / (solid.length - 1) / 3);
      vertices.add(
        (p.dx, p.dy).v.bezier(
              north: (p.dx - third.dx, p.dy - third.dy).v,
              south: (p.dx + third.dx, p.dy + third.dy).v,
            ),
      );

      // No two are equally deep.
      final uneven = lerpD(0.85, 1, hash(7, i));
      final alpha = depth * solid[row] * _rippleDepth(x) * uneven;
      final ink = i.isEven ? fade(_lit, 0.3) : fade(_shaded, 0.45);
      colors.add(fade(ink, alpha));
    }
  }
  return OMeshRect(
    width: _stretch,
    height: solid.length,
    vertices: vertices,
    colors: colors,
  );
}

/// The rows of the plume, from its faint top to its foot in the haze: the
/// height, where its six columns stand, how solid the row is, and the colors
/// of the four columns in the middle. The outer two are clear.
const _plumeRows = [
  (
    0.08,
    [0.655, 0.672, 0.683, 0.692, 0.705, 0.725],
    0.0,
    [0x051722, 0x051723, 0x051723, 0x051723]
  ),
  (
    0.14,
    [0.638, 0.656, 0.667, 0.677, 0.687, 0.707],
    1.0,
    [0x05192d, 0x0a1834, 0x091833, 0x06182e]
  ),
  (
    0.2,
    [0.622, 0.645, 0.661, 0.674, 0.69, 0.715],
    1.0,
    [0x051b34, 0x071b37, 0x081a38, 0x061a35]
  ),
  (
    0.235,
    [0.62, 0.642, 0.663, 0.68, 0.694, 0.711],
    1.0,
    [0x0e1d3f, 0x0e1b3f, 0x171e46, 0x28214e]
  ),
  (
    0.256,
    [0.62, 0.641, 0.659, 0.676, 0.691, 0.708],
    1.0,
    [0x131f44, 0x2a204d, 0x1f1f4a, 0x1f1f4a]
  ),
  (
    0.272,
    [0.612, 0.64, 0.661, 0.672, 0.682, 0.7],
    1.0,
    [0x18204a, 0x382353, 0x412454, 0x22204d]
  ),
  (
    0.284,
    [0.612, 0.638, 0.659, 0.676, 0.6845, 0.696],
    1.0,
    [0x25234f, 0x3e2554, 0x7a285a, 0x4c2656]
  ),
  (
    0.294,
    [0.608, 0.636, 0.658, 0.677, 0.686, 0.697],
    1.0,
    [0x332551, 0x502856, 0x92285a, 0x602657]
  ),
  (
    0.305,
    [0.616, 0.643, 0.657, 0.673, 0.684, 0.7],
    1.0,
    [0x592a58, 0x782b59, 0x982a59, 0x5f2958]
  ),
  (
    0.322,
    [0.62, 0.643, 0.657, 0.672, 0.685, 0.703],
    1.0,
    [0xa93051, 0xc0324e, 0xc2324d, 0xaa314f]
  ),
  (
    0.345,
    [0.618, 0.642, 0.658, 0.674, 0.688, 0.71],
    0.65,
    [0xeb5f41, 0xea5b42, 0xea5c42, 0xee6341]
  ),
  (
    0.375,
    [0.622, 0.645, 0.659, 0.674, 0.686, 0.708],
    0.0,
    [0xfb853e, 0xfb843e, 0xfb843e, 0xfb863e]
  ),
];

/// Dust blown off the peak. [wind] leans it over, more the higher it goes.
OMeshRect _plume(double wind) {
  final columns = [
    for (var col = 0; col < 6; col++)
      _curve([for (final (y, xs, _, _) in _plumeRows) (y, xs[col])]),
  ];
  final top = _plumeRows.first.$1;
  final foot = _plumeRows.last.$1;
  return transpose(
    surface(
      cols: _plumeRows.length,
      rows: columns.length,
      smoothColors: false,
      us: [for (final (y, _, _, _) in _plumeRows) (y - top) / (foot - top)],
      at: (col, u) {
        final y = lerpD(top, foot, u);
        final lean = wind * math.max<double>(0, 0.325 - y);
        return Offset(columns[col](y) + lean, y);
      },
      color: (col, row, _) {
        final (_, _, solid, colors) = _plumeRows[row];
        final outer = col == 0 || col == 5;
        return fade(
          _solid(colors[(col - 1).clamp(0, 3)]),
          outer ? 0 : solid,
        );
      },
    ),
  );
}

/// The length of the handles along the ridge, as a part of the distance to the
/// next point.
const _nick = 0.14;

/// The black ridge. Its first two rows sit a hair apart, which gives the
/// outline a crisp, smooth edge. Short handles keep its nicks sharp.
///
/// [height] stretches it away from the line between its two ends.
OMeshRect _front(double height) {
  final points = [
    for (final (x, y) in _ridge)
      Offset(x, lerpD(lerpD(_ridge.first.$2, _ridge.last.$2, x), y, height)),
  ];
  const ink = C(0xff04120d);
  const rows = [(-0.0007, 0.0), (0.0007, 1.0)];
  final last = points.length - 1;
  return OMeshRect(
    width: points.length,
    height: 3,
    vertices: [
      for (final (shift, _) in rows)
        for (var i = 0; i <= last; i++)
          () {
            final before = points[math.max(i - 1, 0)];
            final after = points[math.min(i + 1, last)];
            final p = points[i].translate(0, shift);
            final along = (after - before) / (after - before).distance;
            final east = p + along * (after - points[i]).distance * _nick;
            final west = p - along * (points[i] - before).distance * _nick;
            return (p.dx, p.dy)
                .v
                .bezier(east: (east.dx, east.dy).v, west: (west.dx, west.dy).v);
          }(),
      for (final p in points) (p.dx, 1.01).v,
    ],
    colors: [
      for (final (_, solid) in rows)
        for (var i = 0; i <= last; i++) fade(ink, solid),
      for (var i = 0; i <= last; i++) const C(0xff05110b),
    ],
  );
}

final GalleryEntry siroccoEntry = stillLayers(
  'Sirocco',
  'Stacked meshes: night over haze, a far dune with ripples one column wide, '
      'a plume of dust, and a black ridge with a hairline edge.',
  (k) {
    final ripples = k[0] * 1.8;
    return [
      _sky(),
      _dune(),
      _ripples(0, ripples, const [0.75, 0.45]),
      _ripples(1, ripples, const [0.75, 0.75]),
      _ripples(2, ripples, const [0.5, 0.9, 0.15]),
      _ripples(3, ripples, const [0.62, 0.38]),
      _plume((k[1] - 0.5) * 1.2),
      _front(k[2]),
    ];
  },
  knobs: const [
    Knob('Ripples', 0.5, min: 0.15, max: 0.85),
    Knob('Wind', 0.5),
    Knob('Ridge', 1, min: 0.92, max: 1.4),
  ],
);
