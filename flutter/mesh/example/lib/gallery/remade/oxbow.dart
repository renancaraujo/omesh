import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const oxbowGrain = OMeshGrain(
  amount: 0.013,
  scatter: 0,
  shadows: 1,
  highlights: 0.4,
);

final GalleryEntry oxbowEntry = stillLayers(
  'Oxbow',
  'Rows of color run the width of the picture; two small see-through meshes '
      'add the light around the bend and the thread where the banks meet.',
  (k) {
    final flow = _Flow(reach: k[0] - 0.5, lens: k[1] - 0.5, haze: k[2] - 0.5);
    return [_ground(flow), _strip(_bend, flow), _strip(_thread, flow)];
  },
  knobs: const [Knob('Reach', 0.5), Knob('Lens', 0.5), Knob('Haze', 0.5)],
  aspect: 1232 / 928,
);

/// Moves the points of all the meshes together. Every value runs from -0.5 to
/// 0.5 and leaves the points where they are at 0.
class _Flow {
  const _Flow({required this.reach, required this.lens, required this.haze});

  /// How far left the bend goes.
  final double reach;

  /// How far the upper bank lifts off the lower one, right of the bend.
  final double lens;

  /// How high the blue climbs into the sky.
  final double haze;

  Offset call(double x, double y) {
    // Going left, the left edge moves out of the picture with the bend;
    // going right, it stays, the water behind the bend stretches and the
    // lower bank moves less than the bend.
    final hold = reach > 0
        ? 1.0
        : 0.8 * smooth(x / 0.2) * (1 - 0.75 * smooth((y - 0.7) / 0.2));
    final near = hold * (1 - smooth((x - 0.2) / 0.75));
    final right = smooth((x - 0.15) / 0.85);
    final bank = smooth(y / 0.55) * smooth((0.71 - y) / 0.115);
    final sky = y > 0 && y < 0.57 ? math.sin(math.pi * y / 0.57) : 0.0;
    return Offset(
      x - 0.2 * reach * near,
      y -
          (lens > 0 ? 0.1 : 0.07) * lens * right * bank -
          0.19 * haze * sky * sky,
    );
  }
}

/// The ground: rows that run from the top edge to the bottom.
OMeshRect _ground(_Flow flow) {
  final rows = [
    for (final row in _rows) _Curve(_xs, [for (final (y, _) in row) y]),
  ];
  return surface(
    cols: _xs.length,
    rows: rows.length,
    us: _xs,
    smoothColors: false,
    at: (row, u) => flow(u, rows[row](u)),
    color: (row, col, _) => _rows[row][col].$2,
  );
}

/// A small mesh through the points of [rows], each row a smooth curve.
OMeshRect _strip(List<List<(double, double, Color)>> rows, _Flow flow) {
  final cols = rows.first.length;
  final us = [for (var i = 0; i < cols; i++) i / (cols - 1)];
  final xs = [
    for (final row in rows) _Curve(us, [for (final (x, _, _) in row) x]),
  ];
  final ys = [
    for (final row in rows) _Curve(us, [for (final (_, y, _) in row) y]),
  ];
  return surface(
    cols: cols,
    rows: rows.length,
    us: us,
    smoothColors: false,
    at: (row, u) => flow(xs[row](u), ys[row](u)),
    color: (row, col, _) => rows[row][col].$3,
  );
}

/// A smooth curve through the points ([xs], [ys]).
class _Curve {
  _Curve(this.xs, this.ys)
      : slopes = [
          for (var i = 0; i < xs.length; i++) _slope(xs, ys, i),
        ];

  final List<double> xs;
  final List<double> ys;
  final List<double> slopes;

  /// The slope at a point, from the points on either side.
  static double _slope(List<double> xs, List<double> ys, int i) {
    double chord(int a) => (ys[a + 1] - ys[a]) / (xs[a + 1] - xs[a]);
    if (i == 0) return chord(0);
    if (i == xs.length - 1) return chord(i - 1);
    final before = xs[i] - xs[i - 1];
    final after = xs[i + 1] - xs[i];
    return (chord(i - 1) * after + chord(i) * before) / (before + after);
  }

  double call(double x) {
    var i = 0;
    while (i < xs.length - 2 && x > xs[i + 1]) {
      i++;
    }
    final w = xs[i + 1] - xs[i];
    final t = (x - xs[i]) / w;
    // Past the ends the curve goes on straight.
    if (t < 0) return ys[i] + slopes[i] * (x - xs[i]);
    if (t > 1) return ys[i + 1] + slopes[i + 1] * (x - xs[i + 1]);
    final s = 1 - t;
    return s * s * s * ys[i] +
        3 * s * s * t * (ys[i] + slopes[i] * w / 3) +
        3 * s * t * t * (ys[i + 1] - slopes[i + 1] * w / 3) +
        t * t * t * ys[i + 1];
  }
}

/// Where the columns of the ground stand.
const _xs = <double>[
  0,
  0.1,
  0.18,
  0.25,
  0.34,
  0.43,
  0.53,
  0.61,
  0.69,
  0.76,
  0.86,
  1,
];

/// The rows of the ground, top to bottom: a height and a color a column.
const _rows = <List<(double, Color)>>[
  // The top of the frame.
  [
    (-0.01, C(0xff030303)),
    (-0.01, C(0xff030303)),
    (-0.01, C(0xff030303)),
    (-0.01, C(0xff030303)),
    (-0.01, C(0xff030303)),
    (-0.01, C(0xff030303)),
    (-0.01, C(0xff060706)),
    (-0.01, C(0xff060706)),
    (-0.01, C(0xff060706)),
    (-0.01, C(0xff060706)),
    (-0.01, C(0xff060706)),
    (-0.01, C(0xff060706)),
  ],
  // The first trace of blue.
  [
    (0.361, C(0xff070a0e)),
    (0.347, C(0xff080a0e)),
    (0.326, C(0xff080a0e)),
    (0.29, C(0xff070c0e)),
    (0.27, C(0xff060a0e)),
    (0.24, C(0xff070b0e)),
    (0.221, C(0xff070a0e)),
    (0.179, C(0xff08090e)),
    (0.162, C(0xff08090e)),
    (0.127, C(0xff080a0e)),
    (0.087, C(0xff070b0e)),
    (0.055, C(0xff080a0e)),
  ],
  // Night blue.
  [
    (0.519, C(0xff11162e)),
    (0.475, C(0xff10152f)),
    (0.453, C(0xff10162e)),
    (0.431, C(0xff10162e)),
    (0.403, C(0xff11172e)),
    (0.371, C(0xff12172f)),
    (0.34, C(0xff11162f)),
    (0.31, C(0xff12182f)),
    (0.284, C(0xff12172f)),
    (0.262, C(0xff12172f)),
    (0.231, C(0xff11172e)),
    (0.198, C(0xff12172e)),
  ],
  // The haze.
  [
    (0.575, C(0xff131c3b)),
    (0.527, C(0xff1a224f)),
    (0.5, C(0xff19214e)),
    (0.518, C(0xff253473)),
    (0.492, C(0xff273573)),
    (0.461, C(0xff253472)),
    (0.427, C(0xff253474)),
    (0.402, C(0xff253573)),
    (0.379, C(0xff253472)),
    (0.359, C(0xff243473)),
    (0.331, C(0xff253472)),
    (0.299, C(0xff253571)),
  ],
  // Deep blue.
  [
    (0.605, C(0xff141d3e)),
    (0.562, C(0xff202d66)),
    (0.55, C(0xff2e3b86)),
    (0.552, C(0xff4357b7)),
    (0.525, C(0xff4356b6)),
    (0.496, C(0xff4355b6)),
    (0.466, C(0xff4354b7)),
    (0.443, C(0xff4254b8)),
    (0.422, C(0xff4153b8)),
    (0.402, C(0xff4153b8)),
    (0.378, C(0xff4053b7)),
    (0.35, C(0xff4154b6)),
  ],
  // Blue.
  [
    (0.62, C(0xff161e42)),
    (0.585, C(0xff243473)),
    (0.573, C(0xff3e51af)),
    (0.571, C(0xff6484ec)),
    (0.555, C(0xff7b9bfa)),
    (0.535, C(0xff7c9afb)),
    (0.508, C(0xff7492fb)),
    (0.49, C(0xff7090fa)),
    (0.475, C(0xff7291fa)),
    (0.458, C(0xff6e8dfa)),
    (0.439, C(0xff6f8ffa)),
    (0.422, C(0xff7796fa)),
  ],
  // Pale blue.
  [
    (0.63, C(0xff161e45)),
    (0.6, C(0xff28397d)),
    (0.588, C(0xff4a60c2)),
    (0.575, C(0xff7393f7)),
    (0.564, C(0xff97b6fc)),
    (0.547, C(0xff92b2fc)),
    (0.531, C(0xff94b0fc)),
    (0.516, C(0xff94adfc)),
    (0.502, C(0xff96adfc)),
    (0.491, C(0xff95adfd)),
    (0.475, C(0xff97aefb)),
    (0.452, C(0xff96adfc)),
  ],
  // Ice.
  [
    (0.64, C(0xff192146)),
    (0.615, C(0xff2a3a80)),
    (0.6, C(0xff4a60c2)),
    (0.587, C(0xff99b8f8)),
    (0.576, C(0xffb3d2fc)),
    (0.566, C(0xffb4d3fb)),
    (0.556, C(0xffafcffa)),
    (0.55, C(0xffb3d2fb)),
    (0.545, C(0xffbad7fb)),
    (0.535, C(0xffbcd8fa)),
    (0.525, C(0xffc2dcfa)),
    (0.515, C(0xffcadff9)),
  ],
  // Near white.
  [
    (0.645, C(0xff192148)),
    (0.6225, C(0xff29387d)),
    (0.606, C(0xff4a60c2)),
    (0.5935, C(0xffb2c8fa)),
    (0.5815, C(0xffc0d6fb)),
    (0.575, C(0xffc3d9fa)),
    (0.57, C(0xffc1d9fb)),
    (0.568, C(0xffc9dcfa)),
    (0.567, C(0xffd8defc)),
    (0.565, C(0xffe1e2fd)),
    (0.562, C(0xffe8e7fd)),
    (0.552, C(0xffefeffc)),
  ],
  // The crest of the upper arm.
  [
    (0.65, C(0xff19224b)),
    (0.63, C(0xff28377a)),
    (0.612, C(0xff4a60c2)),
    (0.6, C(0xffcbd9fc)),
    (0.589, C(0xffd1ddfb)),
    (0.584, C(0xffd3dafb)),
    (0.583, C(0xffdad7fd)),
    (0.587, C(0xffe2cdf9)),
    (0.588, C(0xffedcff0)),
    (0.59, C(0xfff5d1ec)),
    (0.592, C(0xfff7dced)),
    (0.596, C(0xfff8e9fb)),
  ],
  // Its pink edge.
  [
    (0.655, C(0xff1b214c)),
    (0.64, C(0xff263574)),
    (0.622, C(0xff4a60c2)),
    (0.611, C(0xffc7cffa)),
    (0.601, C(0xffc4c8fb)),
    (0.594, C(0xffc9c7fc)),
    (0.596, C(0xffbeb6f3)),
    (0.598, C(0xffc7b4ec)),
    (0.6, C(0xffd6b7e1)),
    (0.603, C(0xffe1b9dc)),
    (0.607, C(0xfff0bfdb)),
    (0.618, C(0xfff4c3d8)),
  ],
  // Rose dusk.
  [
    (0.66, C(0xff1b214e)),
    (0.65, C(0xff243570)),
    (0.633, C(0xff4a60c2)),
    (0.623, C(0xffa2b8fa)),
    (0.615, C(0xff8596f2)),
    (0.612, C(0xff7e88dc)),
    (0.612, C(0xff7e83d1)),
    (0.614, C(0xff8381c4)),
    (0.618, C(0xff8a81bc)),
    (0.622, C(0xff9684bb)),
    (0.627, C(0xffa98cbe)),
    (0.64, C(0xffad90b8)),
  ],
  // Violet dusk.
  [
    (0.67, C(0xff1b244f)),
    (0.66, C(0xff23356c)),
    (0.645, C(0xff4a60bc)),
    (0.637, C(0xff6c8cf0)),
    (0.633, C(0xff536ec2)),
    (0.634, C(0xff44599b)),
    (0.639, C(0xff3c4d87)),
    (0.645, C(0xff3c457c)),
    (0.652, C(0xff3e4373)),
    (0.657, C(0xff444675)),
    (0.667, C(0xff4a4675)),
    (0.684, C(0xff4f4a79)),
  ],
  // The dark of the lens.
  [
    (0.68, C(0xff1c2553)),
    (0.67, C(0xff26336c)),
    (0.658, C(0xff4558ac)),
    (0.654, C(0xff5f7fde)),
    (0.657, C(0xff4a66b4)),
    (0.668, C(0xff3c5197)),
    (0.665, C(0xff2d3f72)),
    (0.667, C(0xff2a3664)),
    (0.676, C(0xff28325d)),
    (0.684, C(0xff2a315a)),
    (0.703, C(0xff252f57)),
    (0.711, C(0xff2f365f)),
  ],
  // Just above the rim.
  [
    (0.69, C(0xff1b2854)),
    (0.68, C(0xff26336c)),
    (0.669, C(0xff4356a8)),
    (0.672, C(0xff6080de)),
    (0.687, C(0xff6587e1)),
    (0.6945, C(0xff607fd6)),
    (0.6995, C(0xff465ba5)),
    (0.695, C(0xff2d3f73)),
    (0.702, C(0xff283563)),
    (0.718, C(0xff2d3c6c)),
    (0.7185, C(0xff27325e)),
    (0.7205, C(0xff2b325b)),
  ],
  // The lower rim of the lens.
  [
    (0.7, C(0xff1d2a57)),
    (0.7, C(0xff273970)),
    (0.7, C(0xff3f53a0)),
    (0.706, C(0xff6686e6)),
    (0.697, C(0xff80a1f7)),
    (0.6995, C(0xff7ca0f5)),
    (0.7035, C(0xff516bb9)),
    (0.7093, C(0xff405797)),
    (0.7135, C(0xff324581)),
    (0.7275, C(0xff3c4c8a)),
    (0.7255, C(0xff2e396f)),
    (0.728, C(0xff2c3161)),
  ],
  // The line that rides on.
  [
    (0.77, C(0xff39488b)),
    (0.76, C(0xff3e51a2)),
    (0.75, C(0xff576ccb)),
    (0.735, C(0xff6e8fea)),
    (0.722, C(0xffb1cefc)),
    (0.717, C(0xff97b9f7)),
    (0.7205, C(0xff7c9ae5)),
    (0.726, C(0xff6c7dc4)),
    (0.7325, C(0xff6a74b6)),
    (0.7318, C(0xff596cb0)),
    (0.7295, C(0xff40518d)),
    (0.7325, C(0xff2c3b69)),
  ],
  // Pool blue.
  [
    (0.81, C(0xff546ac4)),
    (0.81, C(0xff728bee)),
    (0.788, C(0xff738ef1)),
    (0.78, C(0xff8ba9fa)),
    (0.752, C(0xffacc8fa)),
    (0.738, C(0xffc8e0fb)),
    (0.736, C(0xffa6bcf8)),
    (0.734, C(0xff9096d9)),
    (0.737, C(0xffada1dd)),
    (0.7355, C(0xff60598b)),
    (0.7345, C(0xff33457a)),
    (0.739, C(0xff314177)),
  ],
  // Pool ice.
  [
    (0.852, C(0xff84a1f8)),
    (0.845, C(0xffabc5fb)),
    (0.83, C(0xffb2c9fd)),
    (0.825, C(0xffc1dafd)),
    (0.808, C(0xffc4ddfb)),
    (0.753, C(0xffdef0fc)),
    (0.743, C(0xffbdccfc)),
    (0.7378, C(0xffa19cda)),
    (0.7382, C(0xffae9dd7)),
    (0.7375, C(0xff645988)),
    (0.7385, C(0xff363f79)),
    (0.747, C(0xff323d71)),
  ],
  // The crest of the pool.
  [
    (0.885, C(0xffa3befb)),
    (0.87, C(0xffc8dafc)),
    (0.853, C(0xffdfe9fc)),
    (0.843, C(0xffe9effc)),
    (0.827, C(0xffdde4fe)),
    (0.779, C(0xffd6e6fd)),
    (0.751, C(0xffd6d7fc)),
    (0.7425, C(0xffaba3e4)),
    (0.7395, C(0xffae9acf)),
    (0.7395, C(0xff615685)),
    (0.743, C(0xff363f6f)),
    (0.755, C(0xff2a3665)),
  ],
  // Its pale core.
  [
    (0.912, C(0xffa6bbfc)),
    (0.888, C(0xffc5d2fd)),
    (0.871, C(0xffe0e2fe)),
    (0.856, C(0xffeae6fc)),
    (0.843, C(0xffcfc6f9)),
    (0.797, C(0xffcad9fd)),
    (0.76, C(0xffc4c6fc)),
    (0.7472, C(0xffa4a1e2)),
    (0.741, C(0xff9882b5)),
    (0.741, C(0xff5a4f7e)),
    (0.7465, C(0xff353c6a)),
    (0.76, C(0xff2c3461)),
  ],
  // Its lilac edge.
  [
    (0.94, C(0xff95a8f8)),
    (0.912, C(0xffaab8fc)),
    (0.89, C(0xffb9c1fd)),
    (0.871, C(0xffc3c5fa)),
    (0.853, C(0xffa3a0e2)),
    (0.811, C(0xffb9b9f7)),
    (0.77, C(0xffb4b5f7)),
    (0.752, C(0xff9ea0e0)),
    (0.7425, C(0xff836b9c)),
    (0.7425, C(0xff534878)),
    (0.75, C(0xff343965)),
    (0.765, C(0xff2f325e)),
  ],
  // Lilac dusk.
  [
    (0.97, C(0xff7386d4)),
    (0.935, C(0xff808fe0)),
    (0.909, C(0xff828edd)),
    (0.885, C(0xff8a93df)),
    (0.861, C(0xff6f79bf)),
    (0.825, C(0xff8981bf)),
    (0.786, C(0xff847bbb)),
    (0.761, C(0xff8070ac)),
    (0.7475, C(0xff675481)),
    (0.747, C(0xff47406d)),
    (0.757, C(0xff29305b)),
    (0.775, C(0xff282b55)),
  ],
  // Blue dusk.
  [
    (0.996, C(0xff5365b0)),
    (0.96, C(0xff4e5da9)),
    (0.93, C(0xff4b5ca4)),
    (0.902, C(0xff4d5da5)),
    (0.873, C(0xff425394)),
    (0.84, C(0xff444f8d)),
    (0.803, C(0xff4f5089)),
    (0.779, C(0xff48477d)),
    (0.757, C(0xff373b6d)),
    (0.753, C(0xff2d3461)),
    (0.766, C(0xff1b244b)),
    (0.783, C(0xff192144)),
  ],
  // Navy.
  [
    (1.05, C(0xff293259)),
    (0.99, C(0xff2b3d71)),
    (0.955, C(0xff2b3d71)),
    (0.93, C(0xff273869)),
    (0.895, C(0xff263668)),
    (0.865, C(0xff24305f)),
    (0.832, C(0xff202d5a)),
    (0.805, C(0xff212e5a)),
    (0.788, C(0xff1b244d)),
    (0.781, C(0xff1c254c)),
    (0.787, C(0xff151e3e)),
    (0.796, C(0xff141c39)),
  ],
  // Near black.
  [
    (1.2, C(0xff000000)),
    (1.1, C(0xff0b101e)),
    (1.02, C(0xff0d1430)),
    (0.985, C(0xff131b3a)),
    (0.945, C(0xff121b3a)),
    (0.91, C(0xff141b3a)),
    (0.89, C(0xff121731)),
    (0.875, C(0xff101629)),
    (0.865, C(0xff111426)),
    (0.86, C(0xff0f1222)),
    (0.86, C(0xff0f1220)),
    (0.86, C(0xff0e111f)),
  ],
  // Below the frame.
  [
    (1.3, C(0xff000000)),
    (1.2, C(0xff000000)),
    (1.15, C(0xff020407)),
    (1.1, C(0xff080c18)),
    (1.05, C(0xff090e1a)),
    (1.03, C(0xff070a12)),
    (1.03, C(0xff070909)),
    (1.01, C(0xff070909)),
    (1.01, C(0xff070909)),
    (1.01, C(0xff070909)),
    (1.01, C(0xff070909)),
    (1.01, C(0xff070909)),
  ],
];

/// The rows of the bend, from the outside in: x, y and color of each point.
const _bend = <List<(double, double, Color)>>[
  // Outside the glow.
  [
    (0.345, 0.534, C(0x005a77e2)),
    (0.285, 0.541, C(0x004b63c6)),
    (0.225, 0.557, C(0x006686ee)),
    (0.165, 0.572, C(0x007090f0)),
    (0.098, 0.628, C(0x005a78f0)),
    (0.132, 0.676, C(0x005070d0)),
    (0.19, 0.703, C(0x005c7ada)),
    (0.25, 0.716, C(0x007090ee)),
    (0.325, 0.742, C(0x009ab7fa)),
    (0.4, 0.777, C(0x00d4ebfb)),
    (0.443, 0.795, C(0x00d0dffb)),
  ],
  // The first glow.
  [
    (0.345, 0.541, C(0x005a77e2)),
    (0.285, 0.5485, C(0x604b63c6)),
    (0.228, 0.566, C(0x406686ee)),
    (0.178, 0.586, C(0x407090f0)),
    (0.124, 0.63, C(0x405a78f0)),
    (0.152, 0.671, C(0x205070d0)),
    (0.2, 0.693, C(0x285c7ada)),
    (0.25, 0.708, C(0x407090ee)),
    (0.325, 0.732, C(0x609ab7fa)),
    (0.4, 0.766, C(0x30d4ebfb)),
    (0.44, 0.785, C(0x00d4e2fb)),
  ],
  // The glow.
  [
    (0.345, 0.551, C(0x006e90f0)),
    (0.285, 0.558, C(0xff5d7ce5)),
    (0.231, 0.578, C(0xd86889f0)),
    (0.187, 0.5965, C(0xd06c89f2)),
    (0.147, 0.632, C(0xba6e8ffa)),
    (0.167, 0.6665, C(0x805a7be0)),
    (0.208, 0.6855, C(0x906482e6)),
    (0.2505, 0.7005, C(0xc07395f2)),
    (0.325, 0.725, C(0xff9ab6fc)),
    (0.4, 0.756, C(0xc0d6edfc)),
    (0.439, 0.776, C(0x00d8e6fb)),
  ],
  // The bright edge.
  [
    (0.345, 0.563, C(0x008caef9)),
    (0.285, 0.577, C(0xff97bafc)),
    (0.235, 0.589, C(0xff8fb1fe)),
    (0.195, 0.604, C(0xff8aa9fb)),
    (0.164, 0.634, C(0xff82a0fc)),
    (0.178, 0.6625, C(0xff6e8fee)),
    (0.2138, 0.6772, C(0xff7c9bf2)),
    (0.2528, 0.692, C(0xff8fabf7)),
    (0.325, 0.7156, C(0xffa4c1fc)),
    (0.4, 0.746, C(0xffd7eefc)),
    (0.437, 0.767, C(0x00dcecfb)),
  ],
  // The white line.
  [
    (0.345, 0.5895, C(0x00d1ddfa)),
    (0.285, 0.597, C(0xffd6dffb)),
    (0.2395, 0.605, C(0xffd0d9fc)),
    (0.21, 0.612, C(0xffb8c8fb)),
    (0.18, 0.637, C(0xff90a8fa)),
    (0.1865, 0.6605, C(0xff94b0fb)),
    (0.215, 0.6752, C(0xffbedafe)),
    (0.2535, 0.6896, C(0xffb4d4fe)),
    (0.325, 0.7132, C(0xffd2ebff)),
    (0.4, 0.7395, C(0xffd8f0fd)),
    (0.437, 0.758, C(0x00dcf0fc)),
  ],
  // Beside the line.
  [
    (0.345, 0.603, C(0x00b4bcf9)),
    (0.285, 0.606, C(0xffcfd2fc)),
    (0.243, 0.615, C(0xffc0cdfc)),
    (0.217, 0.622, C(0xffaebffb)),
    (0.195, 0.643, C(0xff93a9fb)),
    (0.1965, 0.658, C(0xff8ea6fb)),
    (0.2175, 0.6718, C(0xff8fabf7)),
    (0.2552, 0.6845, C(0xff8babf5)),
    (0.3253, 0.7096, C(0xffb0d0fa)),
    (0.4, 0.731, C(0xffc2dcfb)),
    (0.442, 0.746, C(0x00cde4fc)),
  ],
  // The second strand.
  [
    (0.345, 0.612, C(0x008999f1)),
    (0.285, 0.615, C(0xffaabefb)),
    (0.248, 0.625, C(0xff9fb9fc)),
    (0.226, 0.631, C(0xff9ab4fb)),
    (0.207, 0.648, C(0xff90acfb)),
    (0.214, 0.6605, C(0xff8daefb)),
    (0.2215, 0.6677, C(0xff97bafd)),
    (0.257, 0.6812, C(0xff8caefb)),
    (0.3265, 0.7055, C(0xff9cbcfb)),
    (0.4, 0.722, C(0xffaccafb)),
    (0.45, 0.729, C(0x00b9d5fd)),
  ],
  // Under the strand.
  [
    (0.345, 0.621, C(0x007286e0)),
    (0.286, 0.622, C(0xff84a2f9)),
    (0.254, 0.634, C(0xff7f9ff9)),
    (0.235, 0.638, C(0xff84a6f9)),
    (0.219, 0.65, C(0xff88a8fa)),
    (0.2225, 0.6595, C(0xff84a6f9)),
    (0.2265, 0.6635, C(0xff83a5f9)),
    (0.2605, 0.6765, C(0xff7394f0)),
    (0.328, 0.7, C(0xff86a5f7)),
    (0.4, 0.711, C(0xff8eaef8)),
    (0.45, 0.719, C(0x009dbef8)),
  ],
  // The blue inside.
  [
    (0.345, 0.632, C(0x006279d3)),
    (0.289, 0.632, C(0xff6583e2)),
    (0.266, 0.641, C(0xff6b8aea)),
    (0.246, 0.644, C(0xff7696f6)),
    (0.234, 0.6535, C(0xff7a9af7)),
    (0.235, 0.6585, C(0xff7999f7)),
    (0.244, 0.6645, C(0xff799af8)),
    (0.273, 0.669, C(0xff6586e4)),
    (0.331, 0.6935, C(0xff7694ef)),
    (0.391, 0.698, C(0xff7ba3f8)),
    (0.45, 0.711, C(0x0086a7f6)),
  ],
  // Into the lens.
  [
    (0.345, 0.638, C(0x006279d3)),
    (0.298, 0.643, C(0x006a89e6)),
    (0.292, 0.646, C(0x006483e2)),
    (0.288, 0.648, C(0x006988e8)),
    (0.287, 0.652, C(0x006888e8)),
    (0.293, 0.6545, C(0x006485e4)),
    (0.302, 0.658, C(0x006082de)),
    (0.315, 0.6645, C(0x005c7dd8)),
    (0.345, 0.683, C(0x007b9bf6)),
    (0.395, 0.692, C(0x007ba2f7)),
    (0.45, 0.701, C(0x0086a7f6)),
  ],
];

/// The rows of the thread, top to bottom: x, y and color of each point.
const _thread = <List<(double, double, Color)>>[
  // Above the filament.
  [
    (0.54, 0.731, C(0x00a6b0f0)),
    (0.6, 0.7293, C(0x009694d8)),
    (0.65, 0.7315, C(0x008f86c8)),
    (0.69, 0.7315, C(0x008b86c6)),
    (0.73, 0.7303, C(0x006a7abe)),
    (0.79, 0.7288, C(0x004a5e9e)),
    (0.87, 0.7278, C(0x0040549a)),
  ],
  // The pink filament.
  [
    (0.54, 0.736, C(0x00a6b0f0)),
    (0.6, 0.7355, C(0x809699da)),
    (0.65, 0.736, C(0xff968fcd)),
    (0.69, 0.735, C(0xff8b86c6)),
    (0.73, 0.733, C(0xff6a7abe)),
    (0.79, 0.7313, C(0xc04a5e9e)),
    (0.87, 0.7303, C(0x0040549a)),
  ],
  // The pale line under it.
  [
    (0.54, 0.757, C(0x00c5c9fb)),
    (0.6, 0.7498, C(0xa0aaa5e8)),
    (0.65, 0.745, C(0xffaaa4e1)),
    (0.69, 0.7388, C(0xffb49fd8)),
    (0.73, 0.7362, C(0xff8e7fbb)),
    (0.79, 0.7342, C(0xc0444f88)),
    (0.87, 0.7333, C(0x00405088)),
  ],
  // The rose line.
  [
    (0.54, 0.765, C(0x00b0a4e0)),
    (0.6, 0.7555, C(0x908c84c2)),
    (0.65, 0.7492, C(0xff8070ab)),
    (0.69, 0.7419, C(0xff94729e)),
    (0.73, 0.7395, C(0xff875f8e)),
    (0.79, 0.7395, C(0xc04e4a7c)),
    (0.87, 0.741, C(0x00463f6c)),
  ],
  // Below the rose.
  [
    (0.54, 0.777, C(0x00b0a4e0)),
    (0.6, 0.767, C(0x008c84c2)),
    (0.65, 0.7585, C(0x008876b0)),
    (0.69, 0.7495, C(0x009674a0)),
    (0.73, 0.7458, C(0x00875f8e)),
    (0.79, 0.7465, C(0x00564e80)),
    (0.87, 0.75, C(0x00463f6c)),
  ],
];
