import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// The grain every mesh of the example is drawn with.
const duneLineGrain = OMeshGrain(
  amount: 0.035,
  scatter: 0.6,
  highlights: 0.6,
);

/// Where the columns of the sky stand.
const _skyXs = [-0.03, 0.12, 0.38, 0.6, 0.86, 1.03];

/// Where the columns of the dune stand.
const _duneXs = [-0.03, 0.12, 0.2, 0.29, 0.38, 0.49, 0.6, 0.72, 0.86, 1.03];

/// Where the haze knob starts out. Below it the rim of the dune closes in on
/// the crest, above it the rim climbs away from the crest.
const _haze = 0.2;

/// The near black that the light sinks into and that fills the foot of the
/// picture.
const _ground = 0x0f110b;

/// One row of a mesh: its heights at even steps across the width, and its
/// color at every column.
typedef _Row = (List<double> heights, List<int> colors);

/// The sky, from the dark at the top down to the pale light behind the dune and
/// the red that meets the dune on the left.
const List<_Row> _sky = [
  (
    [
      -0.12, -0.11, -0.1, -0.09, -0.08, -0.06, -0.04, //
      -0.02, -0.02, -0.02, -0.02,
    ],
    [
      0x0e1622, 0x0e1622, 0x111a1b, 0x11150f, 0x0e1109, 0x0d1008, //
    ],
  ),
  (
    [
      -0.04, -0.03, 0.005, 0.03, 0.051, 0.078, 0.1, //
      0.133, 0.161, 0.198, 0.239,
    ],
    [
      0x0f1c2d, 0x0f1c2c, 0x111d29, 0x111d29, 0x121c25, 0x111c26, //
    ],
  ),
  (
    [
      0.037, 0.049, 0.065, 0.087, 0.111, 0.137, 0.167, //
      0.196, 0.227, 0.262, 0.301,
    ],
    [
      0x0e1f3c, 0x0e213d, 0x0e213b, 0x0e223c, 0x11233e, 0x10223c, //
    ],
  ),
  (
    [
      0.138, 0.153, 0.174, 0.199, 0.226, 0.256, 0.286, //
      0.311, 0.336, 0.365, 0.394,
    ],
    [
      0x1b3782, 0x1b3682, 0x1a3680, 0x1a3882, 0x1b3a81, 0x1c3981, //
    ],
  ),
  (
    [
      0.18, 0.198, 0.221, 0.248, 0.277, 0.308, 0.337, //
      0.361, 0.384, 0.409, 0.435,
    ],
    [
      0x2a4ba7, 0x2a4daa, 0x2b4da8, 0x294ba6, 0x2a4faa, 0x294ea8, //
    ],
  ),
  (
    [
      0.223, 0.236, 0.259, 0.289, 0.325, 0.36, 0.395, //
      0.412, 0.428, 0.447, 0.47,
    ],
    [
      0x476ccc, 0x456dd0, 0x466ccf, 0x3c64c7, 0x456dcf, 0x456fcf, //
    ],
  ),
  (
    [
      0.266, 0.276, 0.296, 0.322, 0.3505, 0.38, 0.41, //
      0.43, 0.454, 0.483, 0.513,
    ],
    [
      0x5e7dd8, 0x6387e0, 0x587bd6, 0x446dce, 0x5b85e1, 0x6f9aea, //
    ],
  ),
  (
    [
      0.312, 0.318, 0.338, 0.355, 0.374, 0.397, 0.424, //
      0.449, 0.482, 0.52, 0.557,
    ],
    [
      0x778ddb, 0x7690de, 0x6082db, 0x4a72d2, 0x7099eb, 0x97b6f2, //
    ],
  ),
  (
    [
      0.35, 0.36, 0.374, 0.383, 0.392, 0.42, 0.455, //
      0.485, 0.52, 0.557, 0.592,
    ],
    [
      0x8381c9, 0x8086d2, 0x6180d6, 0x5078d4, 0x7ca4ee, 0x9dbff4, //
    ],
  ),
  (
    [
      0.435, 0.442, 0.451, 0.446, 0.445, 0.454, 0.49, //
      0.53, 0.565, 0.6, 0.64,
    ],
    [
      0xc23b72, 0xde5074, 0x4a328a, 0x5c82da, 0x80a8ee, 0x98b9f0, //
    ],
  ),
];

/// How far the rim, the see-through top row of the dune, stands above the
/// crest at every tenth of the width, and its colors.
const _Row _rim = (
  [
    0.032, 0.032, 0.036, 0.0195, 0.0125, 0.0122, 0.0113, //
    0.01, 0.0084, 0.009, 0.0095,
  ],
  [
    0xa5609a, 0xaa609c, 0xbe6488, 0x906292, 0x5450a0, 0x2a4488, //
    0x24428c, 0x3458b4, 0x4c76de, 0x5c88e4,
  ],
);

/// The dune, from its crest down through the red light into the dark.
const List<_Row> _dune = [
  (
    [
      0.42, 0.425, 0.429, 0.438, 0.446, 0.4435, 0.4355, //
      0.426, 0.4145, 0.403, 0.3858, 0.3753, 0.384, 0.41,
      0.444, 0.4757, 0.5098, 0.535, 0.5582, 0.579, 0.599,
    ],
    [
      0xb54a64, 0xd35561, 0xdc545c, 0x994569, 0x4a4085, 0x263d8b, //
      0x213d8d, 0x2c4ca8, 0x4067c7, 0x567fda,
    ],
  ),
  (
    [
      0.424, 0.43, 0.435, 0.444, 0.452, 0.4495, 0.4425, //
      0.434, 0.4235, 0.413, 0.3958, 0.3863, 0.395, 0.422,
      0.456, 0.4875, 0.5212, 0.547, 0.5712, 0.592, 0.612,
    ],
    [
      0xb1475c, 0xd45458, 0xdf5554, 0x9f435a, 0x4f3a68, 0x23367a, //
      0x1c3574, 0x243f8d, 0x3053af, 0x426ac8,
    ],
  ),
  (
    [
      0.427, 0.434, 0.441, 0.45, 0.459, 0.4585, 0.4545, //
      0.451, 0.4465, 0.441, 0.4268, 0.4183, 0.429, 0.456,
      0.49, 0.5215, 0.5552, 0.581, 0.6052, 0.627, 0.648,
    ],
    [
      0xaa4356, 0xd95551, 0xe8564f, 0xb04352, 0x653658, 0x242e63, //
      0x1b3066, 0x20377b, 0x2e4ba1, 0x3c5fba,
    ],
  ),
  (
    [
      0.431, 0.447, 0.462, 0.474, 0.47, 0.465, 0.492, //
      0.549, 0.593, 0.64, 0.68,
    ],
    [
      0xa4404e, 0xd9524e, 0xe9554d, 0xca4846, 0x843851, 0x342f63, //
      0x272f69, 0x293c87, 0x3351ac, 0x4263bf,
    ],
  ),
  (
    [
      0.435, 0.454, 0.471, 0.488, 0.497, 0.518, 0.57, //
      0.62, 0.666, 0.695, 0.745,
    ],
    [
      0x983a47, 0xd95148, 0xee5b4c, 0xde5247, 0xa3404d, 0x623a68, //
      0x51438b, 0x595fb2, 0x6071c9, 0x6a72c6,
    ],
  ),
  (
    [
      0.44, 0.46, 0.48, 0.508, 0.53, 0.56, 0.61, //
      0.652, 0.7, 0.746, 0.785,
    ],
    [
      0x933641, 0xd54c41, 0xf15c4b, 0xf5614d, 0xd74e49, 0xa8455d, //
      0x9e548a, 0x8b75be, 0x9889ce, 0x926eb4,
    ],
  ),
  (
    [
      0.443, 0.463, 0.486, 0.522, 0.555, 0.6, 0.648, //
      0.69, 0.733, 0.781, 0.815,
    ],
    [
      0x90343d, 0xd64c41, 0xf55e4a, 0xfb6b53, 0xf96550, 0xf2675c, //
      0xf47d80, 0xdc81ac, 0xc87aab, 0xba608f,
    ],
  ),
  (
    [
      0.446, 0.466, 0.497, 0.545, 0.585, 0.628, 0.675, //
      0.715, 0.75, 0.79, 0.83,
    ],
    [
      0x8c343a, 0xcf4a3e, 0xf35c49, 0xfb6751, 0xfb775a, 0xfb8e6b, //
      0xfb987e, 0xf69093, 0xd37297, 0xc75a77,
    ],
  ),
  (
    [
      0.449, 0.47, 0.51, 0.567, 0.615, 0.664, 0.705, //
      0.741, 0.772, 0.812, 0.848,
    ],
    [
      0x893335, 0xcb473d, 0xef5544, 0xf85d47, 0xfb6b53, 0xfc8262, //
      0xfc8f6f, 0xfb887c, 0xda6575, 0xcd555e,
    ],
  ),
  (
    [
      0.455, 0.482, 0.527, 0.59, 0.647, 0.7, 0.738, //
      0.77, 0.8, 0.838, 0.87,
    ],
    [
      0x80302f, 0xb94033, 0xd94938, 0xe44e3b, 0xe8513e, 0xe85243, //
      0xec5b48, 0xe45d54, 0xcb5150, 0xc54c49,
    ],
  ),
  (
    [
      0.487, 0.527, 0.574, 0.635, 0.693, 0.747, 0.787, //
      0.819, 0.852, 0.885, 0.917,
    ],
    [
      0x552421, 0x672722, 0x7a2a24, 0x7d2c26, 0x7a2c26, 0x7b2d27, //
      0x7e2e2a, 0x7e302c, 0x792e2a, 0x6c2a28,
    ],
  ),
  (
    [
      0.53, 0.57, 0.62, 0.676, 0.73, 0.781, 0.823, //
      0.861, 0.896, 0.928, 0.963,
    ],
    [
      0x2f1b18, 0x321d19, 0x371d19, 0x3a1e1a, 0x3a1e1a, 0x391e1a, //
      0x391e1b, 0x3a1e1b, 0x361e1b, 0x2c1b19,
    ],
  ),
  (
    [
      0.614, 0.648, 0.683, 0.744, 0.796, 0.842, 0.885, //
      0.918, 0.953, 0.989, 1.019,
    ],
    [
      0x181512, 0x1b1613, 0x1e1614, 0x1e1614, 0x1e1614, 0x1e1614, //
      0x1e1615, 0x1d1615, 0x1d1615, 0x1d1615,
    ],
  ),
  (
    [
      0.758, 0.792, 0.827, 0.888, 0.940, 0.986, 1.029, //
      1.062, 1.097, 1.133, 1.163,
    ],
    [
      _ground, _ground, _ground, _ground, _ground, _ground, //
      _ground, _ground, _ground, _ground,
    ],
  ),
];

/// A smooth curve through [heights], spread evenly over the width. It runs on
/// straight past both sides.
double _curve(List<double> heights, double x) {
  final last = heights.length - 1;
  double key(int i) {
    if (i < 0) return 2 * heights[0] - heights[1];
    if (i > last) return 2 * heights[last] - heights[last - 1];
    return heights[i];
  }

  final t = x * last;
  if (t <= 0) return heights[0] + (heights[1] - heights[0]) * t;
  if (t >= last) {
    return heights[last] + (heights[last] - heights[last - 1]) * (t - last);
  }
  final i = t.floor();
  final f = t - i;
  final a = key(i - 1);
  final b = key(i);
  final c = key(i + 1);
  final d = key(i + 2);
  return b +
      0.5 * f * (c - a) +
      f * f * (a - 2.5 * b + 2 * c - 0.5 * d) +
      0.5 * f * f * f * (3 * b - a - 3 * c + d);
}

final GalleryEntry duneLineEntry = stillLayers(
  'Dune Line',
  'Two meshes of slanting rows, the sky and the dune over it, whose '
      'see-through top row is thin along the crest and wide on the left.',
  (k) {
    final rise = lerpD(-0.03, 0.07, k[0]);
    final gap = lerpD(0.4, 1, math.min(1, k[1] / _haze));
    final veil = 0.026 * math.max(0, k[1] - _haze);
    final spread = lerpD(0.45, 1.55, k[2]);

    // The hump is a bell under the crest. The rows under the crest follow it
    // less the deeper they lie, and the red light does not move.
    const follow = [1.0, 0.97, 0.85, 0.4, 0.1];
    double lift(int row, double x) =>
        row < follow.length ? rise * follow[row] * bell(x - 0.57, 0.12) : 0;

    // The rows from the brightest one down, stretched away from it.
    const core = 7;
    double height(int row, double x) {
      final y = _curve(_dune[row].$1, x) - lift(row, x);
      if (row <= core) return y;
      final top = _curve(_dune[core].$1, x);
      return top + (y - top) * spread;
    }

    return [
      _mesh(
        _skyXs,
        [for (final (heights, _) in _sky) (x) => _curve(heights, x)],
        [for (final (_, colors) in _sky) (colors, 1)],
        ground: const C(0xff000000 | _ground),
      ),
      _mesh(
        _duneXs,
        [
          (x) =>
              height(0, x) -
              _curve(_rim.$1, x) * gap -
              veil * smooth((x - 0.15) / 0.35),
          for (var row = 0; row < _dune.length; row++) (x) => height(row, x),
        ],
        [
          (_rim.$2, 0),
          for (final (_, colors) in _dune) (colors, 1),
        ],
      ),
    ];
  },
  knobs: const [Knob('Summit', 0.3), Knob('Haze', _haze), Knob('Ember', 0.5)],
  aspect: 1232 / 928,
);

/// A mesh with columns at [xs] and one row for each of [heights], colored by
/// the row of [colors] with the same index: a color for every column, and an
/// opacity. The rest of the picture is filled with [ground].
OMeshRect _mesh(
  List<double> xs,
  List<double Function(double x)> heights,
  List<(List<int>, double)> colors, {
  Color? ground,
}) {
  final from = xs.first;
  final to = xs.last;
  return surface(
    cols: xs.length,
    rows: heights.length,
    us: [for (final x in xs) (x - from) / (to - from)],
    bg: ground,
    smoothColors: false,
    space: OMeshColorSpace.linear,
    at: (row, u) {
      final x = lerpD(from, to, u);
      return Offset(x, heights[row](x));
    },
    color: (row, col, _) =>
        fade(C(0xff000000 | colors[row].$1[col]), colors[row].$2),
  );
}
