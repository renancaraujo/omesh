import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// A trace of grain, a little less of it in the darks and the lights.
const eddyGrain = OMeshGrain(
  amount: 0.018,
  scatter: 1,
  shadows: 0.7,
  highlights: 0.6,
);

final GalleryEntry eddyEntry = stillLayers(
  'Eddy',
  'Two sheets of flow lines, one turning around a dark hollow and one '
      'sweeping under it, with fine streaks on top.',
  (k) {
    final turn = lerpD(0.2, -0.3, k[0]);
    return [
      _sheet(_night),
      _sheet(_sweep, turn: turn),
      _sheet(_curl, turn: turn, reach: const [1 / 3, 1 / 3, 0.22, 0.24, 0.3]),
      _sheet(_streaks(_around, k[1]), turn: turn, smoothColors: false),
      _sheet(_streaks(_lip, k[1]), turn: turn, smoothColors: false),
      _sheet(_streaks(_along, k[1]), turn: turn, smoothColors: false),
    ];
  },
  knobs: const [Knob('Curl', 0.4), Knob('Streaks', 1, max: 1.4)],
  aspect: _aspect,
);

const double _aspect = 1232 / 928;

/// A point of a flow line: x, y and its color.
typedef _Knot = (double, double, int);

/// The middle of the hollow.
const _eye = Offset(0.43, 0.57);

/// Turns [p] around the eye by [angle], less the farther out it is.
Offset _stir(Offset p, double angle) {
  final x = (p.dx - _eye.dx) * _aspect;
  final y = p.dy - _eye.dy;
  final a = angle * bell(math.sqrt(x * x + y * y), 0.28);
  final c = math.cos(a);
  final s = math.sin(a);
  return Offset(_eye.dx + (x * c - y * s) / _aspect, _eye.dy + x * s + y * c);
}

/// [lines] with their opacity raised or lowered by [strength], which is 1 for
/// no change. The faintest lines change the most, and clear stays clear.
List<List<_Knot>> _streaks(List<List<_Knot>> lines, double strength) => [
      for (final line in lines)
        [
          for (final (x, y, argb) in line)
            () {
              final color = C(argb);
              final alpha = math.pow(color.a, 1 / strength).toDouble();
              return (x, y, color.withValues(alpha: alpha).toARGB32());
            }(),
        ],
    ];

/// A mesh with one row for each flow line, smooth along and across them, and
/// stirred around the eye by [turn]. Without [smoothColors] its colors ramp
/// evenly from row to row, which gives a thin line a peak. [reach] is how
/// long the handles across the first rows are, as a part of the way to the next
/// row: the shorter they are, the less the color rests on that row.
OMeshRect _sheet(
  List<List<_Knot>> lines, {
  double turn = 0,
  List<double> reach = const [],
  bool smoothColors = true,
}) {
  final rows = lines.length;
  final cols = lines.first.length;
  final points = [
    for (final line in lines)
      for (final (x, y, _) in line) _stir(Offset(x, y), turn),
  ];

  /// The handles of the point at [i] toward the points [step] before and
  /// after it, on a curve that passes through all three. Each covers [part] of
  /// the way.
  (OVertex?, OVertex?) handles(
    int i,
    int step,
    int at,
    int count, [
    double part = 1 / 3,
  ]) {
    final p = points[i];
    final before = at > 0 ? points[i - step] - p : null;
    final after = at < count - 1 ? points[i + step] - p : null;
    final a = before?.distance ?? 0;
    final b = after?.distance ?? 0;
    final Offset dir;
    if (before == null) {
      dir = after! / b;
    } else if (after == null) {
      dir = -before / a;
    } else {
      dir = (-before * (b / a) + after * (a / b)) / (a + b);
    }
    final back = p - dir * (a * part);
    final on = p + dir * (b * part);
    return (
      before == null ? null : OVertex(back.dx, back.dy),
      after == null ? null : OVertex(on.dx, on.dy),
    );
  }

  return OMeshRect(
    width: cols,
    height: rows,
    smoothColors: smoothColors,
    vertices: [
      for (var r = 0; r < rows; r++)
        for (var c = 0; c < cols; c++)
          () {
            final i = r * cols + c;
            final (west, east) = handles(i, 1, c, cols);
            final (north, south) =
                handles(i, cols, r, rows, r < reach.length ? reach[r] : 1 / 3);
            return BezierOVertex(
              points[i].dx,
              points[i].dy,
              north: north,
              east: east,
              south: south,
              west: west,
            );
          }(),
    ],
    colors: [
      for (final line in lines)
        for (final (_, _, color) in line) C(color),
    ],
  );
}

/// The dark behind the light: almost black, a little warm at the left edge.
const List<List<_Knot>> _night = [
  [
    (-0.020, -0.020, 0xff020202),
    (0.550, -0.020, 0xff030303),
    (1.020, -0.020, 0xff050602),
  ],
  [
    (-0.020, 0.410, 0xff08080b),
    (0.520, 0.330, 0xff0c0a0a),
    (1.020, 0.360, 0xff0a0b06),
  ],
  [
    (-0.020, 0.590, 0xff462a2a),
    (0.500, 0.500, 0xff121011),
    (1.020, 0.460, 0xff0d0c0a),
  ],
  [
    (-0.020, 0.672, 0xff1c1a1d),
    (0.515, 0.585, 0xff191618),
    (1.020, 0.540, 0xff16151d),
  ],
  [
    (-0.020, 0.840, 0xff161c30),
    (0.580, 0.800, 0xff111522),
    (1.020, 0.640, 0xff131520),
  ],
];

/// The flow lines of the sweep, top to bottom, each from left to right.
const List<List<_Knot>> _sweep = [
  [
    (-0.020, 0.740, 0x00181b27),
    (0.200, 0.735, 0x002a2733),
    (0.300, 0.715, 0x00a55b60),
    (0.400, 0.675, 0x008c7cb4),
    (0.600, 0.580, 0x00333049),
    (0.800, 0.500, 0x00141318),
    (0.900, 0.480, 0x00121011),
    (1.020, 0.480, 0x00120e0b),
  ],
  [
    (-0.020, 0.791, 0xff212946),
    (0.200, 0.782, 0xff323453),
    (0.300, 0.756, 0xff5a4a6c),
    (0.400, 0.728, 0xff8488cc),
    (0.600, 0.622, 0xff5a5f9d),
    (0.800, 0.532, 0xff1d1f2d),
    (0.900, 0.512, 0xff18151c),
    (1.020, 0.506, 0xff141012),
  ],
  [
    (-0.020, 0.823, 0xff354682),
    (0.200, 0.809, 0xff4c5b9d),
    (0.300, 0.786, 0xff7383d4),
    (0.400, 0.752, 0xff8a94e0),
    (0.600, 0.680, 0xffebc3e2),
    (0.800, 0.574, 0xff353c72),
    (0.900, 0.550, 0xff1f223a),
    (1.020, 0.544, 0xff16161e),
  ],
  [
    (-0.020, 0.855, 0xff516ec1),
    (0.200, 0.828, 0xff6b88de),
    (0.300, 0.805, 0xff84abf1),
    (0.400, 0.772, 0xff97b2f1),
    (0.600, 0.706, 0xffeaceef),
    (0.800, 0.617, 0xff4e61b9),
    (0.900, 0.588, 0xff27315d),
    (1.020, 0.581, 0xff202443),
  ],
  [
    (-0.020, 0.887, 0xff829ee8),
    (0.200, 0.852, 0xff9ac3fb),
    (0.300, 0.827, 0xffb1d6fd),
    (0.400, 0.794, 0xffbbd7fc),
    (0.600, 0.732, 0xffe6e1fc),
    (0.800, 0.654, 0xff7092e8),
    (0.900, 0.626, 0xff4152a2),
    (1.020, 0.623, 0xff31386a),
  ],
  [
    (-0.020, 0.919, 0xffbdcefa),
    (0.200, 0.880, 0xffcae3fd),
    (0.300, 0.849, 0xffd8e9ff),
    (0.400, 0.815, 0xffe3ebfe),
    (0.600, 0.753, 0xffefecff),
    (0.800, 0.685, 0xff9d9de5),
    (0.900, 0.658, 0xff6e6fc5),
    (1.020, 0.650, 0xff40417a),
  ],
  [
    (-0.020, 0.958, 0xfff7e4fd),
    (0.200, 0.911, 0xfff0f1fe),
    (0.300, 0.877, 0xfff0f7ff),
    (0.400, 0.837, 0xfff0f3ff),
    (0.600, 0.775, 0xfff2ebff),
    (0.800, 0.712, 0xffcaa4e0),
    (0.900, 0.685, 0xff8f7ac4),
    (1.020, 0.671, 0xff464a8c),
  ],
  [
    (-0.020, 0.990, 0xfffbdbec),
    (0.200, 0.942, 0xfff4f3ff),
    (0.300, 0.906, 0xfff1f7ff),
    (0.400, 0.869, 0xffeff3ff),
    (0.600, 0.805, 0xffd5dffc),
    (0.800, 0.739, 0xffaaa5e9),
    (0.900, 0.712, 0xff7d75c9),
    (1.020, 0.697, 0xff3f488f),
  ],
  [
    (-0.020, 1.012, 0xfffacee2),
    (0.200, 0.973, 0xffe2dffd),
    (0.300, 0.940, 0xffe3efff),
    (0.400, 0.909, 0xffdee9fe),
    (0.600, 0.835, 0xffb3c3f5),
    (0.800, 0.770, 0xff7a92e2),
    (0.900, 0.745, 0xff5468c3),
    (1.020, 0.729, 0xff2d3c7b),
  ],
  [
    (-0.020, 1.028, 0xfffacee2),
    (0.200, 1.001, 0xffcfcff8),
    (0.300, 0.978, 0xffd0d5fb),
    (0.400, 0.952, 0xffc2cbf6),
    (0.600, 0.895, 0xff948fd0),
    (0.800, 0.818, 0xff606ab5),
    (0.900, 0.788, 0xff374381),
    (1.020, 0.772, 0xff1b254b),
  ],
  [
    (-0.020, 1.044, 0xfffacee2),
    (0.200, 1.029, 0xffcfcff8),
    (0.300, 1.016, 0xffaebdef),
    (0.400, 0.995, 0xff89a0e0),
    (0.600, 0.938, 0xff5d6cad),
    (0.800, 0.893, 0xff262d55),
    (0.900, 0.868, 0xff171c38),
    (1.020, 0.848, 0xff0d101a),
  ],
  [
    (-0.020, 1.060, 0xfffacee2),
    (0.200, 1.060, 0xffcfcff8),
    (0.300, 1.060, 0xffaebdef),
    (0.400, 1.060, 0xff859ee2),
    (0.600, 1.050, 0xff323e73),
    (0.800, 1.030, 0xff0a0e19),
    (0.900, 1.020, 0xff03070a),
    (1.020, 1.010, 0xff040404),
  ],
];

/// The flow lines of the curl, from the middle of the dark hollow out. Each
/// comes in along the tail at the upper right, turns around the hollow and
/// leaves to the right. The first runs into the hollow and back out on the same
/// points, which closes it.
const List<List<_Knot>> _curl = [
  [
    (1.030, 0.360, 0xff0a0b06),
    (0.740, 0.420, 0xff0b0c08),
    (0.650, 0.465, 0xff0e0d0a),
    (0.600, 0.492, 0xff110f0e),
    (0.572, 0.508, 0xff130f0f),
    (0.556, 0.517, 0xff130f10),
    (0.544, 0.525, 0xff141011),
    (0.538, 0.530, 0xff151112),
    (0.529, 0.538, 0xff151213),
    (0.538, 0.530, 0xff151112),
    (0.544, 0.525, 0xff141011),
    (0.556, 0.517, 0xff130f10),
    (0.572, 0.508, 0xff130f0f),
    (0.600, 0.492, 0xff110f0e),
    (0.650, 0.465, 0xff0e0d0a),
    (0.740, 0.420, 0xff0b0c08),
    (1.030, 0.360, 0x000a0b06),
  ],
  [
    (1.030, 0.240, 0xff0b0a07),
    (0.690, 0.325, 0xff130b09),
    (0.600, 0.416, 0xff140f0c),
    (0.545, 0.458, 0xff161111),
    (0.522, 0.491, 0xff141213),
    (0.507, 0.514, 0xff141215),
    (0.500, 0.533, 0xff151317),
    (0.503, 0.547, 0xff171418),
    (0.506, 0.559, 0xff1a161a),
    (0.510, 0.570, 0xff1d181c),
    (0.518, 0.581, 0xff241d22),
    (0.528, 0.588, 0xff2b2229),
    (0.538, 0.583, 0xff281f26),
    (0.557, 0.573, 0xff271d22),
    (0.665, 0.528, 0xff18171e),
    (0.757, 0.500, 0xff151419),
    (0.883, 0.486, 0x00131217),
  ],
  [
    (1.030, 0.212, 0xff140c0a),
    (0.690, 0.295, 0xff170b0b),
    (0.586, 0.388, 0xff1b110c),
    (0.493, 0.443, 0xff2d1713),
    (0.462, 0.483, 0xff261919),
    (0.433, 0.519, 0xff2b1d20),
    (0.421, 0.549, 0xff362227),
    (0.421, 0.572, 0xff3f262d),
    (0.427, 0.589, 0xff3e2931),
    (0.436, 0.604, 0xff3f2b34),
    (0.446, 0.627, 0xff523541),
    (0.469, 0.637, 0xff4c394b),
    (0.494, 0.628, 0xff433650),
    (0.553, 0.602, 0xff403b5e),
    (0.670, 0.552, 0xff222237),
    (0.763, 0.523, 0xff191a27),
    (0.890, 0.502, 0x00181821),
  ],
  [
    (1.030, 0.184, 0xff1b0f0c),
    (0.690, 0.270, 0xff180c0c),
    (0.579, 0.368, 0xff20110b),
    (0.486, 0.430, 0xff401b14),
    (0.439, 0.468, 0xff53261d),
    (0.398, 0.510, 0xff672f28),
    (0.380, 0.545, 0xff6e3a37),
    (0.377, 0.577, 0xff803e3e),
    (0.387, 0.599, 0xff8e433e),
    (0.400, 0.618, 0xff8a4544),
    (0.417, 0.643, 0xff92484a),
    (0.448, 0.656, 0xff84505d),
    (0.481, 0.650, 0xff5a5075),
    (0.554, 0.619, 0xff4a4d7d),
    (0.674, 0.573, 0xff2d2f4e),
    (0.768, 0.544, 0xff212135),
    (0.897, 0.518, 0x001d1c29),
  ],
  [
    (1.030, 0.147, 0xff23120b),
    (0.690, 0.245, 0xff1a0e0b),
    (0.569, 0.338, 0xff23130b),
    (0.472, 0.408, 0xff461d14),
    (0.417, 0.449, 0xff5e2a1f),
    (0.373, 0.501, 0xff974336),
    (0.347, 0.542, 0xffbe5d4e),
    (0.339, 0.582, 0xffd36b5b),
    (0.356, 0.607, 0xffd1624b),
    (0.374, 0.629, 0xffd76650),
    (0.396, 0.652, 0xffd1644f),
    (0.429, 0.668, 0xffcc6c62),
    (0.477, 0.671, 0xff90749b),
    (0.555, 0.649, 0xff6e6ead),
    (0.680, 0.598, 0xff4f4e82),
    (0.775, 0.565, 0xff2e3254),
    (0.905, 0.538, 0x0022243e),
  ],
  [
    (1.030, 0.121, 0xff2c120c),
    (0.690, 0.218, 0xff1c0f0c),
    (0.553, 0.302, 0xff180c0c),
    (0.448, 0.372, 0xff221414),
    (0.388, 0.423, 0xff3c252a),
    (0.334, 0.488, 0xff824c5a),
    (0.310, 0.538, 0xffbe6c76),
    (0.307, 0.587, 0xffd98283),
    (0.328, 0.616, 0xffe78372),
    (0.350, 0.642, 0xffef8b69),
    (0.381, 0.665, 0xfff18c67),
    (0.422, 0.681, 0xffec907b),
    (0.474, 0.682, 0xffb2829f),
    (0.557, 0.666, 0xff9e88bb),
    (0.685, 0.619, 0xff7574b6),
    (0.781, 0.583, 0xff3e4584),
    (0.912, 0.555, 0x00222b4d),
  ],
  [
    (1.030, 0.101, 0xff32130d),
    (0.690, 0.192, 0xff180c0c),
    (0.539, 0.271, 0xff170e0e),
    (0.424, 0.336, 0xff181516),
    (0.354, 0.392, 0xff2f293f),
    (0.293, 0.473, 0xff735574),
    (0.271, 0.535, 0xffae7da4),
    (0.270, 0.593, 0xffd99cb7),
    (0.292, 0.628, 0xffe6a5b7),
    (0.322, 0.658, 0xfff2b3b4),
    (0.363, 0.683, 0xfff8cbb3),
    (0.414, 0.693, 0xfff4a18b),
    (0.472, 0.694, 0xffda9eab),
    (0.557, 0.680, 0xffcda8ca),
    (0.688, 0.633, 0xffa28fc7),
    (0.785, 0.595, 0xff434a8a),
    (0.917, 0.566, 0x00272f57),
  ],
  [
    (1.030, 0.081, 0xff27110b),
    (0.690, 0.165, 0xff160a0a),
    (0.525, 0.239, 0xff0f0b08),
    (0.400, 0.300, 0xff151419),
    (0.317, 0.359, 0xff27283c),
    (0.234, 0.453, 0xff4c4e7f),
    (0.226, 0.531, 0xff8f85c9),
    (0.224, 0.600, 0xffc0a8dd),
    (0.254, 0.640, 0xffdeafd2),
    (0.295, 0.673, 0xffecaeb7),
    (0.348, 0.696, 0xfff7b8a4),
    (0.407, 0.705, 0xfff6b29f),
    (0.470, 0.703, 0xfff0bbbb),
    (0.558, 0.689, 0xffe8c0dc),
    (0.690, 0.641, 0xffa89dd7),
    (0.787, 0.602, 0xff495399),
    (0.920, 0.573, 0x0029305e),
  ],
  [
    (1.030, 0.064, 0xff170a0a),
    (0.690, 0.142, 0xff100b06),
    (0.512, 0.210, 0xff100c09),
    (0.378, 0.268, 0xff151419),
    (0.283, 0.328, 0xff1d223a),
    (0.188, 0.436, 0xff3e467c),
    (0.180, 0.527, 0xff7c88da),
    (0.178, 0.608, 0xff9895dc),
    (0.218, 0.652, 0xffb898c8),
    (0.270, 0.687, 0xffde9bac),
    (0.335, 0.709, 0xfff5a794),
    (0.401, 0.716, 0xfff3a79e),
    (0.468, 0.713, 0xfff6bbc0),
    (0.558, 0.697, 0xfff2cbe6),
    (0.692, 0.650, 0xffa9a5e0),
    (0.790, 0.610, 0xff4d5cab),
    (0.923, 0.580, 0x002b3668),
  ],
  [
    (1.030, 0.048, 0xff120a08),
    (0.690, 0.118, 0xff0e0b06),
    (0.500, 0.180, 0xff0d0a05),
    (0.357, 0.235, 0xff0d0e12),
    (0.262, 0.308, 0xff1a1e34),
    (0.145, 0.421, 0xff2f3870),
    (0.138, 0.524, 0xff6176cf),
    (0.141, 0.614, 0xff7c82ce),
    (0.184, 0.663, 0xff8e81bc),
    (0.247, 0.700, 0xffc890a5),
    (0.322, 0.722, 0xffe6938c),
    (0.395, 0.727, 0xffeb9897),
    (0.478, 0.723, 0xffefbace),
    (0.578, 0.702, 0xfff3d1ec),
    (0.694, 0.659, 0xffabadea),
    (0.793, 0.618, 0xff5264bb),
    (0.926, 0.587, 0x002c3b79),
  ],
  [
    (1.030, 0.029, 0xff0c0805),
    (0.690, 0.093, 0xff080904),
    (0.487, 0.151, 0xff070707),
    (0.335, 0.214, 0xff080b10),
    (0.224, 0.280, 0xff121522),
    (0.099, 0.405, 0xff1c213c),
    (0.094, 0.520, 0xff4b5699),
    (0.115, 0.617, 0xff7872b0),
    (0.160, 0.671, 0xff7c6c92),
    (0.225, 0.713, 0xff91708d),
    (0.309, 0.733, 0xffd27777),
    (0.388, 0.737, 0xffdb8994),
    (0.476, 0.733, 0xffe3bae0),
    (0.579, 0.709, 0xffefd1ee),
    (0.696, 0.666, 0xffaab2ed),
    (0.795, 0.623, 0xff546bc8),
    (0.928, 0.593, 0x00324389),
  ],
  [
    (1.030, 0.010, 0xff060702),
    (0.690, 0.068, 0xff070803),
    (0.474, 0.121, 0xff060606),
    (0.314, 0.170, 0xff06070b),
    (0.202, 0.264, 0xff0d0f18),
    (0.062, 0.392, 0xff191d32),
    (0.059, 0.517, 0xff464777),
    (0.091, 0.621, 0xff605c8b),
    (0.141, 0.675, 0xff635778),
    (0.204, 0.724, 0xff7a4f5b),
    (0.298, 0.740, 0xffb46165),
    (0.383, 0.742, 0xffc68197),
    (0.474, 0.738, 0xffd4bbe7),
    (0.579, 0.717, 0xffe9d0f2),
    (0.697, 0.673, 0xffa5b7f2),
    (0.797, 0.630, 0xff5872d0),
    (0.931, 0.598, 0x00344893),
  ],
  [
    (1.030, -0.005, 0xff040501),
    (0.690, 0.045, 0xff050602),
    (0.461, 0.094, 0xff050505),
    (0.294, 0.142, 0xff050608),
    (0.164, 0.221, 0xff080a10),
    (0.028, 0.380, 0xff0b0e13),
    (0.026, 0.514, 0xff3a2c3c),
    (0.061, 0.626, 0xff4f3035),
    (0.121, 0.681, 0xff5f3840),
    (0.191, 0.731, 0xff4e2e35),
    (0.286, 0.751, 0xc0785060),
    (0.378, 0.751, 0xa8907bb0),
    (0.472, 0.746, 0x70b0b0ee),
    (0.580, 0.723, 0xffe2d6fc),
    (0.699, 0.679, 0xffaac0fa),
    (0.798, 0.635, 0xff5a77d6),
    (0.933, 0.603, 0x00394b99),
  ],
  [
    (1.030, -0.020, 0x00040501),
    (0.690, 0.025, 0x00030301),
    (0.453, 0.074, 0x00040404),
    (0.280, 0.120, 0x00030303),
    (0.140, 0.200, 0x00030303),
    (-0.030, 0.400, 0xff0a0a0f),
    (-0.020, 0.555, 0xff3f2728),
    (-0.010, 0.665, 0x002a2024),
    (0.084, 0.701, 0x00242026),
    (0.170, 0.746, 0x0024212b),
    (0.271, 0.767, 0x00403a5c),
    (0.370, 0.769, 0x007c84d0),
    (0.470, 0.777, 0x00bacefb),
    (0.580, 0.750, 0x00ddd4fb),
    (0.705, 0.703, 0x00a9c2f9),
    (0.812, 0.655, 0x005e7fdc),
    (0.935, 0.608, 0x003d509f),
  ],
];

/// The streaks that turn around the left of the curl and leave to the right,
/// from the outside in. The rows between the light ones are dark or faint.
const List<List<_Knot>> _around = [
  [
    (0.060, 0.355, 0x008094ff),
    (0.0425, 0.475, 0x008094ff),
    (0.047, 0.566, 0x008094ff),
    (0.086, 0.643, 0x00a090e0),
    (0.152, 0.710, 0x00ffb0a0),
    (0.210, 0.735, 0x00ffb0a0),
    (0.300, 0.746, 0x00ffb0a0),
    (0.450, 0.731, 0x004a6ca8),
  ],
  [
    (0.068, 0.358, 0x008094ff),
    (0.0485, 0.475, 0x108094ff),
    (0.053, 0.562, 0x346488ff),
    (0.095, 0.634, 0x1c9088f0),
    (0.162, 0.700, 0x1cd89098),
    (0.216, 0.722, 0x20f09888),
    (0.300, 0.734, 0x14ffb0a0),
    (0.450, 0.722, 0x004a6ca8),
  ],
  [
    (0.079, 0.361, 0x00202444),
    (0.055, 0.477, 0x10202444),
    (0.062, 0.560, 0x182a2c50),
    (0.110, 0.6375, 0x20385080),
    (0.173, 0.6855, 0x26405c90),
    (0.217, 0.701, 0x1c405c90),
    (0.290, 0.7175, 0x085060a0),
    (0.450, 0.7165, 0x005060a0),
  ],
  [
    (0.090, 0.365, 0x009080c0),
    (0.066, 0.480, 0x049080c0),
    (0.074, 0.558, 0x08b088c0),
    (0.124, 0.631, 0x08d0a0b0),
    (0.180, 0.679, 0x34ffa070),
    (0.2187, 0.696, 0x74ffa070),
    (0.285, 0.713, 0x38ffb080),
    (0.450, 0.711, 0x00ffb080),
  ],
  [
    (0.100, 0.370, 0x0020244a),
    (0.080, 0.481, 0x2220244a),
    (0.090, 0.561, 0x1430305c),
    (0.135, 0.629, 0x0c5060a0),
    (0.186, 0.6745, 0x1c6470b8),
    (0.2245, 0.692, 0x146470b8),
    (0.290, 0.710, 0x0c9088b0),
    (0.450, 0.707, 0x006470b8),
  ],
  [
    (0.112, 0.375, 0x005a70ff),
    (0.0955, 0.482, 0x1c6a80ff),
    (0.107, 0.564, 0x208090ff),
    (0.148, 0.628, 0x207c90f0),
    (0.198, 0.664, 0x1c7c8cd8),
    (0.242, 0.683, 0x148890d8),
    (0.305, 0.7015, 0x28ffd0a0),
    (0.450, 0.703, 0x00ffd0a0),
  ],
  [
    (0.135, 0.370, 0x00303c90),
    (0.118, 0.476, 0x0c303c90),
    (0.128, 0.555, 0x0a5060b0),
    (0.165, 0.620, 0x0a7c86cc),
    (0.212, 0.660, 0x08c08890),
    (0.250, 0.678, 0x08c08890),
    (0.307, 0.6975, 0x10e09080),
    (0.450, 0.699, 0x00e09080),
  ],
  [
    (0.158, 0.365, 0x005a78ff),
    (0.1405, 0.470, 0x247a98ff),
    (0.150, 0.545, 0x188e98ff),
    (0.180, 0.612, 0x06c090e0),
    (0.2266, 0.656, 0x34ff9878),
    (0.258, 0.673, 0x3cffa080),
    (0.3086, 0.6935, 0x34ffd0a0),
    (0.450, 0.695, 0x00ffc89c),
  ],
  [
    (0.190, 0.370, 0x00404878),
    (0.185, 0.470, 0x28404878),
    (0.195, 0.545, 0x105060a0),
    (0.205, 0.600, 0x00be98d9),
    (0.236, 0.650, 0x06b080b0),
    (0.265, 0.667, 0x06b080b0),
    (0.313, 0.688, 0x00ffc89c),
    (0.450, 0.691, 0x00ffc89c),
  ],
  [
    (0.250, 0.370, 0x00404878),
    (0.245, 0.465, 0x00404878),
    (0.240, 0.535, 0x005060a0),
    (0.235, 0.585, 0x00be98d9),
    (0.255, 0.635, 0x00ff9878),
    (0.280, 0.655, 0x00ff9878),
    (0.320, 0.682, 0x00ffc89c),
    (0.450, 0.687, 0x00ffc89c),
  ],
];

/// The fine strands that cross the lower lip of the hollow, top to bottom,
/// light and dark by turns.
const List<List<_Knot>> _lip = [
  [
    (0.335, 0.664, 0x00ff9a70),
    (0.388, 0.674, 0x00ff9a70),
    (0.440, 0.657, 0x00ff9c78),
    (0.490, 0.638, 0x00c08898),
    (0.610, 0.588, 0x00c08898),
  ],
  [
    (0.335, 0.668, 0x00ff9a70),
    (0.388, 0.679, 0x15ff9a70),
    (0.445, 0.667, 0x36ff9c78),
    (0.4926, 0.6515, 0x14807ab8),
    (0.610, 0.598, 0x00c08898),
  ],
  [
    (0.335, 0.670, 0x00a03828),
    (0.388, 0.682, 0x08a03828),
    (0.448, 0.6735, 0x2ca03828),
    (0.497, 0.659, 0x18402a5a),
    (0.610, 0.605, 0x00503060),
  ],
  [
    (0.335, 0.673, 0x00ffa878),
    (0.388, 0.6855, 0x20ffa878),
    (0.446, 0.6795, 0x40ff9478),
    (0.502, 0.6665, 0x16a088b0),
    (0.610, 0.612, 0x00c090a8),
  ],
  [
    (0.335, 0.676, 0x00b04030),
    (0.388, 0.6885, 0x00b04030),
    (0.448, 0.686, 0x22b04030),
    (0.490, 0.676, 0x1a6a4478),
    (0.610, 0.622, 0x006a4478),
  ],
  [
    (0.335, 0.6785, 0x00ffe6c0),
    (0.382, 0.692, 0x60ffe6c0),
    (0.446, 0.692, 0x18ffc0a0),
    (0.492, 0.683, 0x08ffc0a0),
    (0.610, 0.634, 0x00ffc0a0),
  ],
  [
    (0.335, 0.684, 0x00c05848),
    (0.386, 0.6975, 0x08c05848),
    (0.446, 0.697, 0x12c05848),
    (0.491, 0.689, 0x14a86080),
    (0.610, 0.643, 0x00a86080),
  ],
  [
    (0.335, 0.696, 0x00ffdcd0),
    (0.388, 0.7035, 0x08ffdcd0),
    (0.440, 0.7025, 0x16ffdcd0),
    (0.490, 0.6945, 0x30ffdcd0),
    (0.610, 0.652, 0x00ffdcd0),
  ],
  [
    (0.335, 0.706, 0x00ffdcd0),
    (0.388, 0.711, 0x00ffdcd0),
    (0.440, 0.709, 0x00ffdcd0),
    (0.494, 0.704, 0x00ffdcd0),
    (0.610, 0.668, 0x00ffdcd0),
  ],
];

/// The streaks that run to the right, top to bottom, with a few dark rows
/// between the light ones.
const List<List<_Knot>> _along = [
  [
    (0.440, 0.668, 0x005a70c0),
    (0.550, 0.614, 0x005a70c0),
    (0.670, 0.570, 0x005a70c0),
    (0.800, 0.543, 0x005a70c0),
    (1.030, 0.515, 0x005a70c0),
  ],
  [
    (0.440, 0.675, 0x006f86d8),
    (0.550, 0.629, 0x1a6f86d8),
    (0.670, 0.586, 0x0d6f86d8),
    (0.800, 0.552, 0x006f86d8),
    (1.030, 0.523, 0x006f86d8),
  ],
  [
    (0.440, 0.687, 0x007c86e0),
    (0.550, 0.647, 0x107c86e0),
    (0.670, 0.608, 0x0d7c86e0),
    (0.800, 0.566, 0x127c86e0),
    (1.030, 0.538, 0x007c86e0),
  ],
  [
    (0.440, 0.697, 0x008a4a80),
    (0.550, 0.6745, 0x148a4a80),
    (0.670, 0.630, 0x108a4a80),
    (0.800, 0.583, 0x008a4a80),
    (1.030, 0.552, 0x008a4a80),
  ],
  [
    (0.440, 0.704, 0x00ffc8c8),
    (0.550, 0.681, 0x0fffc8c8),
    (0.670, 0.640, 0x24ffc8c8),
    (0.800, 0.591, 0x0dffc8c8),
    (1.030, 0.560, 0x00ffc8c8),
  ],
  [
    (0.440, 0.755, 0x003a48a8),
    (0.550, 0.722, 0x003a48a8),
    (0.670, 0.680, 0x103a48a8),
    (0.800, 0.634, 0x1c3a48a8),
    (1.030, 0.598, 0x103a48a8),
  ],
  [
    (0.410, 0.800, 0x008cb4ff),
    (0.550, 0.745, 0x008cb4ff),
    (0.670, 0.702, 0x188cb4ff),
    (0.800, 0.655, 0x228cb4ff),
    (1.030, 0.615, 0x148cb4ff),
  ],
  [
    (0.360, 0.872, 0x00ff94b0),
    (0.550, 0.800, 0x00ff94b0),
    (0.670, 0.750, 0x0cff94b0),
    (0.800, 0.701, 0x22ff94b0),
    (1.030, 0.655, 0x08ff94b0),
  ],
  [
    (0.350, 0.905, 0x005a9cff),
    (0.550, 0.830, 0x0c5a9cff),
    (0.670, 0.780, 0x185a9cff),
    (0.800, 0.738, 0x1e5a9cff),
    (1.030, 0.694, 0x145a9cff),
  ],
  [
    (0.345, 0.920, 0x002c3c90),
    (0.550, 0.847, 0x062c3c90),
    (0.670, 0.797, 0x0c2c3c90),
    (0.800, 0.753, 0x102c3c90),
    (1.030, 0.712, 0x0a2c3c90),
  ],
  [
    (0.340, 0.940, 0x00a0b0ff),
    (0.550, 0.866, 0x1aa0b0ff),
    (0.670, 0.818, 0x1ca0b0ff),
    (0.800, 0.770, 0x18a0b0ff),
    (1.030, 0.728, 0x0ca0b0ff),
  ],
  [
    (0.340, 0.960, 0x002c3478),
    (0.550, 0.888, 0x0c2c3478),
    (0.670, 0.842, 0x142c3478),
    (0.800, 0.790, 0x162c3478),
    (1.030, 0.744, 0x0a2c3478),
  ],
  [
    (0.340, 0.976, 0x00b08c98),
    (0.550, 0.908, 0x1cb08c98),
    (0.670, 0.863, 0x24b08c98),
    (0.800, 0.815, 0x188088c8),
    (1.030, 0.762, 0x108088c8),
  ],
  [
    (0.340, 1.000, 0x00303a78),
    (0.550, 0.938, 0x00303a78),
    (0.670, 0.894, 0x00303a78),
    (0.800, 0.850, 0x00303a78),
    (1.030, 0.788, 0x00303a78),
  ],
];
