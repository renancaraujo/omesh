import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// Where the columns of the mesh sit across the picture.
const _xs = <double>[0, 1 / 3, 2 / 3, 1];

/// The rows of the mesh, top to bottom: the color of each row and its
/// height at each of [_xs]. Pale mint at the top, through green, slate,
/// blue and violet, to a dark. The top row sits above the picture, so the
/// row under it shapes the top edge. The color of the last row is also the
/// background of the mesh, which fills the box below it.
const _rows = <(Color, List<double>)>[
  (C(0xffc6e9e3), [-0.04, -0.04, -0.04, -0.04]),
  (C(0xffbbddcf), [0.032, 0.047, 0.060, 0.069]),
  (C(0xffb0d0b8), [0.088, 0.099, 0.108, 0.116]),
  (C(0xff9bbc97), [0.138, 0.151, 0.164, 0.175]),
  (C(0xff80a079), [0.181, 0.205, 0.217, 0.219]),
  (C(0xff718e7c), [0.242, 0.262, 0.269, 0.263]),
  (C(0xff6f86a2), [0.302, 0.309, 0.311, 0.305]),
  (C(0xff6773c2), [0.352, 0.359, 0.362, 0.362]),
  (C(0xff4e4fb1), [0.395, 0.411, 0.419, 0.419]),
  (C(0xff37338b), [0.449, 0.462, 0.470, 0.472]),
  (C(0xff24244f), [0.502, 0.516, 0.526, 0.528]),
  (C(0xff1b1c33), [0.554, 0.566, 0.578, 0.587]),
  (C(0xff191926), [0.64, 0.64, 0.64, 0.64]),
];

/// The mean height of each row.
final List<double> _means = [
  for (final (_, ys) in _rows) ys.reduce((a, b) => a + b) / ys.length,
];

/// The height of row [r] at column [c]: the mean height of the row, plus
/// [tilt] times how far the row sits from its mean at that column.
double _y(int r, int c, double tilt) =>
    _means[r] + tilt * (_rows[r].$2[c] - _means[r]);

/// The vertex of row [r] at column [c]. Its east and west handles run along
/// the slope of the row, a third of the way to the neighboring column, so
/// each row is one smooth curve.
OVertex _vertex(int r, int c, double tilt) {
  final x = _xs[c];
  final y = _y(r, c, tilt);
  final before = math.max(c - 1, 0);
  final after = math.min(c + 1, _xs.length - 1);
  final slope =
      (_y(r, after, tilt) - _y(r, before, tilt)) / (_xs[after] - _xs[before]);
  OVertex handle(int toward) {
    final dx = (_xs[toward] - x) / 3;
    return (x + dx, y + slope * dx).v;
  }

  return (x, y).v.bezier(
        east: c < after ? handle(after) : null,
        west: c > before ? handle(before) : null,
      );
}

final GalleryEntry sedimentEntry = still(
  'Sediment',
  'One mesh of a few columns and a row for each color, from mint through '
      'green, slate, blue and violet to a dark that the background of the '
      'mesh carries down to the bottom. Each row rises and falls across the '
      'picture on its own, so the layers tilt and thicken from side to side; '
      'Tilt scales how far. Grain covers it all, and scatter roughens the '
      'fades between the layers.',
  (k) => OMeshRect(
    width: _xs.length,
    height: _rows.length,
    backgroundColor: _rows.last.$1,
    vertices: [
      for (var r = 0; r < _rows.length; r++)
        for (var c = 0; c < _xs.length; c++) _vertex(r, c, k[0]),
    ],
    colors: [
      for (final row in _rows)
        for (final _ in _xs) row.$1,
    ],
  ),
  knobs: const [Knob('Tilt', 1.25, max: 3)],
  aspect: 388 / 692,
);
