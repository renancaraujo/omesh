import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

/// The grain of every mesh. The scatter spreads each line of dust just as far
/// as the next one, which makes the dust even, and is small next to the patches
/// of the dunes.
const stardustGrain = OMeshGrain(
  amount: 0.008,
  scatter: 5.75,
  shadows: 0,
  midtones: 1,
  highlights: 0,
);

/// The slope at [b] of the parabola through [a], [b] and [c].
double _slope(Offset a, Offset b, Offset c) {
  final left = b - a;
  final right = c - b;
  return (left.dy / left.dx * right.dx + right.dy / right.dx * left.dx) /
      (left.dx + right.dx);
}

/// One row of a sheet: points across the picture, left to right, with a color
/// each.
class _Row {
  const _Row(this.points);

  final List<(double, double, Color)> points;

  Offset at(int c) => Offset(points[c].$1, points[c].$2);

  /// The slope at column [c], the same on both sides of it.
  double slope(int c) {
    final last = points.length - 1;
    if (c > 0 && c < last) return _slope(at(c - 1), at(c), at(c + 1));
    final d = c == 0 ? at(1) - at(0) : at(last) - at(last - 1);
    return d.dy / d.dx;
  }

  /// The points, with handles that follow the row.
  List<BezierOVertex> get vertices {
    OVertex? handle(int c, int to) {
      if (to < 0 || to == points.length) return null;
      final dx = (at(to).dx - at(c).dx) / 3;
      return OVertex(at(c).dx + dx, at(c).dy + dx * slope(c));
    }

    return [
      for (final (c, (x, y, _)) in points.indexed)
        BezierOVertex(x, y, west: handle(c, c - 1), east: handle(c, c + 1)),
    ];
  }
}

/// A mesh of [rows] from top to bottom, with straight columns between them.
OMeshRect _stack(
  List<List<BezierOVertex>> rows,
  List<Color> colors, {
  Color? bg,
  bool smoothColors = true,
}) {
  // A third of the way from a point to the one above or below it.
  OVertex? toward(int r, int c, int to) {
    if (to < 0 || to == rows.length) return null;
    final p = rows[r][c];
    final q = rows[to][c];
    return OVertex(lerpD(p.x, q.x, 1 / 3), lerpD(p.y, q.y, 1 / 3));
  }

  return OMeshRect(
    width: rows.first.length,
    height: rows.length,
    backgroundColor: bg,
    smoothColors: smoothColors,
    vertices: [
      for (final (r, row) in rows.indexed)
        for (final (c, v) in row.indexed)
          BezierOVertex(
            v.x,
            v.y,
            north: toward(r, c, r - 1),
            east: v.east,
            south: toward(r, c, r + 1),
            west: v.west,
          ),
    ],
    colors: colors,
  );
}

/// The part of the picture between two crests.
OMeshRect _sheet(List<_Row> rows, {Color? bg}) => _stack(
      [for (final row in rows) row.vertices],
      [
        for (final row in rows)
          for (final (_, _, color) in row.points) color,
      ],
      bg: bg,
    );

const _night = C(0xff070605);

/// The black of the sky.
const _Row _skyTop = _Row([
  (-0.03, 0.2, _night),
  (0.1, 0.193, _night),
  (0.2, 0.187, _night),
  (0.275, 0.18, _night),
  (0.335, 0.172, _night),
  (0.42, 0.158, _night),
  (0.6, 0.143, _night),
  (1.03, 0.12, _night),
]);

/// Where the glow over the first pool starts.
const _Row _sky1 = _Row([
  (-0.03, 0.223, C(0xff1b182d)),
  (0.1, 0.214, C(0xff191828)),
  (0.2, 0.208, C(0xff171524)),
  (0.275, 0.205, C(0xff181626)),
  (0.335, 0.2, C(0xff161320)),
  (0.42, 0.187, C(0xff0e0d15)),
  (0.6, 0.165, C(0xff0a090c)),
  (1.03, 0.14, C(0xff0a0809)),
]);

/// The dusk above the first pool.
const _Row _sky2 = _Row([
  (-0.03, 0.233, C(0xff3b3561)),
  (0.1, 0.23, C(0xff786a9c)),
  (0.2, 0.23, C(0xff9088bd)),
  (0.275, 0.233, C(0xff7670ab)),
  (0.345, 0.2375, C(0xff5b5690)),
  (0.41, 0.229, C(0xff342f53)),
  (0.6, 0.19, C(0xff171522)),
  (1.03, 0.155, C(0xff09070c)),
]);

/// The brightest line of the first pool, which leaves it along the crest of the
/// far dune and fades.
const _Row _poolLight = _Row([
  (-0.03, 0.243, C(0xff766fa5)),
  (0.1, 0.2435, C(0xffe6daef)),
  (0.2, 0.2585, C(0xfff7f1fa)),
  (0.28, 0.2558, C(0xfffbf3fc)),
  (0.345, 0.2465, C(0xff9585bf)),
  (0.405, 0.2365, C(0xff3e3664)),
  (0.6, 0.2055, C(0xff131120)),
  (1.03, 0.17, C(0xff0e0b12)),
]);

/// Close under the crest of the far dune.
const _Row _far1 = _Row([
  (-0.03, 0.246, C(0xff625a96)),
  (0.1, 0.251, C(0xffe3d8ee)),
  (0.2, 0.2655, C(0xfff0e1ee)),
  (0.285, 0.2618, C(0xff7d6a9f)),
  (0.35, 0.25, C(0xff4a3e6b)),
  (0.43, 0.2365, C(0xff231d36)),
  (0.62, 0.212, C(0xff0d0d19)),
  (1.03, 0.19, C(0xff0c0b13)),
]);

/// The dark of the far dune.
const _Row _far2 = _Row([
  (-0.03, 0.249, C(0xff544c86)),
  (0.1, 0.256, C(0xffe0d7ed)),
  (0.2, 0.272, C(0xffe3d5e9)),
  (0.285, 0.277, C(0xff544a83)),
  (0.38, 0.273, C(0xff212138)),
  (0.5, 0.262, C(0xff13121d)),
  (0.68, 0.25, C(0xff0c0b10)),
  (1.03, 0.24, C(0xff090708)),
]);

/// The foot of the far dune.
const _Row _far3 = _Row([
  (-0.03, 0.2515, C(0xff48407a)),
  (0.1, 0.261, C(0xffdbd3ec)),
  (0.2, 0.277, C(0xffd7cce7)),
  (0.3, 0.289, C(0xff47427a)),
  (0.44, 0.305, C(0xff1e1c31)),
  (0.57, 0.318, C(0xff1d1e31)),
  (0.72, 0.322, C(0xff202134)),
  (1.03, 0.325, C(0xff181c28)),
]);

/// Where the second pool starts.
const _Row _far4 = _Row([
  (-0.03, 0.2535, C(0xff3e366a)),
  (0.1, 0.264, C(0xffd9d1eb)),
  (0.2, 0.2795, C(0xffd1c7e4)),
  (0.31, 0.2965, C(0xff443e6e)),
  (0.49, 0.333, C(0xff302b4d)),
  (0.61, 0.355, C(0xff5b5891)),
  (0.74, 0.364, C(0xff7673aa)),
  (1.03, 0.37, C(0xff665e81)),
]);

/// The crest of the left dune, and past its nose the middle of the second pool.
const _Row _leftCrest = _Row([
  (-0.03, 0.255, C(0xff332b52)),
  (0.1, 0.267, C(0xffc7b4e4)),
  (0.2, 0.2822, C(0xffd4c4ee)),
  (0.33, 0.303, C(0xff3b355c)),
  (0.52, 0.35, C(0xff474174)),
  (0.64, 0.3805, C(0xffc0aed8)),
  (0.79, 0.401, C(0xffeeecf8)),
  (1.03, 0.404, C(0xffe4e8f6)),
]);

/// Close under the crest of the left dune.
const _Row _left1 = _Row([
  (-0.03, 0.262, C(0xff09080d)),
  (0.1, 0.2745, C(0xff0a090e)),
  (0.2, 0.2875, C(0xff0b0a11)),
  (0.335, 0.3125, C(0xff0e0d17)),
  (0.52, 0.372, C(0xff312f4f)),
  (0.63, 0.397, C(0xff8175aa)),
  (0.79, 0.4185, C(0xffeee8f7)),
  (1.03, 0.4052, C(0xfff2f7ff)),
]);

/// The dark of the left dune.
const _Row _left2 = _Row([
  (-0.03, 0.4, C(0xff0d0e15)),
  (0.13, 0.4, C(0xff0f1019)),
  (0.27, 0.4, C(0xff12121e)),
  (0.42, 0.407, C(0xff1b1c2e)),
  (0.54, 0.425, C(0xff3a3a5d)),
  (0.635, 0.427, C(0xff7f77a9)),
  (0.79, 0.4315, C(0xfff6f1fb)),
  (1.03, 0.4063, C(0xfff5f8ff)),
]);

/// The slate blue at its foot.
const _Row _left3 = _Row([
  (-0.03, 0.485, C(0xff2b2d46)),
  (0.14, 0.479, C(0xff2e2f4d)),
  (0.28, 0.4725, C(0xff2e3350)),
  (0.42, 0.463, C(0xff333657)),
  (0.555, 0.457, C(0xff50527c)),
  (0.66, 0.452, C(0xffa3a5cc)),
  (0.79, 0.4435, C(0xfffbf8fd)),
  (1.03, 0.4072, C(0xfff5f8ff)),
]);

/// The lilac over the middle crest.
const _Row _left4 = _Row([
  (-0.03, 0.545, C(0xff9a97c8)),
  (0.145, 0.537, C(0xffaea3d3)),
  (0.29, 0.52, C(0xff7f78ae)),
  (0.42, 0.496, C(0xff575685)),
  (0.55, 0.476, C(0xff5e608f)),
  (0.67, 0.461, C(0xffc7cce6)),
  (0.79, 0.4485, C(0xfffbf9fe)),
  (1.03, 0.4081, C(0xfff0f4fd)),
]);

/// The crest that runs all the way across, under the second pool.
const _Row _middleCrest = _Row([
  (-0.03, 0.637, C(0xffffffff)),
  (0.15, 0.61, C(0xfffcfcff)),
  (0.3, 0.571, C(0xfff5ecf6)),
  (0.43, 0.5305, C(0xffb8a9d5)),
  (0.55, 0.4955, C(0xff8d7fb3)),
  (0.68, 0.468, C(0xffdad6ed)),
  (0.8, 0.4495, C(0xfff8f5fb)),
  (1.03, 0.409, C(0xffe5eaf7)),
]);

/// The blush right under the middle crest.
const _Row _mid0 = _Row([
  (-0.03, 0.639, C(0xffffffff)),
  (0.15, 0.62, C(0xfffaf6fc)),
  (0.3, 0.5815, C(0xffdbcbe5)),
  (0.43, 0.5405, C(0xffa48cbf)),
  (0.55, 0.5045, C(0xff73679c)),
  (0.68, 0.4745, C(0xffb6aace)),
  (0.8, 0.4575, C(0xffcdb3d2)),
  (1.03, 0.4245, C(0xff908fba)),
]);

/// Where the shade of the middle crest starts.
const _Row _mid1 = _Row([
  (-0.03, 0.64, C(0xffffffff)),
  (0.15, 0.63, C(0xfff5f0f6)),
  (0.3, 0.594, C(0xffc2b5dd)),
  (0.43, 0.554, C(0xff675d95)),
  (0.55, 0.518, C(0xff343151)),
  (0.68, 0.4865, C(0xff2a2740)),
  (0.8, 0.4695, C(0xff292338)),
  (1.03, 0.4405, C(0xff292a41)),
]);

/// The dark of the right dune.
const _Row _mid2 = _Row([
  (-0.03, 0.642, C(0xfffefefe)),
  (0.15, 0.64, C(0xfff2ebf7)),
  (0.3, 0.612, C(0xffc7bde1)),
  (0.43, 0.585, C(0xff7069a1)),
  (0.555, 0.555, C(0xff353456)),
  (0.685, 0.535, C(0xff1f2135)),
  (0.805, 0.525, C(0xff171928)),
  (1.03, 0.51, C(0xff0e121b)),
]);

/// Where the right dune turns violet.
const _Row _mid3 = _Row([
  (-0.03, 0.644, C(0xfffdfdff)),
  (0.15, 0.653, C(0xfff0ecf9)),
  (0.3, 0.638, C(0xffded9ef)),
  (0.43, 0.632, C(0xffb2add8)),
  (0.555, 0.625, C(0xff7772a9)),
  (0.685, 0.617, C(0xff484671)),
  (0.81, 0.612, C(0xff2f304f)),
  (1.03, 0.607, C(0xff1c1d2f)),
]);

/// The violet above the large pool.
const _Row _mid4 = _Row([
  (-0.03, 0.646, C(0xfffbfaff)),
  (0.145, 0.668, C(0xfff2f0fc)),
  (0.29, 0.665, C(0xffeeeffb)),
  (0.43, 0.675, C(0xffe1e2f4)),
  (0.555, 0.682, C(0xffc4c4e4)),
  (0.69, 0.685, C(0xff9493c4)),
  (0.81, 0.69, C(0xff7370a7)),
  (1.03, 0.695, C(0xff514b7b)),
]);

/// The lilac at the top of the large pool.
const _Row _mid5 = _Row([
  (-0.03, 0.647, C(0xfffaf9fe)),
  (0.14, 0.68, C(0xfff5f4fe)),
  (0.285, 0.692, C(0xfff7f8fe)),
  (0.43, 0.712, C(0xfff1f5ff)),
  (0.56, 0.735, C(0xfff0f2fd)),
  (0.69, 0.754, C(0xffebe9f6)),
  (0.81, 0.767, C(0xffe5e3f2)),
  (1.03, 0.772, C(0xffc3c0e0)),
]);

/// The white core of the large pool, from the left side down to the right.
const _Row _ridge = _Row([
  (-0.03, 0.648, C(0xfff9f9fe)),
  (0.14, 0.69, C(0xfff6f6fe)),
  (0.28, 0.718, C(0xfffefefe)),
  (0.42, 0.745, C(0xffffffff)),
  (0.55, 0.801, C(0xfffdfcff)),
  (0.68, 0.85, C(0xfffefeff)),
  (0.81, 0.878, C(0xfffefefe)),
  (1.03, 0.85, C(0xfffbfbfe)),
]);

/// Where the light starts to fall off.
const _Row _near1 = _Row([
  (-0.03, 0.675, C(0xffdeddf2)),
  (0.13, 0.709, C(0xffcfccea)),
  (0.26, 0.738, C(0xffb9b7dc)),
  (0.38, 0.775, C(0xffc7c0e0)),
  (0.5, 0.832, C(0xffc8c2e5)),
  (0.62, 0.888, C(0xffc1b6db)),
  (0.77, 0.94, C(0xffe4ddee)),
  (1.03, 0.985, C(0xfff3f3fb)),
]);

/// The violet of the lower left dune.
const _Row _near2 = _Row([
  (-0.03, 0.7, C(0xff6d70a5)),
  (0.12, 0.731, C(0xff615f92)),
  (0.24, 0.767, C(0xff524f81)),
  (0.35, 0.815, C(0xff544f85)),
  (0.455, 0.88, C(0xff4b4778)),
  (0.56, 0.95, C(0xff4e487a)),
  (0.7, 1.02, C(0xff8379ae)),
  (0.9, 1.09, C(0xffad9fca)),
]);

/// The indigo of the lower left dune.
const _Row _near3 = _Row([
  (-0.03, 0.75, C(0xff22233a)),
  (0.1, 0.772, C(0xff25263f)),
  (0.2, 0.812, C(0xff262741)),
  (0.3, 0.872, C(0xff22223b)),
  (0.38, 0.95, C(0xff1c1f32)),
  (0.46, 1.04, C(0xff212039)),
  (0.55, 1.12, C(0xff25243f)),
  (0.67, 1.22, C(0xff2a2848)),
]);

/// The dark in the lower left corner.
const _Row _bottom = _Row([
  (-0.03, 1.04, C(0xff08080c)),
  (0.06, 1.05, C(0xff09090e)),
  (0.12, 1.07, C(0xff0a0b11)),
  (0.18, 1.1, C(0xff0a0b12)),
  (0.24, 1.14, C(0xff0b0c14)),
  (0.3, 1.19, C(0xff0c0b14)),
  (0.37, 1.24, C(0xff0c0b14)),
  (0.45, 1.3, C(0xff0c0b14)),
]);

/// The alpha below which the color of a mesh is drawn as nothing: half of the
/// smallest step a screen shows.
const double _threshold = 0.5 / 255;

/// The heights of a curve at the left side of the picture, at one and two
/// thirds of the way across, and at the right side.
typedef _Heights = (double, double, double, double);

/// A band of dust between two curves.
class _Band {
  const _Band({
    required this.top,
    required this.bottom,
    required this.peak,
    required this.lines,
    required this.share,
    required this.glow,
    required this.tints,
  });

  final _Heights top;
  final _Heights bottom;

  /// Where the dust is densest, on the way from [top] to [bottom].
  final double peak;

  /// How many lines of light each mesh of dust has in the band.
  final int lines;

  /// The share of the picture that the specks of one mesh cover where the band
  /// is densest, at the left and at the right side of the picture. The band
  /// ends where the share reaches zero.
  final (double, double) share;

  /// How bright the specks are at most, at the left and at the right.
  final (double, double) glow;

  /// The colors of the specks, from [top] to [bottom].
  final List<Color> tints;
}

const _snow = C(0xfff8e9f4);
const _lilac = C(0xffc6b4fa);
const _pink = C(0xfffaa9c8);
const _rose = C(0xfff47f94);

/// The bands of dust, from the top of the picture down.
const List<_Band> _bands = [
  // The trail that leaves the first pool.
  _Band(
    top: (0.22, 0.196, 0.16, 0.122),
    bottom: (0.272, 0.252, 0.248, 0.24),
    peak: 0.35,
    lines: 2,
    share: (0.07, 0.05),
    glow: (0.48, 0.34),
    tints: [_lilac, _rose, _snow, _lilac, _pink, _rose],
  ),
  // Over the second pool.
  _Band(
    top: (0.24, 0.28, 0.293, 0.302),
    bottom: (0.262, 0.332, 0.392, 0.41),
    peak: 0.52,
    lines: 2,
    share: (0.015, 0.085),
    glow: (0.45, 0.4),
    tints: [_pink, _snow, _pink, _snow, _rose, _snow],
  ),
  // Over the middle crest.
  _Band(
    top: (0.522, 0.502, 0.448, 0.402),
    bottom: (0.59, 0.58, 0.49, 0.432),
    peak: 0.5,
    lines: 2,
    share: (0.075, 0.012),
    glow: (0.16, 0.5),
    tints: [_lilac, _snow, _lilac, _pink, _snow],
  ),
  // In the shade of the middle crest.
  _Band(
    top: (0.62, 0.55, 0.462, 0.41),
    bottom: (0.71, 0.71, 0.67, 0.61),
    peak: 0.35,
    lines: 3,
    share: (0.045, 0.012),
    glow: (0.55, 0.5),
    tints: [_snow, _pink, _snow, _lilac, _snow, _rose],
  ),
  // Over the large pool.
  _Band(
    top: (0.6, 0.63, 0.638, 0.635),
    bottom: (0.7, 0.735, 0.78, 0.8),
    peak: 0.5,
    lines: 4,
    share: (-0.045, 0.1),
    glow: (0.28, 0.34),
    tints: [_lilac, _snow, _pink, _snow, _lilac],
  ),
  // In the shade of the lowest crest.
  _Band(
    top: (0.68, 0.75, 0.89, 1.02),
    bottom: (0.87, 0.885, 0.95, 1.06),
    peak: 0.5,
    lines: 4,
    share: (0.09, 0),
    glow: (0.65, 0.5),
    tints: [_lilac, _snow, _lilac, _snow, _pink, _snow, _rose, _snow, _rose],
  ),
];

/// How many meshes the dust is made of.
const _dustMeshes = 4;

/// The height at [x] of the cubic curve through the four [heights].
double _height(_Heights heights, double x) {
  final (a, b, c, d) = heights;
  final u = 3 * x;
  return -a * (u - 1) * (u - 2) * (u - 3) / 6 +
      b * u * (u - 2) * (u - 3) / 2 -
      c * u * (u - 1) * (u - 3) / 2 +
      d * u * (u - 1) * (u - 2) / 6;
}

/// One mesh of dust: lines that let light through right beside them, which the
/// scatter breaks up into specks.
///
/// Every other line is black, with an alpha just above [_threshold]. The lines
/// between are far brighter than white, with next to no alpha. On the way from
/// a black line to a bright one the light climbs until the alpha drops below
/// the threshold, which leaves a thin line of light beside the black one. Each
/// band starts and ends with a bright line, so nothing shows between bands.
///
/// The lines of mesh number [index] lie evenly between those of the others.
/// Each has another tint, brightness and share of specks at either end.
OMeshRect _dust(double amount, int index) {
  final phase = 2 * index / _dustMeshes;
  final rows = <List<BezierOVertex>>[];
  final colors = <Color>[];

  for (final (b, band) in _bands.indexed) {
    final last = band.lines * 2;
    // Room for the last lines of all the meshes, less than two steps apart.
    final steps = last + 2;
    for (var i = 0; i <= last; i++) {
      final slot = b * 100 + index * 10 + i;
      final t = (i + phase) / steps;
      double height(double x) =>
          lerpD(_height(band.top, x), _height(band.bottom, x), t);

      // Each line starts and ends somewhere else outside the picture, which
      // keeps the specks of neighboring lines from lining up.
      final x0 = -0.03 - 0.05 * hash(1, slot);
      final x1 = 1.03 + 0.05 * hash(2, slot);
      final y0 = height(x0);
      final y1 = height(lerpD(x0, x1, 1 / 3));
      final y2 = height(lerpD(x0, x1, 2 / 3));
      final y3 = height(x1);
      // The handles that take the line through all four heights.
      final east = (-5 * y0 + 18 * y1 - 9 * y2 + 2 * y3) / 6;
      final west = (2 * y0 - 9 * y1 + 18 * y2 - 5 * y3) / 6;
      rows.add([
        BezierOVertex(x0, y0, east: OVertex(lerpD(x0, x1, 1 / 3), east)),
        BezierOVertex(x1, y3, west: OVertex(lerpD(x1, x0, 1 / 3), west)),
      ]);

      // One for a stretch around the peak of the band, zero at its edges.
      const slope = 1.2;
      final crowd = smooth(slope * t / band.peak) *
          smooth(slope * (1 - t) / (1 - band.peak));
      final (shareLeft, shareRight) = band.share;
      final (glowLeft, glowRight) = band.glow;
      final most = math.max(shareLeft, shareRight) * amount;
      for (final (end, x) in [x0, x1].indexed) {
        if (i.isOdd) {
          final share = lerpD(shareLeft, shareRight, x) *
              amount *
              crowd *
              lerpD(0.9, 1.1, hash(3 + end, slot));
          colors.add(black.withValues(alpha: _threshold / (1 - share)));
        } else {
          // The specks get fainter where there are fewer of them.
          final light = lerpD(glowLeft, glowRight, x) *
              lerpD(0.75, 1, crowd) *
              lerpD(0.85, 1.15, hash(5 + end, slot));
          final spread =
              (t + 0.6 * (hash(12 + end, slot) - 0.5)).clamp(0, 0.999);
          final tint = band.tints[(spread * band.tints.length).floor()];
          colors.add(_brighter(tint, light, most));
        }
      }
    }
  }
  return transpose(_stack(rows, colors, smoothColors: false));
}

/// [tint] at nearly no alpha, and so bright that specks reach [light] where
/// they cover [share] of the picture.
Color _brighter(Color tint, double light, double share) {
  const alpha = _threshold / 10;
  // In the color space of the mesh, light at a given alpha grows with the
  // power 1.25 of the color. The alpha runs out [share] of the way here from
  // a black row.
  final reach = math.max(share, 0.01) * alpha;
  final scale = light * math.pow(_threshold, 0.25) / math.pow(reach, 1.25);
  return Color.from(
    alpha: alpha,
    red: tint.r * scale,
    green: tint.g * scale,
    blue: tint.b * scale,
  );
}

/// [mesh] with its left side moved up by half of [drop] and its right side
/// down by as much, less and less toward the top and the bottom.
OMeshRect _tilt(OMeshRect mesh, double drop) {
  OVertex move(OVertex v) => OVertex(
        v.x,
        v.y + drop * (v.x - 0.5) * math.sin(math.pi * v.y.clamp(0, 1)),
      );
  return mesh.copyWith(
    vertices: [
      for (final v in mesh.vertices.cast<BezierOVertex>())
        () {
          final p = move(v);
          OVertex? handle(OVertex? h) => h == null ? null : move(h);
          return BezierOVertex(
            p.x,
            p.y,
            north: handle(v.north),
            east: handle(v.east),
            south: handle(v.south),
            west: handle(v.west),
          );
        }(),
    ],
  );
}

final GalleryEntry stardustEntry = stillLayers(
  'Stardust',
  'Four sheets of smooth color that meet along the crests, with dust made of '
      'thin lines that the scatter breaks into specks.',
  (k) => [
    for (final mesh in [
      transpose(
        _sheet(
          const [
            _skyTop,
            _sky1,
            _sky2,
            _poolLight,
            _far1,
            _far2,
            _far3,
            _far4,
            _leftCrest,
          ],
          bg: _night,
        ),
      ),
      transpose(
        _sheet(
          const [_leftCrest, _left1, _left2, _left3, _left4, _middleCrest],
        ),
      ),
      _sheet(const [
        _middleCrest,
        _mid0,
        _mid1,
        _mid2,
        _mid3,
        _mid4,
        _mid5,
        _ridge,
      ]),
      transpose(_sheet(const [_ridge, _near1, _near2, _near3, _bottom])),
      for (var i = 0; i < _dustMeshes; i++) _dust(k[0], i),
    ])
      _tilt(mesh, k[1]),
  ],
  knobs: const [
    Knob('Dust', 1, max: 1.6),
    Knob('Tilt', 0, min: -0.09, max: 0.07),
  ],
  aspect: 816 / 1456,
);
