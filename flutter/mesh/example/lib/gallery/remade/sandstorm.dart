import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Strong scatter over film grain.
///
/// Each point takes its color from somewhere up to 26 pixels away in its own
/// patch, so between a bright row and a dark one the points of both mix.
const sandstormGrain = OMeshGrain(
  amount: 1,
  scatter: 26,
  shadows: 1,
  midtones: 1,
  highlights: 1,
);

/// Where the columns stand.
const _columns = [-0.05, 0.16, 0.35, 0.53, 0.66, 0.84, 1.05];

/// The rows, top to bottom: the height and the color of each at every
/// column. The colors are 0xrrggbb.
///
/// The rows are about evenly spaced, which keeps the points of the scatter
/// square.
const _rows = <(List<double>, List<int>)>[
  // Above the cloud.
  (
    [-0.28, -0.26, -0.24, -0.22, -0.18, -0.10, -0.01],
    [0x080808, 0x201e1c, 0x5a5650, 0x706d66, 0x78756e, 0x3a3836, 0x080808],
  ),
  (
    [-0.17, -0.15, -0.12, -0.09, -0.05, 0.035, 0.115],
    [0x080808, 0x201e1c, 0x5a5650, 0x706d66, 0x84817a, 0x726f69, 0x42403d],
  ),
  // The cloud along its brightest line.
  (
    [-0.06, -0.04, 0.0, 0.035, 0.08, 0.165, 0.235],
    [0x080808, 0x292725, 0x605b54, 0x78746c, 0x908c83, 0xccc7b9, 0xe4e0d3],
  ),
  // Its colored lower edge, down to the dark.
  (
    [0.04, 0.06, 0.10, 0.145, 0.19, 0.255, 0.325],
    [0x060606, 0x0a0a0a, 0x302d2a, 0x424447, 0x48484c, 0x74503f, 0xba4822],
  ),
  (
    [0.135, 0.155, 0.20, 0.24, 0.275, 0.325, 0.40],
    [0x060606, 0x060606, 0x070707, 0x060606, 0x060506, 0x0c0605, 0x120504],
  ),
  // Dim dust over the short band.
  (
    [0.23, 0.245, 0.29, 0.35, 0.40, 0.45, 0.50],
    [0x0e0e0e, 0x101010, 0x1a1a19, 0x1a1a1a, 0x0a0a0a, 0x050505, 0x040404],
  ),
  // The short band, which turns down on the right.
  (
    [0.315, 0.335, 0.38, 0.44, 0.535, 0.61, 0.62],
    [0x2c2a27, 0x3a3733, 0x787570, 0xf8f8f6, 0x565656, 0x090909, 0x050505],
  ),
  // The dark under it, with the end of its tail.
  (
    [0.41, 0.43, 0.475, 0.525, 0.64, 0.71, 0.73],
    [0x040404, 0x040404, 0x0c0c0c, 0x181818, 0x222222, 0x080808, 0x030303],
  ),
  (
    [0.49, 0.52, 0.575, 0.65, 0.73, 0.79, 0.82],
    [0x020202, 0x020202, 0x030303, 0x040404, 0x181818, 0x080808, 0x020202],
  ),
  // The colored upper edge of the low band.
  (
    [0.575, 0.62, 0.675, 0.755, 0.815, 0.875, 0.92],
    [0x161311, 0x1a1715, 0x20262b, 0x3a474e, 0x303336, 0x22201e, 0x080707],
  ),
  // The low band along its brightest line.
  (
    [0.645, 0.708, 0.785, 0.855, 0.925, 0.99, 1.05],
    [0x8c8074, 0xb2aa9b, 0xdcd5c4, 0xb8b1a3, 0x7c756c, 0x544d46, 0x322d2a],
  ),
  // Its rust lower edge.
  (
    [0.728, 0.805, 0.885, 0.965, 1.03, 1.10, 1.16],
    [0x0f0b09, 0x1c130e, 0x44271a, 0x7c6050, 0x7c7266, 0x544a42, 0x302a26],
  ),
  // The dark at the bottom.
  (
    [0.85, 0.97, 1.13, 1.16, 1.19, 1.22, 1.27],
    [0x020202, 0x020202, 0x140c0d, 0x5a463c, 0x6a5e52, 0x544a42, 0x302a26],
  ),
];

/// Where the columns stand on the rows that lean with the tail of the short
/// band, by the index of the row.
const _leaning = {
  6: [-0.05, 0.16, 0.35, 0.535, 0.645, 0.82, 1.05],
  7: [-0.05, 0.16, 0.35, 0.525, 0.67, 0.83, 1.05],
  8: [-0.05, 0.16, 0.35, 0.545, 0.69, 0.85, 1.05],
};

/// The rows that carry the blue, the orange and the rust, by index.
const _colored = {3, 4, 9, 11, 12};

/// The rows, by index, and the first column of the loose dust: the tail of
/// the short band and the points to its right.
const _loose = {5, 6, 7, 8};
const _looseFrom = 4;

/// How far the picture sinks at [x].
double _dip(double x, double sag) =>
    sag * math.sin(math.pi * x.clamp(0.0, 1.0));

/// A smooth curve through [stops], which stand at 0, 1, 2 and so on, read at
/// [t].
double _through(List<double> stops, double t) {
  final last = stops.length - 1;
  final i = t.floor().clamp(0, last - 1);
  double slope(int j) {
    final a = math.max(j - 1, 0);
    final b = math.min(j + 1, last);
    return (stops[b] - stops[a]) / (b - a);
  }

  final f = t - i;
  final f2 = f * f;
  final f3 = f2 * f;
  return (2 * f3 - 3 * f2 + 1) * stops[i] +
      (f3 - 2 * f2 + f) * slope(i) +
      (3 * f2 - 2 * f3) * stops[i + 1] +
      (f3 - f2) * slope(i + 1);
}

/// A warm grey as bright as [color].
Color _dusty(Color color) {
  final light = 0.3 * color.r + 0.59 * color.g + 0.11 * color.b;
  return Color.from(
    alpha: 1,
    red: light * 1.06,
    green: light,
    blue: light * 0.91,
  );
}

/// All the light in one sheet.
///
/// [tint] runs from grey edges to colored ones, and [dust] is how bright the
/// loose dust is.
OMeshRect _sheet(double sag, double tint, double dust) => surface(
      cols: _columns.length,
      rows: _rows.length,
      bg: const C(0xff020202),
      space: OMeshColorSpace.linear,
      at: (row, u) {
        final t = u * (_columns.length - 1);
        final x = _through(_leaning[row] ?? _columns, t);
        return Offset(x, _through(_rows[row].$1, t) + _dip(x, sag));
      },
      color: (row, col, _) {
        final color = C(0xff000000 | _rows[row].$2[col]);
        if (_colored.contains(row)) return mix(_dusty(color), color, tint);
        if (!_loose.contains(row) || col < _looseFrom) return color;
        return Color.lerp(black, color, dust)!;
      },
    );

final GalleryEntry sandstormEntry = stillLayers(
  'Sandstorm',
  'One sheet of soft light whose rows follow the bands, broken into dust by '
      'strong scatter and grain.',
  knobs: const [
    Knob('Sag', 0.5),
    Knob('Colored edges', 0.8),
    Knob('Loose dust', 0.4),
  ],
  (k) => [_sheet(lerpD(-0.1, 0.1, k[0]), k[1], lerpD(0.3, 2.05, k[2]))],
);
