import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 1232 / 928;

/// The grain every mesh of the example is drawn with.
const sunspotGrain = OMeshGrain(
  amount: 0.007,
  scatter: 0.5,
  shadows: 0.8,
  highlights: 0.4,
);

/// The colors of a sheet, [cols] to a row, as hex numbers with space between.
List<List<C>> _rows(int cols, String hex) {
  final all = [
    for (final rgb in hex.trim().split(RegExp(r'\s+')))
      C(0xff000000 | int.parse(rgb, radix: 16)),
  ];
  return [
    for (var i = 0; i < all.length; i += cols) all.sublist(i, i + cols),
  ];
}

/// A smooth line through [points], given as x and y with x going up. It never
/// overshoots a point, and past the ends it runs on level.
double Function(double x) _line(List<(double, double)> points) {
  final n = points.length;
  final slopes = [
    for (var i = 0; i < n - 1; i++)
      (points[i + 1].$2 - points[i].$2) / (points[i + 1].$1 - points[i].$1),
  ];
  final tangents = [
    for (var i = 0; i < n; i++)
      if (i == 0 || i == n - 1)
        0.0
      else if (slopes[i - 1] * slopes[i] <= 0)
        0.0
      else
        2 * slopes[i - 1] * slopes[i] / (slopes[i - 1] + slopes[i]),
  ];
  return (x) {
    if (x <= points.first.$1) return points.first.$2;
    if (x >= points.last.$1) return points.last.$2;
    var i = 0;
    while (x > points[i + 1].$1) {
      i++;
    }
    final (x0, y0) = points[i];
    final (x1, y1) = points[i + 1];
    final h = x1 - x0;
    final t = (x - x0) / h;
    final t2 = t * t;
    final t3 = t2 * t;
    return (2 * t3 - 3 * t2 + 1) * y0 +
        (t3 - 2 * t2 + t) * h * tangents[i] +
        (3 * t2 - 2 * t3) * y1 +
        (t3 - t2) * h * tangents[i + 1];
  };
}

/// A mesh with its columns at [xs] and one row for each of [ys].
OMeshRect _sheet(
  List<double> xs,
  List<double Function(double x)> ys,
  Color Function(int row, int col) color, {
  OMeshColorSpace? space,
}) {
  final from = xs.first;
  final span = xs.last - from;
  return surface(
    cols: xs.length,
    rows: ys.length,
    us: [for (final x in xs) (x - from) / span],
    space: space,
    at: (row, u) => Offset(from + span * u, ys[row](from + span * u)),
    color: (row, col, _) => color(row, col),
  );
}

// ---- The sky ---------------------------------------------------------------

const _skyXs = [-0.02, 0.14, 0.28, 0.42, 0.57, 0.68, 0.8, 1.02];

/// The brightest line of the white bank, which climbs to the foot of the dune.
final double Function(double x) _bank = _line(const [
  (-0.02, 0.636),
  (0.14, 0.636),
  (0.28, 0.610),
  (0.42, 0.601),
  (0.53, 0.570),
  (1.02, 0.560),
]);

/// Slate at the top, a deep blue edge, then blue going pale to a white bank,
/// with a pink blush where the sun stands.
final List<List<C>> _sky = _rows(8, '''
192430 1a2531 1a2530 1b242e 1a242d 1b242c 1b232c 192228
1b2a3d 1a283a 1b2636 1a2532 1b2531 1b242e 1b242b 192228
263b76 22315f 203154 1d2b44 1b2738 1b2632 1b252f 1a242c
3249a0 2d4288 293d76 283562 23324e 202e48 1c2838 1b262e
4866d4 4159b9 3b52a7 364c8e 304075 283661 20314e 1c2a3a
6788fd 5f7af1 5a76e0 566cc8 4e63ad 435499 334277 1f2f4c
7e9cfc 7898fd 738bf6 6c83de 7c8ad6 6a7dc8 475a96 283858
869bfd 879cfc 8a98f3 999ae6 bca6da 9a9cde 4a5c9e 344270
88a3fd 8ea4fd 98a3fb aba5f2 ecb4d6 c4acde 41518c 3c4c80
98b5fe 9bb5fc b2c3fc b4befb d4b8ea b4b0ec 4456a0 4456a0
cbe0fb c6ddfc c4dbfe c4d7fd c4c0f6 9aaaf0 4456a0 4456a0
eaf2ff e0eafe d3e6fd dcecfd b4c4fd 9aaaf0 4456a0 4456a0
c8d8fe 90aafc 7c9afa 92a8fa 90a6fa 9aaaf0 4456a0 4456a0
''');

/// The sky, with its blush [shift] lower than usual.
OMeshRect _skyMesh(double shift) {
  double Function(double) level(double y, [double follow = 0]) =>
      (x) => y + shift * follow * bell(x - 0.57, 0.16);
  double Function(double) toBank(double f) {
    final from = level(0.51, 0.9);
    return (x) => lerpD(from(x), _bank(x), f);
  }

  final last = _line(const [
    (-0.02, 0.675),
    (0.14, 0.722),
    (0.28, 0.738),
    (0.42, 0.750),
    (1.02, 0.760),
  ]);
  return _sheet(
    _skyXs,
    [
      level(-0.02),
      level(0.20),
      level(0.29),
      level(0.33),
      level(0.37),
      level(0.41, 0.2),
      level(0.4475, 0.6),
      level(0.4775, 0.9),
      level(0.51, 0.9),
      toBank(0.35),
      toBank(0.75),
      _bank,
      last,
    ],
    (row, col) => _sky[row][col],
  );
}

// ---- The far ridge ---------------------------------------------------------

const _farXs = [0.755, 0.81, 0.87, 0.94, 1.02];

/// A dark hill on the right. Its crest climbs out of the sky, and its foot
/// turns blue as it sweeps down behind the dune.
OMeshRect _farRidge() {
  final crest = _line(const [
    (0.755, 0.452),
    (0.81, 0.426),
    (0.87, 0.404),
    (0.94, 0.403),
    (1.02, 0.384),
  ]);
  final foot = _line(const [
    (0.755, 0.474),
    (0.81, 0.481),
    (0.87, 0.493),
    (1.02, 0.508),
  ]);
  // How far below the crest the hill is darkest.
  final under = _line(const [(0.81, 0.016), (0.94, 0.022), (1.02, 0.028)]);
  final end = _line(const [
    (0.755, 0.510),
    (0.81, 0.540),
    (0.87, 0.556),
    (0.94, 0.565),
    (1.02, 0.575),
  ]);
  final colors = _rows(5, '''
35467c 314076 24355a 1e2b41 1c2838
35467c 314076 222f4a 202c40 1d2939
3b4d85 33447a 2c3d6f 2a3a67 273763
3b4d85 33447a 405099 475eb0 485eb5
''');
  const solid = [0.0, 0.7, 1.0, 1.0, 1.0];
  return _sheet(
    _farXs,
    [
      (x) => crest(x) - 0.014,
      (x) => crest(x) + under(x),
      foot,
      end,
    ],
    (row, col) => fade(colors[row][col], row == 0 ? 0 : solid[col]),
    space: OMeshColorSpace.linear,
  );
}

// ---- The dune --------------------------------------------------------------

/// The skyline of the dune.
final double Function(double x) _ridge = _line(const [
  (0.28, 0.640),
  (0.32, 0.634),
  (0.40, 0.622),
  (0.44, 0.614),
  (0.48, 0.600),
  (0.52, 0.576),
  (0.56, 0.555),
  (0.60, 0.532),
  (0.64, 0.506),
  (0.68, 0.482),
  (0.70, 0.4735),
  (0.72, 0.469),
  (0.74, 0.4695),
  (0.76, 0.4745),
  (0.80, 0.488),
  (0.84, 0.510),
  (0.88, 0.529),
  (0.92, 0.544),
  (0.96, 0.553),
  (1.02, 0.558),
]);

/// The crest of the low hill in front of the dune.
final double Function(double x) _hill = _line(const [
  (0.28, 0.690),
  (0.40, 0.675),
  (0.50, 0.665),
  (0.60, 0.660),
  (0.70, 0.650),
  (0.76, 0.632),
  (0.80, 0.614),
  (0.84, 0.601),
  (0.88, 0.590),
  (0.92, 0.584),
  (1.02, 0.582),
]);

const _duneXs = [
  0.25, 0.36, 0.43, 0.49, 0.54, 0.575, 0.61, 0.65, 0.70, 0.75, 0.81, 0.87, //
  0.93, 1.02,
];

final List<List<C>> _dune = _rows(14, '''
b2c6ff aac2fd 9cb6fe 92a8fd 8b8ad9 e48498 e06268
    6c4a66 303c5c 2a3550 283552 2f3c6a 4055a2 475cb3
b0c5ff a6bffd 95b2fd 88a1fb 7e84d5 8a6aa8 7c5280
    604a6c 323654 2b354e 2b3759 32406f 4055a2 475cb3
acc2fd 9eb8fe 90abfe 7f97f3 6e7cce 6468b1 595b99
    4b5189 3f4474 383e68 334070 384888 4156a6 485eb5
acc0fd 9db4fd 8da8ff 819bf6 7990e8 738be2 6a85dd
    637ed6 5c77d0 5368c2 4b61b5 4258a6 4056a6 465cb4
a8bcfe aabcfe a0b3fe 95aafd 8a9ff6 849af2 7b93ec
    7490ea 6b87e0 5a72cc 4659a6 384d90 384d92 3b519b
a4b6fd a8bbfc aebafd aab4fe a4b0fc 9caafa 92a5f7
    859cf1 7b94ea 6f8bde 627ed3 5a74c7 526cbd 4d67b4
a4b6fd a8bbfc aebafe b2bcfd b4bcfc b2bafb b0b9fb
    acb8fc aab7fc a6b6fd a4b5fe a0b3ff 9ab2fb 90acf6
''');

/// The dune and the hill in front of it, in one sheet: a see-through row just
/// above the skyline, a full one just below it, and the rest down to the
/// water.
OMeshRect _duneMesh(double Function(double x) ridge) {
  // How far the edge spreads: soft on the long left tail, crisp by the sun
  // and over the crest, soft again as the dune runs out.
  final blur = _line(const [
    (0.28, 0.020),
    (0.42, 0.013),
    (0.50, 0.010),
    (0.57, 0.005),
    (0.70, 0.007),
    (0.78, 0.010),
    (0.87, 0.010),
    (1.02, 0.012),
  ]);
  double Function(double) part(double f) =>
      (x) => lerpD(ridge(x) + blur(x), _hill(x), f);
  return _sheet(
    _duneXs,
    [
      (x) => ridge(x) - blur(x),
      part(0),
      part(0.16),
      part(0.42),
      _hill,
      (x) => _hill(x) + 0.018,
      (x) => lerpD(_hill(x) + 0.022, 0.73, 0.5),
      (_) => 0.8,
    ],
    // The see-through row has the colors of the row below it, so the edge
    // fades without going grey.
    (row, col) => fade(
      _dune[math.max(0, row - 1)][col],
      row == 0 || col == 0 ? 0 : (col == 1 ? 0.8 : 1),
    ),
    space: OMeshColorSpace.linear,
  );
}

// ---- The water -------------------------------------------------------------

/// The near edge of the white bank, where the water begins.
final double Function(double x) _shore = _line(const [
  (-0.02, 0.6475),
  (0.06, 0.6580),
  (0.16, 0.6800),
  (0.24, 0.693),
  (0.40, 0.710),
  (0.60, 0.732),
  (0.80, 0.750),
  (1.02, 0.757),
]);

/// The middle of the smoky band that runs down across the water.
final double Function(double x) _smoke = _line(const [
  (-0.02, 0.742),
  (0.12, 0.749),
  (0.20, 0.758),
  (0.30, 0.774),
  (0.40, 0.786),
  (0.50, 0.802),
  (0.62, 0.828),
  (0.74, 0.853),
  (0.86, 0.885),
  (1.02, 0.915),
]);

const _waterXs = [-0.02, 0.1, 0.2, 0.3, 0.4, 0.5, 0.62, 0.74, 0.86, 1.02];

final List<List<C>> _water = _rows(10, '''
96b0fe 91acfc 8ea6f9 9fb0f6 aab4f4 aab4f8 aeb6f8 b0bafc a4b5fd 94aefb
6f88e4 748de6 7a8edc 8391d6 9298d4 979cda a6aeec a8b5fc a3b8fd a4bcfd
677cce 667bc9 697cc5 717dc0 8486c2 8389c8 8f98dc 99a6ec 91a8fb 8faafc
859ff4 859cee 8599e4 8da0ea 98a4ea 9ca8ee 9ba4ea 9aaaf4 92abfb 8fabfb
b8cafc b9cafc becdfd c6d1fc cfd4fc c8cdfc b6befc b0c0fd a0b9fe 95b1fb
c2d1fd c3d2fc c3d2fc c5d4fc cfd6fc d2d8fd cdd4fd cfd2fd adc3fd 9cb7f8
''');

OMeshRect _waterMesh() {
  // A hair at the far left, where the bank ends in a crisp edge, and soon
  // wide, where the water starts without one.
  final blur = _line(const [
    (-0.02, 0.0065),
    (0.06, 0.012),
    (0.20, 0.027),
    (0.40, 0.034),
    (1.02, 0.03),
  ]);
  double below(double x, double f) => lerpD(_smoke(x), 1.02, f);
  return _sheet(
    _waterXs,
    [
      (x) => _shore(x) - blur(x),
      (x) => _shore(x) + blur(x),
      (x) => (_shore(x) + blur(x) + _smoke(x)) / 2,
      _smoke,
      (x) => below(x, 0.17),
      (x) => below(x, 0.5),
      (_) => 1.02,
    ],
    // The see-through row has the colors of the row below it, so the edge
    // fades without going grey.
    (row, col) => fade(_water[math.max(0, row - 1)][col], row == 0 ? 0 : 1),
    space: OMeshColorSpace.linear,
  );
}

// ---- The light on the water ------------------------------------------------

/// The middle of the streak.
final double Function(double x) _streak = _line(const [
  (0.16, 0.7112),
  (0.28, 0.7262),
  (0.44, 0.7480),
  (0.60, 0.7665),
  (0.72, 0.7790),
  (0.84, 0.7885),
  (1.02, 0.799),
]);

/// The reflection under the streak: a smudge of coral, then a pale pink that
/// falls to the bottom. Below 1 a lower [glow] makes it fainter and more lilac;
/// above 1 it gets wider and the coral reaches further down.
OMeshRect _reflection(double glow) {
  final more = math.max<double>(0, glow - 1) / 0.6;
  final ys = [
    0.766,
    0.812,
    0.834 + 0.018 * more,
    0.860 + 0.050 * more,
    0.901 + 0.055 * more,
    1.02,
  ];
  // The spread and the slope of each row turn on this x.
  const middle = 0.56;
  // Left rim, left body, middle, right body, right rim, on each row.
  const xs = [
    [0.390, 0.505, 0.560, 0.620, 0.750],
    [0.400, 0.525, 0.558, 0.605, 0.712],
    [0.410, 0.530, 0.562, 0.602, 0.708],
    [0.405, 0.515, 0.565, 0.612, 0.712],
    [0.390, 0.500, 0.570, 0.635, 0.725],
    [0.350, 0.500, 0.575, 0.660, 0.800],
  ];
  const slope = [0.11, 0.13, 0.10, 0.10, 0.05, 0.0];
  final colors = _rows(5, '''
d0a8d0 ecb4cc f8c0d4 f2c4e4 dcc0ee
c595b8 f3a0b2 fba8b6 f3b0c9 bcb2ee
cca0c0 f7a6b6 fcabb6 f6a8bc b8aae4
d4bcea f8c6e2 fbc6d8 f6bedc b0a8e2
dcd6fa fbdef6 fcdeef f8d4f7 b8bcfd
d4d6fb f4dffb fde4fb f2dcfa c4cbfc
''');
  const lilac = C(0xffc8bcf6);
  final light = math.min<double>(1, glow);
  final spread = lerpD(0.8, 1, light) + 0.35 * more;
  return OMeshRect(
    width: 5,
    height: ys.length,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < ys.length; r++)
        for (final x in xs[r])
          (
            middle + (x - middle) * spread,
            ys[r] + slope[r] * (x - middle) * spread,
          ).v,
    ],
    colors: [
      for (var r = 0; r < ys.length; r++)
        for (var c = 0; c < 5; c++)
          fade(
            mix(lilac, colors[r][c], light),
            c == 0 || c == 4 ? 0 : (r == 0 ? 0.85 : 1) * light,
          ),
    ],
  );
}

/// The streak: a thin white line between two needle tips, in a pink glow that
/// is tall above it and short below. To the right a second, faint line parts
/// from its lower side.
OMeshRect _streakMesh() {
  const xs = [0.17, 0.28, 0.42, 0.53, 0.59, 0.70, 0.87, 1.02];
  final core = _rows(8, '''
d8a4d0 f8aecb fdc6da ffffff ffffff fdd0e6 e6c8f4 c0c4fd
''').single;
  final line = _rows(8, '''
d0a0d8 eea6c8 fabad4 fcd0e8 fcd4ea fac8e4 dec4f4 c0c4fd
''').single;
  const hot = [0.0, 0.95, 1.0, 1.0, 1.0, 1.0, 0.8, 0.0];
  const above = [0.0, 0.18, 0.42, 0.8, 0.75, 0.28, 0.1, 0.0];
  const halo = [0.0, 0.7, 0.95, 1.0, 1.0, 0.85, 0.5, 0.0];
  const second = [0.0, 0.0, 0.0, 0.0, 0.0, 0.14, 0.44, 0.30];
  const glow = C(0xfff6cce8);
  const pale = C(0xffc8ccff);
  // How thick the line is, from its thin left end.
  final thick = _line(const [
    (0.17, 0.3),
    (0.27, 0.65),
    (0.37, 1.0),
    (0.53, 1.15),
    (0.60, 1.25),
    (0.75, 1.3),
    (1.02, 1.1),
  ]);
  final part = _line(const [
    (0.17, 0.018),
    (0.66, 0.018),
    (0.75, 0.022),
    (0.80, 0.0257),
    (0.90, 0.0335),
    (1.02, 0.0445),
  ]);
  return _sheet(
    xs,
    [
      (x) => _streak(x) - 0.012 - 0.045 * thick(x),
      (x) => _streak(x) - 0.003 - 0.014 * thick(x),
      (x) => _streak(x) - 0.0065 * thick(x),
      _streak,
      (x) => _streak(x) + 0.0062 * thick(x),
      (x) => _streak(x) + part(x) - 0.004,
      (x) => _streak(x) + part(x),
      (x) => _streak(x) + part(x) + 0.007,
    ],
    (row, col) => switch (row) {
      0 => fade(glow, 0),
      1 => fade(glow, above[col]),
      2 => fade(line[col], 0.9 * halo[col]),
      3 => fade(core[col], hot[col]),
      4 => fade(line[col], 0.75 * halo[col]),
      5 => fade(pale, 0.1 * second[col]),
      6 => fade(pale, second[col]),
      _ => fade(pale, 0),
    },
    space: OMeshColorSpace.linear,
  );
}

// ---- The sun ---------------------------------------------------------------

const _sunX = 0.573;

/// The sun: rings around a small tilted white lens, with a pale rim and a pink
/// glow that fades into the sky. [y] is its height.
OMeshRect _sun(double y) {
  // Half the width and half the height of each ring, in picture widths.
  const sizes = [
    (0.0, 0.0),
    (0.0125, 0.0036),
    (0.0165, 0.0062),
    (0.030, 0.014),
    (0.085, 0.040),
  ];
  final colors = [
    white,
    white,
    const C(0xffffc8d0),
    fade(const C(0xffffb6cc), 0.5),
    fade(const C(0xfff4b4d0), 0),
  ];
  return surface(
    cols: 7,
    rows: sizes.length,
    closed: true,
    space: OMeshColorSpace.linear,
    at: (ring, u) {
      final (rx, ry) = sizes[ring];
      final a = tau * u;
      final tilt = ring < 3 ? -0.24 : -0.08;
      final dx = rx * math.cos(a);
      final dy = ry * math.sin(a);
      return Offset(
        _sunX + dx * math.cos(tilt) - dy * math.sin(tilt),
        y + (dx * math.sin(tilt) + dy * math.cos(tilt)) * _aspect,
      );
    },
    color: (ring, _, __) => colors[ring],
  );
}

/// Thin strokes along one line: two faint blue wisps in the pale sky on the
/// left, then the red flare that runs level through the sun, at height [y].
OMeshRect _strokes(double y) {
  const xs = [
    -0.02,
    0.045,
    0.14,
    0.29,
    0.38,
    0.46,
    0.51,
    0.55,
    _sunX,
    0.605,
    0.65,
    0.72,
  ];
  final path = _line([
    (-0.02, 0.5225),
    (0.045, 0.530),
    (0.14, 0.553),
    (0.29, 0.584),
    (0.38, 0.592),
    (0.46, y),
    (0.72, y),
  ]);
  const light = [
    0.5,
    0.4,
    0.0,
    0.35,
    0.0,
    0.0,
    0.6,
    0.5,
    0.8,
    0.6,
    0.25,
    0.0,
  ];
  final color = _rows(12, '''
7494f6 7c9af8 9cb4fc b0c8fc b8ccfc f0a0c8 fcb2cc ffa8b8 ffffff
    ff6a64 e85058 a04050
''').single;
  // How far a stroke spreads above and below its middle.
  final over = _line(const [(0.38, 0.005), (0.51, 0.005), (0.62, 0.009)]);
  final under = _line(const [(0.38, 0.018), (0.51, 0.005), (0.62, 0.010)]);
  return _sheet(
    xs,
    [(x) => path(x) - over(x), path, (x) => path(x) + under(x)],
    (row, col) => fade(color[col], row == 1 ? light[col] : 0),
    space: OMeshColorSpace.linear,
  );
}

final GalleryEntry sunspotEntry = stillLayers(
  'Sunspot',
  'Eight stacked meshes; the dune and the streak get their crisp edges from '
      'rows set close together.',
  (k) {
    // The right flank keeps its foot, so it stays on the hill in front.
    double height(double x) => lerpD(k[0], 1, smooth((x - 0.80) / 0.16));
    double ridge(double x) => 0.640 - (0.640 - _ridge(x)) * height(x);
    final sunY = ridge(_sunX) - 0.0145;
    return [
      _skyMesh(ridge(_sunX) - _ridge(_sunX)),
      _farRidge(),
      _sun(sunY),
      _duneMesh(ridge),
      _waterMesh(),
      _reflection(k[1]),
      _streakMesh(),
      _strokes(sunY - 0.001),
    ];
  },
  knobs: const [
    Knob('Dune height', 1, min: 0.78, max: 1.3),
    Knob('Reflection', 1, min: 0.3, max: 1.6),
  ],
  aspect: _aspect,
);
