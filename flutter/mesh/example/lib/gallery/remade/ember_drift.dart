import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const emberDriftGrain = OMeshGrain(
  amount: 0.036,
  scatter: 2,
  shadows: 0.62,
  midtones: 0.9,
  highlights: 0.3,
);

/// Where the columns stand.
const _xs = [
  // The left half, with the end of the blue streak.
  -0.01, 0.12, 0.275, 0.325, 0.365, 0.395, 0.425, 0.465,
  // The right half.
  0.51, 0.56, 0.595, 0.66, 0.78, 0.895, 1.01,
];

/// The height of each row at each column, row by row. The rows follow the
/// light: they climb to the right, open around the dark notch and close at
/// its tip.
const _ys = [
  // Above the frame.
  -0.030, -0.030, -0.030, -0.030, -0.030, -0.030, -0.030, -0.030,
  -0.030, -0.030, -0.030, -0.030, -0.030, -0.030, -0.030,
  // The black sky.
  0.300, 0.290, 0.276, 0.269, 0.262, 0.254, 0.247, 0.237,
  0.220, 0.202, 0.190, 0.173, 0.150, 0.135, 0.128,
  // The first dim red.
  0.350, 0.345, 0.338, 0.335, 0.330, 0.326, 0.321, 0.313,
  0.302, 0.285, 0.273, 0.253, 0.226, 0.209, 0.200,
  // Dark red.
  0.390, 0.385, 0.378, 0.375, 0.372, 0.370, 0.368, 0.366,
  0.366, 0.360, 0.349, 0.338, 0.310, 0.292, 0.283,
  // Red, and night blue on the left.
  0.425, 0.420, 0.414, 0.412, 0.412, 0.407, 0.403, 0.402,
  0.405, 0.418, 0.420, 0.408, 0.388, 0.369, 0.360,
  // The hot red above the notch.
  0.465, 0.457, 0.448, 0.463, 0.460, 0.455, 0.448, 0.445,
  0.447, 0.462, 0.469, 0.455, 0.425, 0.411, 0.403,
  // The upper side of the notch.
  0.500, 0.500, 0.500, 0.507, 0.511, 0.508, 0.490, 0.482,
  0.485, 0.499, 0.500, 0.492, 0.480, 0.463, 0.453,
  // The middle of the notch, and the thin blue streak.
  0.528, 0.532, 0.536, 0.538, 0.541, 0.533, 0.522, 0.517,
  0.512, 0.515, 0.515, 0.512, 0.505, 0.496, 0.485,
  // The lower side of the notch.
  0.553, 0.557, 0.561, 0.566, 0.564, 0.560, 0.558, 0.553,
  0.541, 0.530, 0.527, 0.520, 0.519, 0.513, 0.500,
  // The lit edge under the notch.
  0.577, 0.580, 0.581, 0.587, 0.586, 0.590, 0.593, 0.585,
  0.565, 0.547, 0.542, 0.542, 0.543, 0.529, 0.515,
  // Orange.
  0.600, 0.595, 0.597, 0.607, 0.612, 0.618, 0.617, 0.606,
  0.585, 0.570, 0.565, 0.563, 0.560, 0.556, 0.530,
  // Pink.
  0.635, 0.630, 0.628, 0.630, 0.636, 0.642, 0.639, 0.629,
  0.620, 0.616, 0.617, 0.618, 0.611, 0.592, 0.555,
  // Lilac.
  0.680, 0.675, 0.669, 0.668, 0.667, 0.665, 0.663, 0.659,
  0.660, 0.661, 0.662, 0.663, 0.662, 0.640, 0.615,
  // The top of the pale blue lane.
  0.845, 0.815, 0.776, 0.764, 0.756, 0.750, 0.745, 0.740,
  0.733, 0.728, 0.724, 0.723, 0.722, 0.705, 0.680,
  // The bottom of the pale blue lane.
  0.915, 0.885, 0.840, 0.826, 0.817, 0.810, 0.805, 0.798,
  0.792, 0.790, 0.786, 0.785, 0.775, 0.765, 0.755,
  // Deep blue.
  0.965, 0.942, 0.910, 0.899, 0.892, 0.889, 0.885, 0.881,
  0.876, 0.874, 0.873, 0.869, 0.859, 0.852, 0.850,
  // Below the frame.
  1.030, 1.030, 1.030, 1.030, 1.030, 1.030, 1.030, 1.030,
  1.030, 1.030, 1.030, 1.030, 1.030, 1.030, 1.030,
];

/// The color of each vertex, in the order of [_ys].
const _colors = [
  // Above the frame.
  0x040902, 0x070803, 0x070803, 0x070904, 0x070803, 0x070803,
  0x070803, 0x060803, 0x080904, 0x080904, 0x070803, 0x080904,
  0x080904, 0x080904, 0x080904,
  // The black sky.
  0x050a04, 0x060b07, 0x090c0a, 0x0b0d0a, 0x0b0b09, 0x0e0d09,
  0x0e0c09, 0x0f0b08, 0x110d09, 0x130b09, 0x130b09, 0x130a08,
  0x150b09, 0x170e06, 0x150e04,
  // The first dim red.
  0x070d0d, 0x080a16, 0x0c0d15, 0x100e13, 0x151014, 0x160f11,
  0x1a0f12, 0x1f1013, 0x241211, 0x241212, 0x251211, 0x271411,
  0x28140d, 0x29150a, 0x29170b,
  // Dark red.
  0x090b17, 0x0a0f1b, 0x121220, 0x14121c, 0x181319, 0x1d1218,
  0x241417, 0x32151a, 0x44171d, 0x4e1a1c, 0x501b1a, 0x5c1c1b,
  0x5e1d1a, 0x602016, 0x5d1f12,
  // Red, and night blue on the left.
  0x07101c, 0x081426, 0x15162b, 0x1b1729, 0x1d1624, 0x1b141d,
  0x28161e, 0x3f1720, 0x5e1d23, 0x8c2929, 0xa92f2d, 0xb52d2b,
  0xbe312a, 0xb73027, 0xad2f24,
  // The hot red above the notch.
  0x091730, 0x091838, 0x171b3e, 0x271e46, 0x301d3f, 0x261833,
  0x1e182c, 0x311829, 0x68242c, 0xbb3436, 0xeb3c3c, 0xf4433d,
  0xed3e34, 0xec3c32, 0xdb352d,
  // The upper side of the notch.
  0x091d44, 0x0b265c, 0x1c2f79, 0x20317e, 0x132565, 0x102053,
  0x141c43, 0x211c3d, 0x402039, 0x752b3d, 0xb3383f, 0xfc5247,
  0xf76e4b, 0xf76345, 0xf14238,
  // The middle of the notch, and the thin blue streak.
  0x092452, 0x1f45a2, 0x455dcc, 0x4d4fb7, 0x3f3987, 0x1a2762,
  0x152054, 0x20234f, 0x392446, 0x703045, 0x9d3a44, 0xdf4848,
  0xf76e51, 0xf76f51, 0xf2463e,
  // The lower side of the notch.
  0x0f2962, 0x1c3c98, 0x4b49aa, 0x6d4896, 0x7a417b, 0x54336a,
  0x37295a, 0x512e54, 0x753651, 0x953d4c, 0xbd474c, 0xe04e4c,
  0xf76a54, 0xf76c54, 0xee483f,
  // The lit edge under the notch.
  0x102e6f, 0x1e3b96, 0x4f47a0, 0x784d93, 0x86487e, 0x693a6f,
  0x723d68, 0xb04d64, 0xe25a5c, 0xea5d56, 0xf06c58, 0xf68460,
  0xf78c61, 0xf66a58, 0xe94741,
  // Orange.
  0x15327c, 0x1e3e9a, 0x554ba4, 0x7f559d, 0x84518a, 0x8b5184,
  0xbf6690, 0xee8096, 0xf88d7b, 0xf99c73, 0xf6a06e, 0xf7a973,
  0xf6966f, 0xf3645d, 0xdf4441,
  // Pink.
  0x1c3a94, 0x2945a6, 0x625ab5, 0x845fae, 0x9964a8, 0xbc7bbf,
  0xd68fc2, 0xec9ebf, 0xf8a7b7, 0xf8afb0, 0xf9b1b3, 0xf9aeb3,
  0xed8195, 0xd65059, 0xc24040,
  // Lilac.
  0x2545ac, 0x3451b9, 0x6a6ccc, 0x8677ce, 0xa288d2, 0xb695d4,
  0xc7a0d4, 0xd8abd7, 0xdfb3d9, 0xdfb1d7, 0xdbadd5, 0xd09ccc,
  0x975e95, 0x823e60, 0x693248,
  // The top of the pale blue lane.
  0x3e78d7, 0x4c82de, 0x6893e2, 0x7198e3, 0x799be3, 0x819ee3,
  0x859de3, 0x889de3, 0x8898e1, 0x848cda, 0x8183d7, 0x6f6bc3,
  0x474392, 0x33326d, 0x2a2854,
  // The bottom of the pale blue lane.
  0x417cd8, 0x4b87dd, 0x588ee0, 0x5b8ee0, 0x598bdf, 0x5a89df,
  0x5885de, 0x537edb, 0x5175d8, 0x4a68ce, 0x4760c7, 0x3d51b2,
  0x2d3c8a, 0x202e6a, 0x172658,
  // Deep blue.
  0x3b74d6, 0x3e76d7, 0x3c71d7, 0x3b6dd3, 0x3a69d1, 0x3764cd,
  0x3660cb, 0x335ac5, 0x3154bf, 0x2a4cb4, 0x2747ab, 0x24409b,
  0x1d387f, 0x132c66, 0x0e285a,
  // Below the frame.
  0x356bcf, 0x3263c9, 0x2b52be, 0x2a4db6, 0x284ab3, 0x2548ae,
  0x2345a9, 0x2243a1, 0x1e409b, 0x1e3b93, 0x1b398d, 0x1a3682,
  0x143070, 0x102b62, 0x0e285a,
];

/// The height of [row] at [x]: a smooth curve through its vertices.
double _height(int row, double x) {
  final n = _xs.length;
  double y(int col) => _ys[row * n + col];
  double slope(int col) {
    final a = math.max(col - 1, 0);
    final b = math.min(col + 1, n - 1);
    return (y(b) - y(a)) / (_xs[b] - _xs[a]);
  }

  var i = 0;
  while (i < n - 2 && x > _xs[i + 1]) {
    i++;
  }
  final w = _xs[i + 1] - _xs[i];
  final t = (x - _xs[i]) / w;
  final d = y(i + 1) - y(i);
  final a = slope(i) * w;
  final b = slope(i + 1) * w;
  return y(i) + t * (a + t * (3 * d - 2 * a - b + t * (a + b - 2 * d)));
}

/// Moves the point ([x], [y]) for the two knobs. [open] spreads the rows
/// away from the axis of the notch, or draws them together below zero;
/// [tilt] raises the right side of the picture and lowers the left.
double _warp(double x, double y, double open, double tilt) {
  final off = y - 0.505 - 0.25 * math.max(0.5 - x, 0);
  final spread = open * bell(x - 0.5, 0.16) * off * bell(off, 0.1);
  final side = 0.5 - x;
  // A picture that leans down to the right bends in one curve, level at the
  // notch.
  final reach = tilt < 0 ? 2 * side * side.abs() : side;
  final lean = tilt * reach * math.sin(math.pi * y.clamp(0.0, 1.0));
  return y + spread + lean;
}

final GalleryEntry emberDriftEntry = still(
  'Ember Drift',
  'One mesh whose rows pinch together at the tip of the dark notch and fan '
      'out on both sides into slow blends.',
  (k) {
    final notch = k[0] - 0.5;
    final lean = k[1] - 0.5;
    // The notch closes further than it opens, and the picture leans further
    // up to the right than down.
    final open = notch * (notch < 0 ? 1.8 : 0.55);
    final tilt = lean * (lean < 0 ? 0.2 : 0.5);
    return surface(
      cols: _xs.length,
      rows: _ys.length ~/ _xs.length,
      us: _xs,
      smoothColors: false,
      space: OMeshColorSpace.linear,
      at: (row, x) => Offset(x, _warp(x, _height(row, x), open, tilt)),
      color: (row, col, _) => C(0xff000000 | _colors[row * _xs.length + col]),
    );
  },
  aspect: 1232 / 928,
  knobs: const [Knob('Notch', 0.5), Knob('Tilt', 0.5)],
);
