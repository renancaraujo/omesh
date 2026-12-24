import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain the picture is drawn with: fine, and quiet in the dark.
const lowSunGrain = OMeshGrain(
  amount: 0.036,
  scatter: 2,
  shadows: 0.25,
  midtones: 1.4,
  highlights: 0.65,
);

/// Where the columns stand.
const _xs = [
  // Left to right.
  -0.01, 0.19, 0.31, 0.39, 0.46, 0.53, 0.615, 0.71, 0.8, 0.9, 1.01,
];

/// How far each row leans to the right at the left end of the glow.
const _lean = [
  // Top to bottom.
  0.0, 0.0, 0.0, 0.0, 0.01, 0.025, 0.04, 0.045,
  0.03, 0.005, -0.02, -0.03, -0.015, 0.02, 0.03, 0.0,
];

/// The height of each row at each column.
const _ys = [
  [
    // The top edge.
    -0.01, -0.01, -0.01, -0.01, -0.01, -0.01, -0.01, -0.01,
    -0.01, -0.01, -0.01,
  ],
  [
    // The foot of the black corner.
    0.08, 0.076, 0.068, 0.063, 0.057, 0.051, 0.045, 0.046,
    0.067, 0.148, 0.245,
  ],
  [
    // The deep blue rim.
    0.17, 0.16, 0.153, 0.148, 0.142, 0.136, 0.136, 0.161,
    0.208, 0.272, 0.335,
  ],
  [
    // The plum band.
    0.25, 0.246, 0.242, 0.238, 0.233, 0.232, 0.236, 0.257,
    0.294, 0.342, 0.387,
  ],
  [
    // The open sky.
    0.324, 0.328, 0.335, 0.339, 0.344, 0.352, 0.361, 0.378,
    0.404, 0.436, 0.476,
  ],
  [
    // The light above the crest.
    0.355, 0.372, 0.387, 0.398, 0.409, 0.421, 0.438, 0.47,
    0.503, 0.538, 0.562,
  ],
  [
    // The pale crest.
    0.395, 0.418, 0.437, 0.45, 0.461, 0.476, 0.499, 0.558,
    0.622, 0.66, 0.684,
  ],
  [
    // Under the crest.
    0.416, 0.44, 0.462, 0.476, 0.491, 0.512, 0.548, 0.613,
    0.678, 0.724, 0.757,
  ],
  [
    // Blue to violet to pale blue.
    0.444, 0.47, 0.494, 0.514, 0.531, 0.558, 0.602, 0.668,
    0.733, 0.77, 0.802,
  ],
  [
    // Navy to violet to peach.
    0.473, 0.499, 0.529, 0.555, 0.58, 0.612, 0.658, 0.717,
    0.772, 0.811, 0.832,
  ],
  [
    // Navy to rose to orange.
    0.509, 0.535, 0.574, 0.608, 0.638, 0.672, 0.713, 0.762,
    0.803, 0.833, 0.849,
  ],
  [
    // Black to coral to vermilion.
    0.54, 0.573, 0.624, 0.662, 0.694, 0.726, 0.759, 0.797,
    0.829, 0.851, 0.864,
  ],
  [
    // Black to red.
    0.579, 0.621, 0.682, 0.722, 0.751, 0.779, 0.805, 0.83,
    0.853, 0.87, 0.879,
  ],
  [
    // Wine red.
    0.68, 0.708, 0.757, 0.789, 0.808, 0.829, 0.848, 0.866,
    0.884, 0.896, 0.904,
  ],
  [
    // The last tint.
    0.79, 0.809, 0.838, 0.863, 0.872, 0.886, 0.896, 0.908,
    0.922, 0.932, 0.939,
  ],
  [
    // The bottom edge.
    1.01, 1.01, 1.01, 1.01, 1.01, 1.01, 1.01, 1.01,
    1.01, 1.01, 1.01,
  ],
];

/// The color of each vertex.
const _colors = [
  [
    // The top edge.
    C(0xff2a5fd4), C(0xff2351c1), C(0xff2044ac), C(0xff1c3c97),
    C(0xff1a358c), C(0xff192a74), C(0xff111b58), C(0xff0e1438),
    C(0xff111025), C(0xff0e0e19), C(0xff100e13),
  ],
  [
    // The foot of the black corner.
    C(0xff285dd5), C(0xff214dbc), C(0xff1f44ac), C(0xff1b3b96),
    C(0xff1a348c), C(0xff192974), C(0xff131d58), C(0xff0d1337),
    C(0xff101125), C(0xff0f0e20), C(0xff100f23),
  ],
  [
    // The deep blue rim.
    C(0xff2661dc), C(0xff2452c6), C(0xff1f46b3), C(0xff1c3ea4),
    C(0xff1c3792), C(0xff1c2c7a), C(0xff17215f), C(0xff0b1746),
    C(0xff0e143a), C(0xff0f143c), C(0xff101746),
  ],
  [
    // The plum band.
    C(0xff266feb), C(0xff2760da), C(0xff2453ca), C(0xff234bbc),
    C(0xff1f41a8), C(0xff1e3996), C(0xff222d7c), C(0xff232465),
    C(0xff211f5c), C(0xff252362), C(0xff292971),
  ],
  [
    // The open sky.
    C(0xff3685f9), C(0xff327df0), C(0xff3375e8), C(0xff326ee2),
    C(0xff3168de), C(0xff3261d8), C(0xff2f5cd0), C(0xff2e55c7),
    C(0xff2d56c9), C(0xff2b59cf), C(0xff2864e1),
  ],
  [
    // The light above the crest.
    C(0xff4f9cfb), C(0xff549ffb), C(0xff5a9ffa), C(0xff5b9ffb),
    C(0xff589bfa), C(0xff5494f9), C(0xff508cf6), C(0xff4f88f4),
    C(0xff4584f3), C(0xff3786f6), C(0xff2c8efd),
  ],
  [
    // The pale crest.
    C(0xff96c4fd), C(0xff99c4fe), C(0xff9ebbfe), C(0xff99b4fd),
    C(0xff93aefb), C(0xff8ba7f9), C(0xff7e9ef4), C(0xff7e91ee),
    C(0xff7ea3f6), C(0xff78adfc), C(0xff73b4fe),
  ],
  [
    // Under the crest.
    C(0xff71b5fe), C(0xff78acfb), C(0xff859af4), C(0xff9794f1),
    C(0xffa091ec), C(0xffa28eea), C(0xffa68be9), C(0xff9f9af0),
    C(0xffa0b6fc), C(0xffa2c1fe), C(0xffa6cbff),
  ],
  [
    // Blue to violet to pale blue.
    C(0xff257ef5), C(0xff3672e6), C(0xff4162d7), C(0xff5f61cf),
    C(0xff9b68d3), C(0xffbb7ece), C(0xffcd93db), C(0xffc2aef0),
    C(0xffbecaf6), C(0xffb9d1fc), C(0xffc8d1f3),
  ],
  [
    // Navy to violet to peach.
    C(0xff154ec9), C(0xff1a4abd), C(0xff203fa9), C(0xff4242a7),
    C(0xff9351a7), C(0xffda79a2), C(0xffe79eba), C(0xffddbed5),
    C(0xffe1cbd5), C(0xffe7c7bb), C(0xfff0c3a4),
  ],
  [
    // Navy to rose to orange.
    C(0xff132880), C(0xff152b83), C(0xff1f2777), C(0xff472c75),
    C(0xffa64177), C(0xfff56162), C(0xfff9966f), C(0xfff6b494),
    C(0xfff6ad86), C(0xfff89362), C(0xfffb8954),
  ],
  [
    // Black to coral to vermilion.
    C(0xff0a174f), C(0xff0b1850), C(0xff24194e), C(0xff521f49),
    C(0xffa83048), C(0xffee433e), C(0xfffc683b), C(0xfffc7643),
    C(0xfff96941), C(0xfff4543c), C(0xfff24f3b),
  ],
  [
    // Black to red.
    C(0xff0d1232), C(0xff10122e), C(0xff25122b), C(0xff50182a),
    C(0xff841d2f), C(0xffb82736), C(0xffdd3335), C(0xffe43a35),
    C(0xffd83835), C(0xffc93235), C(0xffc52e37),
  ],
  [
    // Wine red.
    C(0xff0e0e1a), C(0xff0e0e19), C(0xff1a0e1b), C(0xff28111d),
    C(0xff41121f), C(0xff491422), C(0xff5a1723), C(0xff631725),
    C(0xff541725), C(0xff491521), C(0xff4b1522),
  ],
  [
    // The last tint.
    C(0xff0d0d0f), C(0xff0c0c0c), C(0xff0e0d12), C(0xff0c0d10),
    C(0xff0e0d10), C(0xff110d12), C(0xff150d13), C(0xff160d12),
    C(0xff130d11), C(0xff100d10), C(0xff0e0d0d),
  ],
  [
    // The bottom edge.
    C(0xff0b0b0b), C(0xff0c0c0c), C(0xff0c0c0c), C(0xff0d0d0d),
    C(0xff0d0d0d), C(0xff0c0c0c), C(0xff0c0c0c), C(0xff0c0c0c),
    C(0xff0c0c0c), C(0xff0c0c0c), C(0xff0c0c0c),
  ],
];

/// The row that runs along the pale crest.
const _crest = 6;

/// A smooth curve through [ys], which stand at [_xs].
double _curve(List<double> ys, double x) {
  double slope(int i) {
    final a = math.max(i - 1, 0);
    final b = math.min(i + 1, _xs.length - 1);
    return (ys[b] - ys[a]) / (_xs[b] - _xs[a]);
  }

  var i = 0;
  while (i < _xs.length - 2 && x > _xs[i + 1]) {
    i++;
  }
  final w = _xs[i + 1] - _xs[i];
  final t = (x - _xs[i]) / w;
  final t2 = t * t;
  final t3 = t2 * t;
  return (2 * t3 - 3 * t2 + 1) * ys[i] +
      (t3 - 2 * t2 + t) * w * slope(i) +
      (3 * t2 - 2 * t3) * ys[i + 1] +
      (t3 - t2) * w * slope(i + 1);
}

/// The height of [row] at [x].
///
/// Rows under the crest keep their order between it and the bottom edge;
/// [glow] above 1 moves them down and below 1 pulls them up to the crest.
double _height(int row, double x, double glow) {
  final y = _curve(_ys[row], x);
  if (row <= _crest) return y;
  final top = _curve(_ys[_crest], x);
  final bottom = _ys.last.first;
  final t = (y - top) / (bottom - top);
  return lerpD(top, bottom, math.pow(t, 1 / glow).toDouble());
}

/// A blue sky over a dark horizon, lit from below by a low red sun.
final GalleryEntry lowSunEntry = still(
  'Low Sun',
  'One mesh whose rows bend down to the right with the light, packed close '
      'together from the pale crest to the dark below.',
  (k) {
    final from = _xs.first;
    final to = _xs.last;
    return surface(
      cols: _xs.length,
      rows: _ys.length,
      us: [for (final x in _xs) (x - from) / (to - from)],
      at: (row, u) {
        final column = lerpD(from, to, u);
        final x = column + _lean[row] * bell(column - 0.42, 0.09);
        // Bend scales how far a row strays from its height mid-picture.
        final y = lerpD(_height(row, 0.5, k[1]), _height(row, x, k[1]), k[0]);
        // The sun carries the middle of the picture sideways with it.
        return Offset(x + k[2] * 4 * u * (1 - u), y);
      },
      color: (row, col, _) => _colors[row][col],
    );
  },
  knobs: const [
    Knob('Bend', 1, min: 0.6, max: 1.25),
    Knob('Glow', 1, min: 0.8, max: 1.5),
    Knob('Sun', 0, min: -0.15, max: 0.15),
  ],
  aspect: 1232 / 928,
);
