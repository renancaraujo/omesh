import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const twinArcsGrain = OMeshGrain(
  amount: 0.016,
  scatter: 1,
  shadows: 1,
  midtones: 0.9,
  highlights: 0.3,
);

final GalleryEntry twinArcsEntry = stillLayers(
  'Twin Arcs',
  'One mesh for each arc on black, its rows running along the light and '
      'bunched tightly around the bright core.',
  (k) {
    // How far the dip on the left goes down and the rise on the right goes
    // up, for both arcs alike.
    final bend = lerpD(-0.0275, 0.055, k[0]);
    // How far the rows stand off the crest of their arc.
    final glow = lerpD(0.5, 1.5, k[2]);
    // How far the lower arc sits from the upper one. A wider glow makes room
    // for itself.
    final apart = lerpD(-0.045, 0.045, k[1]) + (glow - 1) * 0.12;

    Offset bent(Offset p) => p.translate(
          0,
          bend * (bell(p.dx - 0.33, 0.22) - bell(p.dx - 0.82, 0.24)),
        );

    return [
      grid(2, 2, at: (c, r) => (c * 1.0, r * 1.0), color: (_, __) => black),
      _arc(_upper, clear: _upper.length - 1, glow: glow, move: bent),
      _arc(
        _lower,
        clear: 0,
        glow: glow,
        move: (p) => bent(p).translate(0, apart),
      ),
    ];
  },
  knobs: const [Knob('Bend', 1 / 3), Knob('Distance', 0.5), Knob('Glow', 0.5)],
  aspect: 816 / 1456,
);

/// The row of each arc that the glow spreads from.
const _crest = 5;

/// A mesh through the points of [rows].
///
/// [glow] scales the distance of every point from the [_crest] row and
/// [move] then places it. Rows and columns are both curves: the handles of a
/// vertex lie along the line between its two neighbors, a third of the way
/// to each. The row at [clear] is see-through.
OMeshRect _arc(
  List<List<(double, double, int)>> rows, {
  required int clear,
  required double glow,
  required Offset Function(Offset p) move,
}) {
  Offset place(int r, int c) {
    final (x, y, _) = rows[r][c];
    final (cx, cy, _) = rows[_crest][c];
    return move(Offset(lerpD(cx, x, glow), lerpD(cy, y, glow)));
  }

  final h = rows.length;
  final w = rows.first.length;
  final points = [
    for (var r = 0; r < h; r++) [for (var c = 0; c < w; c++) place(r, c)],
  ];

  Offset? point(int r, int c) =>
      r < 0 || r >= h || c < 0 || c >= w ? null : points[r][c];

  // The handle of [p] toward [to], with [from] the neighbor behind it.
  OVertex? handle(Offset p, Offset? from, Offset? to) {
    if (to == null) return null;
    final along = to - (from ?? p);
    final end = p + along / along.distance * ((to - p).distance / 3);
    return OVertex(end.dx, end.dy);
  }

  BezierOVertex vertex(int r, int c) {
    final p = points[r][c];
    final (north, south) = (point(r - 1, c), point(r + 1, c));
    final (west, east) = (point(r, c - 1), point(r, c + 1));
    return BezierOVertex(
      p.dx,
      p.dy,
      north: handle(p, south, north),
      east: handle(p, west, east),
      south: handle(p, north, south),
      west: handle(p, east, west),
    );
  }

  return OMeshRect(
    width: w,
    height: h,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < h; r++)
        for (var c = 0; c < w; c++) vertex(r, c),
    ],
    colors: [
      for (var r = 0; r < h; r++)
        for (final (_, _, color) in rows[r]) fade(C(color), r == clear ? 0 : 1),
    ],
  );
}

/// The upper arc, row by row from the dark above it to the dark below it.
/// Each point is x, y and color.
const List<List<(double, double, int)>> _upper = [
  [
    (-0.01, 0.24, 0xff000000),
    (0.2, 0.3, 0xff000000),
    (0.3, 0.32, 0xff000000),
    (0.37, 0.33, 0xff000000),
    (0.44, 0.33, 0xff000000),
    (0.5, 0.325, 0xff000000),
    (0.56, 0.315, 0xff000000),
    (0.62, 0.297, 0xff000000),
    (0.685, 0.267, 0xff000000),
    (0.755, 0.23, 0xff000000),
    (0.83, 0.193, 0xff000000),
    (0.91, 0.155, 0xff000000),
    (1.01, 0.093, 0xff000000),
  ],
  [
    (-0.01, 0.335, 0xff06042c),
    (0.2, 0.388, 0xff080433),
    (0.3, 0.403, 0xff040538),
    (0.37, 0.403, 0xff08063b),
    (0.44, 0.395, 0xff060530),
    (0.5, 0.386, 0xff08042d),
    (0.56, 0.373, 0xff07022a),
    (0.62, 0.357, 0xff070428),
    (0.685, 0.337, 0xff040227),
    (0.755, 0.314, 0xff050329),
    (0.83, 0.289, 0xff05032c),
    (0.91, 0.261, 0xff060326),
    (1.01, 0.221, 0xff000316),
  ],
  [
    (-0.01, 0.392, 0xff1e0773),
    (0.2, 0.436, 0xff15087c),
    (0.3, 0.45, 0xff1f0993),
    (0.37, 0.449, 0xff260895),
    (0.44, 0.441, 0xff280686),
    (0.5, 0.431, 0xff300585),
    (0.56, 0.416, 0xff2f0478),
    (0.62, 0.399, 0xff31067e),
    (0.685, 0.381, 0xff370688),
    (0.755, 0.361, 0xff300583),
    (0.83, 0.343, 0xff300779),
    (0.91, 0.323, 0xff29066d),
    (1.01, 0.29, 0xff1c043e),
  ],
  [
    (-0.01, 0.402, 0xff31077f),
    (0.2, 0.457, 0xff340ab8),
    (0.3, 0.473, 0xff4713df),
    (0.37, 0.474, 0xff5814f0),
    (0.44, 0.468, 0xff750be2),
    (0.5, 0.457, 0xff920be4),
    (0.56, 0.44, 0xff9a08e7),
    (0.62, 0.4215, 0xffa10aed),
    (0.685, 0.401, 0xff9008e3),
    (0.755, 0.38, 0xff7406d0),
    (0.83, 0.361, 0xff6209b9),
    (0.91, 0.343, 0xff3a088c),
    (1.01, 0.32, 0xff260451),
  ],
  [
    (-0.01, 0.408, 0xff3c067f),
    (0.2, 0.463, 0xff4c0ec9),
    (0.3, 0.479, 0xff6517f6),
    (0.37, 0.483, 0xff8d31fe),
    (0.44, 0.479, 0xffbf4dfd),
    (0.5, 0.469, 0xffec64fc),
    (0.56, 0.4543, 0xfffe78fc),
    (0.62, 0.4372, 0xfffd84fe),
    (0.685, 0.417, 0xfffc5efe),
    (0.755, 0.3945, 0xffc71cfe),
    (0.83, 0.376, 0xff7e0de8),
    (0.91, 0.358, 0xff3d0a98),
    (1.01, 0.34, 0xff300655),
  ],
  [
    (-0.01, 0.413, 0xff3b077a),
    (0.2, 0.47, 0xff6c10c8),
    (0.3, 0.4843, 0xff8423fd),
    (0.37, 0.4868, 0xff9f45fe),
    (0.44, 0.4822, 0xffcc7bfe),
    (0.5, 0.473, 0xfff0b1fa),
    (0.56, 0.46, 0xfff9e4fc),
    (0.62, 0.4455, 0xfffef9ff),
    (0.685, 0.4283, 0xfffcd7fe),
    (0.755, 0.406, 0xffe13dfd),
    (0.83, 0.387, 0xff6f12f4),
    (0.91, 0.369, 0xff3c0d90),
    (1.01, 0.35, 0xff33074e),
  ],
  [
    (-0.01, 0.418, 0xff370876),
    (0.2, 0.476, 0xff610ab5),
    (0.3, 0.49, 0xff791af0),
    (0.37, 0.491, 0xff9a40fe),
    (0.44, 0.4857, 0xffc75ffc),
    (0.5, 0.4757, 0xffed75fd),
    (0.56, 0.4626, 0xfff1aaf6),
    (0.62, 0.4482, 0xfff9b5fe),
    (0.685, 0.432, 0xffeba1fd),
    (0.755, 0.4125, 0xffc846fe),
    (0.83, 0.393, 0xff6316e2),
    (0.91, 0.376, 0xff470a80),
    (1.01, 0.356, 0xff390446),
  ],
  [
    (-0.01, 0.428, 0xff2c055b),
    (0.2, 0.487, 0xff4d0a94),
    (0.3, 0.507, 0xff791fcf),
    (0.37, 0.511, 0xffb55ef7),
    (0.443, 0.4935, 0xffb964f9),
    (0.503, 0.4805, 0xffcf49de),
    (0.56, 0.467, 0xffc93e7a),
    (0.62, 0.4525, 0xffc046bd),
    (0.685, 0.4368, 0xffb83fdb),
    (0.755, 0.419, 0xff9f27f5),
    (0.83, 0.401, 0xff6911a8),
    (0.91, 0.385, 0xff540956),
    (1.01, 0.363, 0xff3d0436),
  ],
  [
    (-0.01, 0.45, 0xff28032b),
    (0.2, 0.505, 0xff4b0b60),
    (0.3, 0.525, 0xffa1367f),
    (0.387, 0.5227, 0xffd789bb),
    (0.456, 0.5055, 0xffb25c52),
    (0.51, 0.487, 0xff8a273f),
    (0.56, 0.472, 0xff782023),
    (0.62, 0.4575, 0xff541819),
    (0.685, 0.4425, 0xff651926),
    (0.755, 0.4265, 0xff6a122e),
    (0.83, 0.409, 0xff64102d),
    (0.91, 0.393, 0xff4e0a25),
    (1.01, 0.371, 0xff3c051c),
  ],
  [
    (-0.01, 0.475, 0xff25040f),
    (0.2, 0.53, 0xff470e1e),
    (0.292, 0.5419, 0xff913d2a),
    (0.379, 0.5371, 0xffd1963e),
    (0.462, 0.5199, 0xff762a1d),
    (0.513, 0.5082, 0xff300f06),
    (0.57, 0.486, 0xff1a0706),
    (0.62, 0.472, 0xff140403),
    (0.685, 0.456, 0xff110402),
    (0.755, 0.4385, 0xff220904),
    (0.83, 0.422, 0xff290c06),
    (0.91, 0.406, 0xff2b0908),
    (1.01, 0.385, 0xff2a070d),
  ],
  [
    (-0.01, 0.51, 0xff0b0100),
    (0.2, 0.568, 0xff200704),
    (0.277, 0.579, 0xff38150a),
    (0.365, 0.5755, 0xff50200a),
    (0.436, 0.5694, 0xff43190a),
    (0.507, 0.5536, 0xff2f0b0b),
    (0.575, 0.525, 0xff190506),
    (0.62, 0.505, 0xff0d0302),
    (0.685, 0.481, 0xff070101),
    (0.755, 0.462, 0xff040001),
    (0.83, 0.448, 0xff030100),
    (0.91, 0.432, 0xff090200),
    (1.01, 0.41, 0xff0e0202),
  ],
  [
    (-0.01, 0.56, 0xff010101),
    (0.2, 0.622, 0xff080109),
    (0.3, 0.6401, 0xff0e0314),
    (0.368, 0.6429, 0xff0f0424),
    (0.436, 0.6545, 0xff100541),
    (0.5, 0.66, 0xff05127b),
    (0.56, 0.63, 0xff111fa0),
    (0.62, 0.6, 0xff170765),
    (0.685, 0.565, 0xff120230),
    (0.755, 0.535, 0xff070105),
    (0.83, 0.52, 0xff010101),
    (0.91, 0.51, 0xff000000),
    (1.01, 0.5, 0xff000000),
  ],
];

/// The lower arc, laid out like [_upper].
const List<List<(double, double, int)>> _lower = [
  [
    (-0.01, 0.625, 0xff010103),
    (0.2, 0.605, 0xff090303),
    (0.27, 0.595, 0xff1a0608),
    (0.335, 0.5852, 0xff260e06),
    (0.4, 0.5749, 0xff38160a),
    (0.471, 0.5652, 0xff240c07),
    (0.58, 0.5302, 0xff140408),
    (0.8, 0.53, 0xff030002),
    (1.01, 0.55, 0xff000000),
  ],
  [
    (-0.01, 0.72, 0xff1b0248),
    (0.17, 0.705, 0xff0d033c),
    (0.25, 0.69, 0xff090237),
    (0.33, 0.67, 0xff080230),
    (0.4, 0.645, 0xff13032c),
    (0.471, 0.6099, 0xff1f0432),
    (0.61, 0.575, 0xff1e053b),
    (0.8, 0.578, 0xff09022e),
    (1.01, 0.6, 0xff00020d),
  ],
  [
    (-0.01, 0.765, 0xff27047c),
    (0.185, 0.757, 0xff25037c),
    (0.27, 0.74, 0xff15046e),
    (0.37, 0.722, 0xff050767),
    (0.445, 0.69, 0xff040a5e),
    (0.515, 0.645, 0xff0c127b),
    (0.62, 0.603, 0xff190d7f),
    (0.8, 0.606, 0xff0e0655),
    (1.01, 0.625, 0xff01021e),
  ],
  [
    (-0.01, 0.781, 0xff370a9b),
    (0.192, 0.776, 0xff3a04bc),
    (0.28, 0.758, 0xff2d01af),
    (0.38, 0.734, 0xff1508a3),
    (0.46, 0.701, 0xff051495),
    (0.53, 0.66, 0xff0725b8),
    (0.635, 0.6174, 0xff2510a9),
    (0.802, 0.623, 0xff150661),
    (1.01, 0.634, 0xff030223),
  ],
  [
    (-0.01, 0.797, 0xff4208bc),
    (0.2, 0.795, 0xff610dff),
    (0.29, 0.776, 0xff650afc),
    (0.39, 0.746, 0xff460ef7),
    (0.475, 0.712, 0xff1928f5),
    (0.543, 0.675, 0xff313ffd),
    (0.647, 0.638, 0xff540ed0),
    (0.806, 0.638, 0xff1a036c),
    (1.01, 0.643, 0xff040228),
  ],
  [
    (-0.01, 0.815, 0xff5209dc),
    (0.2, 0.8115, 0xff7722fd),
    (0.3, 0.7965, 0xffa940fe),
    (0.4, 0.767, 0xffbd5dff),
    (0.49, 0.7235, 0xffa453ff),
    (0.55, 0.693, 0xff8248fe),
    (0.657, 0.66, 0xff750dd4),
    (0.794, 0.6532, 0xff260472),
    (1.01, 0.656, 0xff07022c),
  ],
  [
    (-0.01, 0.838, 0xff750bba),
    (0.194, 0.8304, 0xff7908dc),
    (0.308, 0.8025, 0xff9e23fe),
    (0.41, 0.775, 0xffb328fd),
    (0.51, 0.7335, 0xffbf29ff),
    (0.582, 0.706, 0xffa60ef6),
    (0.669, 0.6827, 0xff6f08ad),
    (0.784, 0.671, 0xff2b0363),
    (1.01, 0.669, 0xff0a0129),
  ],
  [
    (-0.01, 0.8503, 0xff660ca1),
    (0.194, 0.842, 0xff6005aa),
    (0.317, 0.8155, 0xff6807c1),
    (0.42, 0.785, 0xff6806be),
    (0.523, 0.745, 0xff7a04c7),
    (0.605, 0.719, 0xff6406a4),
    (0.681, 0.7026, 0xff3f0576),
    (0.803, 0.6875, 0xff200441),
    (1.01, 0.681, 0xff0a0022),
  ],
  [
    (-0.01, 0.8585, 0xff4d0788),
    (0.196, 0.8516, 0xff4b058c),
    (0.325, 0.825, 0xff430587),
    (0.435, 0.797, 0xff320278),
    (0.535, 0.76, 0xff340475),
    (0.622, 0.734, 0xff26035c),
    (0.708, 0.717, 0xff1d034c),
    (0.826, 0.7047, 0xff0e0429),
    (1.01, 0.694, 0xff090118),
  ],
  [
    (-0.01, 0.9004, 0xff210545),
    (0.216, 0.8832, 0xff1c033e),
    (0.35, 0.86, 0xff170337),
    (0.465, 0.83, 0xff110132),
    (0.565, 0.796, 0xff0f012b),
    (0.648, 0.767, 0xff0d0228),
    (0.73, 0.74, 0xff0c0129),
    (0.85, 0.729, 0xff050213),
    (1.01, 0.714, 0xff030211),
  ],
  [
    (-0.01, 1.005, 0xff000000),
    (0.27, 0.963, 0xff000000),
    (0.4, 0.93, 0xff000000),
    (0.51, 0.887, 0xff000000),
    (0.6, 0.85, 0xff000000),
    (0.68, 0.82, 0xff000000),
    (0.755, 0.792, 0xff000000),
    (0.86, 0.78, 0xff000000),
    (1.01, 0.76, 0xff000000),
  ],
];
