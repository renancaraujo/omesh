import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// One column of a mesh: where it stands, and the height and color of each
/// row on it, top to bottom.
class _Column {
  const _Column(this.x, this.ys, this.colors);

  final double x;
  final List<double> ys;
  final List<int> colors;
}

/// The upper sky: near black at the top, bending up to the left where a pale
/// blue streak runs down to the ridge.
const _sky = [
  _Column(
    -0.03,
    [-0.02, 0.07, 0.14, 0.2, 0.36],
    [0x0a1741, 0x1d2672, 0x1d2c86, 0x1d2f8f, 0x1f339a],
  ),
  _Column(
    0.2,
    [-0.02, 0.11, 0.165, 0.22, 0.4],
    [0x041029, 0x1b2570, 0x1e339c, 0x2340ad, 0x20379e],
  ),
  _Column(
    0.3,
    [-0.02, 0.13, 0.19, 0.26, 0.41],
    [0x030f26, 0x192369, 0x1e339a, 0x284cb8, 0x2e5dc4],
  ),
  _Column(
    0.4,
    [-0.02, 0.15, 0.225, 0.31, 0.44],
    [0x020e24, 0x1a246e, 0x1f39a2, 0x2c5bc3, 0x3f79d9],
  ),
  _Column(
    0.53,
    [-0.02, 0.152, 0.24, 0.37, 0.5],
    [0x020e24, 0x18236a, 0x1f379f, 0x3468cb, 0x5497e5],
  ),
  _Column(
    0.68,
    [-0.02, 0.155, 0.25, 0.4, 0.515],
    [0x020e24, 0x182268, 0x1f38a1, 0x3369c9, 0x5894e5],
  ),
  _Column(
    1.03,
    [-0.02, 0.157, 0.25, 0.42, 0.52],
    [0x020f24, 0x172163, 0x1f379e, 0x386dcc, 0x548ae0],
  ),
];

/// The low sky at the right: blue through lilac and pink to peach.
const _afterglow = [
  _Column(
    0.48,
    [0.47, 0.512, 0.547, 0.597, 0.647, 0.722, 0.81],
    [0x477ed8, 0x5b8fe4, 0x7696e7, 0xb496e4, 0xea9be2, 0xf89aa8, 0xfa8a62],
  ),
  _Column(
    1.03,
    [0.465, 0.508, 0.56, 0.61, 0.652, 0.714, 0.8],
    [0x427ad5, 0x568ae0, 0x8192e4, 0xca93e3, 0xef98d8, 0xf79aa6, 0xfa8a62],
  ),
];

/// The near-black ground, which starts lower at the right.
const _ground = [
  _Column(-0.03, [0.58, 1.04], [0x080a05, 0x010b03]),
  _Column(1.03, [0.92, 1.04], [0x0a0a06, 0x0b0a05]),
];

/// The hill, from its ridge down through the red band into the ground. The
/// first row is clear, so the ridge melts into the sky as slowly as the first
/// rows are apart; the last row is clear too and melts into the ground.
const _hill = [
  _Column(-0.03, [
    0.2, 0.3, 0.44, 0.49, 0.53, 0.57, 0.61, 0.64, 0.655, //
    0.672, 0.692, 0.709, 0.73, 0.78, 0.9,
  ], [
    0x1d2f8f, 0x1f3297, 0x1f359b, 0x203397, 0x23379a, 0x27399d, 0x2d318f, //
    0x33286e, 0x2e245d, 0x321c4a, 0x34122f, 0x310e1b, 0x241210, 0x120e0b, //
    0x050c05,
  ]),
  _Column(0.1, [
    0.2, 0.3, 0.44, 0.49, 0.53, 0.57, 0.61, 0.65, 0.665, //
    0.68, 0.705, 0.721, 0.743, 0.795, 0.9,
  ], [
    0x1f339c, 0x20339c, 0x20339a, 0x1e3091, 0x223090, 0x273497, 0x373492, //
    0x402d7b, 0x3c2c70, 0x372055, 0x36142f, 0x340f1b, 0x25110f, 0x110d0a, //
    0x040b04,
  ]),
  _Column(0.2, [
    0.235, 0.325, 0.47, 0.48, 0.53, 0.565, 0.605, 0.645, 0.66, //
    0.674, 0.709, 0.731, 0.755, 0.788, 0.9,
  ], [
    0x213da8, 0x21379f, 0x1e2b85, 0x1b2571, 0x1f2673, 0x292b7d, 0x423185, //
    0x5e2f79, 0x5b2e74, 0x592a68, 0x471c45, 0x3a1424, 0x280f0c, 0x180d0b, //
    0x070904,
  ]),
  _Column(0.28, [
    0.265, 0.362, 0.449, 0.459, 0.515, 0.56, 0.606, 0.656, 0.674, //
    0.692, 0.7205, 0.7425, 0.769, 0.798, 0.91,
  ], [
    0x274ab4, 0x1f349a, 0x1b246b, 0x141f58, 0x1b1f5a, 0x2d225f, 0x532b69, //
    0x823160, 0x8d315b, 0x863057, 0x5b2449, 0x461729, 0x2d0f0e, 0x1b0e08, //
    0x080b04,
  ]),
  _Column(0.325, [
    0.292, 0.343, 0.419, 0.431, 0.48, 0.555, 0.61, 0.66, 0.682, //
    0.7, 0.7225, 0.7475, 0.779, 0.808, 0.92,
  ], [
    0x2951ba, 0x2444ae, 0x1b2670, 0x131d57, 0x121b4a, 0x2f1e51, 0x5e2859, //
    0x953255, 0xb0364e, 0xa6354e, 0x74294e, 0x521d33, 0x30100d, 0x1a0d07, //
    0x070a05,
  ]),
  _Column(0.4, [
    0.345, 0.372, 0.408, 0.4335, 0.495, 0.55, 0.61, 0.67, 0.702, //
    0.7265, 0.7435, 0.7635, 0.79, 0.818, 0.93,
  ], [
    0x2f60c5, 0x284bb4, 0x1c2c83, 0x111c52, 0x161639, 0x2e1736, 0x67233e, //
    0xbc3443, 0xde3a3a, 0xc93643, 0x932e4b, 0x64233a, 0x3a1312, 0x1f0f08, //
    0x080a05,
  ]),
  _Column(0.48, [
    0.4, 0.411, 0.424, 0.4475, 0.505, 0.565, 0.632, 0.69, 0.731, //
    0.751, 0.768, 0.789, 0.812, 0.841, 0.95,
  ], [
    0x376dcc, 0x2b54ba, 0x213a9f, 0x152056, 0x18142e, 0x3b1524, 0x862730, //
    0xe33930, 0xf84539, 0xe33f41, 0xaa3247, 0x742230, 0x3c130f, 0x1e0f07, //
    0x080a05,
  ]),
  _Column(0.55, [
    0.445, 0.453, 0.4625, 0.482, 0.529, 0.582, 0.644, 0.699, 0.757, //
    0.7785, 0.797, 0.818, 0.841, 0.87, 0.972,
  ], [
    0x4381d8, 0x2d52b9, 0x1f318f, 0x162057, 0x201636, 0x49181d, 0x9d2923, //
    0xf13e2d, 0xfb4839, 0xe23f42, 0xa82f38, 0x5e1d1d, 0x31110a, 0x180e05, //
    0x090a05,
  ]),
  _Column(0.565, [
    0.451, 0.4595, 0.469, 0.4905, 0.533, 0.585, 0.647, 0.7025, 0.7605, //
    0.7835, 0.8025, 0.8235, 0.8465, 0.8755, 0.9775,
  ], [
    0x4482d8, 0x2d57ba, 0x213597, 0x19215a, 0x211739, 0x4a181d, 0xa12a21, //
    0xf33f2b, 0xfc4836, 0xe33f41, 0xa72e36, 0x5e1d1d, 0x31100a, 0x1a0e06, //
    0x090a05,
  ]),
  _Column(0.64, [
    0.5105, 0.5205, 0.53, 0.548, 0.57, 0.61, 0.656, 0.71, 0.784, //
    0.811, 0.829, 0.849, 0.87, 0.9, 1.0,
  ], [
    0x568de2, 0x3959bc, 0x2f3e9d, 0x332a70, 0x412151, 0x672027, 0xb22d25, //
    0xfb422a, 0xfb4d38, 0xe83d38, 0xa22c2c, 0x5b1d17, 0x311008, 0x180e05, //
    0x090a05,
  ]),
  _Column(0.68, [
    0.543, 0.554, 0.568, 0.581, 0.6, 0.63, 0.666, 0.72, 0.793, //
    0.823, 0.841, 0.862, 0.883, 0.912, 1.015,
  ], [
    0x6d94e5, 0x4a5abc, 0x4a3e94, 0x533379, 0x672b57, 0x8b2a37, 0xc5312a, //
    0xfa442e, 0xfb5038, 0xe83c34, 0xa42c29, 0x581b11, 0x2f1008, 0x180e06, //
    0x0b0a06,
  ]),
  _Column(0.74, [
    0.5925, 0.602, 0.611, 0.622, 0.643, 0.668, 0.7, 0.75, 0.812, //
    0.8425, 0.861, 0.88, 0.898, 0.926, 1.03,
  ], [
    0x9f91e2, 0x906dc5, 0x9159aa, 0x994383, 0xad395a, 0xcf393f, 0xf04032, //
    0xfc4d33, 0xfb5338, 0xed3d2e, 0xa42b21, 0x591b0f, 0x341008, 0x190f06, //
    0x0d0c07,
  ]),
  _Column(0.8, [
    0.632, 0.642, 0.659, 0.667, 0.68, 0.715, 0.745, 0.79, 0.828, //
    0.8615, 0.883, 0.901, 0.918, 0.946, 1.05,
  ], [
    0xd990dd, 0xd97cc6, 0xdf689d, 0xde5776, 0xe64654, 0xf84841, 0xfc4d36, //
    0xfa5939, 0xfb533a, 0xec3b27, 0x94261a, 0x4e190d, 0x310f08, 0x180f05, //
    0x0f0c06,
  ]),
  _Column(0.86, [
    0.668, 0.683, 0.703, 0.711, 0.726, 0.757, 0.785, 0.815, 0.853, //
    0.881, 0.9025, 0.92, 0.938, 0.965, 1.06,
  ], [
    0xf097cb, 0xf682af, 0xfa6f7d, 0xfb656c, 0xfa5553, 0xf9533f, 0xf9593a, //
    0xfb613d, 0xfc4e34, 0xe53824, 0x902617, 0x4d190d, 0x2f1006, 0x1b1007, //
    0x140d05,
  ]),
  _Column(0.94, [
    0.72, 0.735, 0.75, 0.762, 0.781, 0.795, 0.815, 0.847, 0.873, //
    0.903, 0.9265, 0.943, 0.96, 0.988, 1.07,
  ], [
    0xfa929b, 0xfb7a77, 0xfc7263, 0xfc6f5d, 0xfb604a, 0xfb6145, 0xfc6343, //
    0xfa6640, 0xfb5031, 0xee3c25, 0x852413, 0x4e180c, 0x301009, 0x1c0f06, //
    0x180e05,
  ]),
  _Column(1.03, [
    0.757, 0.771, 0.79, 0.809, 0.831, 0.846, 0.862, 0.878, 0.904, //
    0.931, 0.951, 0.971, 0.989, 1.014, 1.1,
  ], [
    0xfc8e82, 0xfc7664, 0xfc7056, 0xfc7258, 0xfb6543, 0xfb6945, 0xfa6a42, //
    0xfa663f, 0xfc4e2d, 0xea3a23, 0x872415, 0x46180c, 0x291208, 0x1e1007, //
    0x1e1007,
  ]),
];

/// A smooth curve through the heights of [row] on each of [columns].
double _height(List<_Column> columns, int row, double x) {
  final last = columns.length - 1;
  var i = 0;
  while (i < last - 1 && x > columns[i + 1].x) {
    i++;
  }
  double y(int c) => columns[c].ys[row];
  double slope(int c) {
    final a = c == 0 ? 0 : c - 1;
    final b = c == last ? last : c + 1;
    return (y(b) - y(a)) / (columns[b].x - columns[a].x);
  }

  final w = columns[i + 1].x - columns[i].x;
  final t = (x - columns[i].x) / w;
  final s = 1 - t;
  return y(i) * s * s * (1 + 2 * t) +
      slope(i) * w * t * s * s +
      y(i + 1) * t * t * (3 - 2 * t) -
      slope(i + 1) * w * t * t * s;
}

/// [columns] with every height moved by [y], which gets the column, the row
/// and the height the row has.
List<_Column> _move(
  List<_Column> columns,
  double Function(_Column column, int row, double y) y,
) =>
    [
      for (final c in columns)
        _Column(
          c.x,
          [for (var r = 0; r < c.ys.length; r++) y(c, r, c.ys[r])],
          c.colors,
        ),
    ];

/// A mesh through [columns]; the rows in [clear] are see-through.
OMeshRect _sheet(List<_Column> columns, {Set<int> clear = const {}}) {
  final from = columns.first.x;
  final to = columns.last.x;
  return surface(
    cols: columns.length,
    rows: columns.first.ys.length,
    us: [for (final c in columns) (c.x - from) / (to - from)],
    smoothColors: false,
    at: (row, u) {
      final x = lerpD(from, to, u);
      return Offset(x, _height(columns, row, x));
    },
    color: (row, col, _) => C(
      columns[col].colors[row] | (clear.contains(row) ? 0 : 0xff000000),
    ),
  );
}

const leeSlopeGrain = OMeshGrain(
  amount: 0.028,
  scatter: 1.5,
  shadows: 0.5,
  midtones: 0.8,
  highlights: 0.25,
);

/// The hill row the glow climbs towards, and the one it rests on.
const _dome = 3;
const _foot = 9;

List<OMeshRect> _build(double steepness, double glow, double haze) {
  // Everything pivots on the right side, so the left end rises the most.
  final lift = (steepness - 0.5) * 0.24;
  double raise(double x) => lift * (1 - x);

  // The rows of the glow bunch up under the dome or down at the foot.
  final climb = math.pow(4, glow - 0.5).toDouble();
  // Low haze closes the gap that softens the ridge; high haze opens it more.
  final shrink = math.min<double>(1, 0.4 + haze * 1.2);
  final widen = math.max<double>(0, haze - 0.5) * 0.12;

  final sky = _move(_sky, (c, row, y) {
    // The left of the sky moves with the ridge, its low rows the most.
    final share = smooth(row / (c.ys.length - 1));
    return y - raise(c.x) * share * (1 - smooth((c.x - 0.45) / 0.25));
  });
  final hill = _move(_hill, (c, row, y) {
    final ys = c.ys;
    var at = y;
    if (row == 0) {
      // The ends of the ridge change the least.
      final crisp =
          smooth((c.x - 0.15) / 0.35) * (1 - 0.7 * smooth((c.x - 0.65) / 0.35));
      final gap = (ys[1] - y) * lerpD(1, shrink, crisp);
      // The extra haze thins out towards the pink sky.
      final open = widen * crisp * (1 - 0.75 * smooth((c.x - 0.55) / 0.2));
      at = ys[1] - gap - open;
    } else if (row > _dome && row < _foot) {
      // The right end of the glow keeps closer to its own spacing.
      final bend = lerpD(climb, 1, 0.6 * smooth((c.x - 0.55) / 0.3));
      final share = (y - ys[_dome]) / (ys[_foot] - ys[_dome]);
      at = lerpD(ys[_dome], ys[_foot], math.pow(share, bend).toDouble());
    }
    return at - raise(c.x);
  });

  return [
    _sheet(sky),
    _sheet(_afterglow, clear: {0}),
    _sheet(_ground),
    _sheet(hill, clear: {0, _hill.first.ys.length - 1}),
  ];
}

final GalleryEntry leeSlopeEntry = stillLayers(
  'Lee Slope',
  'A blue sky, an afterglow, a dark ground, and a hill over them whose clear '
      'first and last rows melt into what lies behind.',
  (k) => _build(k[0], k[1], k[2]),
  knobs: const [
    Knob('Steepness', 0.5),
    Knob('Glow', 0.5),
    Knob('Haze', 0.5),
  ],
  aspect: 1232 / 928,
);
