import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

/// The grain of every mesh of the example.
const stormfrontGrain = OMeshGrain(
  amount: 0.014,
  scatter: 1.1,
  shadows: 0.5,
  midtones: 0.4,
  highlights: 0.1,
);

/// The defaults of the knobs. At these values the embers are as hot, and the
/// cloud and the shore are where, the points below say.
const _emberHeat = 0.7;
const _cloudHeight = 0.39;
const _shoreDepth = 0.7;

final GalleryEntry stormfrontEntry = stillLayers(
  'Stormfront',
  'Eight stacked meshes: sky and water, a cloud, its shade, two weaves of '
      'strands, then wisps, glints and sparks.',
  (k) => [
    _ground(k[2]),
    _cloud(k[1]),
    _storm(),
    _veil(k[0]),
    _band(k[2]),
    _wisps(),
    _glints(k[2]),
    _sparks(k[0]),
  ],
  aspect: 1232 / 928,
  knobs: const [
    Knob('Embers', _emberHeat),
    Knob('Cloud', _cloudHeight),
    Knob('Shore', _shoreDepth),
  ],
);

/// A mesh whose rows are smooth curves through their points; the columns run
/// straight from row to row. At the columns that [corner] picks, the rows
/// make a sharp turn. [ground] fills the box where the mesh does not reach.
OMeshRect _weave(
  List<List<Offset>> rows,
  Color Function(int row, int col) color, {
  bool Function(int col)? corner,
  OMeshColorSpace? space,
  Color? ground,
}) {
  final cols = rows.first.length;
  OVertex third(Offset a, Offset b) =>
      OVertex(lerpD(a.dx, b.dx, 1 / 3), lerpD(a.dy, b.dy, 1 / 3));
  return OMeshRect(
    width: cols,
    height: rows.length,
    colorSpace: space,
    backgroundColor: ground,
    vertices: [
      for (var r = 0; r < rows.length; r++)
        for (var c = 0; c < cols; c++)
          () {
            final p = rows[r][c];
            final before = rows[r][c == 0 ? 0 : c - 1];
            final after = rows[r][c == cols - 1 ? c : c + 1];
            final run = after - before;
            final east = (after.dx - p.dx) / 3;
            final west = (p.dx - before.dx) / 3;
            final turns = corner?.call(c) ?? false;
            final slope = turns ? 0.0 : run.dy / run.dx;
            return BezierOVertex(
              p.dx,
              p.dy,
              north: r == 0 ? null : third(p, rows[r - 1][c]),
              east: turns
                  ? third(p, after)
                  : OVertex(p.dx + east, p.dy + slope * east),
              south: r == rows.length - 1 ? null : third(p, rows[r + 1][c]),
              west: turns
                  ? third(p, before)
                  : OVertex(p.dx - west, p.dy - slope * west),
            );
          }(),
    ],
    colors: [
      for (var r = 0; r < rows.length; r++)
        for (var c = 0; c < cols; c++) color(r, c),
    ],
  );
}

List<Offset> _row(List<double> xs, List<double> ys) =>
    [for (var i = 0; i < xs.length; i++) Offset(xs[i], ys[i])];

/// Slides point [c] of a row along the row, by [reach] at most, so the
/// points of neighboring rows do not line up. The ends stay put.
Offset _slide(List<double> xs, List<double> ys, int r, int c, double reach) {
  if (c == 0 || c == xs.length - 1) return Offset(xs[c], ys[c]);
  final by = reach * const [-1.0, 0.35, -0.35, 1.0][(r * 5 + c * 3) % 4];
  final slope = (ys[c + 1] - ys[c - 1]) / (xs[c + 1] - xs[c - 1]);
  return Offset(xs[c] + by, ys[c] + by * slope);
}

/// How far a thin line fades out above its points.
const _fine = 0.0018;

/// A chain of small marks in one strip: each point has a place, the reach of
/// the mark below it and a color. Clear points end a mark. A mark fades out
/// over [above]; at zero it is cut off along its points, one patch high.
OMeshRect _chain(
  List<(double, double, double, int)> points, {
  double above = 0,
}) =>
    _weave(
      [
        if (above > 0)
          [for (final (x, y, _, _) in points) Offset(x, y - above)],
        [for (final (x, y, _, _) in points) Offset(x, y)],
        [for (final (x, y, reach, _) in points) Offset(x, y + reach)],
      ],
      (r, c) => fade(C(points[c].$4), r == (above > 0 ? 1 : 0) ? 1 : 0),
      corner: (c) => C(points[c].$4).a == 0,
      space: OMeshColorSpace.linear,
    );

/// Moves a height below the horizon up towards it as [shore] goes down from
/// [_shoreDepth], or further down as it goes up. The horizon stays put.
double _sink(double y, double shore) {
  const horizon = 0.801;
  return y < horizon ? y : horizon + (y - horizon) * lerpD(0.54, 1.2, shore);
}

/// The sky and the water in one: black at the top, a haze that brightens
/// down to the horizon and, on the right, the blue light above and below the
/// cloud. Under the horizon a bright rim bends down to the right, with the
/// dark of the water below it.
OMeshRect _ground(double shore) {
  const xs = [-0.02, 0.28, 0.4, 0.5, 0.62, 0.76, 0.9, 1.02];
  const ys = [0.2, 0.4, 0.53, 0.585, 0.64, 0.68, 0.715, 0.757];
  // How the rows over the cloud and the rows under it climb to the right.
  const crest = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, -0.02, -0.02];
  const reach = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, -0.02, -0.07];
  const tilt = [0.0, 0.0, 0.0, 0.0, 0.0, 0.012, -0.006, -0.025];
  // The water: the horizon, its rim and the dark under it.
  const water = [
    [
      (-0.02, 0.792), (0.27, 0.792), (0.4, 0.792), (0.5, 0.792), //
      (0.61, 0.792), (0.75, 0.792), (0.89, 0.792), (1.02, 0.792),
    ],
    [
      (-0.02, 0.801), (0.25, 0.801), (0.39, 0.801), (0.51, 0.8), //
      (0.61, 0.8), (0.745, 0.822), (0.885, 0.87), (1.02, 0.9),
    ],
    [
      (-0.02, 0.826), (0.23, 0.826), (0.39, 0.826), (0.53, 0.823), //
      (0.625, 0.838), (0.755, 0.9), (0.885, 0.946), (1.02, 0.967),
    ],
  ];
  // Where the columns stand halfway down the dark and at the bottom.
  const lean = [
    [-0.02, 0.21, 0.42, 0.585, 0.67, 0.78, 0.89, 1.02],
    [-0.02, 0.2, 0.42, 0.6, 0.72, 0.8, 0.9, 1.02],
  ];
  const colors = [
    [
      0x181411, 0x181411, 0x181411, 0x181411, 0x181411, 0x181411, //
      0x181411, 0x181411,
    ],
    [
      0x1a1b25, 0x1a1a20, 0x19191c, 0x18181a, 0x19191b, 0x1b1b25, //
      0x212846, 0x29345e,
    ],
    [
      0x28315a, 0x232b50, 0x222849, 0x222947, 0x222846, 0x22243d, //
      0x1d202e, 0x1f2438,
    ],
    [
      0x3f4d80, 0x3f4b7e, 0x3a4778, 0x3d4776, 0x3b4573, 0x282f54, //
      0x2b355f, 0x455389,
    ],
    [
      0x5f73af, 0x7f8ac2, 0x8d8fbd, 0x8f8ab6, 0x6a71a8, 0x4a5990, //
      0x697ec0, 0x6e86cc,
    ],
    [
      0x7d94d4, 0xc3b8e0, 0xe6d8f2, 0x9fa2d2, 0x6d86c4, 0x7c97da, //
      0x8dabf2, 0x92b2fa,
    ],
    [
      0x9cb0ef, 0xf4e6fb, 0xf0e2f8, 0x8a9ad0, 0x596caa, 0xa0bcfd, //
      0xa8c7fe, 0xa9cafd,
    ],
    [
      0xb6c2fc, 0xeddffc, 0xb4b0de, 0xb0bbf4, 0xbecafe, 0xbacafe, //
      0xb8d0fe, 0xb8d5fe,
    ],
    [
      0xb0bffc, 0xe2caea, 0xdfcbea, 0xa4a6d8, 0x98a6e2, 0xb2c9fe, //
      0xb6d4fe, 0xb8dafe,
    ],
    [
      0xa4b7f8, 0xc4b4e0, 0xe2cbe4, 0x6c74ac, 0x7f93d6, 0xaec4fd, //
      0xcad8fe, 0xd6dafe,
    ],
    [
      0x8193d0, 0xa29ecb, 0xc6b2cd, 0x4e5482, 0x3f4a77, 0x5e6aa0, //
      0x7c8eca, 0x8c9edc,
    ],
    [
      0x5265a2, 0x5c68a3, 0x5f679b, 0x465080, 0x38426e, 0x46517f, //
      0x6574ae, 0x7b8dca,
    ],
    [
      0x2f4076, 0x31417a, 0x2d3b6e, 0x2a3768, 0x2d3966, 0x37426f, //
      0x44528a, 0x5668a4,
    ],
  ];
  // The bright corner goes dark as the shore rises, behind a wide edge.
  final risen = ((_shoreDepth - shore) / _shoreDepth).clamp(0.0, 1.0);
  double under(double x, double y) =>
      _sink(y, shore) + 0.08 * risen * smooth((x - 0.6) / 0.3);
  return _weave(
    [
      for (var r = 0; r < ys.length; r++)
        _row(xs, [
          for (var i = 0; i < xs.length; i++)
            ys[r] + (r > 1 ? tilt : (r == 1 ? crest : reach))[i],
        ]),
      for (final row in water.take(2))
        [for (final (x, y) in row) Offset(x, _sink(y, shore))],
      [for (final (x, y) in water[2]) Offset(x, under(x, y))],
      [
        for (var i = 0; i < xs.length; i++)
          Offset(
            lean[0][i],
            lerpD(under(water[2][i].$1, water[2][i].$2), 1.04, 0.33),
          ),
      ],
      _row(lean[1], List.filled(xs.length, 1.06)),
    ],
    (r, c) => mix(
      C(0xff000000 | colors[r][c]),
      mix(const C(0xff364272), const C(0xff6474b0), 4 * (xs[c] - 0.8)),
      r < ys.length + 2 ? 0 : 0.75 * risen * smooth((xs[c] - 0.55) / 0.35),
    ),
    ground: const C(0xff181411),
  );
}

/// The lumpy top of the cloud, cut out against the blue light behind it,
/// with a smoky shoulder that leads down to the front. The columns lean, so
/// the smoke in the body climbs to the right.
OMeshRect _cloud(double height) {
  // How far the top of the cloud moves up; its shoulder stays put.
  double rise(double x) =>
      lerpD(-0.035, 0.055, height) * smooth((x - 0.6) / 0.25);
  double lean(double x) => smooth((x - 0.62) / 0.12);
  // The height of the edge without its lumps.
  double hill(double x) =>
      lerpD(0.6, 0.438, smooth((x - 0.6) / 0.25)) +
      0.06 * smooth((x - 0.93) / 0.2);
  // One column each: x, the height of the edge, how soft it is, and the
  // colors of the light outside, the rim, the body and the foot.
  const columns = [
    (0.62, 0.6, 0.03, 0x00303a66, 0x00303a66, 0x00303a66, 0x00303a66),
    (0.7, 0.53, 0.04, 0x40252b4c, 0x80282c4c, 0xf02a2c4a, 0x00242844),
    (0.77, 0.471, 0.036, 0xff1e2135, 0xff1b1f33, 0xff232640, 0x002b3560),
    (0.833, 0.4475, 0.03, 0xff232a4a, 0xff1a1e2e, 0xff1d2033, 0x00252f58),
    (0.843, 0.4385, 0.014, 0xff242c4f, 0xff1a1e2e, 0xff1c1f31, 0x00222c50),
    (0.872, 0.433, 0.024, 0xff2a3661, 0xff1a1c2a, 0xff1a1d2b, 0x00212845),
    (0.888, 0.4365, 0.013, 0xff2e3e79, 0xff1a1c2a, 0xff1a1d2b, 0x00222943),
    (0.903, 0.4435, 0.015, 0xff324383, 0xff1a1c2a, 0xff1a1d2b, 0x00232b49),
    (0.913, 0.4515, 0.007, 0xff35488b, 0xff1a1c2a, 0xff1a1d2b, 0x00252d50),
    (0.923, 0.4485, 0.016, 0xff31437f, 0xff1a1c29, 0xff1a1c29, 0x00252d50),
    (0.931, 0.4385, 0.007, 0xff2f3e77, 0xff191b27, 0xff191b28, 0x00272f55),
    (0.944, 0.4465, 0.016, 0xff2d396d, 0xff1a1c28, 0xff1b1d2a, 0x002d3963),
    (0.956, 0.446, 0.01, 0xff2c386a, 0xff1a1c28, 0xff1b1d2a, 0x00303c68),
    (0.978, 0.466, 0.026, 0xff2b3766, 0xff1b1e2c, 0xff1c202f, 0x0034427a),
    (1.13, 0.5, 0.03, 0xff27335c, 0xff1c2033, 0xff262e52, 0x005a6cab),
  ];
  // The light over the crest dims as the cloud climbs into the dark.
  final dim = height - _cloudHeight;
  // How high the light over the crest reaches: it climbs with the crest. When
  // the crest sinks, it sinks at the left and stays put at the right.
  double glow(double x, double y) => lerpD(
        y - 0.1,
        0.345 -
            (height > _cloudHeight
                ? rise(x) * 1.9
                : 1.6 * dim * 0.09 * smooth((1.05 - x) / 0.25)),
        smooth((x - 0.7) / 0.14),
      );
  return _weave(
    [
      [
        for (final (x, y, _, _, _, _, _) in columns)
          Offset(x + 0.02 * lean(x), glow(x, y)),
      ],
      [
        for (final (x, y, soft, _, _, _, _) in columns)
          Offset(x, y - rise(x) - soft),
      ],
      [for (final (x, y, _, _, _, _, _) in columns) Offset(x, y - rise(x))],
      [
        for (final (x, _, _, _, _, _, _) in columns)
          Offset(x - 0.035 * lean(x), hill(x) - rise(x) * 0.8 + 0.055),
      ],
      [
        for (final (x, _, _, _, _, _, _) in columns)
          Offset(
            x - 0.08 * lean(x),
            hill(x) + 0.12 + 0.09 * bell(x - 0.74, 0.06),
          ),
      ],
    ],
    (r, c) {
      final (_, _, _, light, rim, body, foot) = columns[c];
      return switch (r) {
        0 => fade(C(light), 0),
        1 => mix(C(light), fade(const C(0xff1c1f34), C(light).a), 1.4 * dim),
        2 => C(rim),
        3 => C(body),
        _ => C(foot),
      };
    },
    space: OMeshColorSpace.linear,
  );
}

/// The shade under the cloud: darkest under the front, then a slanted fall
/// into the pale light under it. It thins out to the left.
OMeshRect _storm() {
  // One column each: x, the middle of the edge, its softness and how solid
  // the cloud under it is.
  const columns = [
    (0.42, 0.733, 0.008, 0.0),
    (0.53, 0.697, 0.018, 1.0),
    (0.575, 0.678, 0.014, 1.0),
    (0.605, 0.652, 0.014, 1.0),
    (0.65, 0.622, 0.016, 1.0),
    (0.72, 0.606, 0.05, 1.0),
    (0.79, 0.602, 0.055, 0.9),
    (0.89, 0.57, 0.05, 0.0),
  ];
  // Where the shade starts to lift, where it is light again and the foot.
  const under = [
    [
      0.753, 0.72, 0.708, //
      0.696, 0.68, 0.664, 0.643, 0.61,
    ],
    [
      0.773, 0.762, 0.757, //
      0.75, 0.742, 0.73, 0.716, 0.68,
    ],
    [
      0.79, 0.79, 0.79, //
      0.785, 0.775, 0.77, 0.766, 0.76,
    ],
  ];
  const colors = [
    [
      0x7f86bc, 0x495b95, 0x404c7f, //
      0x2a345c, 0x1e2339, 0x212742, 0x2f3a65, 0x3f4e82,
    ],
    [
      0x989dd0, 0x586599, 0x455187, //
      0x36437a, 0x2f3b69, 0x303b68, 0x485790, 0x5a6cab,
    ],
    [
      0xb0afe3, 0xacc0fa, 0xa8bffa, //
      0xa0b9fa, 0x9ab4fa, 0x9bb8f8, 0x9cbaf9, 0x8fadf4,
    ],
    [
      0xb4b1e2, 0xa8b6f0, 0xb0c4fa, //
      0xb4c8fc, 0xb4cafe, 0xb8cefe, 0xbad0fe, 0xbcd2fe,
    ],
  ];
  return _weave(
    [
      [for (final (x, y, soft, _) in columns) Offset(x, y - soft / 2)],
      [for (final (x, y, soft, _) in columns) Offset(x, y + soft / 2)],
      for (final ys in under)
        [for (var i = 0; i < ys.length; i++) Offset(columns[i].$1, ys[i])],
    ],
    (r, c) => fade(
      C(0xff000000 | colors[r == 0 ? 0 : r - 1][c]),
      r == 0 || r > under.length ? 0 : columns[c].$4,
    ),
  );
}

/// The light, the torn front of the cloud and the air between them, woven
/// from strands that climb to the right: neighboring rows differ in color,
/// so every row reads as a thread. The rust in them cools as [glow] goes down.
OMeshRect _veil(double glow) {
  const xs = [
    0.03, 0.18, 0.28, 0.37, 0.435, 0.475, 0.515, 0.55, //
    0.585, 0.62, 0.66, 0.715,
  ];
  const ys = [
    [
      0.715, 0.71, 0.6760, 0.6676, 0.6446, 0.6354, 0.6177, //
      0.6087, 0.5995, 0.5864, 0.5687, 0.545,
    ],
    [
      0.745, 0.735, 0.7048, 0.6987, 0.6803, 0.6696, 0.6477, //
      0.645, 0.6379, 0.6211, 0.6018, 0.585,
    ],
    [
      0.75, 0.741, 0.7196, 0.7086, 0.6903, 0.6769, 0.661, //
      0.6561, 0.6463, 0.6281, 0.6094, 0.595,
    ],
    [
      0.753, 0.746, 0.7296, 0.717, 0.7003, 0.6849, 0.6699, 0.6649, //
      0.655, 0.6341, 0.6172, 0.602,
    ],
    [
      0.756, 0.751, 0.7362, 0.7280, 0.7051, 0.6954, 0.681, //
      0.6687, 0.6607, 0.6406, 0.6255, 0.609,
    ],
    [
      0.759, 0.755, 0.7422, 0.732, 0.7161, 0.7007, 0.69, 0.6767, //
      0.6702, 0.6444, 0.6321, 0.615,
    ],
    [
      0.765, 0.763, 0.7535, 0.7456, 0.7303, 0.7154, 0.7016, 0.695, //
      0.6812, 0.6599, 0.6438, 0.63,
    ],
    [
      0.768, 0.767, 0.7582, 0.7522, 0.7403, 0.7251, 0.7109, 0.7042, //
      0.6918, 0.6719, 0.6558, 0.642,
    ],
    [
      0.773, 0.774, 0.7668, 0.7633, 0.7536, 0.7407, 0.7279, 0.7227, //
      0.7118, 0.6907, 0.6738, 0.66,
    ],
  ];
  const colors = [
    // The haze over the light; at the right, the smoke.
    [
      0xa1b2ee, 0xd2cbf2, 0xc8bbe0, 0xc7bbde, 0xa8a5cf, 0x8483b1, 0x656d9e, //
      0x495387, 0x434f7e, 0x394470, 0x373e69, 0x262846,
    ],
    // The pink top of the light and the first rust.
    [
      0xcbc8f9, 0xfae0fa, 0xfde4f5, 0xfaecf8, 0xf4dcee, 0xd6b6d2, 0xc0a6c2, //
      0x7576a4, 0x737dad, 0x6f688f, 0x3c3044, 0x242841,
    ],
    // The white core. At the right, the rust at its strongest.
    [
      0xbfc6fa, 0xe4dcfb, 0xfdf2fb, 0xffffff, 0xffffff, 0xffeaf2, 0xd6aabe, //
      0x8288b5, 0x918eb9, 0xa07388, 0x553a48, 0x222641,
    ],
    // Under the core: a blue lane that meets the front.
    [
      0xbec5fb, 0xe6defd, 0xf9f0fd, 0xfdfdfe, 0xfae8f6, 0xdcb6cc, 0x9898c6, //
      0x99a6e0, 0xa2b2f0, 0x7d6885, 0x3c2c3a, 0x212541,
    ],
    [
      0xbbc4fd, 0xe7defd, 0xfcf2fe, 0xffeffd, 0xd0c1e5, 0xbdb7de, 0x94a3e1, //
      0x9dafeb, 0x8da0dc, 0x3c3f62, 0x1e2131, 0x1d2239,
    ],
    // The slate underside; the front is dark from here on.
    [
      0xb7c2fa, 0xe5dcfb, 0xf8ecfa, 0xdccdf5, 0xb7b6e6, 0x8997cd, 0x8495c5, //
      0x7080b8, 0x55639a, 0x282e4a, 0x1f243a, 0x1b223a,
    ],
    [
      0xb6c0fb, 0xdcd5f8, 0xf0d8f0, 0x999cce, 0x8f8cba, 0x535e90, 0x425187, //
      0x4f588d, 0x3e4879, 0x212945, 0x1f2742, 0x1f2744,
    ],
    [
      0xb0bdf9, 0xd2ccfa, 0xe9cceb, 0xaba6d6, 0x8088bc, 0x6573a5, 0x495789, //
      0x425081, 0x303a66, 0x282f52, 0x212949, 0x232c4c,
    ],
    // The pale air under it all.
    [
      0xb0c1fa, 0xdbd1f8, 0xdbcae9, 0xafadd9, 0x9da7de, 0xa49bc1, 0x7175a7, //
      0x57659e, 0x435083, 0x2c3763, 0x283058, 0x2b3560,
    ],
  ];
  // How much rust the embers throw on each column, and on each row.
  const across = [
    0.0, 0.0, 0.0, 0.0, 0.0, 0.15, 0.4, 0.4, 0.3, 0.9, 0.9, 0.0, //
  ];
  const down = [0.1, 0.8, 1.0, 0.6, 0.2, 0.0, 0.0, 0.0, 0.0];
  final heat = glow / _emberHeat;
  return _weave(
    [
      for (var r = 0; r < ys.length; r++)
        [for (var c = 0; c < xs.length; c++) _slide(xs, ys[r], r, c, 0.009)],
    ],
    (r, c) {
      final edge = r == 0 || r == ys.length - 1 || c == 0 || c == xs.length - 1;
      final rust = across[c] * down[r];
      return fade(
        mix(
          C(0xff000000 | colors[r][c]),
          heat > 1 ? const C(0xffff8a58) : const C(0xff4a5488),
          rust * (heat > 1 ? 1.2 * (heat - 1) : 0.8 * (1 - heat)),
        ),
        edge ? 0 : 1,
      );
    },
    space: OMeshColorSpace.linear,
  );
}

/// The band of light over the horizon, woven the same way: pale, pink and
/// blue strands that draw together near the middle and fan out to both sides.
OMeshRect _band(double shore) {
  const xs = [
    0.38, 0.45, 0.505, 0.57, 0.645, 0.715, 0.78, 0.85, //
    0.99,
  ];
  const ys = [
    [
      0.738, 0.7348, 0.7343, 0.7385, 0.748, 0.752, 0.7413, 0.7371, //
      0.735,
    ],
    [
      0.7505, 0.7484, 0.7445, 0.7488, 0.758, 0.763, 0.7564, 0.7525, //
      0.7489,
    ],
    [
      0.757, 0.7534, 0.7514, 0.7552, 0.764, 0.769, 0.7637, 0.762, //
      0.7598,
    ],
    [
      0.763, 0.7618, 0.7613, 0.763, 0.7685, 0.773, 0.7698, 0.7693, //
      0.7678,
    ],
    [
      0.769, 0.7692, 0.7697, 0.7695, 0.7726, 0.7765, 0.776, 0.7763, //
      0.7759,
    ],
    [
      0.775, 0.7762, 0.777, 0.777, 0.777, 0.779, 0.7807, 0.785, //
      0.7824,
    ],
    [
      0.785, 0.7858, 0.7899, 0.79, 0.7858, 0.787, 0.792, 0.7979, //
      0.8034,
    ],
    [
      0.79, 0.792, 0.7972, 0.8, 0.7978, 0.797, 0.801, 0.8071, //
      0.8123,
    ],
    [
      0.797, 0.7988, 0.8032, 0.807, 0.808, 0.809, 0.813, 0.82, //
      0.825,
    ],
  ];
  const colors = [
    [
      0xc4c2f5, 0x797fb0, 0x8884b2, 0x939bd4, 0x9db4f7, 0xb3cafc, 0xafc9fc, //
      0xbad2fe, 0xbad5fc,
    ],
    [
      0xa5a3d2, 0xb0addc, 0xd3c0e4, 0x9daff1, 0xb2c5fe, 0xd0d2fb, 0xd2d7fc, //
      0xd8d8fb, 0xc2d5fd,
    ],
    [
      0xa7a7d6, 0xa9afe1, 0xa6b1ee, 0xc1d1fc, 0xcccefe, 0xe1defc, 0xdad9fa, //
      0xccd4fb, 0xd8dafd,
    ],
    [
      0xafb0dc, 0x9ca8e6, 0xa8bffb, 0xc6d1fb, 0xd5dbf6, 0xe2ebff, 0xd9d9fe, //
      0xd9dafd, 0xd5d9fb,
    ],
    [
      0xbfb7e1, 0xacbaf8, 0xa6bafd, 0xb7cffd, 0xc7d9fd, 0xfff7fd, 0xeee3fa, //
      0xd4d6fb, 0xcbd9fa,
    ],
    [
      0xe8d5f5, 0xadaedd, 0x8ea6e2, 0x9db4f5, 0xd6e0fa, 0xe5e0fd, 0xfde8ff, //
      0xe7dbfb, 0xcad7fa,
    ],
    [
      0xe3d2f5, 0xa9a7d6, 0xd6bcdb, 0xb4bbf0, 0xb4b6f7, 0xcecef6, 0xb9c7ff, //
      0xc6d1fc, 0xd2dbfb,
    ],
    [
      0xe4d1f1, 0xada9da, 0x7582bc, 0x6e84c1, 0xa8bbfa, 0xb8ccfc, 0xb1ccfa, //
      0xb9d0fa, 0xc4d8fd,
    ],
    [
      0xe6d3ee, 0x848bc2, 0x7184bf, 0x677bb9, 0x7894d8, 0xc3d5fd, 0xc1d4fd, //
      0xc3dafc, 0xc6dcfd,
    ],
  ];
  return _weave(
    [
      for (var r = 0; r < ys.length; r++)
        [
          for (var c = 0; c < xs.length; c++)
            () {
              final p = _slide(xs, ys[r], r, c, 0.018);
              return Offset(p.dx, _sink(p.dy, shore));
            }(),
        ],
    ],
    (r, c) => fade(
      C(0xff000000 | colors[r][c]),
      r == 0 || r == ys.length - 1 || c == 0 || c == xs.length - 1 ? 0 : 1,
    ),
    space: OMeshColorSpace.linear,
  );
}

/// The torn edges of the light: pink wisps along its top, slate strands that
/// cut into its underside and warm glints between them.
OMeshRect _wisps() => _chain(
      const [
        // Pink wisps along the top.
        (0.402, 0.6845, 0.002, 0x00ffeef4),
        (0.42, 0.676, 0.004, 0x78ffeef4),
        (0.4365, 0.6715, 0.002, 0x00ffdce4),
        (0.456, 0.6625, 0.005, 0x98ffdce4),
        (0.4685, 0.6565, 0.002, 0x00ffe4ee),
        (0.485, 0.6445, 0.007, 0x58ffe4ee),
        (0.494, 0.637, 0.002, 0x00f0c8d8),
        (0.513, 0.6605, 0.002, 0x00f0a090),
        (0.488, 0.6735, 0.004, 0x90ffbcb0),
        (0.463, 0.684, 0.002, 0x00ffb8a8),
        // A slate strand in the underside.
        (0.47, 0.6995, 0.002, 0x008c98cc),
        (0.425, 0.7125, 0.007, 0xb8848fc6),
        (0.345, 0.7315, 0.002, 0x009c9ccc),
        // The torn edge under it: slate and warm glints by turns.
        (0.426, 0.7295, 0.002, 0x00ffeee8),
        (0.409, 0.733, 0.003, 0xd8ffe4e8),
        (0.389, 0.7385, 0.006, 0xa06874a8),
        (0.353, 0.7465, 0.003, 0xc8ffd0d4),
        (0.338, 0.751, 0.006, 0x908084b4),
        (0.316, 0.7535, 0.004, 0x90ffccd2),
        (0.292, 0.7565, 0.002, 0x00ffc4b4),
        // A glint at the left.
        (0.173, 0.761, 0.002, 0x00ffe4d8),
        (0.146, 0.7598, 0.003, 0xa8fff0f4),
        (0.128, 0.7605, 0.002, 0x00ffe4d8),
      ],
      above: _fine,
    );

/// Thin strands of the band over the horizon and, at the right, the bright
/// line on the water with fainter ones above it.
OMeshRect _glints(double shore) {
  const points = [
    // The bright line on the water and the thread that leads to it.
    (0.775, 0.841, 0.002, 0x00ffeef8),
    (0.838, 0.853, 0.005, 0x68ffeef8),
    (0.885, 0.8552, 0.014, 0xa8fff4fa),
    (0.965, 0.8605, 0.029, 0xfffff6fa),
    (1.17, 0.88, 0.02, 0x00fffafd),
    // A faint strand above it.
    (1.02, 0.838, 0.002, 0x00e8f4ff),
    (0.93, 0.8285, 0.005, 0x68e8f4ff),
    (0.86, 0.8245, 0.002, 0x00e8f4ff),
    // The end of the band and a smear that climbs over it.
    (0.914, 0.7845, 0.002, 0x00ffe8e4),
    (0.888, 0.7865, 0.004, 0xd0ffeeea),
    (0.8, 0.782, 0.003, 0x00ffe8f4),
    (0.765, 0.764, 0.003, 0x00f4e0fa),
    (0.825, 0.754, 0.005, 0x90ffe4f2),
    (0.9, 0.7475, 0.002, 0x00fce0f4),
    // Strands that cross in the middle.
    (0.79, 0.7755, 0.002, 0x00fff4fc),
    (0.72, 0.775, 0.003, 0xe0fffcff),
    (0.61, 0.766, 0.003, 0xa0dceeff),
    (0.52, 0.76, 0.002, 0x00d8ecff),
    (0.56, 0.7815, 0.002, 0x00d8e4ff),
    (0.65, 0.7755, 0.004, 0xc0f0f6ff),
    (0.73, 0.7795, 0.002, 0x00f0f4ff),
    // The pink left ends.
    (0.6, 0.791, 0.002, 0x00f0e0ff),
    (0.535, 0.788, 0.004, 0xa0ffe8ee),
    (0.448, 0.7815, 0.002, 0x00f0d0e0),
    (0.448, 0.7475, 0.002, 0x00ffc8dc),
    (0.49, 0.7415, 0.004, 0xb0ffd0cc),
    (0.548, 0.744, 0.002, 0x00f0c0d0),
  ];
  return _chain(
    [
      for (final (x, y, reach, color) in points)
        (x, _sink(y, shore), reach, color),
    ],
    above: _fine,
  );
}

/// Sparks strewn along the thickness of the front, and a few in the air at
/// the left of it. They go out as [glow] goes down and swell as it goes up.
OMeshRect _sparks(double glow) {
  const points = [
    // The end of the light.
    (0.507, 0.6555, 0.002, 0x00f09c90),
    (0.516, 0.6535, 0.004, 0x70f0a098),
    (0.5215, 0.6445, 0.002, 0x00f09c90),
    (0.5265, 0.638, 0.004, 0xa0ffb4ac),
    (0.533, 0.6345, 0.002, 0x00f09c90),
    // Dim ones where the dark begins.
    (0.565, 0.6815, 0.002, 0x00a08cb4),
    (0.573, 0.6765, 0.006, 0x60a08cb4),
    (0.5815, 0.671, 0.002, 0x00a08cb4),
    // The main run.
    (0.573, 0.6645, 0.002, 0x00ffd8c8),
    (0.577, 0.6615, 0.0035, 0xb0ffdcd8),
    (0.5845, 0.6595, 0.002, 0x00ffd8d8),
    (0.578, 0.6575, 0.002, 0x00fffaf8),
    (0.582, 0.654, 0.0038, 0xb0fffaf8),
    (0.587, 0.6515, 0.002, 0x00ffc8c0),
    (0.5905, 0.6485, 0.0035, 0x70ffccc4),
    (0.5965, 0.642, 0.002, 0x00f0a090),
    (0.6015, 0.6375, 0.003, 0x60f0b0a8),
    (0.607, 0.6345, 0.002, 0x00f0b0a8),
    (0.6125, 0.6305, 0.005, 0xffffdcd0),
    (0.6165, 0.6285, 0.002, 0x00ffb8a0),
    (0.619, 0.6305, 0.004, 0x80e88878),
    (0.6235, 0.627, 0.002, 0x00ff9c80),
    (0.6285, 0.6235, 0.0055, 0xf0ffa898),
    (0.6325, 0.6225, 0.002, 0x20f07860),
    (0.6365, 0.6195, 0.004, 0xb0ff8c7c),
    (0.6425, 0.6175, 0.002, 0x00e07060),
    (0.6335, 0.614, 0.002, 0x00d88878),
    (0.6385, 0.61, 0.004, 0x60e09080),
    (0.6445, 0.606, 0.002, 0x00d86850),
    (0.6535, 0.6085, 0.002, 0x00d86850),
    (0.662, 0.605, 0.004, 0xa0ec7868),
    (0.673, 0.601, 0.002, 0x00a85448),
    (0.661, 0.6145, 0.002, 0x00a85448),
    (0.6715, 0.6105, 0.004, 0x50b05848),
    (0.682, 0.6075, 0.002, 0x00a85448),
  ];
  final heat = glow / _emberHeat;
  final swell = lerpD(0.6, 1, heat);
  return _chain([
    for (final (x, y, reach, color) in points)
      (x, y, reach * swell, fade(C(color), heat).toARGB32()),
  ]);
}
