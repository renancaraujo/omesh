import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The film grain over every layer of the picture.
const crimsonRidgeGrain = OMeshGrain(
  scatter: 9,
  midtones: 0.22,
  highlights: 0.1,
);

/// The points a ridge line runs through, left to right.
typedef _Line = List<(double, double)>;

/// A thin streak that fades out at both ends: the line it runs along, how
/// wide it is, its color, and its opacity at the two inner points of the line,
/// in percent.
typedef _Streak = ({
  _Line line,
  double width,
  C color,
  (int, int) strength,
});

/// How many points the line of a streak has.
const _points = 4;

/// The streaks on the hills behind the crest of the mountain, in pairs.
const List<_Streak> _ridgeStreaks = [
  (
    line: [(0.55, 0.517), (0.595, 0.5205), (0.635, 0.524), (0.69, 0.537)],
    width: 0.0025,
    color: C(0xffc81c28),
    strength: (18, 26),
  ),
  (
    line: [(0.56, 0.5265), (0.61, 0.529), (0.65, 0.5355), (0.72, 0.548)],
    width: 0.003,
    color: C(0xffff6066),
    strength: (16, 20),
  ),
];

/// The streaks in the mist on the left, in pairs.
const List<_Streak> _mistStreaks = [
  (
    line: [(-0.06, 0.674), (0.04, 0.677), (0.11, 0.677), (0.2, 0.681)],
    width: 0.007,
    color: C(0xffff9478),
    strength: (15, 13),
  ),
  (
    line: [(0.0, 0.706), (0.09, 0.716), (0.17, 0.728), (0.28, 0.737)],
    width: 0.005,
    color: C(0xffffb898),
    strength: (26, 26),
  ),
];

/// The streaks on the front slope and off its edge, in pairs.
const List<_Streak> _slopeStreaks = [
  (
    line: [(0.03, 0.775), (0.09, 0.7815), (0.14, 0.783), (0.21, 0.796)],
    width: 0.003,
    color: C(0xfff8644c),
    strength: (24, 22),
  ),
  (
    line: [(0.1, 0.81), (0.16, 0.807), (0.21, 0.809), (0.28, 0.82)],
    width: 0.004,
    color: C(0xffe03c30),
    strength: (20, 20),
  ),
  (
    line: [(0.13, 0.777), (0.2, 0.7865), (0.26, 0.802), (0.34, 0.828)],
    width: 0.0035,
    color: C(0xfff86450),
    strength: (18, 17),
  ),
  (
    line: [(0.27, 0.852), (0.35, 0.868), (0.42, 0.893), (0.56, 0.911)],
    width: 0.006,
    color: C(0xffd83028),
    strength: (9, 14),
  ),
  (
    line: [(-0.06, 0.784), (0.0, 0.7865), (0.05, 0.792), (0.11, 0.806)],
    width: 0.0035,
    color: C(0xfff0563e),
    strength: (22, 18),
  ),
  (
    line: [(-0.04, 0.838), (0.04, 0.826), (0.1, 0.829), (0.17, 0.842)],
    width: 0.005,
    color: C(0xffd02c24),
    strength: (9, 10),
  ),
  (
    line: [(0.36, 0.787), (0.44, 0.805), (0.52, 0.818), (0.61, 0.829)],
    width: 0.003,
    color: C(0xffff8870),
    strength: (22, 20),
  ),
  (
    line: [(0.4, 0.822), (0.47, 0.838), (0.55, 0.853), (0.63, 0.862)],
    width: 0.004,
    color: C(0xfff85a48),
    strength: (22, 20),
  ),
  (
    line: [(0.5, 0.834), (0.57, 0.846), (0.64, 0.853), (0.72, 0.855)],
    width: 0.003,
    color: C(0xfffc6452),
    strength: (18, 16),
  ),
  (
    line: [(0.6, 0.873), (0.68, 0.873), (0.76, 0.88), (0.84, 0.878)],
    width: 0.007,
    color: C(0xffc82026),
    strength: (9, 5),
  ),
];

/// The streaks on the dune, in pairs.
const List<_Streak> _duneStreaks = [
  (
    line: [(0.63, 0.733), (0.68, 0.715), (0.72, 0.704), (0.78, 0.699)],
    width: 0.003,
    color: C(0xffff7c66),
    strength: (10, 11),
  ),
  (
    line: [(0.47, 0.766), (0.55, 0.763), (0.62, 0.75), (0.69, 0.742)],
    width: 0.01,
    color: C(0xffa81c16),
    strength: (10, 12),
  ),
  (
    line: [(0.62, 0.816), (0.69, 0.808), (0.75, 0.803), (0.82, 0.79)],
    width: 0.004,
    color: C(0xfff04a40),
    strength: (12, 9),
  ),
  (
    line: [(0.64, 0.853), (0.74, 0.852), (0.84, 0.85), (0.94, 0.844)],
    width: 0.004,
    color: C(0xff700606),
    strength: (22, 26),
  ),
  (
    line: [(0.74, 0.762), (0.84, 0.774), (0.93, 0.778), (1.06, 0.77)],
    width: 0.014,
    color: C(0xff500404),
    strength: (10, 24),
  ),
  (
    line: [(0.68, 0.834), (0.78, 0.829), (0.88, 0.834), (0.98, 0.83)],
    width: 0.005,
    color: C(0xffc81c20),
    strength: (14, 16),
  ),
];

/// The crest of the mountain.
const _Line _mainLine = [
  (-0.01, 0.4645),
  (0.004, 0.4685),
  (0.03, 0.477),
  (0.055, 0.489),
  (0.09, 0.4965),
  (0.14, 0.493),
  (0.18, 0.484),
  (0.224, 0.4745),
  (0.268, 0.4655),
  (0.312, 0.4535),
  (0.345, 0.4475),
  (0.378, 0.454),
  (0.422, 0.471),
  (0.467, 0.492),
  (0.507, 0.508),
  (0.54, 0.519),
  (0.57, 0.5265),
  (0.605, 0.5325),
  (0.65, 0.5325),
  (0.7, 0.538),
  (0.735, 0.548),
  (0.767, 0.5575),
  (0.8, 0.564),
  (0.85, 0.5665),
  (0.9, 0.569),
  (0.95, 0.5725),
  (1.01, 0.5705),
];

/// The brightest line of the mist at the foot of the mountain.
const _Line _valleyLine = [
  (-0.01, 0.742),
  (0.08, 0.745),
  (0.19, 0.752),
  (0.3, 0.752),
  (0.343, 0.748),
  (0.4, 0.742),
  (0.46, 0.738),
  (0.53, 0.73),
  (0.61, 0.712),
  (0.7, 0.67),
  (0.8, 0.642),
  (0.9, 0.628),
  (1.01, 0.617),
];

/// The palest ridge, far off on the right.
const _Line _farLine = [
  (0.64, 0.516),
  (0.7, 0.514),
  (0.746, 0.511),
  (0.798, 0.495),
  (0.835, 0.485),
  (0.871, 0.481),
  (0.905, 0.486),
  (0.94, 0.498),
  (1.01, 0.503),
];

/// The ridge in front of [_farLine].
const _Line _nearFarLine = [
  (0.64, 0.535),
  (0.726, 0.533),
  (0.823, 0.522),
  (0.907, 0.514),
  (0.96, 0.522),
  (1.01, 0.531),
];

/// The darkest ridge of the three, low at the right edge.
const _Line _lowFarLine = [
  (0.64, 0.553),
  (0.72, 0.553),
  (0.79, 0.553),
  (0.86, 0.546),
  (0.92, 0.534),
  (0.97, 0.53),
  (1.01, 0.533),
];

/// The outer edge of the hills right behind the mountain.
const _Line _backLine = [
  (0.02, 0.49),
  (0.044, 0.4817),
  (0.073, 0.475),
  (0.109, 0.4717),
  (0.149, 0.474),
  (0.181, 0.4805),
  (0.224, 0.4705),
  (0.268, 0.4615),
  (0.312, 0.4515),
  (0.345, 0.452),
  (0.42, 0.4675),
  (0.447, 0.466),
  (0.47, 0.4715),
  (0.492, 0.4795),
  (0.515, 0.488),
  (0.545, 0.503),
  (0.59, 0.511),
  (0.63, 0.5155),
  (0.657, 0.5245),
  (0.7, 0.536),
  (0.75, 0.551),
];

/// The denser edge inside [_backLine].
const _Line _backEcho = [
  (0.02, 0.4955),
  (0.044, 0.4885),
  (0.073, 0.484),
  (0.109, 0.482),
  (0.149, 0.484),
  (0.181, 0.489),
  (0.224, 0.4775),
  (0.268, 0.4685),
  (0.312, 0.4585),
  (0.345, 0.458),
  (0.42, 0.476),
  (0.447, 0.4775),
  (0.47, 0.4815),
  (0.492, 0.4855),
  (0.515, 0.492),
  (0.545, 0.51),
  (0.59, 0.5245),
  (0.63, 0.5285),
  (0.657, 0.5325),
  (0.7, 0.542),
  (0.75, 0.556),
];

/// The upper edge of the thin veil over the dune on the right.
const _Line _duneLine = [
  (0.2, 0.753),
  (0.27, 0.75),
  (0.36, 0.738),
  (0.45, 0.72),
  (0.53, 0.69),
  (0.6, 0.664),
  (0.687, 0.65),
  (0.767, 0.6435),
  (0.827, 0.6435),
  (0.887, 0.6475),
  (0.947, 0.6585),
  (1.01, 0.679),
];

/// Where the front slope begins to show.
const _Line _frontLine = [
  (-0.01, 0.75),
  (0.05, 0.755),
  (0.1, 0.76),
  (0.17, 0.762),
  (0.25, 0.77),
  (0.32, 0.787),
  (0.4, 0.804),
  (0.5, 0.83),
  (0.62, 0.852),
  (0.8, 0.872),
  (1.01, 0.895),
];

/// Where the front slope hides what is behind it.
const _Line _ledgeLine = [
  (-0.01, 0.779),
  (0.05, 0.773),
  (0.1, 0.769),
  (0.17, 0.777),
  (0.25, 0.786),
  (0.32, 0.796),
  (0.4, 0.817),
  (0.5, 0.845),
  (0.62, 0.8735),
  (0.8, 0.886),
  (1.01, 0.912),
];

/// Where the front slope has turned dark.
const _Line _lipLine = [
  (-0.01, 0.8),
  (0.05, 0.8),
  (0.1, 0.8),
  (0.17, 0.808),
  (0.25, 0.812),
  (0.32, 0.818),
  (0.4, 0.834),
  (0.5, 0.863),
  (0.62, 0.892),
  (0.8, 0.905),
  (1.01, 0.928),
];

/// The crest of the dune.
const _Line _flankLine = [
  (0.2, 0.757),
  (0.27, 0.7545),
  (0.34, 0.7495),
  (0.4, 0.744),
  (0.47, 0.741),
  (0.533, 0.7335),
  (0.6, 0.719),
  (0.667, 0.6965),
  (0.733, 0.6745),
  (0.8, 0.6575),
  (0.85, 0.655),
  (0.9, 0.6605),
  (0.95, 0.6735),
  (1.01, 0.69),
];

/// Halfway down the shade of the front slope.
const _Line _shadeLine = [
  (-0.01, 0.843),
  (0.08, 0.843),
  (0.17, 0.843),
  (0.25, 0.846),
  (0.32, 0.855),
  (0.4, 0.87),
  (0.5, 0.893),
  (0.62, 0.91),
  (0.8, 0.942),
  (1.01, 0.968),
];

/// A faint fold low on the front slope.
const _Line _lowFoldLine = [
  (-0.01, 0.885),
  (0.08, 0.88),
  (0.17, 0.885),
  (0.25, 0.888),
  (0.32, 0.895),
  (0.4, 0.905),
  (0.5, 0.917),
  (0.62, 0.932),
  (0.8, 0.965),
  (1.01, 0.985),
];

/// The columns of the crest strip.
const _crestXs = [
  -0.01,
  0.04,
  0.09,
  0.15,
  0.2,
  0.26,
  0.305,
  0.345,
  0.385,
  0.45,
  0.52,
  0.6,
  0.7,
  0.79,
  0.89,
  1.01,
];

/// The columns of the mountain and the mist.
const _bodyXs = [
  -0.01,
  0.11,
  0.23,
  0.345,
  0.47,
  0.6,
  0.73,
  0.87,
  1.01,
];

/// The columns of the far ridges.
const _farXs = [
  0.64,
  0.72,
  0.79,
  0.835,
  0.871,
  0.91,
  0.95,
  1.01,
];

/// The columns of the hills behind the mountain.
const _backXs = [
  0.02,
  0.044,
  0.073,
  0.109,
  0.149,
  0.181,
  0.26,
  0.42,
  0.447,
  0.47,
  0.492,
  0.515,
  0.545,
  0.59,
  0.63,
  0.67,
  0.75,
];

/// The columns of the dune.
const _duneXs = [
  0.2,
  0.35,
  0.47,
  0.6,
  0.7,
  0.8,
  0.89,
  1.01,
];

/// The columns of the front slope.
const _frontXs = [
  -0.01,
  0.05,
  0.1,
  0.17,
  0.25,
  0.32,
  0.4,
  0.5,
  0.62,
  1.01,
];

/// The columns of the sky.
const _skyXs = [
  -0.01,
  0.55,
  1.01,
];

/// The heights of the rows of the sky.
const _skyYs = [
  0.0,
  0.25,
  0.32,
  0.35,
  0.395,
  0.435,
  0.472,
  0.49,
  0.507,
  0.6,
];

/// Where the rows of the mountain sit between its crest and the mist.
const _depths = [
  0.32,
  0.49,
  0.66,
  0.83,
  1.0,
];

/// The colors of the crest strip, row by row.
const _crestColors = '''
630503 590502 4c0603 400501 3f0402 360602 330400 330501 340601 420401 6a0503 9c0c14 be1e26 cf2a31 d62b30 cb262d
4d0503 480602 480602 400503 3a0502 330502 2b0401 2a0501 2b0501 3e0402 660403 950b12 b2181f d02d2e db3234 d63236
''';

/// The colors of the mountain and the mist, row by row.
const _bodyColors = '''
4d0503 450602 350502 2a0501 490502 960b12 bc1c24 d83133 d63236
690706 720906 590502 490302 780807 b11d1e ca262b d73031 d02b30
91140e a21d17 8a100b 7b0b08 a31d18 d03631 d63232 dc3335 d42e32
cc3e2d db4b39 c43728 b2291e d13f32 ea5346 e7443f e03838 d63034
fa7a5d fb7d62 f8785d ef624e f76d59 f66856 f2544b e53e3c d93337
ff9270 ff9e7c fea17e fdaa86 ffa17f fc7c65 e6483f eb4442 dc363a
ff886b fd9a77 fe9877 fd896b f97157 e75240 e4483e d63332 d12c30
''';

/// The colors of the far ridges, row by row.
const _farColors = '''
fe7d78 fd7a76 fe6769 fd515a fc4b55 fd4e57 fd4e55 fc4b53
fe8079 fd7672 fe6768 fd575c fe5057 fd4d54 fa454c f9454e
fe7f78 fb6062 fd565a fc4b52 fc454c f63e46 ed3640 e22e39
fd7a74 f85c5d ee4248 f34348 ee3c42 e9363d e12f37 dc2b36
fc716e fd716e fd5255 f8474b f23f44 ed393f e8353c e1313b
''';

/// The colors of the hills behind the mountain, row by row.
const _backColors = '''
4d0501 7c0406 aa0a14 99070d 8f060a 830307 b00c18 ec293a ee3040 ee3341 ea3440 e2303c e4343c f85056 f65054 f65054 db2d34
4d0501 84060a a40a13 97070d 8d050b 780306 a80a14 e42536 e42a39 e52c3a e42b39 dc2632 f04a52 f8484f f3444b ea3c43 d82c33
530502 8d070b 9e0911 95070f 8c040c 6b0405 9e0910 d2202e c51722 c01520 be1520 b8121b c21c26 e2323b e2333c de3039 d02a30
4b0600 540501 780605 7b0405 4e0401 3d0601 340400 a00c14 a00e18 960c14 8c0a10 84080b a4121a a8141c b0161e c0242a c9222a
''';

/// The colors of the dune, row by row.
const _duneColors = '''
fda581 fd9a7a f97761 e95247 ed4f46 eb4843 e9433f d42f33
fea07d fda17f fb846a eb5447 f1574c f04f47 e84240 c8252c
fe9f7c fda582 fd9074 f8695a ea5144 e84440 dc3639 b5191f
fea17e fda582 fe9a7a f97560 e64e40 da3b36 c62d28 ac1718
fb755a ff9373 fc7c60 eb5a47 da4236 c42c26 a51917 860d0b
fc785c fe8c6d f56950 d13d2f ba2a22 a51915 840b0a 680505
fc7b5f fd8366 f35b49 da3d33 b42220 98100f 7b0607 5c0603
fc7e61 fe7d62 ec5745 d2312e b81e20 9d0f12 820606 6e0504
''';

/// The colors of the front slope, row by row.
const _frontColors = '''
fe8466 fc8a6a fc9472 fd9775 fd9372 fd8a6a fd7a60 f15c4a c01c1a 660002
dd4031 e34a38 eb523f ea5241 e2483a d63a2e d4382d ce302b b6181a 680002
b2201a b2201a b3211a ae1e18 ac1d18 b01e1a ac1b18 a71717 9e0e12 6a0402
850a09 7f0a08 7f0a08 800908 860908 8b0a0b 8f0a0b 930a0d 8d090c 670402
5b0703 5a0502 5a0502 5a0602 600703 670603 6b0704 730504 7f0506 630503
360302 360602 360602 350501 360501 380502 3a0502 3d0602 4b0503 5a0402
''';

/// The colors of the sky, row by row.
const _skyColors = '''
140401 140500 140501
180501 1b0401 190400
260402 2e0300 2f0301
350402 500201 4e0301
700101 9e0107 9c0106
b70316 e1122b e0122b
f5283d fd4655 fe4655
fa3448 fd6a6d fe666a
fb4353 fe8a80 fe706f
fb4a56 fe9288 fe7570
''';

/// The height at [x] of the smooth curve through the points of [line].
double _y(_Line line, double x) {
  var i = 0;
  while (i < line.length - 2 && x > line[i + 1].$1) {
    i++;
  }
  double slope(int j) {
    final (x0, y0) = line[j == 0 ? 0 : j - 1];
    final (x1, y1) = line[j == line.length - 1 ? j : j + 1];
    return (y1 - y0) / (x1 - x0);
  }

  final (x0, y0) = line[i];
  final (x1, y1) = line[i + 1];
  if (x < x0) return y0 + slope(i) * (x - x0);
  if (x > x1) return y1 + slope(i + 1) * (x - x1);
  final h = x1 - x0;
  final t = (x - x0) / h;
  final s = 1 - t;
  return s * s * (1 + 2 * t) * y0 +
      t * t * (3 - 2 * t) * y1 +
      t * s * h * (s * slope(i) - t * slope(i + 1));
}

/// One row of a sheet: its height along x, the row of the color table it is
/// painted with, and its opacity along x.
typedef _Row = (
  double Function(double x) y,
  int paint,
  double Function(double x) alpha,
);

/// The opacity of a row that hides what is behind it.
double _solid(double x) => 1;

/// The opacity of a row that cannot be seen.
double _clear(double x) => 0;

/// A mesh with its columns at [xs] and one row for every item of [rows].
/// [paints] holds one color for every column of every painted row.
///
/// With [even] on, colors change at an even pace from row to row.
OMeshRect _sheet(
  List<double> xs,
  String paints,
  List<_Row> rows, {
  bool even = false,
}) {
  final colors = [
    for (final code in paints.trim().split(RegExp(r'\s+')))
      C(0xff000000 | int.parse(code, radix: 16)),
  ];
  final from = xs.first;
  final span = xs.last - from;
  return surface(
    cols: xs.length,
    rows: rows.length,
    us: [for (final x in xs) (x - from) / span],
    smoothColors: !even,
    at: (row, u) {
      final x = from + span * u;
      return Offset(x, rows[row].$1(x));
    },
    color: (row, col, _) {
      final (_, paint, alpha) = rows[row];
      return fade(colors[paint * xs.length + col], alpha(xs[col]));
    },
  );
}

/// The [streaks] in one strip, pair after pair, the first of each pair above
/// the second. A streak fades out over its width on its upper side and over
/// twice its width on its lower one, except that the second of a pair starts
/// where the first ends. Each streak moves down by its own shift.
OMeshRect _dust(
  List<(_Streak, double Function(double x, double y))> streaks,
) {
  final cols = _points * streaks.length ~/ 2;
  // The streak that [row] follows in the pair that column [col] belongs to.
  (_Streak, double Function(double x, double y)) of(int row, int col) =>
      streaks[col ~/ _points * 2 + row ~/ 3];
  return surface(
    cols: cols,
    rows: 5,
    smoothColors: false,
    at: (row, u) {
      final col = (u * (cols - 1)).round();
      final (streak, shift) = of(row, col);
      final t = u * (cols - 1) - col ~/ _points * _points;
      final i = t.floor().clamp(0, _points - 2);
      final x = lerpD(streak.line[i].$1, streak.line[i + 1].$1, t - i);
      final y = _y(streak.line, x);
      final offset = switch (row) { 0 => -1, 1 || 3 => 0, _ => 2 };
      return Offset(x, y + shift(x, y) + offset * streak.width);
    },
    color: (row, col, _) {
      final (streak, _) = of(row, col);
      final (first, second) = streak.strength;
      final strength = switch ((row.isOdd, col % _points)) {
        (true, 1) => first,
        (true, 2) => second,
        _ => 0,
      };
      return fade(streak.color, strength / 100);
    },
  );
}

final GalleryEntry crimsonRidgeEntry = stillLayers(
  'Crimson Ridge',
  'Eight stacked sheets, most following the ridge lines: rows a hair apart '
      'make crisp crests, wide ones make mist, and thin streaks make dust.',
  aspect: 992 / 1200,
  knobs: const [Knob('Peak', 0.5), Knob('Mist', 0.5), Knob('Dune', 0.5)],
  (k) {
    // How far the mountain and the dune stand above their feet.
    final rise = 0.6 + 0.8 * k[0];
    // Above the middle, the dune grows faster than it shrinks below it.
    final swell = k[2] < 0.5 ? 0.64 + 0.72 * k[2] : 0.6 + 0.8 * k[2];
    // How far each has grown past its height in the middle of its knob.
    final risen = math.max(0, 2 * k[0] - 1);
    final swollen = math.max(0, 2 * k[2] - 1);
    // Above 1, the pale rows leave the valley and climb the mountain.
    final climb = math.pow(2, k[1] < 0.5 ? 2 * k[1] - 1 : k[1] - 0.5);
    // How far the mist has grown past the middle of its knob. The strip under
    // the crest thins out with it, and the mountain behind reaches higher.
    final double thick = math.max(0, 2 * k[1] - 1);

    double main(double x) => lerpD(0.58, _y(_mainLine, x), rise);
    double far(double x) => _y(_farLine, x);
    double near(double x) => _y(_nearFarLine, x);
    double low(double x) => _y(_lowFarLine, x);
    double back(double x) => lerpD(0.58, _y(_backLine, x), rise);
    double echo(double x) => lerpD(0.58, _y(_backEcho, x), rise);
    double flank(double x) => lerpD(0.75, _y(_flankLine, x), swell);
    // How far the crest of the dune has moved down.
    double sink(double x) => flank(x) - _y(_flankLine, x);
    double valley(double x) =>
        _y(_valleyLine, x) +
        (0.8 - 0.4 * swollen) * sink(x) * smooth((x - 0.5) / 0.2);
    // How far a point on the dune moves down with its crest.
    double settle(double x, double y) =>
        sink(x) * smooth((_y(_ledgeLine, x) - y) / 0.14);
    // How far a point behind the crest moves down as the mountain sinks.
    double climbing(double x, double y) => (0.58 - y) * (1 - rise);
    // How far a point in the mist moves down as the mist grows or shrinks.
    double lift(double x, double y) {
      final top = main(x) + 0.035;
      final depth = valley(x) - top;
      final t = ((y - top) / depth).clamp(0.0, 1.0);
      return depth * (math.pow(t, climb) - t);
    }

    double veil(double x) => _y(_duneLine, x) + sink(x);
    double front(double x) => _y(_frontLine, x);
    double ledge(double x) => _y(_ledgeLine, x);
    double lip(double x) => _y(_lipLine, x);
    double shadow(double x) => _y(_shadeLine, x);
    double lowFold(double x) => _y(_lowFoldLine, x);
    // The line [y], moved down by [d].
    double Function(double) down(double Function(double) y, double d) =>
        (x) => y(x) + d;
    // The line a fraction [t] of the way from [a] to [b].
    double Function(double) between(
      double Function(double) a,
      double Function(double) b,
      double t,
    ) =>
        (x) => lerpD(a(x), b(x), t);
    // The far ridges and the dune fade in from their left ends; the hills
    // fade out at their right one.
    double inset(double x) => smooth((x - 0.64) / 0.08);
    double lateInset(double x) => smooth((x - 0.64) / 0.12);
    double ending(double x) => 1 - smooth((x - 0.65) / 0.1);
    // The haze over the crest of the dune thins out as the dune grows.
    double high(double x) => smooth((x - 0.54) / 0.16) * (1 - 0.8 * swollen);
    // The outer hill thins out as the mountain rises.
    double outer(double x) =>
        ending(x) * (1 - 0.8 * risen * smooth((x - 0.4) / 0.03));
    // The dune shows from its left end on.
    double open(double x) => smooth((x - 0.2) / 0.15);
    // How soft the crest of the mountain is.
    double melt(double x) => smooth((x - 0.4) / 0.16);
    // The stretch of the crest where the hills behind it blend into it.
    double soft(double x) => bell(x - 0.65, 0.05);
    // How soft the crest of the dune is.
    double haze(double x) => bell(x - 0.6, 0.12);
    // Where the dune has turned dark under its crest.
    double shade(double x) => flank(x) + 0.0025 + 0.01 * haze(x);

    return [
      _sheet(_skyXs, _skyColors, [
        for (final (i, y) in _skyYs.indexed) ((_) => y, i, _solid),
      ]),
      _sheet(_farXs, _farColors, [
        (down(far, -0.003), 0, _clear),
        (down(far, 0.008), 0, inset),
        (down(near, -0.004), 1, inset),
        (down(near, 0.006), 2, lateInset),
        (down(low, 0.004), 3, lateInset),
        ((_) => 0.585, 4, inset),
      ]),
      _sheet(_backXs, _backColors, [
        (down(back, -0.001), 0, _clear),
        (down(back, 0.0015), 0, outer),
        (down(echo, -0.0015), 1, ending),
        (down(echo, 0.0015), 2, ending),
        ((x) => math.max(main(x), echo(x)) + 0.026, 3, ending),
      ]),
      _sheet(_bodyXs, _bodyColors, [
        (down(main, 0.035 - 0.025 * thick), 0, _solid),
        for (final (i, t) in _depths.indexed)
          (
            between(down(main, 0.035), valley, math.pow(t, climb).toDouble()),
            i + 1,
            _solid
          ),
        (down(ledge, 0.012), 6, _solid),
      ]),
      _sheet(_crestXs, _crestColors, [
        (
          (x) => main(x) - 0.0005 - 0.0015 * melt(x) - 0.006 * soft(x),
          0,
          _clear
        ),
        ((x) => main(x) + 0.003 + 0.002 * melt(x) + 0.012 * soft(x), 0, _solid),
        (down(main, 0.045), 1, (_) => 1 - thick),
      ]),
      _sheet(_duneXs, _duneColors, [
        (down(veil, -0.007), 0, _clear),
        (veil, 1, high),
        ((x) => lerpD(veil(x), flank(x) - 0.003, 0.55), 2, high),
        ((x) => flank(x) - 0.002 - 0.003 * haze(x), 3, open),
        (shade, 4, open),
        (between(shade, ledge, 0.2), 5, open),
        (between(shade, ledge, 0.47), 6, open),
        (down(ledge, 0.01), 7, open),
      ]),
      _sheet(
        _frontXs,
        _frontColors,
        [
          (front, 0, _clear),
          (ledge, 1, _solid),
          (lip, 2, _solid),
          (shadow, 3, _solid),
          (lowFold, 4, _solid),
          ((_) => 1.03, 5, _solid),
        ],
        even: true,
      ),
      _dust([
        for (final streak in _ridgeStreaks) (streak, climbing),
        for (final streak in _mistStreaks) (streak, lift),
        for (final streak in _slopeStreaks) (streak, (_, __) => 0),
        for (final streak in _duneStreaks) (streak, settle),
      ]),
    ];
  },
);
