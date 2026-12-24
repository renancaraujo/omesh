import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const agateGrain = OMeshGrain(
  amount: 0.045,
  scatter: 2.5,
  highlights: 0.6,
);

/// A point a curve passes through.
class _P {
  const _P(this.x, this.y, this.heading, {this.before = 0.4, this.after = 0.4});

  final double x;
  final double y;

  /// The way the curve goes through the point, in degrees: 0 is right and 90
  /// is down.
  final double heading;

  /// How far the handles to the point before and to the point after reach,
  /// as a share of the distance to that point.
  final double before;
  final double after;

  Offset get offset => Offset(x, y);

  Offset get direction => Offset.fromDirection(heading * math.pi / 180);

  _P towards(_P other, double t) => _P(
        lerpD(x, other.x, t),
        lerpD(y, other.y, t),
        lerpD(heading, other.heading, t),
        before: lerpD(before, other.before, t),
        after: lerpD(after, other.after, t),
      );
}

/// One row of a [_Flow].
class _Vein {
  const _Vein(this.at, this.colors);

  /// Where the row runs: 0 is on the first guide, 1 on the second, and 1.5
  /// halfway from the second to the third.
  final double at;

  /// A color for each column, or one for them all.
  final List<int> colors;
}

/// A mesh made of curves that run side by side. [guides] are the curves
/// everything follows, each with one point a column, and every vein is a row
/// that runs along them or between two of them.
class _Flow {
  const _Flow({required this.guides, required this.veins, this.ground});

  final List<List<_P>> guides;
  final List<_Vein> veins;

  /// Fills the picture behind the mesh.
  final Color? ground;

  /// Draws the veins. [spread] moves the veins that lie between two guides
  /// towards the middle of the gap, or towards its sides when it is negative,
  /// and [warp] moves every point.
  OMeshRect mesh(double spread, Offset Function(Offset p) warp) {
    final width = guides.first.length;
    final rows = [
      for (final vein in veins)
        [for (var c = 0; c < width; c++) _place(vein.at, c, spread)],
    ];

    BezierOVertex vertex(int r, int c) {
      final p = rows[r][c];
      final at = p.offset;
      final center = warp(at);
      const step = 0.001;

      // The way the warped curve leaves the point.
      final ahead = (warp(at + p.direction * step) - center) / step;

      // A point [reach] of the way to the neighbor in column [other], along
      // the curve.
      OVertex? along(int other, double reach, int sign) {
        if (other < 0 || other >= width) return null;
        final length = (rows[r][other].offset - at).distance * reach;
        return (center + ahead * (length * sign)).toOVertex();
      }

      // A point a third of the way to the neighbor in row [other].
      OVertex? across(int other) {
        if (other < 0 || other >= rows.length) return null;
        return warp(Offset.lerp(at, rows[other][c].offset, 1 / 3)!).toOVertex();
      }

      return center.toOVertex().bezier(
            north: across(r - 1),
            east: along(c + 1, p.after, 1),
            south: across(r + 1),
            west: along(c - 1, p.before, -1),
          );
    }

    return OMeshRect(
      width: width,
      height: rows.length,
      backgroundColor: ground,
      vertices: [
        for (var r = 0; r < rows.length; r++)
          for (var c = 0; c < width; c++) vertex(r, c),
      ],
      colors: [
        for (final vein in veins)
          for (var c = 0; c < width; c++)
            Color(vein.colors[vein.colors.length == 1 ? 0 : c]),
      ],
    );
  }

  _P _place(double at, int column, double spread) {
    final above = at.floor().clamp(0, guides.length - 2);
    final t = at - above;
    final inside = t > 0 && t < 1;
    final moved = inside ? t + spread * math.sin(tau * t) / tau : t;
    return guides[above][column].towards(guides[above + 1][column], moved);
  }
}

/// Shakes [p] along two crossing waves, and not at all at the sides of the
/// picture.
Offset _ripple(Offset p, double height) {
  final a = height * _inside(p);
  return p + Offset(math.sin(p.dy * tau * 1.7), math.sin(p.dx * tau * 1.9)) * a;
}

/// Grows from 0 at the sides of the picture to 1 a fifth of the way in.
double _inside(Offset p) =>
    smooth(5 * math.min(p.dx, 1 - p.dx)) * smooth(5 * math.min(p.dy, 1 - p.dy));

/// Turns [p] about the bend of the river, most in the middle and not at all
/// at the sides of the picture.
Offset _stir(Offset p, double angle) {
  const center = Offset(0.6, 0.5);
  final d = p - center;
  final a = angle * bell(d.distance, 0.2) * _inside(p);
  final cos = math.cos(a);
  final sin = math.sin(a);
  return center + Offset(d.dx * cos - d.dy * sin, d.dx * sin + d.dy * cos);
}

final GalleryEntry agateEntry = stillLayers(
  'Agate',
  'Eight stacked meshes; every row is one vein and follows a few curves, so '
      'the lines crowd and spread together.',
  (k) => [
    for (final flow in const [
      _field,
      _tongue,
      _gold,
      _flame,
      _rope,
      _fold,
      _river,
      _sky,
    ])
      flow.mesh(k[1], (p) => _stir(_ripple(p, k[2]), k[0])),
  ],
  knobs: const [
    Knob('Stir', 0, min: -0.3, max: 0.45),
    Knob('Line width', 0, min: -0.5, max: 0.95),
    Knob('Ripple', 0, min: -0.03, max: 0.03),
  ],
  tessellation: 14,
);

/// The lilac pool with its white hook and its drop of gold, and the amber in
/// the left corner.
const _field = _Flow(
  guides: [
    [
      _P(-0.02, 0.595, 0),
      _P(0.075, 0.607, 20),
      _P(0.19, 0.637, 35),
      _P(0.236, 0.712, 55),
      _P(0.42, 0.735, 0),
      _P(1.03, 0.79, 0),
    ],
    [
      _P(-0.02, 0.705, -20),
      _P(0.124, 0.697, 70, before: 0.3),
      _P(0.158, 0.777, 16, before: 0.7),
      _P(0.29, 0.764, 12),
      _P(0.385, 0.818, 0),
      _P(1.03, 0.86, 0),
    ],
    [
      _P(-0.07, 0.72, 10),
      _P(-0.01, 0.725, 30),
      _P(0.195, 0.795, 0),
      _P(0.366, 0.922, -70, before: 0),
      _P(0.41, 0.904, 0, after: 0.05),
      _P(1.06, 0.87, -4, before: 0.92),
    ],
    [
      _P(-0.07, 0.722, 10),
      _P(-0.01, 0.727, 30),
      _P(0.195, 0.795, 0),
      _P(0.366, 0.922, 80, before: 0),
      _P(0.42, 0.942, -45, before: 0.5, after: 0.07),
      _P(1.06, 0.873, -4, before: 0.92),
    ],
    [
      _P(-0.02, 0.812, 35),
      _P(0.075, 0.85, 0),
      _P(0.2, 0.823, 0),
      _P(0.236, 0.89, 95),
      _P(0.262, 0.962, 5),
      _P(0.9, 1.15, 20),
    ],
    [
      _P(-0.02, 1.03, 0),
      _P(0.03, 1.03, 0),
      _P(0.08, 1.03, 0),
      _P(0.12, 1.03, 0),
      _P(0.16, 1.03, 0),
      _P(0.7, 1.2, 20),
    ],
  ],
  veins: [
    // A rust edge, then blue.
    _Vein(0, [
      0xffa04c0c,
      0xff7a2404,
      0xff6a1c04,
      0xff3c0c04,
      0xffc8d4fc,
      0xffc8d4fc,
    ]),
    _Vein(0.07, [
      0xffa8c8f8,
      0xffa8ccf8,
      0xffb0c0f4,
      0xffc4d0fa,
      0xffc8d4fc,
      0xffc8d4fc,
    ]),
    _Vein(0.82, [
      0xffb8c0f4,
      0xff80b8f4,
      0xff78b4f4,
      0xffa8b0f0,
      0xff90bcf8,
      0xffa8b8f8,
    ]),
    // The white hook.
    _Vein(1, [
      0xffb8c8f8,
      0xffffffff,
      0xffffffff,
      0xffe6f0ff,
      0xffdce8ff,
      0xffb0c0f8,
    ]),
    // Blush.
    _Vein(1.5, [
      0xffa0b8f4,
      0xff90bcf6,
      0xffdc9c9c,
      0xffc0a8e0,
      0xffa8b4f6,
      0xffc0c0f8,
    ]),
    _Vein(1.93, [
      0xffa8bcf6,
      0xffa0bcf8,
      0xffb0a8ec,
      0xffe0a090,
      0xffc8d0fc,
      0xffb0b8f8,
    ]),
    // The gold drop and its thread.
    _Vein(2, [
      0xffa8bcf6,
      0xffa0bcf8,
      0xffb0a8ec,
      0xffd09068,
      0xffa05808,
      0xffe0e8ff,
    ]),
    _Vein(3, [
      0xffa8bcf6,
      0xffa0bcf8,
      0xffb0a8ec,
      0xffd09058,
      0xffffc840,
      0xffe0e8ff,
    ]),
    _Vein(3.05, [
      0xffa8bcf6,
      0xffa0bcf8,
      0xffb0a8ec,
      0xffc8b0e0,
      0xffc0ccfc,
      0xff90a0f0,
    ]),
    _Vein(3.94, [
      0xffa8b8f4,
      0xff98b8f8,
      0xff98acf0,
      0xff84b0f2,
      0xffa8c8fa,
      0xff5070c0,
    ]),
    // The gold: a dark edge, a bright line, brown.
    _Vein(4, [
      0xff5a2404,
      0xff3a2006,
      0xff4a2c0c,
      0xff4a2c0c,
      0xff4a2c0c,
      0xff4a2c0c,
    ]),
    _Vein(4.07, [
      0xfff07010,
      0xffffd860,
      0xff8a5814,
      0xffa86410,
      0xfff08c1c,
      0xffb86810,
    ]),
    _Vein(4.2, [
      0xff8a4008,
      0xff5a3008,
      0xff4a3010,
      0xff4a2c0c,
      0xff8a3c04,
      0xff4a1c04,
    ]),
    _Vein(5, [
      0xff000000,
      0xff000000,
      0xff2a1404,
      0xffa84808,
      0xffc85808,
      0xff8a3c04,
    ]),
  ],
  ground: Color(0xff000000),
);

/// The blue tongue, its amber rim, the pale thread across the dark and the
/// ember.
const _tongue = _Flow(
  guides: [
    [
      _P(-0.02, 0.205, 10),
      _P(0.1, 0.245, 10),
      _P(0.19, 0.235, -20),
      _P(0.29, 0.195, 25),
      _P(0.44, 0.3, 70),
      _P(0.68, 0.43, 80),
    ],
    [
      _P(-0.02, 0.222, 40),
      _P(0.085, 0.3, 40),
      _P(0.185, 0.33, 0),
      _P(0.285, 0.258, 0),
      _P(0.432, 0.36, 75),
      _P(0.6, 0.63, 70),
    ],
    [
      _P(-0.02, 0.226, 50),
      _P(0.1, 0.373, 40),
      _P(0.205, 0.388, -15),
      _P(0.31, 0.318, 5),
      _P(0.411, 0.42, 92),
      _P(0.388, 0.615, 60),
    ],
    [
      _P(-0.02, 0.235, 50),
      _P(0.095, 0.385, 40),
      _P(0.215, 0.4, -15),
      _P(0.31, 0.35, 5),
      _P(0.385, 0.43, 92),
      _P(0.368, 0.615, 60),
    ],
    [
      _P(-0.02, 0.312, 42),
      _P(0.095, 0.396, 34),
      _P(0.24, 0.461, 14),
      _P(0.318, 0.525, 85),
      _P(0.3, 0.585, 95),
      _P(0.342, 0.7, 60),
    ],
    [
      _P(-0.02, 0.44, -10),
      _P(0.07, 0.44, 20),
      _P(0.128, 0.49, 45),
      _P(0.158, 0.542, 85),
      _P(0.16, 0.585, 105),
      _P(0.142, 0.6, 165),
    ],
    [
      _P(-0.02, 0.601, 0),
      _P(0.03, 0.602, 4),
      _P(0.06, 0.605, 14),
      _P(0.082, 0.611, 12),
      _P(0.1, 0.614, 10),
      _P(0.12, 0.616, 10),
    ],
  ],
  veins: [
    _Vein(0, [
      0xff101c3e,
      0xff3e5680,
      0xff5c8cc8,
      0xff5aa4ec,
      0xff3e5680,
      0xff0c1024,
    ]),
    _Vein(1, [
      0xff8cb8e8,
      0xff8cc4f4,
      0xff74bcf8,
      0xffa4e0fc,
      0xffe6f8ff,
      0xffa0b8f4,
    ]),
    _Vein(1.93, [
      0xff78bcf6,
      0xff5aa4ec,
      0xff5aa4ec,
      0xff5098e0,
      0xff80bcf4,
      0xffb0a8e8,
    ]),
    // The amber rim, going black.
    _Vein(2, [
      0xff5a1802,
      0xff5a1802,
      0xff8a2c04,
      0xffa85410,
      0xffa84c0c,
      0xff7a4830,
    ]),
    _Vein(2.6, [
      0xff000000,
      0xff000000,
      0xff0c0100,
      0xff4a1402,
      0xff240600,
      0xff0c0100,
    ]),
    _Vein(3.91, [
      0xff000000,
    ]),
    // The pale thread, down to the knot.
    _Vein(4, [
      0xff78bcf6,
      0xffa4dcff,
      0xffa4dcff,
      0xff8cc4f4,
      0xffa4dcff,
      0xff6c84ac,
    ]),
    _Vein(4.09, [
      0xff000000,
    ]),
    // The red glow and its ember.
    _Vein(5, [
      0xff140400,
      0xff1c0602,
      0xff4a1002,
      0xffa83006,
      0xff2a0802,
      0xff000000,
    ]),
    _Vein(6, [
      0xff7a3404,
      0xff5a1c02,
      0xff3a0c02,
      0xff2a0802,
      0xff100200,
      0xff000000,
    ]),
  ],
);

/// The gold at the right, wrapped round its nose.
const _gold = _Flow(
  guides: [
    [
      _P(1.03, 0.8, 180),
      _P(0.8, 0.79, 158),
      _P(0.69, 0.878, 102, before: 0.5),
      _P(0.785, 0.946, -4),
      _P(1.03, 0.899, 0),
    ],
    [
      _P(1.03, 0.822, 180),
      _P(0.805, 0.808, 170),
      _P(0.708, 0.888, 92),
      _P(0.78, 0.93, 8),
      _P(1.03, 0.895, 0),
    ],
    [
      _P(1.03, 0.846, 185),
      _P(0.83, 0.822, 205, before: 0.3, after: 0.3),
      _P(0.728, 0.89, 90),
      _P(0.785, 0.918, 8),
      _P(1.03, 0.891, 0),
    ],
    [
      _P(1.03, 0.868, 185),
      _P(0.845, 0.838, 222, before: 0.35, after: 0.35),
      _P(0.752, 0.89, 100, before: 0.5),
      _P(0.8, 0.912, 5),
      _P(1.03, 0.887, 0),
    ],
    [
      _P(1.03, 0.886, 180),
      _P(0.9, 0.876, 180),
      _P(0.86, 0.878, 180, before: 0, after: 0),
      _P(0.9, 0.872, 0),
      _P(1.03, 0.883, 0),
    ],
  ],
  veins: [
    _Vein(0, [
      0xff7a1c04,
      0xffb86008,
      0xff4a2c0c,
      0xff5a2c0c,
      0xff8a2c04,
    ]),
    // Gold and white round the nose.
    _Vein(1, [
      0xff8a2c04,
      0xffc87010,
      0xfff0980c,
      0xffd06808,
      0xfff0a848,
    ]),
    _Vein(1.5, [
      0xffa84808,
      0xffe08c18,
      0xfffffaf0,
      0xffffffff,
      0xffe6f8ff,
    ]),
    _Vein(1.8, [
      0xff3a0a00,
      0xff5a1c02,
      0xff2a0c02,
      0xff3a1002,
      0xff7a1c04,
    ]),
    _Vein(2.9, [
      0xffa83404,
      0xffffc040,
      0xffd88814,
      0xfff0a020,
      0xffb84408,
    ]),
    // Red inside the fold.
    _Vein(3.1, [
      0xff3a0600,
      0xff4a0c00,
      0xff5a1400,
      0xff4a0c00,
      0xff3a0600,
    ]),
    _Vein(4, [
      0xff7a1c00,
      0xffa83404,
      0xffc85008,
      0xffa83404,
      0xff7a1c00,
    ]),
  ],
);

/// The flame at the bottom right, from its tip.
const _flame = _Flow(
  guides: [
    [
      _P(0.782, 0.984, -50),
      _P(0.885, 0.925, -28),
      _P(1.03, 0.9, 5),
    ],
    [
      _P(0.782, 0.984, -25),
      _P(0.895, 0.938, -30),
      _P(1.03, 0.913, 15),
    ],
    [
      _P(0.782, 0.984, -5),
      _P(0.915, 0.955, -8),
      _P(1.03, 0.995, 30),
    ],
    [
      _P(0.782, 0.984, 25),
      _P(0.92, 0.985, 0),
      _P(1.03, 1.05, 35),
    ],
  ],
  veins: [
    _Vein(0, [
      0xff8a2c04,
      0xff8a2c04,
      0xfffff0b0,
    ]),
    _Vein(0.5, [
      0xffffc23c,
      0xfff08018,
      0xfff07c10,
    ]),
    // The black line through it.
    _Vein(1, [
      0xff5a1402,
      0xff000000,
      0xff000000,
    ]),
    _Vein(1.3, [
      0xffffb430,
      0xfff88c20,
      0xffffe0b0,
    ]),
    _Vein(1.85, [
      0xff8a2c04,
      0xff9a2c04,
      0xff8a2404,
    ]),
    // White under the flame, with a brown edge.
    _Vein(2, [
      0xffffffff,
      0xffffffff,
      0xffffffff,
    ]),
    _Vein(2.5, [
      0xfff0c090,
      0xff8a4c20,
      0xff3a2830,
    ]),
    _Vein(2.9, [
      0xffdcecff,
      0xffffffff,
      0xffc8e0ff,
    ]),
    _Vein(3, [
      0xff4a2004,
      0xff4a1c04,
      0xff4a1c04,
    ]),
  ],
);

/// The slate, the dark lens in it and the amber rope below.
const _rope = _Flow(
  guides: [
    [
      _P(0.168, 0.732, -88, after: 0.34),
      _P(0.29, 0.729, 4, before: 0.6),
      _P(0.43, 0.7, -12),
      _P(0.585, 0.7, 5),
      _P(0.85, 0.59, 0),
      _P(1.03, 0.815, 45),
    ],
    [
      _P(0.182, 0.732, -75, after: 0.14),
      _P(0.29, 0.733, 6, before: 0.6),
      _P(0.43, 0.717, -15),
      _P(0.6, 0.734, -4),
      _P(0.862, 0.728, 20, before: 0.2, after: 0.1),
      _P(1.03, 0.82, 30),
    ],
    [
      _P(0.182, 0.732, 75, after: 0.12),
      _P(0.29, 0.739, 10, before: 0.6),
      _P(0.432, 0.738, -25),
      _P(0.59, 0.737, 42, after: 0.5),
      _P(0.862, 0.732, -80, before: 0.12, after: 0),
      _P(1.03, 0.822, 30),
    ],
    [
      _P(0.182, 0.732, 80, after: 0.16),
      _P(0.29, 0.742, 12, before: 0.6),
      _P(0.432, 0.757, -38, before: 0.5),
      _P(0.58, 0.775, 38),
      _P(0.83, 0.782, 10),
      _P(1.03, 0.828, 5),
    ],
    [
      _P(0.168, 0.732, 88, after: 0.36),
      _P(0.29, 0.75, 14, before: 0.6),
      _P(0.435, 0.784, -38, before: 0.55),
      _P(0.568, 0.808, 52),
      _P(0.83, 0.8, 10),
      _P(1.03, 0.835, 5),
    ],
  ],
  veins: [
    _Vein(0, [
      0xffffffff,
      0xff000000,
      0xff1c0600,
      0xff000000,
      0xff26365a,
      0xff26365a,
    ]),
    // The dark lens: a rust heart and a rust outline.
    _Vein(1, [
      0xff000000,
      0xff1c0600,
      0xfff0a030,
      0xff000000,
      0xff1a2440,
      0xff26365a,
    ]),
    _Vein(1.5, [
      0xff000000,
      0xffa85010,
      0xff5a1802,
      0xffa84814,
      0xff1a2440,
      0xff26365a,
    ]),
    _Vein(2, [
      0xff000000,
      0xfff0a030,
      0xfff0a030,
      0xff000000,
      0xff1c2848,
      0xff26365a,
    ]),
    // Slate, going blue.
    _Vein(2.1, [
      0xff000000,
      0xff5a1802,
      0xff26365a,
      0xff7a2c08,
      0xff26365a,
      0xff26365a,
    ]),
    _Vein(2.88, [
      0xff000000,
      0xff1c0600,
      0xff3a5488,
      0xff4a6cb0,
      0xff34508a,
      0xff26365a,
    ]),
    // The amber rope and its black lines.
    _Vein(2.96, [
      0xff000000,
      0xffc04c08,
      0xffe07c18,
      0xffe8780c,
      0xffd05808,
      0xff8a2c04,
    ]),
    _Vein(3.25, [
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff080306,
      0xff000000,
    ]),
    _Vein(3.4, [
      0xffa03408,
      0xffd8620c,
      0xffc04c08,
      0xffffa030,
      0xffa03804,
      0xff8a2c04,
    ]),
    _Vein(4, [
      0xfff0f4ff,
      0xff7a2404,
      0xff4a1c04,
      0xff8a3c04,
      0xff6a2004,
      0xff8a2c04,
    ]),
  ],
);

/// The knot and the folds that fan out from its tip.
const _fold = _Flow(
  guides: [
    [
      _P(0.343, 0.704, -108, after: 0.6),
      _P(0.43, 0.601, 0, before: 0.6),
      _P(0.55, 0.614, -5),
      _P(0.628, 0.5, -72),
      _P(0.705, 0.386, 0),
      _P(0.86, 0.5, 50),
      _P(1.03, 0.6, -10),
    ],
    [
      _P(0.366, 0.655, -40),
      _P(0.44, 0.65, 0),
      _P(0.64, 0.606, -25),
      _P(0.757, 0.56, -95),
      _P(0.768, 0.484, 5),
      _P(0.925, 0.645, 55),
      _P(1.03, 0.665, -10),
    ],
    [
      _P(0.358, 0.672, -30),
      _P(0.44, 0.664, -3),
      _P(0.62, 0.668, -8),
      _P(0.783, 0.585, -85),
      _P(0.795, 0.512, 5),
      _P(0.911, 0.655, 62),
      _P(1.04, 0.715, 10),
    ],
    [
      _P(0.35, 0.69, -15),
      _P(0.44, 0.674, -3),
      _P(0.625, 0.706, 0),
      _P(0.803, 0.625, -50),
      _P(0.838, 0.566, 0),
      _P(0.889, 0.662, 60),
      _P(1.04, 0.8, 42),
    ],
    [
      _P(0.343, 0.704, -10),
      _P(0.44, 0.68, -3),
      _P(0.63, 0.713, 0),
      _P(0.815, 0.645, -45),
      _P(0.845, 0.605, 0),
      _P(0.875, 0.655, 62),
      _P(1.01, 0.835, 42),
    ],
  ],
  veins: [
    // The pale outline of the knot.
    _Vein(0, [
      0xff78bcf6,
      0xff78bcf6,
      0xffa4dcff,
      0xffa4dcff,
      0xfff08018,
      0xff8cc4f0,
      0xff78bcf6,
    ]),
    _Vein(0.08, [
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xffb04c14,
      0xff98c0e0,
      0xff78bcf6,
    ]),
    // Rust that cuts into the white.
    _Vein(0.25, [
      0xffffffff,
      0xff080306,
      0xff1c0602,
      0xff8a3408,
      0xffa0a8b8,
      0xffa8b8c8,
      0xff78bcf6,
    ]),
    _Vein(0.36, [
      0xffe6f8ff,
      0xff8cc4f0,
      0xff1c0602,
      0xffe8f0ff,
      0xffa8c4e0,
      0xff90b4d8,
      0xff78bcf6,
    ]),
    // White, up to the rust line.
    _Vein(0.94, [
      0xff080306,
      0xff1c0602,
      0xffe6f8ff,
      0xffffffff,
      0xffffffff,
      0xffc8e4fc,
      0xff78bcf6,
    ]),
    _Vein(1.01, [
      0xfff08018,
      0xff3a0c02,
      0xffd8620c,
      0xffd8620c,
      0xffd8620c,
      0xffd8620c,
      0xfff08018,
    ]),
    _Vein(1.6, [
      0xffe6f8ff,
      0xff1c0602,
      0xff7a2404,
      0xff6a2004,
      0xff7a2808,
      0xff8a6050,
      0xff8a4c0a,
    ]),
    // Blue strands.
    _Vein(1.68, [
      0xff78bcf6,
      0xffa4dcff,
      0xffa8c4f8,
      0xff78bcf6,
      0xffa4dcff,
      0xffa4dcff,
      0xffb4c4f8,
    ]),
    _Vein(2.22, [
      0xff080306,
      0xff060b20,
      0xff3e5680,
      0xff3e5680,
      0xff3e5680,
      0xff3e5680,
      0xff6c84ac,
    ]),
    // White, rust, black, white.
    _Vein(2.3, [
      0xffffffff,
      0xff80a8c8,
      0xffa4dcff,
      0xffe6f8ff,
      0xffe6f8ff,
      0xffe6f8ff,
      0xffe6f8ff,
    ]),
    _Vein(2.52, [
      0xff8a2c04,
      0xff8a2c04,
      0xff9a3408,
      0xff9a3408,
      0xffa84010,
      0xffa03808,
      0xff8a2c04,
    ]),
    _Vein(2.93, [
      0xff000000,
    ]),
    _Vein(3, [
      0xffe6f8ff,
    ]),
    _Vein(4, [
      0xffe6f8ff,
      0xffa4dcff,
      0xffa4dcff,
      0xffa4dcff,
      0xffc8e8ff,
      0xff8cb4dc,
      0xff26365a,
    ]),
  ],
);

/// The dark river: it comes in from the left in wrinkles, swings down round
/// the bend and fans out over the arch.
const _river = _Flow(
  guides: [
    [
      _P(-0.02, -0.04, 0),
      _P(0.09, -0.04, 0),
      _P(0.175, -0.04, 0),
      _P(0.31, -0.04, 0),
      _P(0.44, 0.14, 48),
      _P(0.538, 0.3, 90),
      _P(0.545, 0.448, 0),
      _P(0.71, 0.338, 0),
      _P(0.87, 0.348, 12),
      _P(1.03, 0.412, 15),
    ],
    [
      _P(-0.02, 0.082, -15),
      _P(0.095, 0.112, 35),
      _P(0.185, 0.11, -40),
      _P(0.255, 0.07, 0),
      _P(0.43, 0.18, 40),
      _P(0.512, 0.31, 88),
      _P(0.538, 0.47, 0),
      _P(0.71, 0.354, 0),
      _P(0.875, 0.43, 30),
      _P(1.03, 0.485, 10),
    ],
    [
      _P(-0.02, 0.106, -15),
      _P(0.085, 0.128, 32),
      _P(0.186, 0.161, -62),
      _P(0.258, 0.121, 0),
      _P(0.415, 0.2225, 15),
      _P(0.494, 0.32, 90),
      _P(0.53, 0.484, 3),
      _P(0.71, 0.366, 0),
      _P(0.865, 0.45, 45),
      _P(1.03, 0.535, -5),
    ],
    [
      _P(-0.02, 0.165, 0),
      _P(0.085, 0.178, -15),
      _P(0.198, 0.187, -52),
      _P(0.262, 0.142, 0),
      _P(0.405, 0.237, 13),
      _P(0.488, 0.325, 90),
      _P(0.528, 0.489, 3),
      _P(0.71, 0.371, 0),
      _P(0.857, 0.463, 48),
      _P(1.03, 0.555, -5),
    ],
    [
      _P(-0.02, 0.201, 5),
      _P(0.094, 0.202, -50),
      _P(0.202, 0.203, -40),
      _P(0.264, 0.158, 0),
      _P(0.4, 0.246, 15),
      _P(0.478, 0.325, 88),
      _P(0.525, 0.495, 3),
      _P(0.71, 0.378, 0),
      _P(0.848, 0.474, 50),
      _P(1.03, 0.58, -8),
    ],
    [
      _P(-0.02, 0.222, 5),
      _P(0.114, 0.23, -45),
      _P(0.206, 0.227, -32),
      _P(0.265, 0.183, 0),
      _P(0.393, 0.258, 15),
      _P(0.46, 0.325, 80),
      _P(0.518, 0.501, 0),
      _P(0.71, 0.383, 0),
      _P(0.842, 0.481, 50),
      _P(1.03, 0.592, -10),
    ],
    [
      _P(-0.02, 0.245, 10),
      _P(0.1, 0.263, 5),
      _P(0.205, 0.245, -28),
      _P(0.267, 0.201, 0),
      _P(0.384, 0.268, 15),
      _P(0.44, 0.335, 70),
      _P(0.5, 0.526, 15),
      _P(0.71, 0.389, 0),
      _P(0.838, 0.488, 52),
      _P(1.03, 0.605, -12),
    ],
  ],
  veins: [
    _Vein(0, [
      0xffe0600c,
      0xff7c98c8,
      0xff3e5680,
      0xff182440,
      0xff060b20,
      0xff080306,
      0xff101c3e,
      0xff26365a,
      0xff26365a,
      0xff26365a,
    ]),
    _Vein(0.4, [
      0xffc85008,
      0xff78b0f0,
      0xff4c5c84,
      0xff3e5680,
      0xff26365a,
      0xff101c3e,
      0xff101c3e,
      0xff060b20,
      0xff3e5680,
      0xff5aa4ec,
    ]),
    _Vein(0.64, [
      0xff4a1402,
      0xff182440,
      0xff141c36,
      0xff0c1430,
      0xff060b20,
      0xff060b20,
      0xff060b20,
      0xff080306,
      0xff26365a,
      0xff3e5680,
    ]),
    _Vein(0.76, [
      0xff2a1010,
      0xff7c98c8,
      0xff7c90b8,
      0xff5c74a4,
      0xff26365a,
      0xff101c3e,
      0xff26365a,
      0xff101c3e,
      0xff3e5680,
      0xff5aa4ec,
    ]),
    _Vein(0.95, [
      0xff280800,
      0xff060b20,
      0xff060b20,
      0xff060b20,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff080306,
      0xff060b20,
      0xff060b20,
    ]),
    // Dim strands on black.
    _Vein(1.4, [
      0xff6c84ac,
      0xff3e5680,
      0xff26365a,
      0xff6c84ac,
      0xff3e5680,
      0xff5c3c2c,
      0xff3e5680,
      0xff26365a,
      0xff5aa4ec,
      0xff78bcf6,
    ]),
    _Vein(1.88, [
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff060b20,
      0xff060b20,
    ]),
    // The brightest line.
    _Vein(2, [
      0xff5aa4ec,
      0xff78bcf6,
      0xffa4dcff,
      0xffe6f8ff,
      0xff78bcf6,
      0xff78bcf6,
      0xffa4dcff,
      0xff5aa4ec,
      0xffa4dcff,
      0xff78bcf6,
    ]),
    _Vein(2.22, [
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff060b20,
      0xff101c3e,
    ]),
    _Vein(3, [
      0xff5a1802,
      0xff3a0e02,
      0xff6c84ac,
      0xff3e5680,
      0xff3e5680,
      0xff26365a,
      0xff6c84ac,
      0xff5c3c2c,
      0xff6c84ac,
      0xffb4c4f8,
    ]),
    _Vein(3.75, [
      0xff280800,
      0xff280800,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff280800,
      0xff5a1802,
      0xff5c3c2c,
      0xff5c3c2c,
    ]),
    // The orange line.
    _Vein(4, [
      0xffff8c1c,
      0xffffc070,
      0xffa03804,
      0xff6a1c04,
      0xff6a1c04,
      0xffa03804,
      0xfff08018,
      0xfff0c8a8,
      0xffb4680c,
      0xffb4c4f8,
    ]),
    _Vein(4.2, [
      0xffa898c8,
      0xff5c5480,
      0xff101428,
      0xff000000,
      0xff000000,
      0xff000000,
      0xff5a1802,
      0xffd8620c,
      0xff8a4c0a,
      0xffb4680c,
    ]),
    // The lower edge.
    _Vein(5.7, [
      0xff101c3e,
      0xff101c3e,
      0xff182440,
      0xff101c3e,
      0xff101c3e,
      0xff101c3e,
      0xffd8e8fc,
      0xff8a2c04,
      0xff6a3408,
      0xffb4680c,
    ]),
  ],
);

/// The pale pool at the top right, down to the orange vein and the hairlines
/// over the arch.
const _sky = _Flow(
  guides: [
    [
      _P(0.355, -0.03, 75),
      _P(0.408, 0.1, 60),
      _P(0.436, 0.137, 45),
      _P(0.5345, 0.29, 90),
      _P(0.55, 0.461, 0),
      _P(0.71, 0.351, 0),
      _P(1.03, 0.448, 25),
    ],
    [
      _P(0.42, -0.03, 42),
      _P(0.55, 0.122, 35, before: 0.35, after: 0.5),
      _P(0.512, 0.15, 62, before: 0.5),
      _P(0.5595, 0.27, 95),
      _P(0.566, 0.437, 0),
      _P(0.71, 0.3425, 0),
      _P(1.03, 0.424, 20),
    ],
    [
      _P(0.462, -0.03, 38),
      _P(0.563, 0.121, 60),
      _P(0.545, 0.148, 60),
      _P(0.572, 0.27, 95),
      _P(0.572, 0.426, 0),
      _P(0.71, 0.336, 0),
      _P(1.03, 0.41, 20),
    ],
    [
      _P(0.52, -0.03, 45),
      _P(0.63, 0.085, 30),
      _P(0.692, 0.148, 75),
      _P(0.715, 0.205, 65),
      _P(0.755, 0.255, 35),
      _P(0.86, 0.302, 20),
      _P(1.03, 0.312, -5),
    ],
    [
      _P(0.655, -0.03, 50),
      _P(0.745, 0.055, 45),
      _P(0.783, 0.12, 85),
      _P(0.81, 0.175, 45),
      _P(0.865, 0.208, 30),
      _P(0.91, 0.25, 30),
      _P(1.03, 0.262, 0),
    ],
    [
      _P(0.735, -0.03, 50),
      _P(0.785, 0.055, 75),
      _P(0.8, 0.125, 88),
      _P(0.828, 0.175, 45),
      _P(0.89, 0.2, 35),
      _P(0.917, 0.245, 50),
      _P(1.03, 0.25, 0),
    ],
    [
      _P(0.9, -0.03, 0),
      _P(0.96, -0.03, 0),
      _P(1.03, -0.03, 45),
      _P(1.03, 0.04, 90),
      _P(1.03, 0.09, 90),
      _P(1.03, 0.14, 90),
      _P(1.03, 0.18, 90),
    ],
  ],
  veins: [
    _Vein(0, [
      0xff8a4c0a,
      0xffa05c18,
      0xff3e5680,
      0xff3e5680,
      0xff3e5680,
      0xff3e5680,
      0xff3e5680,
    ]),
    _Vein(0.7, [
      0xfff0c8a8,
      0xfff4dcd0,
      0xffd8d0f4,
      0xffd4dcfc,
      0xffc4ccfa,
      0xffd4dcfc,
      0xffd4dcfc,
    ]),
    // The orange vein.
    _Vein(1, [
      0xffa04808,
      0xffd8620c,
      0xffd8620c,
      0xffb87848,
      0xff9c6a70,
      0xff6a4858,
      0xff6a4858,
    ]),
    _Vein(1.3, [
      0xfff0c8a8,
      0xff5090cc,
      0xffc8ccf8,
      0xffd4dcfc,
      0xffd4dcfc,
      0xffd4dcfc,
      0xffd4dcfc,
    ]),
    // The second hairline.
    _Vein(2, [
      0xffd8620c,
      0xff90a8e0,
      0xffa098cc,
      0xffb8a4cc,
      0xffa08098,
      0xff7a5868,
      0xff7a5868,
    ]),
    _Vein(2.12, [
      0xff4c90d0,
      0xffa8c8f4,
      0xffc8d0fc,
      0xffd0dcfc,
      0xffb4d0fa,
      0xffb0ccfa,
      0xffc4d4fc,
    ]),
    // The blue band.
    _Vein(3, [
      0xff5ca8e4,
      0xff549ce0,
      0xff4a90dc,
      0xff4488d4,
      0xff4c98dc,
      0xff4c98e0,
      0xff64b0f0,
    ]),
    _Vein(4.93, [
      0xffb4ecff,
      0xffb4e8ff,
      0xffa8e4ff,
      0xffa0e0ff,
      0xffa8e0fc,
      0xffb4e4fc,
      0xffb4e4fc,
    ]),
    // A lilac line, up to the white corner.
    _Vein(5, [
      0xffc0b8ec,
      0xffb8b8f0,
      0xffc0b8ec,
      0xffc4b4e8,
      0xffc8b4e8,
      0xffd0b8e4,
      0xffd0b8e4,
    ]),
    _Vein(5.06, [
      0xffa4ccf8,
      0xffd4dcfc,
      0xffdce0fc,
      0xffdcd8fc,
      0xffe4d8f8,
      0xffe4d8f8,
      0xffe4d8f8,
    ]),
    _Vein(6, [
      0xff7ccaf8,
      0xffd8f8ff,
      0xffffffff,
      0xffffffff,
      0xffe6f8ff,
      0xff8cc4f4,
      0xffc8ecff,
    ]),
  ],
);
