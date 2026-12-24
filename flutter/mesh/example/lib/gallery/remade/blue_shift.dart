import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const blueShiftGrain = OMeshGrain(
  amount: 0.026,
  scatter: 1.5,
  highlights: 0.6,
);

/// Where the columns sit across the picture. They stand closest together
/// around the beam and the end of the crease.
const _xs = <double>[
  -0.005, 0.13, 0.27, 0.38, 0.43, 0.48, //
  0.51, 0.56, 0.635, 0.73, 0.85, 1.005, //
];

/// Where the beam stands, and how wide it is.
const _beamX = 0.485;
const _beamWidth = 0.055;

/// How far above the lower edge of the light its softness reaches.
const _softReach = 0.12;

/// One row of the mesh: a height and a color at each of [_xs]. The middle
/// of the row leans to the right by [lean], or to the left if negative.
class _Row {
  const _Row({required this.ys, required this.colors, this.lean = 0});

  final List<double> ys;
  final List<int> colors;
  final double lean;
}

/// The rows, top to bottom. Every row is one contour of the light, so it
/// climbs to the right, and the upper ones also rise over the beam.
const _rows = <_Row>[
  // The black above the picture.
  _Row(
    ys: [
      -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, //
      -0.02, -0.02, -0.02, -0.02, -0.02, -0.02, //
    ],
    colors: [
      0x010101, 0x010101, 0x020306, 0x030511, 0x030913, 0x020814, //
      0x040a13, 0x02030b, 0x020204, 0x020307, 0x02040a, 0x040913, //
    ],
  ),
  // Near black, a little teal in the beam.
  _Row(
    ys: [
      0.25, 0.22, 0.2, 0.15, 0.12, 0.1, //
      0.116, 0.186, 0.18, 0.15, 0.09, 0.03, //
    ],
    colors: [
      0x030408, 0x030408, 0x030511, 0x020c16, 0x020e1a, 0x020e1a, //
      0x020e1a, 0x020b16, 0x030712, 0x030712, 0x020913, 0x030915, //
    ],
  ),
  // Where the blue begins.
  _Row(
    ys: [
      0.54, 0.48, 0.4, 0.31, 0.265, 0.23, //
      0.252, 0.326, 0.33, 0.29, 0.225, 0.155, //
    ],
    colors: [
      0x041421, 0x041320, 0x041421, 0x041320, 0x061528, 0x09172c, //
      0x09152d, 0x051525, 0x041423, 0x051423, 0x041320, 0x08162e, //
    ],
  ),
  // Navy.
  _Row(
    ys: [
      0.65, 0.565, 0.49, 0.395, 0.352, 0.325, //
      0.345, 0.407, 0.405, 0.36, 0.295, 0.22, //
    ],
    colors: [
      0x172250, 0x131c42, 0x141f4d, 0x121d49, 0x131e4a, 0x152051, //
      0x162157, 0x172257, 0x162053, 0x121c4d, 0x111c48, 0x17245a, //
    ],
  ),
  // Cobalt.
  _Row(
    ys: [
      0.735, 0.65, 0.567, 0.485, 0.445, 0.42, //
      0.428, 0.465, 0.465, 0.425, 0.37, 0.29, //
    ],
    colors: [
      0x26367f, 0x233783, 0x273e90, 0x28429b, 0x28429b, 0x28429c, //
      0x253e99, 0x243b8c, 0x294098, 0x274094, 0x243e91, 0x234299, //
    ],
  ),
  // The glow that builds up to the crease.
  _Row(
    ys: [
      0.782, 0.693, 0.61, 0.55, 0.521, 0.48, //
      0.46, 0.484, 0.5, 0.47, 0.415, 0.34, //
    ],
    colors: [
      0x2e3d82, 0x283d8d, 0x2f47a3, 0x3b5ec5, 0x4169d4, 0x3d66ce, //
      0x3252b7, 0x2c45a2, 0x4160c3, 0x4366c7, 0x3c5ec9, 0x365bc6, //
    ],
  ),
  // The crease, lit; further right, plain blue.
  _Row(
    ys: [
      0.806, 0.717, 0.631, 0.57, 0.541, 0.509, //
      0.486, 0.512, 0.535, 0.505, 0.45, 0.38, //
    ],
    colors: [
      0x334186, 0x30489c, 0x324dad, 0x416bd6, 0x497ce5, 0x4776d9, //
      0x395dc5, 0x3b59be, 0x5f87dd, 0x618fe2, 0x5283e3, 0x497fe3, //
    ],
  ),
  // The darker side of the crease.
  _Row(
    lean: -0.012,
    ys: [
      0.819, 0.731, 0.649, 0.588, 0.562, 0.537, //
      0.518, 0.545, 0.572, 0.535, 0.483, 0.42, //
    ],
    colors: [
      0x363f7c, 0x2e3c7e, 0x2b418c, 0x354fab, 0x3f60c5, 0x4a79dc, //
      0x4671d6, 0x4a71d3, 0x7da4e8, 0x82aaea, 0x71a5ee, 0x5ea0ee, //
    ],
  ),
  // Pale blue, slate on the left.
  _Row(
    lean: -0.03,
    ys: [
      0.845, 0.785, 0.715, 0.665, 0.638, 0.612, //
      0.606, 0.61, 0.606, 0.57, 0.525, 0.465, //
    ],
    colors: [
      0x3e447a, 0x3f4678, 0x384880, 0x405aa6, 0x4b6cc5, 0x5885dd, //
      0x608ee1, 0x729fe5, 0x9ab0e7, 0xa2b4e7, 0x92b7f1, 0x77b1f0, //
    ],
  ),
  // Lavender, and the upper warm streak on the left.
  _Row(
    lean: -0.042,
    ys: [
      0.89, 0.861, 0.8, 0.728, 0.722, 0.722, //
      0.709, 0.674, 0.635, 0.605, 0.581, 0.564, //
    ],
    colors: [
      0x554b74, 0x624e6b, 0x625d86, 0x5e76ae, 0x6688c6, 0x94abdd, //
      0xafb7e2, 0xc1bce3, 0xbeb6dd, 0xbdb3dc, 0xb8add4, 0x9d8ebc, //
    ],
  ),
  // Pink, and the crest of the pale wedge.
  _Row(
    lean: -0.04,
    ys: [
      0.9, 0.888, 0.846, 0.797, 0.783, 0.765, //
      0.741, 0.698, 0.651, 0.622, 0.598, 0.578, //
    ],
    colors: [
      0x4f4875, 0x594972, 0x725f82, 0x948aad, 0xaca6bd, 0xc6b6ca, //
      0xd3b8d2, 0xe0bedc, 0xdbb7d5, 0xdbafd0, 0xd2a7ca, 0xb683b0, //
    ],
  ),
  // Peach.
  _Row(
    lean: -0.035,
    ys: [
      0.905, 0.893, 0.855, 0.808, 0.795, 0.777, //
      0.756, 0.718, 0.667, 0.637, 0.613, 0.593, //
    ],
    colors: [
      0x4e4674, 0x594873, 0x745f80, 0x9781a6, 0xb09db9, 0xcaadc3, //
      0xd7b1c5, 0xe9bbcc, 0xecc1bd, 0xe9b9b9, 0xdca7bb, 0xbb82a3, //
    ],
  ),
  // Gold.
  _Row(
    lean: -0.03,
    ys: [
      0.91, 0.897, 0.863, 0.82, 0.807, 0.79, //
      0.77, 0.736, 0.692, 0.662, 0.638, 0.61, //
    ],
    colors: [
      0x4b4376, 0x574772, 0x775f7e, 0x98799d, 0xa885a4, 0xbe96ab, //
      0xcca0ac, 0xebb3b2, 0xf2bb9d, 0xf2bc8f, 0xeea290, 0xbe7388, //
    ],
  ),
  // Orange.
  _Row(
    lean: -0.02,
    ys: [
      0.914, 0.901, 0.87, 0.832, 0.818, 0.803, //
      0.784, 0.754, 0.723, 0.692, 0.662, 0.628, //
    ],
    colors: [
      0x474075, 0x584574, 0x805e80, 0x9e7792, 0xa67a90, 0xad7d8a, //
      0xba8a90, 0xde9d9e, 0xf09979, 0xf3946e, 0xeb826e, 0xb05f6b, //
    ],
  ),
  // Red.
  _Row(
    lean: -0.01,
    ys: [
      0.918, 0.905, 0.878, 0.845, 0.831, 0.816, //
      0.799, 0.775, 0.744, 0.714, 0.685, 0.645, //
    ],
    colors: [
      0x443e73, 0x594770, 0x865f7a, 0xa67087, 0xa6717b, 0xa4696f, //
      0xa76970, 0xbc6c69, 0xc94f4b, 0xd04340, 0xbf4e4b, 0x954751, //
    ],
  ),
  // Maroon, and the lower warm streak on the left.
  _Row(
    ys: [
      0.923, 0.912, 0.887, 0.866, 0.854, 0.839, //
      0.818, 0.786, 0.762, 0.737, 0.707, 0.667, //
    ],
    colors: [
      0x3e3a6e, 0x614a65, 0x835b68, 0x9f6564, 0xa66560, 0xa05854, //
      0x8f4c50, 0x92464d, 0x782a2e, 0x6c1f23, 0x5d262b, 0x4d2932, //
    ],
  ),
  // The end of the light.
  _Row(
    lean: 0.02,
    ys: [
      0.937, 0.934, 0.915, 0.893, 0.885, 0.861, //
      0.841, 0.809, 0.785, 0.757, 0.727, 0.686, //
    ],
    colors: [
      0x292c5c, 0x3b375e, 0x634b5c, 0x7b545f, 0x875254, 0x834546, //
      0x763739, 0x3f2027, 0x13141a, 0x07121a, 0x08131a, 0x06121a, //
    ],
  ),
  // The dark ground, brown in the middle.
  _Row(
    lean: 0.04,
    ys: [
      0.96, 0.955, 0.935, 0.93, 0.925, 0.905, //
      0.898, 0.886, 0.87, 0.865, 0.86, 0.84, //
    ],
    colors: [
      0x141d40, 0x282c54, 0x4b4260, 0x5b4f6b, 0x6b4c5f, 0x6a3d48, //
      0x552e36, 0x37202a, 0x201b29, 0x06151e, 0x04151f, 0x02131d, //
    ],
  ),
  // Below the picture.
  _Row(
    lean: 0.1,
    ys: [
      1.02, 1.02, 1.02, 1.02, 1.02, 1.02, //
      1.02, 1.02, 1.02, 1.02, 1.02, 1.02, //
    ],
    colors: [
      0x0e1a34, 0x20284d, 0x37406a, 0x4c4f77, 0x514a6b, 0x4d3e57, //
      0x483850, 0x3e314c, 0x2c2942, 0x1a213d, 0x0f1d37, 0x0c1d36, //
    ],
  ),
];

/// The row where the light ends and the dark ground starts.
const _edge = 16;

/// The height of row [r] at column [c].
///
/// [beam] bends the upper rows towards the top of the picture around the
/// beam, [tilt] lifts the right side and lowers the left, and [glow]
/// stretches the warm band up from its lower edge. Each of the three keeps
/// the rows in order.
double _height(int r, int c, double beam, double tilt, double glow) {
  var y = _rows[r].ys[c];
  final x = _xs[c];
  final above = _rows[_edge].ys[c] - y;
  if (above > 0) y -= above * (glow - 1) * math.exp(-above / _softReach);
  if (y > 0 && y < 0.5) {
    y = 0.5 * math.pow(y / 0.5, 1 + beam * bell(x - _beamX, _beamWidth));
  }
  return y - tilt * (x - 0.5) * 4 * y * (1 - y);
}

/// The curve through [ys] at the columns, without a corner at any of them.
double _through(List<double> ys, double x) {
  var i = 0;
  while (i < _xs.length - 2 && x > _xs[i + 1]) {
    i++;
  }
  double slope(int c) {
    final a = math.max(c - 1, 0);
    final b = math.min(c + 1, _xs.length - 1);
    return (ys[b] - ys[a]) / (_xs[b] - _xs[a]);
  }

  final w = _xs[i + 1] - _xs[i];
  final t = (x - _xs[i]) / w;
  final s = 1 - t;
  return ys[i] * s * s * (1 + 2 * t) +
      slope(i) * w * t * s * s +
      ys[i + 1] * t * t * (3 - 2 * t) -
      slope(i + 1) * w * t * t * s;
}

final GalleryEntry blueShiftEntry = still(
  'Blue Shift',
  'One mesh whose rows follow the light: they climb to the right, rise over '
      'the beam and pack together at the red edge. On the left, two rows a '
      'hair apart make the thin blue crease.',
  (k) {
    final beam = 1.8 * (k[0] - 0.2);
    final tilt = 0.36 * (k[1] - 0.3);
    final glow = 0.34 + 2.2 * k[2];
    final heights = [
      for (var r = 0; r < _rows.length; r++)
        [
          for (var c = 0; c < _xs.length; c++) _height(r, c, beam, tilt, glow),
        ],
    ];
    return surface(
      cols: _xs.length,
      rows: _rows.length,
      us: [for (final x in _xs) (x - _xs.first) / (_xs.last - _xs.first)],
      smoothColors: false,
      at: (row, u) {
        final x = lerpD(_xs.first, _xs.last, u) +
            _rows[row].lean * math.sin(math.pi * u);
        return Offset(x, _through(heights[row], x));
      },
      color: (row, col, _) => C(0xff000000 | _rows[row].colors[col]),
    );
  },
  knobs: const [
    Knob('Beam', 0.2),
    Knob('Slope', 0.3),
    Knob('Softness', 0.3),
  ],
  aspect: 1232 / 928,
);
