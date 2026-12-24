import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const sickleGrain = OMeshGrain(
  amount: 0.012,
  scatter: 0,
  highlights: 0.4,
);

/// Where the columns of the light stand.
const _xs = [
  0.0,
  0.07,
  0.15,
  0.22,
  0.31,
  0.405,
  0.52,
  0.65,
  0.77,
  0.86,
  0.93,
  1.0,
];

/// How much of the rise each of [_xs] takes.
const _give = [
  0.3,
  0.45,
  0.6,
  0.75,
  0.9,
  1.0,
  1.0,
  1.0,
  0.9,
  0.55,
  0.2,
  0.0,
];

/// The black that the light fades into: above it, and warmer below it.
const _ground = C(0xff030505);
const _floor = C(0xff060703);

/// A row of the light: its height and its color at each of [_xs].
class _Stratum {
  const _Stratum(this.ys, this.colors);

  final List<double> ys;
  final List<Color> colors;
}

/// A smooth curve through the points at [xs] and [ys], straight past both
/// ends.
double _curve(List<double> xs, List<double> ys, double x) {
  double slope(int i) {
    if (i == 0) return (ys[1] - ys[0]) / (xs[1] - xs[0]);
    final n = xs.length - 1;
    if (i == n) return (ys[n] - ys[n - 1]) / (xs[n] - xs[n - 1]);
    final a = xs[i] - xs[i - 1];
    final b = xs[i + 1] - xs[i];
    final before = (ys[i] - ys[i - 1]) / a;
    final after = (ys[i + 1] - ys[i]) / b;
    return (before * b + after * a) / (a + b);
  }

  if (x <= xs.first) return ys.first + (x - xs.first) * slope(0);
  if (x >= xs.last) return ys.last + (x - xs.last) * slope(xs.length - 1);
  var i = 0;
  while (x > xs[i + 1]) {
    i++;
  }
  final w = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / w;
  final t2 = t * t;
  final t3 = t2 * t;
  return ys[i] * (2 * t3 - 3 * t2 + 1) +
      ys[i + 1] * (3 * t2 - 2 * t3) +
      w * (slope(i) * (t3 - 2 * t2 + t) + slope(i + 1) * (t3 - t2));
}

/// The height [d] above the arc, scaled by [rise]. Heights near the arc scale
/// in full; further up they ease back to where they were.
double _lift(double d, double rise) {
  const near = 0.15;
  const far = 0.4;
  if (d <= 0 || d >= far) return d;
  if (d <= near) return d * rise;
  return lerpD(near * rise, far, (d - near) / (far - near));
}

/// The height [y] at [x], once the light above the arc is scaled by [rise].
double _lifted(double x, double y, double rise) {
  final arc = _curve(_xs, _arc.ys, x);
  return arc - _lift(arc - y, 1 + (rise - 1) * _curve(_xs, _give, x));
}

/// The light: rows that follow the arc above and below it, then rows that
/// follow the rim. [rise] scales how far the light climbs above the arc and
/// [spread] how wide the rim is.
OMeshRect _light(double rise, double spread) {
  List<double> lifted(List<double> ys) => [
        for (final (i, y) in ys.indexed) _lifted(_xs[i], y, rise),
      ];

  double pink(int i) => _rim[i] - _pink.ys[i] * spread;
  final rows = <(List<double>, List<Color>)>[
    (lifted(_sky), [for (final _ in _xs) _ground]),
    for (final s in _above) (lifted(s.ys), s.colors),
    (_arc.ys, _arc.colors),
    for (final s in _below)
      (
        [
          for (final (i, y) in s.ys.indexed)
            _arc.ys[i] +
                (y - _arc.ys[i]) *
                    (pink(i) - _arc.ys[i]) /
                    (_rim[i] - _pink.ys[i] - _arc.ys[i]),
        ],
        s.colors,
      ),
    ([for (var i = 0; i < _xs.length; i++) pink(i)], _pink.colors),
    for (final (offset, colors) in _rimRows)
      (
        [
          for (final (i, y) in _rim.indexed)
            y + offset * spread * (offset > 0 ? _fall[i] : 1),
        ],
        colors,
      ),
    ([for (final y in _rim) y + 0.4], [for (final _ in _xs) _floor]),
  ];

  return surface(
    cols: _xs.length,
    rows: rows.length,
    us: _xs,
    bg: _ground,
    smoothColors: false,
    at: (row, x) => Offset(x, _curve(_xs, rows[row].$1, x)),
    color: (row, col, _) => rows[row].$2[col],
  );
}

/// The left arm of the arc: three strands with deeper blue between them and a
/// crisp lower edge. They run together where the thread starts.
OMeshRect _arm(double rise) {
  const xs = [0.0, 0.065, 0.13, 0.185, 0.25];
  // How opaque the arm is.
  const strong = [0.75, 0.9, 0.86, 0.6, 0.0];
  // Each row's height and color at each of xs. The outer two are clear.
  const rows = [
    (
      [0.62, 0.669, 0.714, 0.732, 0.742],
      [0xff22305f, 0xff32468d, 0xff566cca, 0xff7488e2, 0xff93a5ea],
    ),
    (
      [0.634, 0.682, 0.725, 0.743, 0.754],
      [0xff24346a, 0xff3e57ac, 0xff6d88e7, 0xff8ca1ee, 0xffa4b3f1],
    ),
    (
      [0.646, 0.694, 0.733, 0.752, 0.766],
      [0xff26376f, 0xff3f58b5, 0xff6b84e3, 0xff8f9feb, 0xffb6bff3],
    ),
    (
      [0.662, 0.711, 0.745, 0.763, 0.779],
      [0xff2d4088, 0xff506ed6, 0xff7f94eb, 0xffa3afef, 0xffd0c9f3],
    ),
    (
      [0.672, 0.719, 0.75, 0.768, 0.786],
      [0xff2a3e80, 0xff475ebc, 0xff7281d8, 0xff99a4e8, 0xffc6c6f5],
    ),
    (
      [0.681, 0.727, 0.758, 0.776, 0.793],
      [0xff2c4080, 0xff4d63c0, 0xff7987e0, 0xff989fe6, 0xffbdb9f2],
    ),
    (
      [0.696, 0.735, 0.767, 0.785, 0.804],
      [0xff252d50, 0xff3c4174, 0xff5a5697, 0xff827ac6, 0xffb8b2f1],
    ),
  ];
  return surface(
    cols: xs.length,
    rows: rows.length,
    us: xs,
    space: OMeshColorSpace.linear,
    at: (row, x) => Offset(x, _lifted(x, _curve(xs, rows[row].$1, x), rise)),
    color: (row, col, _) => fade(
      Color(rows[row].$2[col]),
      row == 0 || row == rows.length - 1 ? 0 : strong[col],
    ),
  );
}

/// The ray that leaves the tip for the right edge: a fine streak with blue
/// fading out under it.
OMeshRect _ray() {
  const xs = [0.905, 0.935, 0.962, 0.982, 1.0];
  const streak = [0.53, 0.484, 0.446, 0.417, 0.39];
  const strong = [0.0, 0.3, 0.32, 0.12, 0.0];
  const blue = [0.0, 0.05, 0.14, 0.12, 0.05];
  const colors = [
    C(0xffb4b8fa),
    C(0xff8c9afa),
    C(0xff6474ec),
    C(0xff5c6cdc),
    C(0xff4c5ec4),
  ];
  const body = C(0xff6272d4);
  // How far each row stands below the streak.
  const below = [-0.018, 0.0, 0.011, 0.09];
  return surface(
    cols: xs.length,
    rows: below.length,
    us: xs,
    space: OMeshColorSpace.linear,
    at: (row, x) => Offset(x, _curve(xs, streak, x) + below[row]),
    color: (row, col, _) => switch (row) {
      0 => fade(colors[col], 0),
      1 => fade(colors[col], strong[col]),
      2 => fade(body, blue[col]),
      _ => fade(body, 0),
    },
  );
}

/// The thread of light along the arc: a bright middle row between two clear
/// ones. It is finest at the foot of the bowl, then widens and melts into the
/// tip.
OMeshRect _thread() {
  const xs = [0.17, 0.23, 0.31, 0.42, 0.55, 0.67, 0.77, 0.86, 0.93];
  const ys = [0.757, 0.777, 0.787, 0.785, 0.7605, 0.7165, 0.656, 0.57, 0.489];
  // How far the clear rows stand above and below, and how opaque the line is.
  const above = [0.008, 0.007, 0.005, 0.004, 0.004, 0.005, 0.011, 0.028, 0.03];
  const below = [0.008, 0.007, 0.005, 0.004, 0.005, 0.01, 0.026, 0.05, 0.03];
  const strong = [0.0, 0.3, 0.7, 0.9, 1.0, 0.95, 0.75, 0.4, 0.0];
  const colors = [
    C(0xffc8c8f4),
    C(0xfff0d2f0),
    C(0xffffecf4),
    C(0xfffffafa),
    C(0xffffffff),
    C(0xfffffcfc),
    C(0xfffff6fc),
    C(0xfffff0fc),
    C(0xffc0c4fa),
  ];
  return surface(
    cols: xs.length,
    rows: 3,
    us: xs,
    space: OMeshColorSpace.linear,
    at: (row, x) => Offset(
      x,
      _curve(xs, ys, x) +
          switch (row) {
            0 => -_curve(xs, above, x),
            1 => 0,
            _ => _curve(xs, below, x),
          },
    ),
    color: (row, col, _) => fade(colors[col], row == 1 ? strong[col] : 0),
  );
}

/// The far lip of the bowl: a faint line that arches over the dark from the
/// blue to the tip, with a warm dark under it.
OMeshRect _lip(double rise) {
  const xs = [0.42, 0.52, 0.62, 0.72, 0.79, 0.845, 0.878];
  const ys = [0.47, 0.415, 0.381, 0.365, 0.38, 0.425, 0.475];
  // How far the dark reaches down from the line.
  const deep = [0.04, 0.08, 0.1, 0.1, 0.09, 0.07, 0.05];
  const colors = [
    C(0xff2c4454),
    C(0xff2c4050),
    C(0xff34444c),
    C(0xff4a4044),
    C(0xff6a4448),
    C(0xff984854),
    C(0xffc86070),
  ];
  // The dark under the line, redder toward the tip.
  const warm = [
    C(0xff1e1613),
    C(0xff1e1613),
    C(0xff1e1613),
    C(0xff241613),
    C(0xff4a2422),
    C(0xff66302e),
    C(0xff66302e),
  ];
  // How opaque the line and the dark under it are.
  const line = [0.0, 0.08, 0.11, 0.12, 0.1, 0.06, 0.0];
  const dark = [0.0, 0.3, 0.44, 0.32, 0.2, 0.14, 0.0];
  final heights = [
    for (final (i, y) in ys.indexed) _lifted(xs[i], y, rise),
  ];
  final t = [for (var i = 0; i < xs.length; i++) i / (xs.length - 1)];
  // Each row stands [deep] times this far inside the line.
  const inside = [-0.08, 0.0, 0.12, 0.6, 1.15];
  return surface(
    cols: xs.length,
    rows: inside.length,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final x = _curve(t, xs, u);
      final y = _curve(t, heights, u);
      const d = 0.001;
      final along = Offset(
        _curve(t, xs, u + d) - _curve(t, xs, u - d),
        _curve(t, heights, u + d) - _curve(t, heights, u - d),
      );
      final off = _curve(t, deep, u) * inside[row] / along.distance;
      return Offset(x - along.dy * off, y + along.dx * off);
    },
    color: (row, col, _) => switch (row) {
      0 => fade(colors[col], 0),
      1 => fade(colors[col], line[col]),
      2 || 3 => fade(warm[col], dark[col]),
      _ => fade(warm[col], 0),
    },
  );
}

/// The red glow at the tip. As [strength] grows it gets hotter and trails
/// further down the edge of the bowl.
OMeshRect _flare(double rise, double strength) {
  final radii = [
    0.0,
    lerpD(0.026, 0.034, strength),
    lerpD(0.046, 0.08, strength),
    lerpD(0.064, 0.17, strength),
  ];
  const tilt = -0.3;
  final x = lerpD(0.84, 0.82, strength);
  final heart = Offset(x, _lifted(x, 0.482 + 0.4 * (0.83 - x), rise));
  final core = mix(const C(0xfff25c54), const C(0xfff8685a), 2 * strength - 1);
  // How long the rings are for their height, and how far each trails.
  final long = lerpD(0.3, 1.9, strength);
  final trail = lerpD(-0.65, 1.15, strength);
  return polar(
    segments: 6,
    rings: radii.length,
    squash: 0.8 / long,
    tilt: tilt,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    center: (ring) => heart - Offset.fromDirection(tilt, radii[ring] * trail),
    radius: (ring, _) => radii[ring] * long,
    color: (ring, _, angle) => fade(
      ring == 0
          ? core
          : mix(
              const C(0xffe75a50),
              const C(0xfff68eaa),
              0.5 * ring * math.sin(angle),
            ),
      const [0.82, 0.5, 0.15, 0.0][ring] * strength * (1.45 - 0.45 * strength),
    ),
  );
}

final GalleryEntry sickleEntry = stillLayers(
  'Sickle',
  'Rows of light follow one arc down to a glowing rim, under a faint far lip, '
      'a red flare and a hair-thin thread.',
  (k) {
    final rise = lerpD(0.6, 1.4, k[0]);
    return [
      _light(rise, lerpD(0.4, 1.6, k[1])),
      _lip(rise),
      _flare(rise, k[2] * (1.2 - 0.4 * k[2])),
      _arm(rise),
      _ray(),
      _thread(),
    ];
  },
  knobs: const [Knob('Crescent', 0.5), Knob('Rim', 0.5), Knob('Flare', 0.5)],
  aspect: 1232 / 928,
);

/// Where the black sky ends, at each of [_xs].
const _sky = [
  0.335,
  0.335,
  0.335,
  0.33,
  0.32,
  0.29,
  0.262,
  0.24,
  0.23,
  0.212,
  0.187,
  0.16,
];

/// The rows above the arc, from the top down.
const _above = <_Stratum>[
  // Where night turns to navy.
  _Stratum([
    0.56,
    0.56,
    0.56,
    0.56,
    0.554,
    0.532,
    0.501,
    0.463,
    0.423,
    0.392,
    0.369,
    0.31,
  ], [
    C(0xff12182b),
    C(0xff131522),
    C(0xff161927),
    C(0xff191b2b),
    C(0xff1d2235),
    C(0xff1d2336),
    C(0xff1d253f),
    C(0xff24263b),
    C(0xff262633),
    C(0xff242530),
    C(0xff252333),
    C(0xff151922),
  ]),
  // The foot of the blue.
  _Stratum([
    0.61,
    0.63,
    0.64,
    0.636,
    0.61,
    0.577,
    0.534,
    0.497,
    0.468,
    0.432,
    0.41,
    0.345,
  ], [
    C(0xff1e264c),
    C(0xff24284f),
    C(0xff2b2a4d),
    C(0xff333966),
    C(0xff343d69),
    C(0xff2b3b69),
    C(0xff293764),
    C(0xff333a64),
    C(0xff463f60),
    C(0xff403a54),
    C(0xff393654),
    C(0xff212236),
  ]),
  _Stratum([
    0.64,
    0.67,
    0.69,
    0.686,
    0.65,
    0.605,
    0.558,
    0.527,
    0.498,
    0.463,
    0.441,
    0.361,
  ], [
    C(0xff233262),
    C(0xff31418b),
    C(0xff3d468a),
    C(0xff5059a3),
    C(0xff535caa),
    C(0xff40519c),
    C(0xff31448c),
    C(0xff43509e),
    C(0xff6e5e9c),
    C(0xff5e5080),
    C(0xff554e84),
    C(0xff272942),
  ]),
  // The blue itself.
  _Stratum([
    0.66,
    0.697,
    0.72,
    0.72,
    0.695,
    0.651,
    0.604,
    0.565,
    0.533,
    0.497,
    0.463,
    0.373,
  ], [
    C(0xff2c3c7e),
    C(0xff435dc4),
    C(0xff6077da),
    C(0xff6d74ca),
    C(0xff7e8fe2),
    C(0xff728ae8),
    C(0xff6882e5),
    C(0xff788adf),
    C(0xffb895dc),
    C(0xffc298cd),
    C(0xff6f6db8),
    C(0xff2c2f4f),
  ]),
  // Where it opens into the pale of the bowl.
  _Stratum([
    0.6635,
    0.703,
    0.7295,
    0.734,
    0.72,
    0.688,
    0.645,
    0.6,
    0.558,
    0.517,
    0.47,
    0.3765,
  ], [
    C(0xff2c3e81),
    C(0xff4966ce),
    C(0xff6e85e3),
    C(0xff828fdd),
    C(0xff96a6ed),
    C(0xffa2b8fa),
    C(0xff9ab6fa),
    C(0xffa8b4f3),
    C(0xffd4b8e8),
    C(0xffe0bae4),
    C(0xff7a7cca),
    C(0xff2f3154),
  ]),
  _Stratum([
    0.667,
    0.709,
    0.739,
    0.748,
    0.748,
    0.725,
    0.685,
    0.634,
    0.582,
    0.536,
    0.477,
    0.38,
  ], [
    C(0xff2b3f84),
    C(0xff4e6ed8),
    C(0xff7c92eb),
    C(0xff96a9ef),
    C(0xffb1bcf4),
    C(0xffc1d1fc),
    C(0xffbdd6fd),
    C(0xffc6d1fc),
    C(0xffe0ccf1),
    C(0xffeed2f1),
    C(0xff8389db),
    C(0xff323359),
  ]),
];

/// The row on the arc, the brightest.
const _arc = _Stratum(
  [
    0.69,
    0.734,
    0.77,
    0.785,
    0.786,
    0.786,
    0.766,
    0.721,
    0.652,
    0.572,
    0.489,
    0.4,
  ],
  [
    C(0xff273a6c),
    C(0xff4556b0),
    C(0xff7580d0),
    C(0xffb3b8f0),
    C(0xffdfdcfc),
    C(0xffeaebfd),
    C(0xfff0f5fe),
    C(0xfff1f4fe),
    C(0xfff7f0fe),
    C(0xfff5e8fd),
    C(0xff959cea),
    C(0xff373e70),
  ],
);

/// The rows between the arc and the rim.
const _below = <_Stratum>[
  // The dark wedge.
  _Stratum([
    0.714,
    0.754,
    0.79,
    0.8,
    0.808,
    0.807,
    0.783,
    0.739,
    0.68,
    0.621,
    0.551,
    0.47,
  ], [
    C(0xff1a1a2b),
    C(0xff2d2947),
    C(0xff60528e),
    C(0xffa39ae4),
    C(0xffd7d7fb),
    C(0xffecedfe),
    C(0xfff5f8ff),
    C(0xfff5f8ff),
    C(0xffefeffd),
    C(0xffe1dcfa),
    C(0xffbeb5eb),
    C(0xff655a9c),
  ]),
  _Stratum([
    0.79,
    0.806,
    0.814,
    0.818,
    0.826,
    0.822,
    0.803,
    0.754,
    0.699,
    0.646,
    0.6,
    0.54,
  ], [
    C(0xff27243d),
    C(0xff454069),
    C(0xff7862ab),
    C(0xffaaa4e7),
    C(0xffd2d5f9),
    C(0xffe7e9fc),
    C(0xffeeeffd),
    C(0xfff0f2fe),
    C(0xffebe9fd),
    C(0xffe5d5f8),
    C(0xffd8b8e9),
    C(0xffad88bf),
  ]),
  // The blue streak under the wedge.
  _Stratum([
    0.84,
    0.841,
    0.843,
    0.847,
    0.848,
    0.838,
    0.808,
    0.758,
    0.7055,
    0.657,
    0.615,
    0.559,
  ], [
    C(0xff5b5aa9),
    C(0xff7876ce),
    C(0xff9fa0e5),
    C(0xffc5c5f2),
    C(0xffe1dcf9),
    C(0xffebe9fc),
    C(0xffeff0fe),
    C(0xfff0f1fe),
    C(0xffebe8fd),
    C(0xffe8d3f6),
    C(0xffdfb9e2),
    C(0xffbb8abd),
  ]),
  // The lilac band.
  _Stratum([
    0.874,
    0.879,
    0.881,
    0.881,
    0.872,
    0.851,
    0.813,
    0.762,
    0.712,
    0.668,
    0.63,
    0.578,
  ], [
    C(0xff684c79),
    C(0xffa474b1),
    C(0xffd4a9dc),
    C(0xffe6c5eb),
    C(0xffe9d9f5),
    C(0xffeee4fb),
    C(0xfff0edfe),
    C(0xfff0effe),
    C(0xffebe6fc),
    C(0xffead1f3),
    C(0xffe8b9d8),
    C(0xffc98eb4),
  ]),
];

/// The height of the rim at each of [_xs].
const _rim = [
  0.9655,
  0.9645,
  0.9605,
  0.953,
  0.936,
  0.913,
  0.877,
  0.826,
  0.777,
  0.734,
  0.695,
  0.642,
];

/// The pink on the inner side of the rim: how far above it the row runs, and
/// its colors.
const _pink = _Stratum(
  [
    0.066,
    0.05,
    0.047,
    0.045,
    0.043,
    0.04,
    0.039,
    0.039,
    0.038,
    0.039,
    0.04,
    0.042,
  ],
  [
    C(0xff6b3c43),
    C(0xffc65c5a),
    C(0xfff78e8c),
    C(0xfffcb1b2),
    C(0xfffbcdd3),
    C(0xfffadae5),
    C(0xfff9e0ef),
    C(0xfff8e1f2),
    C(0xfffbdadf),
    C(0xfffbcac8),
    C(0xfffaaeaa),
    C(0xffda8e9d),
  ],
);

/// How wide the falloff under the rim is at each of [_xs].
const _fall = [
  2.2,
  1.9,
  1.6,
  1.45,
  1.3,
  1.1,
  1.0,
  1.05,
  1.2,
  1.4,
  1.6,
  2.0,
];

/// The rows along the rim, orange to brown: how far below it each one runs,
/// and its colors. The ones under the rim stand [_fall] times as far.
const _rimRows = <(double, List<Color>)>[
  (
    -0.018,
    [
      C(0xff7c2f26),
      C(0xffd24e3b),
      C(0xfffe7054),
      C(0xfffd916c),
      C(0xfffdab84),
      C(0xfffdb892),
      C(0xfffcbd99),
      C(0xfffcbfa1),
      C(0xfffdb494),
      C(0xfffcac87),
      C(0xfffc9270),
      C(0xffeb7d6d),
    ],
  ),
  (
    0.005,
    [
      C(0xff69281d),
      C(0xff9e372a),
      C(0xffd04230),
      C(0xffed4931),
      C(0xfffa5338),
      C(0xfff95d42),
      C(0xfffa5f45),
      C(0xfff0604a),
      C(0xffdc624c),
      C(0xffdd624a),
      C(0xffd45c46),
      C(0xffd75c47),
    ],
  ),
  (
    0.0145,
    [
      C(0xff4a1b17),
      C(0xff61241e),
      C(0xff802c20),
      C(0xff973324),
      C(0xffa03828),
      C(0xffa13c2e),
      C(0xff903a32),
      C(0xff9f4138),
      C(0xff8d4138),
      C(0xff913f33),
      C(0xff8c3b2c),
      C(0xff9e3f2d),
    ],
  ),
  (
    0.021,
    [
      C(0xff421814),
      C(0xff55201a),
      C(0xff6a251d),
      C(0xff702820),
      C(0xff6a281e),
      C(0xff722d23),
      C(0xff602a27),
      C(0xff67312e),
      C(0xff6a3530),
      C(0xff693731),
      C(0xff72362d),
      C(0xff7a3423),
    ],
  ),
  (
    0.032,
    [
      C(0xff351311),
      C(0xff481a15),
      C(0xff521c16),
      C(0xff501d17),
      C(0xff44201b),
      C(0xff47231f),
      C(0xff432626),
      C(0xff47292b),
      C(0xff472624),
      C(0xff492420),
      C(0xff43211a),
      C(0xff46201a),
    ],
  ),
  (
    0.052,
    [
      C(0xff180c0a),
      C(0xff1e0f0b),
      C(0xff321310),
      C(0xff2e1310),
      C(0xff261412),
      C(0xff291716),
      C(0xff271719),
      C(0xff2b1a1b),
      C(0xff251616),
      C(0xff241412),
      C(0xff20110e),
      C(0xff1d100d),
    ],
  ),
  (
    0.1,
    [
      C(0xff0c0806),
      C(0xff0e0906),
      C(0xff100a08),
      C(0xff100a09),
      C(0xff110c0b),
      C(0xff110d0d),
      C(0xff121013),
      C(0xff121012),
      C(0xff130f0c),
      C(0xff110d0a),
      C(0xff100c09),
      C(0xff0e0905),
    ],
  ),
];
