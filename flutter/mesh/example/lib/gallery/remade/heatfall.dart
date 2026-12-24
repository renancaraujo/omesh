import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// A breath of grain, even from the shadows to the lights.
const heatfallGrain = OMeshGrain(
  amount: 0.014,
  scatter: 0,
  shadows: 1,
  midtones: 1,
  highlights: 1,
);

/// The blend, one line of equal heat after the other, from the violet corner
/// at the top left to the red one at the bottom right.
///
/// Every line climbs from the left or the bottom edge to the top or the
/// right one, and both of its ends lie outside the picture. The lines crowd
/// together where the color turns fast and spread out where it is slow.
const List<List<(double, double, Color)>> _lines = [
  // The violet corner.
  [
    (-0.06, 0.14, C(0xff4b338f)),
    (-0.04, 0.04, C(0xff56398f)),
    (-0.02, -0.02, C(0xff5e3d8d)),
    (0.05, -0.045, C(0xff57388d)),
    (0.12, -0.06, C(0xff4b3289)),
  ],
  // Violet sinking into slate blue.
  [
    (-0.05, 0.42, C(0xff20144d)),
    (0.1, 0.335, C(0xff201450)),
    (0.2, 0.24, C(0xff21154e)),
    (0.29, 0.11, C(0xff23134b)),
    (0.34, -0.05, C(0xff26144c)),
  ],
  // The deepest navy.
  [
    (-0.05, 0.53, C(0xff16033b)),
    (0.14, 0.45, C(0xff17033d)),
    (0.26, 0.32, C(0xff1b0540)),
    (0.36, 0.145, C(0xff220644)),
    (0.42, -0.05, C(0xff290a47)),
  ],
  // Navy turning plum.
  [
    (-0.05, 0.61, C(0xff240034)),
    (0.17, 0.54, C(0xff270035)),
    (0.335, 0.405, C(0xff270032)),
    (0.44, 0.177, C(0xff2c0035)),
    (0.505, -0.05, C(0xff34043f)),
  ],
  // Wine, where the dark ends.
  [
    (-0.05, 0.709, C(0xff46002d)),
    (0.197, 0.626, C(0xff4c012d)),
    (0.4, 0.478, C(0xff500130)),
    (0.55, 0.24, C(0xff4e0236)),
    (0.65, -0.05, C(0xff58104f)),
  ],
  // Maroon in the lower left, purple along the top.
  [
    (-0.05, 0.79, C(0xff83142f)),
    (0.23, 0.687, C(0xff8d182f)),
    (0.447, 0.536, C(0xff891833)),
    (0.64, 0.31, C(0xff841847)),
    (0.8, -0.05, C(0xff811f63)),
  ],
  // Dark red, magenta towards the top.
  [
    (-0.05, 0.866, C(0xffbf1d28)),
    (0.245, 0.73, C(0xffb91d28)),
    (0.495, 0.595, C(0xffc31e2a)),
    (0.7, 0.36, C(0xffad1b3f)),
    (1.05, -0.05, C(0xffc42662)),
  ],
  // The red ridge, from the left edge to the right one.
  [
    (-0.05, 0.937, C(0xffea2f20)),
    (0.27, 0.77, C(0xffe62e21)),
    (0.53, 0.63, C(0xffe82c23)),
    (0.758, 0.436, C(0xffe5282e)),
    (1.05, 0.22, C(0xffe32a42)),
  ],
  // Red-orange.
  [
    (-0.05, 1.015, C(0xffed4827)),
    (0.285, 0.815, C(0xfff24a22)),
    (0.56, 0.68, C(0xfff14924)),
    (0.785, 0.55, C(0xffef4428)),
    (1.05, 0.385, C(0xffec3d2d)),
  ],
  // Orange, where the streak begins.
  [
    (0.055, 1.05, C(0xfff96322)),
    (0.3, 0.85, C(0xfffa6822)),
    (0.585, 0.73, C(0xfff96524)),
    (0.805, 0.635, C(0xfff45923)),
    (1.05, 0.56, C(0xfff05126)),
  ],
  // The crest of the streak, palest near its foot.
  [
    (0.176, 1.05, C(0xfffa843a)),
    (0.347, 0.903, C(0xfffb944d)),
    (0.603, 0.774, C(0xfffa742b)),
    (0.82, 0.69, C(0xfff56024)),
    (1.05, 0.66, C(0xfff25826)),
  ],
  // The far side of the streak.
  [
    (0.236, 1.05, C(0xfffb7c33)),
    (0.402, 0.927, C(0xfff96a23)),
    (0.628, 0.814, C(0xfff66422)),
    (0.838, 0.76, C(0xfff25522)),
    (1.05, 0.75, C(0xfff25524)),
  ],
  // Red again, under the streak.
  [
    (0.3, 1.05, C(0xffec4822)),
    (0.457, 0.948, C(0xffe5381f)),
    (0.657, 0.847, C(0xffee4a21)),
    (0.86, 0.82, C(0xffee4a21)),
    (1.05, 0.83, C(0xffef4e22)),
  ],
  // The red pool along the bottom.
  [
    (0.43, 1.05, C(0xffd02722)),
    (0.56, 0.97, C(0xffd62b21)),
    (0.74, 0.92, C(0xffe7371f)),
    (0.91, 0.91, C(0xffeb4320)),
    (1.05, 0.92, C(0xffec4724)),
  ],
  // The bottom right corner.
  [
    (0.66, 1.1, C(0xffde2d24)),
    (0.76, 1.09, C(0xffe63221)),
    (0.88, 1.07, C(0xffe93b22)),
    (1, 1.06, C(0xffe94625)),
    (1.07, 1.04, C(0xffe94625)),
  ],
];

/// The crest of the streak.
const _crest = 10;

/// The column of the streak where it is palest, and the one where it has faded
/// to orange.
const _palest = 1;
const _faded = 3;

/// How far the pale color runs along the streak, column by column.
const _reach = [1.0, 1.0, 0.85, 0.7, 0.45];

final int _rows = _lines.length;
final int _cols = _lines.first.length;

final GalleryEntry heatfallEntry = still(
  'Heatfall',
  'One mesh of 56 patches laid along the diagonal: each row is a line of '
      'equal heat, and the rows crowd together where dark turns to red and '
      'on both sides of the pale streak.',
  (k) {
    // How far the corner of the dark stretches into the picture, or shrinks.
    final night = lerpD(-0.6, 0.6, k[0]);
    // How far the lines sag in the middle, or arch. It shrinks as the night
    // grows or fades, so that the lines keep their order.
    final bow = k[1] * (1 - night.abs());
    // Below 0 the streak goes out; above 0 it runs to the right edge.
    final streak = (k[2] - 0.5) * 2;

    // Moves the inside of the picture and leaves its four edges in place.
    Offset at(int c, int r) {
      final (px, py, _) = _lines[r][c];
      final x = px.clamp(0.0, 1.0);
      final y = py.clamp(0.0, 1.0);
      return Offset(
        px + night * x * (1 - x),
        py +
            night * y * (1 - y) +
            bow * math.sin(math.pi * x) * math.sin(math.pi * y),
      );
    }

    // The color at c, r. On the streak, it turns to the orange of the faded
    // end as the streak goes out, and to the pale of the foot as it runs on.
    Color color(int c, int r) {
      final own = _lines[r][c].$3;
      if (r < _crest - 1 || r > _crest + 1) return own;
      return streak < 0
          ? mix(own, _lines[r][math.max(c, _faded)].$3, -streak)
          : mix(own, _lines[r][math.min(c, _palest)].$3, streak * _reach[c]);
    }

    final points = [
      for (var r = 0; r < _rows; r++)
        [for (var c = 0; c < _cols; c++) at(c, r)],
    ];

    // The vertex at c, r. Its handles point along the line between its
    // neighbors, so rows and columns run through it without a corner.
    OVertex vertex(int c, int r) {
      final p = points[r][c];
      Offset lean(Offset? before, Offset? after) =>
          before != null && after != null
              ? (after - before) / 6
              : (after != null ? after - p : p - before!) / 3;
      final across = lean(
        c > 0 ? points[r][c - 1] : null,
        c < _cols - 1 ? points[r][c + 1] : null,
      );
      final down = lean(
        r > 0 ? points[r - 1][c] : null,
        r < _rows - 1 ? points[r + 1][c] : null,
      );
      OVertex v(Offset o) => OVertex(o.dx, o.dy);
      return BezierOVertex(
        p.dx,
        p.dy,
        north: v(p - down),
        east: v(p + across),
        south: v(p + down),
        west: v(p - across),
      );
    }

    return OMeshRect(
      width: _cols,
      height: _rows,
      vertices: [
        for (var r = 0; r < _rows; r++)
          for (var c = 0; c < _cols; c++) vertex(c, r),
      ],
      colors: [
        for (var r = 0; r < _rows; r++)
          for (var c = 0; c < _cols; c++) color(c, r),
      ],
    );
  },
  knobs: const [
    Knob('Night', 0.5),
    Knob('Bow', 0, min: -0.17, max: 0.12),
    Knob('Streak', 0.5),
  ],
  aspect: 1232 / 928,
);
