import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const double _aspect = 816 / 1456;

const solarBendGrain = OMeshGrain(
  amount: 0.039,
  scatter: 1,
  shadows: 0.7,
  midtones: 1,
  highlights: 0.2,
);

/// One line across the band. It starts at [spine], where the band is orange,
/// and runs inward through [inner] to the black above. [out] points the other
/// way, about square to the band. The band is red at [red] from the spine and
/// nearly black at [tail] further out, both in picture heights. [color] is the
/// color of the band at the spine.
class _Ray {
  const _Ray(
    this.spine,
    this.out,
    this.red,
    this.tail,
    this.color,
    this.inner,
  );

  final (double, double) spine;
  final (double, double) out;
  final double red;
  final double tail;
  final int color;
  final List<(double, double, int)> inner;
}

const _gold = 0xffffb30c;
const _black = 0xff010101;
const _ground = C(_black);

const List<_Ray> _rays = [
  _Ray(
      (1.005, 0.413),
      (0, 1),
      0.0445,
      0.026,
      0xfffe8206,
      [
        (1.005, 0.396, 0xfffd7a0e),
        (1.005, 0.379, 0xfffd6232),
        (1.005, 0.361, 0xfffd3e34),
        (1.005, 0.342, 0xfff20f20),
        (1.005, 0.323, 0xffaf0b0a),
        (1.005, 0.302, 0xff540904),
        (1.005, 0.275, 0xff120404),
        (1.005, 0.22, _black),
      ]),
  _Ray(
      (0.86, 0.42),
      (0.12, 1),
      0.0425,
      0.034,
      0xfffd8103,
      [
        (0.855, 0.4, 0xffff751a),
        (0.85, 0.384, 0xfffc5938),
        (0.847, 0.369, 0xfffc2b30),
        (0.843, 0.353, 0xffde0a16),
        (0.84, 0.335, 0xff840a05),
        (0.835, 0.314, 0xff2a0705),
        (0.828, 0.285, 0xff060201),
        (0.82, 0.23, _black),
      ]),
  _Ray(
      (0.75, 0.435),
      (0.5, 1),
      0.047,
      0.04,
      0xfffe8f02,
      [
        (0.735, 0.412, 0xfffe7320),
        (0.725, 0.395, 0xfffd4835),
        (0.715, 0.38, 0xfff61523),
        (0.7, 0.362, 0xffa40907),
        (0.69, 0.345, 0xff4e0703),
        (0.675, 0.325, 0xff1b0603),
        (0.66, 0.295, 0xff070101),
        (0.64, 0.23, _black),
      ]),
  _Ray(
      (0.665, 0.458),
      (0.94, 1),
      0.0555,
      0.047,
      0xfffea700,
      [
        (0.64, 0.437, 0xfffe860c),
        (0.62, 0.418, 0xfffc4935),
        (0.6, 0.4, 0xfff2101e),
        (0.58, 0.38, 0xffae0a09),
        (0.56, 0.358, 0xff6b0a04),
        (0.54, 0.33, 0xff3f0805),
        (0.515, 0.28, 0xff1d0505),
        (0.5, 0.135, _black),
      ]),
  _Ray(
      (0.6125, 0.4985),
      (1, 0.6),
      0.054,
      0.05,
      _gold,
      [
        (0.571, 0.479, 0xfffdae02),
        (0.54, 0.457, 0xfffe692b),
        (0.513, 0.43, 0xfffb2a2e),
        (0.49, 0.393, 0xffda0a14),
        (0.455, 0.355, 0xffb20908),
        (0.41, 0.285, 0xff6e0804),
        (0.395, 0.205, 0xff1e0303),
        (0.4, 0.105, _black),
      ]),
  _Ray(
      (0.597, 0.5235),
      (1, 0.45),
      0.0515,
      0.05,
      _gold,
      [
        (0.546, 0.512, 0xfffdba3a),
        (0.496, 0.496, 0xfffe9302),
        (0.455, 0.475, 0xfffd6336),
        (0.392, 0.438, 0xfffc4135),
        (0.31, 0.345, 0xffee0d17),
        (0.272, 0.25, 0xff630704),
        (0.238, 0.196, 0xff100404),
        (0.24, 0.12, _black),
      ]),
  _Ray(
      (0.588, 0.55),
      (1, 0.33),
      0.05,
      0.05,
      _gold,
      [
        (0.538, 0.548, 0xfffdc183),
        (0.481, 0.538, 0xfffeb81c),
        (0.427, 0.521, 0xfffe9004),
        (0.335, 0.476, 0xfffc6135),
        (0.25, 0.426, 0xfff51722),
        (0.207, 0.386, 0xffaf0a0b),
        (0.137, 0.35, 0xff1b0504),
        (0.052, 0.27, _black),
      ]),
  _Ray(
      (0.581, 0.58),
      (1, 0.24),
      0.0475,
      0.05,
      _gold,
      [
        (0.528, 0.5775, 0xfff8c7af),
        (0.457, 0.566, 0xfffdaa28),
        (0.406, 0.559, 0xfffd9007),
        (0.345, 0.547, 0xfffe6529),
        (0.268, 0.526, 0xffd70f19),
        (0.231, 0.514, 0xff820a07),
        (0.17, 0.5, 0xff180404),
        (0.06, 0.47, _black),
      ]),
  _Ray(
      (0.574, 0.61),
      (1, 0.18),
      0.047,
      0.05,
      _gold,
      [
        (0.534, 0.606, 0xfff4c9c3),
        (0.487, 0.602, 0xfff8a3b8),
        (0.445, 0.596, 0xfffc7a6d),
        (0.395, 0.592, 0xfff95345),
        (0.335, 0.584, 0xffdc1f35),
        (0.279, 0.5765, 0xff7f0b15),
        (0.205, 0.5605, 0xff160405),
        (0.08, 0.552, _black),
      ]),
  _Ray(
      (0.572, 0.639),
      (1, 0.15),
      0.046,
      0.05,
      _gold,
      [
        (0.541, 0.639, 0xfff5c5ba),
        (0.505, 0.638, 0xffe999f0),
        (0.474, 0.635, 0xffd85ec3),
        (0.44, 0.63, 0xffd3378b),
        (0.39, 0.622, 0xffa61850),
        (0.33, 0.611, 0xff740f31),
        (0.25, 0.602, 0xff20060e),
        (0.05, 0.585, _black),
      ]),
  _Ray(
      (0.566, 0.674),
      (1, 0.17),
      0.046,
      0.05,
      _gold,
      [
        (0.541, 0.674, 0xfff4c2ae),
        (0.511, 0.675, 0xffdd92f1),
        (0.487, 0.682, 0xff9049d8),
        (0.453, 0.667, 0xff581d8f),
        (0.395, 0.665, 0xff300d4e),
        (0.32, 0.646, 0xff270932),
        (0.24, 0.637, 0xff15061d),
        (0.01, 0.603, _black),
      ]),
  _Ray(
      (0.551, 0.729),
      (1, 0.3),
      0.046,
      0.049,
      _gold,
      [
        (0.529, 0.7235, 0xfff6bb8f),
        (0.505, 0.721, 0xffeba4dc),
        (0.482, 0.721, 0xffb873ed),
        (0.443, 0.716, 0xff3531bf),
        (0.39, 0.717, 0xff1825a5),
        (0.315, 0.695, 0xff181983),
        (0.2, 0.655, 0xff14062e),
        (-0.04, 0.622, _black),
      ]),
  _Ray(
      (0.503, 0.782),
      (0.8, 0.7),
      0.048,
      0.046,
      _gold,
      [
        (0.482, 0.772, 0xfff9ba7e),
        (0.459, 0.763, 0xffeeb1dd),
        (0.43, 0.752, 0xffc07ff3),
        (0.395, 0.74, 0xff7046d8),
        (0.34, 0.725, 0xff302cb7),
        (0.25, 0.698, 0xff271d91),
        (0.14, 0.66, 0xff15062c),
        (-0.1, 0.636, _black),
      ]),
  _Ray(
      (0.401, 0.8275),
      (0.5, 1),
      0.048,
      0.0425,
      _gold,
      [
        (0.383, 0.817, 0xfffcb973),
        (0.362, 0.807, 0xfff2c0cc),
        (0.32, 0.79, 0xffdba1f6),
        (0.28, 0.775, 0xffb876f4),
        (0.22, 0.755, 0xff9d49d5),
        (0.11, 0.712, 0xff6a1f9b),
        (0.02, 0.672, 0xff1c0626),
        (-0.17, 0.642, _black),
      ]),
  _Ray(
      (0.262, 0.863),
      (0.4, 1),
      0.0515,
      0.0445,
      _gold,
      [
        (0.244, 0.851, 0xfffcb972),
        (0.222, 0.84, 0xfff2c4c6),
        (0.185, 0.824, 0xffe9b7f4),
        (0.14, 0.805, 0xffd995f8),
        (0.08, 0.783, 0xffc869e1),
        (0, 0.738, 0xffaa2ba4),
        (-0.1, 0.715, 0xff7d1882),
        (-0.27, 0.65, _black),
      ]),
  _Ray(
      (0.116, 0.902),
      (0.55, 1),
      0.0585,
      0.045,
      _gold,
      [
        (0.094, 0.884, 0xfffcbc75),
        (0.073, 0.872, 0xfff5c8c2),
        (0.035, 0.85, 0xfff0c0f4),
        (-0.01, 0.832, 0xffe5abf7),
        (-0.06, 0.81, 0xffdb8ff4),
        (-0.12, 0.78, 0xffcd60d3),
        (-0.2, 0.74, 0xffae2ea5),
        (-0.34, 0.68, _black),
      ]),
  _Ray(
      (-0.037, 0.9655),
      (0.45, 0.9),
      0.0725,
      0.064,
      _gold,
      [
        (-0.052, 0.944, 0xffffb52c),
        (-0.062, 0.934, 0xfffebb64),
        (-0.095, 0.9, 0xfff6c7bd),
        (-0.15, 0.865, 0xfff2c8ec),
        (-0.21, 0.84, 0xffe9b5f5),
        (-0.28, 0.81, 0xffdb8ff4),
        (-0.36, 0.77, 0xffc853c8),
        (-0.45, 0.71, _black),
      ]),
];

const _orange = C(0xfffd6e02);
const _coral = C(0xfffd5e3c);

/// The outer flank, from the black outside in to the coral line. A row lies
/// at a share of the ray's red distance plus a share of its tail.
const List<(double, double, Color)> _flank = [
  (1.0, 1.9, _ground),
  (1.0, 1.0, C(0xff1e0402)),
  (1.0, 0.49, C(0xff8e0a0a)),
  (0.99, 0.0, C(0xfff71828)),
  (0.57, 0.0, _coral),
];

/// Moves a point of the picture for the two knobs, by nothing at 0.5.
///
/// [cloud] stretches what lies above the turn upward, more the higher it is
/// and less toward the right edge; [bend] swings the lower turn of the band to
/// the side.
Offset _warp(Offset p, double cloud, double bend) {
  final up = cloud - 0.5;
  final height = math.max(0, 0.5 - p.dy);
  final lift = up * 0.8 * height * height / (height + 0.08);
  final reach = up > 0 ? 0.75 : 0.88;
  final side = bend - 0.5;
  final swing = side * (side > 0 ? 0.18 : 0.12);
  final hold = smooth(p.dx / 0.5) * smooth((1 - p.dx) / 0.3);
  return Offset(
    p.dx + swing * bell(p.dy - 0.78, 0.17) * hold,
    p.dy - lift * smooth((reach - p.dx) / 0.43),
  );
}

/// A mesh through [points], rows of equal length, with handles that let both
/// the rows and the columns run through every vertex without a corner.
OMeshRect _weave(List<List<Offset>> points, List<List<Color>> colors) {
  final h = points.length;
  final w = points.first.length;
  OVertex handle(Offset p, Offset before, Offset after, double side) {
    final d = (after - before) * (side / 6);
    return OVertex(p.dx + d.dx, p.dy + d.dy);
  }

  return OMeshRect(
    width: w,
    height: h,
    colorSpace: OMeshColorSpace.linear,
    vertices: [
      for (var r = 0; r < h; r++)
        for (var c = 0; c < w; c++)
          () {
            final p = points[r][c];
            final north = r > 0 ? points[r - 1][c] : p * 2 - points[r + 1][c];
            final south =
                r < h - 1 ? points[r + 1][c] : p * 2 - points[r - 1][c];
            final east =
                c < w - 1 ? points[r][c + 1] : p * 2 - points[r][c - 1];
            final west = c > 0 ? points[r][c - 1] : p * 2 - points[r][c + 1];
            return BezierOVertex(
              p.dx,
              p.dy,
              north: handle(p, north, south, -1),
              south: handle(p, north, south, 1),
              east: handle(p, west, east, 1),
              west: handle(p, west, east, -1),
            );
          }(),
    ],
    colors: [for (final row in colors) ...row],
  );
}

final GalleryEntry solarBendEntry = stillLayers(
  'Solar Bend',
  'One mesh over black: its rows follow the band around the turn, its columns '
      'cross it from the black outside to the red cloud and the blue pool.',
  (k) {
    Offset at(_Ray ray, double d) {
      final n = Offset(ray.out.$1, ray.out.$2);
      final step = n / n.distance * d;
      return Offset(ray.spine.$1 + step.dx / _aspect, ray.spine.$2 + step.dy);
    }

    final points = [
      for (final (red, tail, _) in _flank)
        [for (final r in _rays) at(r, r.red * red + r.tail * tail)],
      // An orange row between the coral row and the spine.
      [for (final r in _rays) at(r, r.red * 0.24)],
      [for (final r in _rays) at(r, 0)],
      for (var i = 0; i < _rays.first.inner.length; i++)
        [for (final r in _rays) Offset(r.inner[i].$1, r.inner[i].$2)],
    ];
    final colors = [
      for (final (_, _, color) in _flank) [for (final _ in _rays) color],
      [for (final r in _rays) mix(C(r.color), _orange, 0.5)],
      [for (final r in _rays) C(r.color)],
      for (var i = 0; i < _rays.first.inner.length; i++)
        [for (final r in _rays) C(r.inner[i].$3)],
    ];
    return [
      grid(
        2,
        2,
        straight: true,
        at: (c, r) => (c.toDouble(), r.toDouble()),
        color: (_, __) => _ground,
      ),
      _weave(
        [
          for (final row in points) [for (final p in row) _warp(p, k[0], k[1])],
        ],
        colors,
      ),
    ];
  },
  knobs: const [Knob('Cloud', 0.5), Knob('Bend', 0.5)],
  aspect: _aspect,
);
