import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const sideslipGrain = OMeshGrain(
  amount: 0.011,
  scatter: 0,
  highlights: 0.6,
);

final GalleryEntry sideslipEntry = stillLayers(
  'Sideslip',
  'One mesh whose rows follow the light, under two meshes of '
      'see-through streaks and hairlines.',
  (k) {
    final flow = _Flow(k[0], k[1]);
    return [
      _draw(flow),
      _spin(flow, _cool, k[2] * 2),
      _spin(flow, _warm, k[2] * 2),
    ];
  },
  knobs: const [
    Knob('Bank', 0.5),
    Knob('Swell', 0.5),
    Knob('Threads', 0.5),
  ],
  aspect: 1232 / 928,
);

/// The black of the empty top and bottom.
const _night = C(0xff030201);

/// The height everything swells away from: the middle of the stream.
const _keel = 0.745;

/// Moves every row and thread together. [bank] tips the flow around a point
/// left of the middle, [swell] opens it up or presses it flat; both leave it
/// as written at 0.5.
class _Flow {
  const _Flow(this.bank, this.swell);

  final double bank;
  final double swell;

  Offset call(double x, double y) {
    final open = lerpD(0.72, 1.28, swell);
    final tip = (0.5 - bank) * 0.3 * (x - 0.42);
    return Offset(x, _keel + (y - _keel) * open + tip);
  }
}

/// The height at [x] of a smooth curve through the points ([xs], [ys]).
double _through(List<double> xs, List<double> ys, double x) {
  var i = 0;
  while (i < xs.length - 2 && x > xs[i + 1]) {
    i++;
  }
  double slope(int j) {
    final a = j == 0 ? 0 : j - 1;
    final b = j == xs.length - 1 ? j : j + 1;
    return (ys[b] - ys[a]) / (xs[b] - xs[a]);
  }

  final w = xs[i + 1] - xs[i];
  final t = (x - xs[i]) / w;
  final s = 1 - t;
  return ys[i] * s * s * (1 + 2 * t) +
      ys[i + 1] * t * t * (3 - 2 * t) +
      w * t * s * (slope(i) * s - slope(i + 1) * t);
}

/// The picture without its threads, over black.
OMeshRect _draw(_Flow flow) => surface(
      cols: _columns.length,
      rows: _flow.length,
      us: _columns,
      bg: _night,
      space: OMeshColorSpace.linear,
      at: (row, x) => flow(x, _through(_columns, _flow[row].$1, x)),
      color: (row, col, _) => _flow[row].$2[col],
    );

/// Where the points of a thread sit along it.
const _even = [0.0, 0.25, 0.5, 0.75, 1.0];

/// The [threads], one row each. [strength] scales how much they cover.
OMeshRect _spin(_Flow flow, List<_Thread> threads, double strength) => surface(
      cols: _even.length,
      rows: threads.length,
      us: _even,
      space: OMeshColorSpace.linear,
      at: (row, u) {
        final (xs, ys, _) = threads[row];
        return flow(_through(_even, xs, u), _through(_even, ys, u));
      },
      color: (row, col, _) {
        final light = threads[row].$3[col];
        return light.withValues(alpha: (light.a * strength).clamp(0.0, 1.0));
      },
    );

/// One thread: the x and the y of the points it passes through, and its color
/// at each of them.
typedef _Thread = (List<double> xs, List<double> ys, List<Color> light);

/// One row of the picture: its height and its color at each column.
typedef _Row = (List<double> ys, List<Color> colors);

/// The blue and white threads, and the line on the orange edge. Rows of zero
/// opacity are the clear edges between groups of threads.
const _cool = <_Thread>[
  // The clear edge over the streak of the veil.
  (
    [0.3, 0.43, 0.6, 0.8, 1.02],
    [0.455, 0.39, 0.315, 0.245, 0.175],
    [C(0x003c4a80), C(0x003c4a80), C(0x003c4a80), C(0x003c4a80), C(0x003c4a80)],
  ),
  // A faint slanted streak in the veil.
  (
    [0.34, 0.47, 0.63, 0.82, 1.02],
    [0.47, 0.42, 0.358, 0.295, 0.235],
    [C(0x00343c78), C(0x18343c78), C(0x28343c78), C(0x24303868), C(0x1c303868)],
  ),
  // The clear edge under the veil.
  (
    [0.38, 0.51, 0.66, 0.84, 1.02],
    [0.485, 0.445, 0.395, 0.34, 0.29],
    [C(0x003c4a80), C(0x003c4a80), C(0x003c4a80), C(0x003c4a80), C(0x003c4a80)],
  ),
  // The clear edge around the streaks of the dome.
  (
    [0.05, 0.09, 0.2, 0.33, 0.48],
    [0.715, 0.632, 0.54, 0.488, 0.466],
    [C(0x006c88f0), C(0x006c88f0), C(0x006c88f0), C(0x006c88f0), C(0x006c88f0)],
  ),
  // A light streak over the shoulder.
  (
    [0.09, 0.15, 0.24, 0.36, 0.52],
    [0.7, 0.63, 0.563, 0.517, 0.492],
    [C(0x006c88f0), C(0x206c88f0), C(0x446c88f0), C(0x28607ce4), C(0x00607ce4)],
  ),
  // A broad dark one under it.
  (
    [0.15, 0.205, 0.295, 0.4, 0.54],
    [0.718, 0.646, 0.584, 0.546, 0.522],
    [C(0x003c50b4), C(0x143c50b4), C(0x283c50b4), C(0x1c3c50b4), C(0x003c50b4)],
  ),
  // A thin light one.
  (
    [0.165, 0.22, 0.31, 0.43, 0.62],
    [0.732, 0.668, 0.606, 0.57, 0.54],
    [C(0x008ca6fa), C(0x288ca6fa), C(0x108ca6fa), C(0x107890f0), C(0x007088ec)],
  ),
  // A pale one around the heart.
  (
    [0.185, 0.24, 0.35, 0.48, 0.65],
    [0.722, 0.686, 0.645, 0.606, 0.562],
    [C(0x00a8c0ff), C(0x14a8c0ff), C(0x208ea6f6), C(0x286c88ec), C(0x005874dc)],
  ),
  // The clear edge under the dome and over the tail of the swirl.
  (
    [0.12, 0.2, 0.29, 0.39, 0.56],
    [0.7345, 0.732, 0.727, 0.712, 0.65],
    [C(0x00a0b0f4), C(0x00a0b0f4), C(0x00a0b0f4), C(0x00a0b0f4), C(0x00a0b0f4)],
  ),
  // A pale hair.
  (
    [0.06, 0.125, 0.195, 0.275, 0.37],
    [0.714, 0.741, 0.7565, 0.7635, 0.763],
    [C(0x00a8b8f8), C(0x18a8b8f8), C(0x2cb4c0f8), C(0x18d8c0ec), C(0x00d8c0ec)],
  ),
  // The dark one under it.
  (
    [0.04, 0.13, 0.205, 0.285, 0.38],
    [0.758, 0.771, 0.775, 0.776, 0.773],
    [C(0x006074c8), C(0x1c6074c8), C(0x287484d0), C(0x288c88c8), C(0x00a088c0)],
  ),
  // A pale one.
  (
    [0.1, 0.16, 0.24, 0.32, 0.42],
    [0.803, 0.793, 0.7845, 0.7835, 0.782],
    [C(0x00c4d2fc), C(0x14c4d2fc), C(0x30d0deff), C(0x38dce6ff), C(0x00dce6ff)],
  ),
  // A dim one that climbs out of the river.
  (
    [0.02, 0.12, 0.22, 0.33, 0.46],
    [0.868, 0.824, 0.8, 0.794, 0.785],
    [C(0x008c9ce0), C(0x188c9ce0), C(0x2094a4e4), C(0x188c9ce0), C(0x008c9ce0)],
  ),
  // A faint white streak in the river.
  (
    [0, 0.11, 0.24, 0.39, 0.575],
    [0.895, 0.85, 0.82, 0.802, 0.7785],
    [C(0x00e4eeff), C(0x28e4eeff), C(0x28e4eeff), C(0x0ce4eeff), C(0x00e4eeff)],
  ),
  // Its dim thread.
  (
    [0.02, 0.16, 0.32, 0.445, 0.6],
    [0.925, 0.882, 0.846, 0.8195, 0.785],
    [C(0x00c4d2fc), C(0x10b4c4fa), C(0x087c88d0), C(0x486c7cc8), C(0x005058a4)],
  ),
  // The clear edge over the orange edge.
  (
    [0.1, 0.22, 0.36, 0.48, 0.59],
    [0.97, 0.945, 0.89, 0.843, 0.812],
    [C(0x00f0603c), C(0x00f0603c), C(0x00f0603c), C(0x00f0603c), C(0x00f0603c)],
  ),
  // A hot line on its dark side.
  (
    [0.2, 0.29, 0.385, 0.475, 0.57],
    [0.976, 0.934, 0.886, 0.852, 0.826],
    [C(0x00f0603c), C(0x28f0603c), C(0x50f0603c), C(0x38b8503c), C(0x00803c30)],
  ),
  // The clear edge under the hot line.
  (
    [0.22, 0.31, 0.405, 0.5, 0.6],
    [0.985, 0.94, 0.8895, 0.86, 0.838],
    [C(0x00602c24), C(0x00602c24), C(0x00602c24), C(0x00602c24), C(0x00602c24)],
  ),
];

/// The warm threads: the hot stream, the ribbon and the straight line at the
/// right.
const _warm = <_Thread>[
  // The clear edge over the hot stream.
  (
    [0.22, 0.37, 0.5, 0.6, 0.7],
    [0.747, 0.744, 0.729, 0.708, 0.679],
    [C(0x00f07870), C(0x00f07870), C(0x00f07870), C(0x00f07870), C(0x00f07870)],
  ),
  // A coral line.
  (
    [0.22, 0.37, 0.5, 0.61, 0.71],
    [0.754, 0.7505, 0.738, 0.7145, 0.692],
    [C(0x00ff9a94), C(0x40ff8c86), C(0x78ff7468), C(0x64ff7462), C(0x00d86050)],
  ),
  // A thin yellow one.
  (
    [0.24, 0.38, 0.5, 0.6, 0.69],
    [0.757, 0.756, 0.745, 0.7245, 0.7025],
    [C(0x00ffd0a8), C(0x40ffd0d0), C(0x88ffe0ac), C(0x50ffd4a8), C(0x00ffb090)],
  ),
  // The coral gap under it.
  (
    [0.2, 0.36, 0.5, 0.61, 0.71],
    [0.762, 0.763, 0.7515, 0.7335, 0.712],
    [C(0x00a088b8), C(0x50b48cbc), C(0x58ff8468), C(0x38ff9470), C(0x00f08a78)],
  ),
  // A pale yellow hair.
  (
    [0.3, 0.44, 0.54, 0.63, 0.73],
    [0.766, 0.7612, 0.7492, 0.733, 0.71],
    [C(0x00ffd8c0), C(0x38ffd8c0), C(0x78ffe8b8), C(0x40ffe0c0), C(0x00ffb8a8)],
  ),
  // A red hair under it.
  (
    [0.31, 0.44, 0.54, 0.63, 0.73],
    [0.769, 0.7642, 0.7522, 0.736, 0.713],
    [C(0x00e07078), C(0x50e06c74), C(0x3cff9874), C(0x28ff9c88), C(0x00f09090)],
  ),
  // The hot core.
  (
    [0.32, 0.43, 0.54, 0.63, 0.74],
    [0.775, 0.7705, 0.7585, 0.7445, 0.721],
    [C(0x00ffb0a4), C(0x34ffb898), C(0xa0ffe6b4), C(0x78ffe4cc), C(0x00f8b4b8)],
  ),
  // The pink-white rim.
  (
    [0.3, 0.42, 0.52, 0.61, 0.71],
    [0.7805, 0.78, 0.7725, 0.76, 0.739],
    [C(0x00e4e4ff), C(0x44f0d8f4), C(0x74fff0ff), C(0x50ffe4fa), C(0x00e8c8f4)],
  ),
  // A magenta hair under it.
  (
    [0.4, 0.47, 0.54, 0.61, 0.7],
    [0.787, 0.7835, 0.777, 0.7655, 0.7535],
    [C(0x00f0a0c8), C(0x40e8a0d0), C(0x54ee7ca0), C(0x50f088a8), C(0x00f09090)],
  ),
  // The clear edge under the hot stream.
  (
    [0.4, 0.47, 0.55, 0.62, 0.7],
    [0.792, 0.787, 0.7805, 0.7685, 0.7575],
    [C(0x00c890d8), C(0x00c890d8), C(0x00c890d8), C(0x00c890d8), C(0x00c890d8)],
  ),
  // The clear edge over the threads that cross the stream.
  (
    [0.43, 0.52, 0.61, 0.71, 0.82],
    [0.7565, 0.744, 0.7265, 0.692, 0.656],
    [C(0x00ffd8b0), C(0x00ffd8b0), C(0x00ffd8b0), C(0x00ffd8b0), C(0x00ffd8b0)],
  ),
  // A yellow one that leaves it as a lilac hair.
  (
    [0.43, 0.52, 0.61, 0.71, 0.82],
    [0.7595, 0.7475, 0.7305, 0.696, 0.657],
    [C(0x00ffe4b0), C(0x70ffe4b0), C(0x80ffdcb8), C(0x60e0a0b0), C(0x00907098)],
  ),
  // The clear edge between the two.
  (
    [0.42, 0.52, 0.61, 0.7, 0.79],
    [0.768, 0.7535, 0.7365, 0.708, 0.679],
    [C(0x00ffe0c8), C(0x00ffe0c8), C(0x00ffe0c8), C(0x00ffe0c8), C(0x00ffe0c8)],
  ),
  // A cream one.
  (
    [0.41, 0.51, 0.6, 0.69, 0.79],
    [0.7755, 0.7625, 0.743, 0.7185, 0.69],
    [C(0x00ffe8c4), C(0x74fff0cc), C(0x80fff0d4), C(0x48ffc0a8), C(0x00e87868)],
  ),
  // The clear edge under it.
  (
    [0.42, 0.52, 0.61, 0.7, 0.79],
    [0.779, 0.766, 0.7465, 0.723, 0.695],
    [C(0x00ffb8a8), C(0x00ffb8a8), C(0x00ffb8a8), C(0x00ffb8a8), C(0x00ffb8a8)],
  ),
  // The clear edge over the ribbon at the right.
  (
    [0.7, 0.77, 0.85, 0.93, 1.02],
    [0.687, 0.658, 0.626, 0.597, 0.562],
    [C(0x007068a0), C(0x007068a0), C(0x007068a0), C(0x007068a0), C(0x007068a0)],
  ),
  // Its lilac line.
  (
    [0.7, 0.77, 0.85, 0.93, 1.02],
    [0.694, 0.668, 0.639, 0.611, 0.578],
    [C(0x00907090), C(0x40907090), C(0x60806898), C(0x607870ac), C(0x50706cac)],
  ),
  // A dark red streak under it.
  (
    [0.67, 0.755, 0.84, 0.93, 1.02],
    [0.711, 0.683, 0.657, 0.631, 0.602],
    [C(0x00985048), C(0x60a04c44), C(0x608c4448), C(0x60744c60), C(0x3c664c7c)],
  ),
  // Its coral line.
  (
    [0.63, 0.72, 0.82, 0.92, 1.02],
    [0.7285, 0.704, 0.676, 0.6445, 0.613],
    [C(0x00ff9078), C(0x88ff8068), C(0x70e0685c), C(0x58b46470), C(0x3c946490)],
  ),
  // The clear edge under the ribbon.
  (
    [0.63, 0.725, 0.83, 0.93, 1.02],
    [0.737, 0.719, 0.691, 0.6605, 0.634],
    [C(0x00a880c0), C(0x00a880c0), C(0x00a880c0), C(0x00a880c0), C(0x00a880c0)],
  ),
  // The clear edge over the straight line at the right.
  (
    [0.62, 0.72, 0.82, 0.92, 1.02],
    [0.756, 0.751, 0.7486, 0.7415, 0.735],
    [C(0x00ffb098), C(0x00ffb098), C(0x00ffb098), C(0x00ffb098), C(0x00ffb098)],
  ),
  // The line itself.
  (
    [0.62, 0.72, 0.82, 0.92, 1.02],
    [0.759, 0.7538, 0.7522, 0.7455, 0.7395],
    [C(0x00ff9470), C(0x90ffa07c), C(0xa8ffcaa8), C(0x80ffeadc), C(0x80ffffff)],
  ),
  // The clear edge under the line.
  (
    [0.62, 0.72, 0.82, 0.92, 1.02],
    [0.762, 0.7568, 0.7562, 0.7505, 0.744],
    [C(0x00ff8c64), C(0x00ff8c64), C(0x00ff8c64), C(0x00ff8c64), C(0x00ff8c64)],
  ),
];

/// Where the columns cross every row, left to right.
const List<double> _columns = [
  -0.01,
  0.09,
  0.18,
  0.28,
  0.38,
  0.48,
  0.56,
  0.64,
  0.73,
  0.85,
  1.01,
];

/// The rows of the picture, top to bottom.
const _flow = <_Row>[
  // Black, like the empty top.
  (
    [0.42, 0.36, 0.32, 0.28, 0.24, 0.21, 0.18, 0.15, 0.12, 0.09, 0.06],
    [
      _night,
      _night,
      _night,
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
  // The foot of the swirl.
  (
    [0.59, 0.535, 0.49, 0.445, 0.41, 0.385, 0.365, 0.345, 0.325, 0.295, 0.265],
    [
      C(0xff0f1622),
      C(0xff101522),
      C(0xff0f1624),
      C(0xff0e1523),
      C(0xff0e1623),
      C(0xff0f1726),
      C(0xff0d1521),
      C(0xff0c131f),
      C(0xff0b111d),
      C(0xff0a101b),
      C(0xff0a101b),
    ],
  ),
  // Its rising edge.
  (
    [0.63, 0.585, 0.537, 0.492, 0.457, 0.435, 0.42, 0.41, 0.397, 0.38, 0.36],
    [
      C(0xff1f2845),
      C(0xff202948),
      C(0xff222a4a),
      C(0xff202b4d),
      C(0xff1f2745),
      C(0xff1f2745),
      C(0xff1c223f),
      C(0xff1c2444),
      C(0xff1a233f),
      C(0xff161e34),
      C(0xff10182a),
    ],
  ),
  // Its blue shoulder, and the veil to the right.
  (
    [0.668, 0.62, 0.568, 0.522, 0.493, 0.48, 0.48, 0.483, 0.48, 0.467, 0.45],
    [
      C(0xff30396a),
      C(0xff32427a),
      C(0xff344484),
      C(0xff394a92),
      C(0xff354380),
      C(0xff303b71),
      C(0xff323c70),
      C(0xff2d3765),
      C(0xff28315e),
      C(0xff222c50),
      C(0xff192440),
    ],
  ),
  // Under the shoulder.
  (
    [0.695, 0.655, 0.603, 0.56, 0.537, 0.53, 0.53, 0.53, 0.53, 0.53, 0.53],
    [
      C(0xff364983),
      C(0xff4b5fb6),
      C(0xff5670ce),
      C(0xff5973d1),
      C(0xff5168c5),
      C(0xff4255a4),
      C(0xff3d4c94),
      C(0xff3b4c91),
      C(0xff33437e),
      C(0xff28305d),
      C(0xff242e51),
    ],
  ),
  // The bright edge of the dome, and the tongue over the lens.
  (
    [0.71, 0.69, 0.64, 0.605, 0.59, 0.583, 0.572, 0.562, 0.56, 0.565, 0.55],
    [
      C(0xff3e4c89),
      C(0xff6178d5),
      C(0xff829aea),
      C(0xff7d97e6),
      C(0xff6c82dc),
      C(0xff667dda),
      C(0xff5469c6),
      C(0xff4255a1),
      C(0xff313b71),
      C(0xff222b4c),
      C(0xff2b345d),
    ],
  ),
  // The pale heart of the dome, and the dark lens.
  (
    [0.722, 0.712, 0.675, 0.65, 0.64, 0.628, 0.616, 0.612, 0.607, 0.592, 0.572],
    [
      C(0xff415093),
      C(0xff6981db),
      C(0xff98adef),
      C(0xffa0aff0),
      C(0xff9badec),
      C(0xff7b90e3),
      C(0xff5469c4),
      C(0xff2f3a6b),
      C(0xff1f253f),
      C(0xff262d4a),
      C(0xff3b4372),
    ],
  ),
  // The lower side of both.
  (
    [0.733, 0.727, 0.7, 0.69, 0.69, 0.675, 0.66, 0.648, 0.636, 0.61, 0.586],
    [
      C(0xff404f92),
      C(0xff697fd6),
      C(0xff9fb2f1),
      C(0xffaeb7ee),
      C(0xffa9b2eb),
      C(0xff7d80c8),
      C(0xff495394),
      C(0xff2a2e4b),
      C(0xff26263f),
      C(0xff2c3051),
      C(0xff525796),
    ],
  ),
  // The lilac fringe of the stream.
  (
    [0.745, 0.74, 0.722, 0.72, 0.72, 0.706, 0.692, 0.68, 0.662, 0.63, 0.6],
    [
      C(0xff3f4d8e),
      C(0xff667bd1),
      C(0xffa0aef1),
      C(0xffa7ade4),
      C(0xffb6aee2),
      C(0xff9784b8),
      C(0xff625582),
      C(0xff463e5e),
      C(0xff403853),
      C(0xff444268),
      C(0xff6566a7),
    ],
  ),
  // Its coral side.
  (
    [
      0.757,
      0.752,
      0.741,
      0.744,
      0.744,
      0.731,
      0.719,
      0.706,
      0.695,
      0.657,
      0.617,
    ],
    [
      C(0xff3f4f8d),
      C(0xff6479cd),
      C(0xff9baaea),
      C(0xffb3ace0),
      C(0xffd1b4e1),
      C(0xffd592ae),
      C(0xffbb7083),
      C(0xffaa6574),
      C(0xffbb6671),
      C(0xff84566f),
      C(0xff76669c),
    ],
  ),
  // Its cream core.
  (
    [
      0.77,
      0.763,
      0.757,
      0.759,
      0.758,
      0.747,
      0.738,
      0.725,
      0.714,
      0.682,
      0.645,
    ],
    [
      C(0xff3f4f8d),
      C(0xff6478ce),
      C(0xff9daced),
      C(0xffbdb3e5),
      C(0xffe5bce0),
      C(0xfffcaaa2),
      C(0xfffdb9a4),
      C(0xfffbb3ad),
      C(0xffd992ae),
      C(0xff8877b0),
      C(0xff8b8bcf),
    ],
  ),
  // Its pink underside.
  (
    [0.785, 0.776, 0.771, 0.772, 0.771, 0.764, 0.757, 0.739, 0.728, 0.71, 0.69],
    [
      C(0xff3f4e89),
      C(0xff6a7dd2),
      C(0xff9eadee),
      C(0xffbbc1f2),
      C(0xffd1b9e5),
      C(0xfffcb8ae),
      C(0xfffdd5d4),
      C(0xfffdc6c6),
      C(0xffd7abdc),
      C(0xffa293ce),
      C(0xffbfc0ec),
    ],
  ),
  // The top of the pale river, and the lilac wedge.
  (
    [0.812, 0.802, 0.788, 0.782, 0.78, 0.775, 0.768, 0.75, 0.741, 0.729, 0.718],
    [
      C(0xff465597),
      C(0xff7487d8),
      C(0xffa2b1f0),
      C(0xffbcc9f7),
      C(0xffcac5f3),
      C(0xffeebfde),
      C(0xfffcc2d3),
      C(0xfff4ceec),
      C(0xffbf94c5),
      C(0xffd292b2),
      C(0xffe6d5ef),
    ],
  ),
  // The middle of the river, and the bright line.
  (
    [
      0.85,
      0.833,
      0.813,
      0.803,
      0.797,
      0.789,
      0.779,
      0.763,
      0.752,
      0.744,
      0.738,
    ],
    [
      C(0xff6479c5),
      C(0xff94a7eb),
      C(0xffb7c7f5),
      C(0xffc0cdf8),
      C(0xffbfc9f5),
      C(0xffbbb7ef),
      C(0xffc9a1da),
      C(0xffb890cc),
      C(0xffd98c98),
      C(0xfff59c92),
      C(0xfffbeef7),
    ],
  ),
  // Low in the river, and under the line.
  (
    [
      0.893,
      0.868,
      0.843,
      0.83,
      0.82,
      0.805,
      0.791,
      0.774,
      0.7595,
      0.753,
      0.747,
    ],
    [
      C(0xffabbaee),
      C(0xffc4d4f9),
      C(0xffcfdefd),
      C(0xffd1e0fe),
      C(0xffc2cef9),
      C(0xff9da0e1),
      C(0xff7776be),
      C(0xff7069ae),
      C(0xffc47880),
      C(0xfffca994),
      C(0xfffdccc4),
    ],
  ),
  // The top of the orange edge.
  (
    [
      0.955,
      0.933,
      0.915,
      0.889,
      0.852,
      0.823,
      0.803,
      0.784,
      0.768,
      0.762,
      0.757,
    ],
    [
      C(0xffbfc9f4),
      C(0xffd6dcfd),
      C(0xffe4e4fe),
      C(0xffe7e6fc),
      C(0xffd5d8f8),
      C(0xff8388ca),
      C(0xff4b5187),
      C(0xff4c4e81),
      C(0xff79526a),
      C(0xfff0785f),
      C(0xfffaab94),
    ],
  ),
  // Its core.
  (
    [
      1.005,
      0.99,
      0.966,
      0.929,
      0.885,
      0.845,
      0.815,
      0.795,
      0.776,
      0.771,
      0.772,
    ],
    [
      C(0xfffeaa8b),
      C(0xfffea888),
      C(0xfffba885),
      C(0xffffa07e),
      C(0xfffb947e),
      C(0xff8c5468),
      C(0xff46394e),
      C(0xff373149),
      C(0xff4c3a52),
      C(0xffb7584f),
      C(0xffe27260),
    ],
  ),
  // Its hot side.
  (
    [
      1.026,
      1.0085,
      0.981,
      0.941,
      0.893,
      0.852,
      0.823,
      0.804,
      0.785,
      0.78,
      0.786,
    ],
    [
      C(0xffee6c52),
      C(0xffe86850),
      C(0xffe06148),
      C(0xffde5f48),
      C(0xffdc644e),
      C(0xff714145),
      C(0xff382931),
      C(0xff28222c),
      C(0xff372a37),
      C(0xff83423f),
      C(0xff85413d),
    ],
  ),
  // Dark below it.
  (
    [1.05, 1.031, 1, 0.957, 0.908, 0.865, 0.84, 0.82, 0.8, 0.796, 0.803],
    [
      C(0xff4c2a2a),
      C(0xff4a2828),
      C(0xff4a2827),
      C(0xff4c2927),
      C(0xff3a2224),
      C(0xff221a20),
      C(0xff1d181e),
      C(0xff17161c),
      C(0xff211b22),
      C(0xff442625),
      C(0xff392324),
    ],
  ),
  // The ground.
  (
    [1.09, 1.07, 1.04, 1, 0.955, 0.905, 0.875, 0.857, 0.838, 0.832, 0.838],
    [
      C(0xff171113),
      C(0xff161113),
      C(0xff151012),
      C(0xff151012),
      C(0xff131112),
      C(0xff121015),
      C(0xff0f0e13),
      C(0xff0d0d10),
      C(0xff0e0c11),
      C(0xff130f10),
      C(0xff120e0f),
    ],
  ),
  // Black, like the empty bottom.
  (
    [1.2, 1.18, 1.15, 1.11, 1.07, 1.03, 1, 0.98, 0.96, 0.95, 0.95],
    [
      _night,
      _night,
      _night,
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
];
