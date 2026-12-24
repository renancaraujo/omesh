import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 992 / 1200;

/// Film grain, strongest in the midtones.
const backwashGrain = OMeshGrain(
  amount: 0.08,
  scatter: 1,
  highlights: 0.4,
);

/// Where the columns of the light stand.
const _xs = [-0.03, 0.11, 0.23, 0.44, 0.53, 0.63, 0.8, 1.03];

/// The rows of the light, top to bottom: a height and a color a column.
const _rows = <(List<double>, List<C>)>[
  (
    [-0.03, -0.03, -0.03, -0.03, -0.03, -0.03, -0.03, -0.03],
    [black, black, black, black, black, black, black, black],
  ),
  (
    [0.05, 0.08, 0.115, 0.16, 0.178, 0.203, 0.265, 0.36],
    [
      C(0xff000113),
      C(0xff040314),
      C(0xff040517),
      C(0xff020415),
      C(0xff030312),
      C(0xff02020e),
      C(0xff010106),
      black,
    ],
  ),
  (
    [0.16, 0.175, 0.19, 0.215, 0.228, 0.247, 0.295, 0.38],
    [
      C(0xff08184c),
      C(0xff08194a),
      C(0xff071245),
      C(0xff0a0d3a),
      C(0xff060a2e),
      C(0xff050929),
      C(0xff030519),
      black,
    ],
  ),
  (
    [0.23, 0.235, 0.24, 0.26, 0.273, 0.303, 0.342, 0.4],
    [
      C(0xff2246a7),
      C(0xff1d3f9e),
      C(0xff193087),
      C(0xff152872),
      C(0xff0e2161),
      C(0xff122b66),
      C(0xff05203f),
      C(0xff010105),
    ],
  ),
  (
    [0.295, 0.295, 0.295, 0.305, 0.316, 0.335, 0.36, 0.42],
    [
      C(0xff4c69f1),
      C(0xff5068f2),
      C(0xff4c66ed),
      C(0xff3b5dd9),
      C(0xff2f60ca),
      C(0xff285db0),
      C(0xff0f2959),
      black,
    ],
  ),
  (
    [0.37, 0.37, 0.365, 0.356, 0.355, 0.358, 0.378, 0.44],
    [
      C(0xff6e8cfa),
      C(0xff829dfa),
      C(0xff9eb3fb),
      C(0xff9cabfc),
      C(0xff727ef4),
      C(0xff4f56d5),
      C(0xff1e1a53),
      black,
    ],
  ),
  (
    [0.41, 0.44, 0.485, 0.5535, 0.5755, 0.5985, 0.6135, 0.625],
    [
      C(0xff7aa8f9),
      C(0xff98bcfb),
      C(0xffcce3fd),
      C(0xfff4f0fe),
      C(0xfff0e6fd),
      C(0xffd4d1fc),
      C(0xffc5c9fc),
      C(0xffa1bafd),
    ],
  ),
  (
    [0.445, 0.47, 0.504, 0.567, 0.5962, 0.62, 0.643, 0.645],
    [
      C(0xff7ea2f9),
      C(0xffacccfd),
      C(0xffd2e7fd),
      C(0xfffdf2fe),
      C(0xfffeedfd),
      C(0xffefcdfe),
      C(0xffaba0f8),
      C(0xff9397f8),
    ],
  ),
  (
    [0.46, 0.483, 0.517, 0.576, 0.607, 0.644, 0.679, 0.681],
    [
      C(0xff7184e1),
      C(0xffa9bcf8),
      C(0xffdbcdfb),
      C(0xffe8a2c9),
      C(0xfff6b5d2),
      C(0xffe7b8f8),
      C(0xffa18ff9),
      C(0xff746ef3),
    ],
  ),
  (
    [0.475, 0.497, 0.531, 0.591, 0.6225, 0.672, 0.726, 0.737],
    [
      C(0xff5458a9),
      C(0xff8480d1),
      C(0xff956dbe),
      C(0xff985990),
      C(0xffc26c9b),
      C(0xffbc80de),
      C(0xff8378ee),
      C(0xff504de4),
    ],
  ),
  (
    [0.495, 0.52, 0.553, 0.614, 0.648, 0.706, 0.768, 0.787],
    [
      C(0xff2c2e69),
      C(0xff443f80),
      C(0xff4b3c75),
      C(0xff502c5c),
      C(0xff703d6b),
      C(0xff6e499c),
      C(0xff504ab6),
      C(0xff3434b6),
    ],
  ),
  (
    [0.545, 0.572, 0.603, 0.665, 0.7, 0.753, 0.816, 0.836],
    [
      C(0xff0f122d),
      C(0xff141529),
      C(0xff17132b),
      C(0xff1d1029),
      C(0xff2c1738),
      C(0xff2f2150),
      C(0xff242053),
      C(0xff1e1a60),
    ],
  ),
  (
    [0.64, 0.66, 0.68, 0.745, 0.78, 0.822, 0.875, 0.91],
    [
      C(0xff010003),
      C(0xff010004),
      C(0xff020107),
      C(0xff060310),
      C(0xff080614),
      C(0xff0a0817),
      C(0xff0c0919),
      C(0xff090619),
    ],
  ),
  (
    [1.03, 1.03, 1.03, 1.03, 1.03, 1.03, 1.03, 1.03],
    [black, black, black, black, black, black, black, black],
  ),
];

/// The colors of the bright rim of the oval.
const _rim = [
  C(0xff000002),
  C(0xff050c21),
  C(0xff1c3f8d),
  C(0xff4c69e5),
  C(0xff7991f9),
  C(0xffa7b2fb),
  C(0xffc9d0fa),
  C(0xffe5e6fa),
  C(0xffeff0fe),
  C(0xfff3f1fe),
  C(0xffd2dcfd),
  C(0xffa1b9fc),
];

/// The rows of the dark oval, from just outside its rim in to its core
/// line. Each starts off the right side, goes left around the nose and back
/// along the bottom.
const _oval = <(List<Offset>, List<C>)>[
  (
    [
      Offset(1.04, 0.33),
      Offset(0.88, 0.33),
      Offset(0.72, 0.325),
      Offset(0.57, 0.32),
      Offset(0.42, 0.32),
      Offset(0.285, 0.34),
      Offset(0.195, 0.39),
      Offset(0.18, 0.455),
      Offset(0.25, 0.508),
      Offset(0.446, 0.5545),
      Offset(0.697, 0.602),
      Offset(1.04, 0.6385),
    ],
    _rim,
  ),
  (
    [
      Offset(1.04, 0.352),
      Offset(0.88, 0.352),
      Offset(0.73, 0.35),
      Offset(0.585, 0.348),
      Offset(0.45, 0.35),
      Offset(0.33, 0.368),
      Offset(0.255, 0.405),
      Offset(0.238, 0.452),
      Offset(0.287, 0.491),
      Offset(0.45, 0.545),
      Offset(0.7, 0.5885),
      Offset(1.04, 0.628),
    ],
    _rim,
  ),
  (
    [
      Offset(1.04, 0.363),
      Offset(0.88, 0.363),
      Offset(0.732, 0.361),
      Offset(0.589, 0.36),
      Offset(0.459, 0.363),
      Offset(0.344, 0.379),
      Offset(0.276, 0.411),
      Offset(0.259, 0.453),
      Offset(0.299, 0.489),
      Offset(0.4575, 0.5385),
      Offset(0.7035, 0.583),
      Offset(1.04, 0.622),
    ],
    [
      C(0xff000002),
      C(0xff080e28),
      C(0xff2d3b92),
      C(0xff5d5ce1),
      C(0xff898afa),
      C(0xffaaabf9),
      C(0xffc5c4fb),
      C(0xffd7d6fb),
      C(0xffd0d3fc),
      C(0xffb3b8fb),
      C(0xffa8b5f9),
      C(0xff9fbafd),
    ],
  ),
  (
    [
      Offset(1.04, 0.378),
      Offset(0.88, 0.376),
      Offset(0.735, 0.374),
      Offset(0.595, 0.373),
      Offset(0.47, 0.377),
      Offset(0.365, 0.392),
      Offset(0.305, 0.418),
      Offset(0.287, 0.455),
      Offset(0.325, 0.485),
      Offset(0.472, 0.529),
      Offset(0.71, 0.573),
      Offset(1.04, 0.609),
    ],
    [
      C(0xff000002),
      C(0xff0c0e28),
      C(0xff312c7d),
      C(0xff5a48c6),
      C(0xff816fef),
      C(0xff9e91fa),
      C(0xffa9a1fa),
      C(0xffaba6fb),
      C(0xff8f92f4),
      C(0xff7a73d8),
      C(0xff686bc9),
      C(0xff546dd8),
    ],
  ),
  (
    [
      Offset(1.04, 0.405),
      Offset(0.885, 0.401),
      Offset(0.75, 0.398),
      Offset(0.62, 0.397),
      Offset(0.505, 0.4),
      Offset(0.415, 0.411),
      Offset(0.36, 0.43),
      Offset(0.342, 0.456),
      Offset(0.372, 0.475),
      Offset(0.4985, 0.5135),
      Offset(0.7225, 0.5545),
      Offset(1.04, 0.5915),
    ],
    [
      C(0xff000002),
      C(0xff0a071b),
      C(0xff1f133f),
      C(0xff312371),
      C(0xff4e3dac),
      C(0xff6659d2),
      C(0xff6b65e3),
      C(0xff706fe6),
      C(0xff6462d2),
      C(0xff514ca5),
      C(0xff39387b),
      C(0xff283775),
    ],
  ),
  (
    [
      Offset(1.04, 0.445),
      Offset(0.9, 0.436),
      Offset(0.785, 0.428),
      Offset(0.68, 0.427),
      Offset(0.585, 0.43),
      Offset(0.515, 0.436),
      Offset(0.47, 0.445),
      Offset(0.455, 0.458),
      Offset(0.475, 0.467),
      Offset(0.585, 0.484),
      Offset(0.765, 0.511),
      Offset(1.04, 0.545),
    ],
    [
      C(0xff000003),
      C(0xff050311),
      C(0xff09071e),
      C(0xff140d39),
      C(0xff1e1953),
      C(0xff2b2778),
      C(0xff363692),
      C(0xff3c3a9a),
      C(0xff36368c),
      C(0xff24245a),
      C(0xff14143a),
      C(0xff0f0e2d),
    ],
  ),
  (
    [
      Offset(1.04, 0.493),
      Offset(0.92, 0.483),
      Offset(0.83, 0.473),
      Offset(0.75, 0.467),
      Offset(0.69, 0.463),
      Offset(0.65, 0.46),
      Offset(0.625, 0.458),
      Offset(0.62, 0.457),
      Offset(0.625, 0.456),
      Offset(0.69, 0.457),
      Offset(0.83, 0.467),
      Offset(1.04, 0.487),
    ],
    [
      C(0xff040111),
      C(0xff020215),
      C(0xff030418),
      C(0xff090a22),
      C(0xff0e0d2f),
      C(0xff13103a),
      C(0xff16153f),
      C(0xff171541),
      C(0xff16153f),
      C(0xff0e0d2f),
      C(0xff030418),
      C(0xff040111),
    ],
  ),
];

/// A smooth curve through [ys] at the uneven stops [xs].
double _through(List<double> xs, List<double> ys, double x) {
  final n = xs.length - 1;
  var i = 0;
  while (i < n - 1 && x > xs[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = math.max(j - 1, 0);
    final b = math.min(j + 1, n);
    return (ys[b] - ys[a]) / (xs[b] - xs[a]);
  }

  final h = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / h;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * ys[i] +
      (t3 - 2 * t2 + t) * h * slope(i) +
      (3 * t2 - 2 * t3) * ys[i + 1] +
      (t3 - t2) * h * slope(i + 1);
}

/// The height of a row of the light at [x].
double _height(int row, double x) => _through(_xs, _rows[row].$1, x);

/// The row where the haze above ends in full blue.
const _crest = 5;

/// The bright row along the lower edge.
const _edge = 7;

/// The sheet of light. [haze] scales how far the blue climbs above it,
/// [spill] how far the color falls away below it.
OMeshRect _light(double haze, double spill) => surface(
      cols: _xs.length,
      rows: _rows.length,
      space: OMeshColorSpace.linear,
      us: [for (final x in _xs) (x - _xs.first) / (_xs.last - _xs.first)],
      at: (row, u) {
        final x = lerpD(_xs.first, _xs.last, u);
        final y = _height(row, x);
        final crest = _height(_crest, x);
        final edge = _height(_edge, x);
        if (row == 0) {
          final below = crest + (_height(1, x) - crest) * haze;
          return Offset(x, math.min(y, below - 0.05));
        }
        if (row == _rows.length - 1) {
          final above = edge + (_height(row - 1, x) - edge) * spill;
          return Offset(x, math.max(y, above + 0.05));
        }
        if (row < _crest) return Offset(x, crest + (y - crest) * haze);
        if (row > _edge) return Offset(x, edge + (y - edge) * spill);
        return Offset(x, y);
      },
      color: (row, col, _) => _rows[row].$2[col],
    );

/// How far along its row each point of the oval stands. The points along the
/// bottom are twice as far apart.
const _stops = [0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 10.0, 12.0, 14.0];

/// Two guides at the columns of the light, over and under the oval. A
/// stretched oval keeps its place between them.
const _roof = [0.3, 0.33, 0.36, 0.356, 0.355, 0.358, 0.378, 0.44];
const _groove = [0.385, 0.43, 0.475, 0.543, 0.562, 0.581, 0.604, 0.623];

double _roofAt(double x) => _through(_xs, _roof, x);
double _grooveAt(double x) => _through(_xs, _groove, x);

/// The dark oval. [reach] stretches it to the left from the right side of
/// the picture.
OMeshRect _shade(double reach) => surface(
      cols: _stops.length,
      rows: _oval.length,
      us: _stops,
      at: (row, u) {
        final points = _oval[row].$1;
        final x = _through(_stops, [for (final p in points) p.dx], u);
        final y = _through(_stops, [for (final p in points) p.dy], u);
        final moved = 1.04 - (1.04 - x) * reach;
        final part = (y - _roofAt(x)) / (_grooveAt(x) - _roofAt(x));
        return Offset(moved, lerpD(_roofAt(moved), _grooveAt(moved), part));
      },
      // The outermost row is clear.
      color: (row, col, _) => fade(_oval[row].$2[col], row == 0 ? 0 : 1),
    );

final GalleryEntry backwashEntry = stillLayers(
  'Backwash',
  'A sheet of light whose rows follow its two edges, and over it a dark '
      'oval of nested curves with a bright rim that melts into the sheet.',
  (k) => [
    _light(lerpD(0.4, 1.6, k[2]), lerpD(0.4, 1.6, k[1])),
    _shade(lerpD(0.89, 1.11, k[0])),
  ],
  knobs: const [
    Knob('Reach', 0.5),
    Knob('Spill', 0.5),
    Knob('Haze', 0.5),
  ],
  aspect: _aspect,
);
