import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const crossLightGrain = OMeshGrain(
  amount: 0.03,
  scatter: 2,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.7,
  seed: 4,
);

const _night = C(0xff090f08);

/// Where the columns of the light stand.
const _xs = [0.0, 0.13, 0.235, 0.33, 0.465, 0.615, 0.83, 1.0];

/// The rows of the light, top to bottom: the height of each at every column,
/// and its color there. They lie level on the left and climb to the right.
const _rows = <(List<double>, List<C>)>[
  (
    [
      0.14,
      0.14,
      0.14,
      0.15,
      0.17,
      0.174,
      0.115,
      0.04,
    ],
    [
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
      _night,
    ],
  ),
  (
    [
      0.29,
      0.29,
      0.3,
      0.31,
      0.33,
      0.29,
      0.215,
      0.15,
    ],
    [
      C(0xff0a121d),
      C(0xff09131d),
      C(0xff0b1520),
      C(0xff0d1721),
      C(0xff13161c),
      C(0xff1c1311),
      C(0xff1a130d),
      C(0xff17120a),
    ],
  ),
  (
    [
      0.39,
      0.39,
      0.4,
      0.41,
      0.42,
      0.355,
      0.275,
      0.215,
    ],
    [
      C(0xff0d1b39),
      C(0xff0b1b39),
      C(0xff0a1935),
      C(0xff0d1a2e),
      C(0xff221b23),
      C(0xff2e1a18),
      C(0xff2b180e),
      C(0xff29160d),
    ],
  ),
  (
    [
      0.47,
      0.47,
      0.48,
      0.495,
      0.48,
      0.405,
      0.325,
      0.26,
    ],
    [
      C(0xff102662),
      C(0xff112564),
      C(0xff14255a),
      C(0xff171e3c),
      C(0xff2a1b1f),
      C(0xff381c17),
      C(0xff441c12),
      C(0xff401b12),
    ],
  ),
  (
    [
      0.545,
      0.55,
      0.56,
      0.58,
      0.541,
      0.452,
      0.374,
      0.302,
    ],
    [
      C(0xff1b3290),
      C(0xff1d369b),
      C(0xff1e3183),
      C(0xff2d294c),
      C(0xff4a2422),
      C(0xff3a1c15),
      C(0xff672319),
      C(0xff5c1f14),
    ],
  ),
  (
    [
      0.615,
      0.615,
      0.625,
      0.64,
      0.637,
      0.551,
      0.495,
      0.463,
    ],
    [
      C(0xff2941b7),
      C(0xff2b42b6),
      C(0xff313f9d),
      C(0xff5b4777),
      C(0xffc85a51),
      C(0xffe14c35),
      C(0xffdb432e),
      C(0xffcc3a2a),
    ],
  ),
  (
    [
      0.68,
      0.68,
      0.68,
      0.69,
      0.69,
      0.635,
      0.585,
      0.54,
    ],
    [
      C(0xff3755cb),
      C(0xff3c57c4),
      C(0xff555cbe),
      C(0xff84689b),
      C(0xffd56b71),
      C(0xfff65f41),
      C(0xffe55136),
      C(0xffc93d29),
    ],
  ),
  (
    [
      0.74,
      0.74,
      0.74,
      0.75,
      0.745,
      0.71,
      0.69,
      0.675,
    ],
    [
      C(0xff4970d8),
      C(0xff5f7ad9),
      C(0xff7f7cce),
      C(0xffa684c0),
      C(0xffc97fa1),
      C(0xffd56769),
      C(0xffad544f),
      C(0xff954743),
    ],
  ),
  (
    [
      0.8,
      0.8,
      0.8,
      0.805,
      0.805,
      0.795,
      0.785,
      0.775,
    ],
    [
      C(0xff6990e2),
      C(0xff8697e5),
      C(0xffa29bdf),
      C(0xffb49cd6),
      C(0xffb194cc),
      C(0xffa07db8),
      C(0xff76629a),
      C(0xff635182),
    ],
  ),
  (
    [
      0.9,
      0.9,
      0.9,
      0.9,
      0.9,
      0.9,
      0.895,
      0.89,
    ],
    [
      C(0xffa3baec),
      C(0xffb6c0ef),
      C(0xffc0c3ef),
      C(0xffbcbeee),
      C(0xffa6b0e9),
      C(0xff889be5),
      C(0xff5c75da),
      C(0xff4a5fca),
    ],
  ),
  (
    [
      1.005,
      1.005,
      1.005,
      1.005,
      1.005,
      1.005,
      1.005,
      1.005,
    ],
    [
      C(0xffc7d6f6),
      C(0xffcddcf7),
      C(0xffcad9f5),
      C(0xffc3d2f4),
      C(0xffafc6f1),
      C(0xff8fb1ec),
      C(0xff5e8de3),
      C(0xff4b74db),
    ],
  ),
];

/// Where the columns of the shadow stand along its rows, from its left end
/// to its right tip.
const _along = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0];

/// The rows of the shadow, top to bottom: the points its edges run
/// through, and its color there. The rim is clear.
const _shadow = <(List<Offset>, List<C>)>[
  (
    [
      Offset(0.185, 0.375),
      Offset(0.285, 0.385),
      Offset(0.41, 0.4),
      Offset(0.55, 0.413),
      Offset(0.68, 0.393),
      Offset(0.83, 0.36),
    ],
    [
      C(0x000d1822),
      C(0x000d161e),
      C(0x00151718),
      C(0x002a1814),
      C(0x00321910),
      C(0x00471c13),
    ],
  ),
  (
    [
      Offset(0.165, 0.433),
      Offset(0.308, 0.44),
      Offset(0.415, 0.452),
      Offset(0.55, 0.453),
      Offset(0.68, 0.419),
      Offset(0.83, 0.38),
    ],
    [
      C(0x000d1822),
      C(0xff0c151b),
      C(0xf0161615),
      C(0xe8291812),
      C(0xf0311810),
      C(0x00471c13),
    ],
  ),
  (
    [
      Offset(0.222, 0.515),
      Offset(0.37, 0.468),
      Offset(0.447, 0.47),
      Offset(0.555, 0.47),
      Offset(0.685, 0.43),
      Offset(0.83, 0.394),
    ],
    [
      C(0x00161c34),
      C(0xff141616),
      C(0xfa1c1614),
      C(0xff2a1811),
      C(0xff351a11),
      C(0x00471c13),
    ],
  ),
  (
    [
      Offset(0.292, 0.622),
      Offset(0.405, 0.604),
      Offset(0.485, 0.552),
      Offset(0.573, 0.512),
      Offset(0.7, 0.464),
      Offset(0.835, 0.42),
    ],
    [
      C(0x00241f38),
      C(0x00432c34),
      C(0x00482824),
      C(0x003c1c14),
      C(0x003f1c11),
      C(0x00471c13),
    ],
  ),
];

/// A smooth curve through [keys] at [at], read at [x].
double _curve(List<double> at, List<double> keys, double x) {
  final n = at.length - 1;
  var i = 0;
  while (i < n - 1 && x > at[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = math.max(j - 1, 0);
    final b = math.min(j + 1, n);
    return (keys[b] - keys[a]) / (at[b] - at[a]);
  }

  final span = at[i + 1] - at[i];
  final t = (x - at[i]) / span;
  final t2 = t * t;
  final t3 = t2 * t;
  return keys[i] * (2 * t3 - 3 * t2 + 1) +
      slope(i) * span * (t3 - 2 * t2 + t) +
      keys[i + 1] * (3 * t2 - 2 * t3) +
      slope(i + 1) * span * (t3 - t2);
}

final GalleryEntry crossLightEntry = stillLayers(
  'Cross Light',
  'A mesh of light whose rows climb to the right, over a flat black '
      'ground, with a small soft black wedge on top.',
  (k) {
    final slant = 0.68 * (0.5 - k[0]);
    final size = lerpD(0.6, 1.4, k[1]);
    final rise = 0.16 * (k[2] - 0.5);

    // Turns the middle of the picture about its center, and lifts the pale
    // light at the bottom. The top and bottom edges stay where they are.
    Offset bend(double x, double y) {
      final middle = math.pow(math.sin(math.pi * y.clamp(0, 1)), 2);
      final low = smooth((y - 0.45) / 0.3) * (1 - smooth((y - 0.75) / 0.25));
      return Offset(x, y + slant * (x - 0.5) * middle - rise * low);
    }

    final ground = grid(
      2,
      2,
      straight: true,
      at: (c, r) => (c * 1.04 - 0.02, lerpD(-0.02, 0.3, r.toDouble())),
      color: (_, __) => _night,
    );

    final light = surface(
      cols: _xs.length,
      rows: _rows.length,
      us: _xs,
      space: OMeshColorSpace.linear,
      at: (row, u) =>
          bend(lerpD(-0.005, 1.005, u), _curve(_xs, _rows[row].$1, u)),
      color: (row, col, _) => _rows[row].$2[col],
    );

    // The shadow grows and shrinks from the line through its middle, half as
    // much along its lower edge. It fades out over the lowest third of its
    // knob.
    Offset wedge(int row, double u) {
      Offset at(int r) => Offset(
            _curve(_along, [for (final p in _shadow[r].$1) p.dx], u),
            _curve(_along, [for (final p in _shadow[r].$1) p.dy], u),
          );
      final axis = (at(1) + at(2)) / 2;
      final p = axis + (at(row) - axis) * (row < 3 ? size : (1 + size) / 2);
      return bend(p.dx, p.dy);
    }

    return [
      ground,
      light,
      if (k[1] > 0)
        surface(
          cols: _along.length,
          rows: _shadow.length,
          us: _along,
          space: OMeshColorSpace.linear,
          at: wedge,
          color: (row, col, _) => fade(_shadow[row].$2[col], smooth(3 * k[1])),
        ),
    ];
  },
  aspect: 1232 / 928,
  knobs: const [
    Knob('Slant', 0.5),
    Knob('Shadow', 0.5),
    Knob('Rise', 0.5),
  ],
);
