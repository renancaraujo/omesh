import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const nucleusGrain = OMeshGrain(
  amount: 0.045,
  scatter: 1,
  shadows: 1.2,
  midtones: 0.25,
  highlights: 0.15,
);

const double _aspect = 816 / 1456;

// Lengths are in pixels of a picture 816 wide.
const double _px = 1 / 816;

// The outline of the blob, clockwise from the top: a sum of circles that
// turn 0, 1, 2... times on the way round. Each gives the cosine and sine
// parts of x, then of y, in picture widths.
const _outline = [
  (0.4460, 0.0000, 0.8979, 0.0000),
  (0.0153, 0.4095, -0.6651, -0.0780),
  (-0.0726, -0.0237, -0.0206, 0.0288),
  (-0.0434, 0.0471, -0.0576, -0.0335),
  (-0.0573, -0.0430, -0.0281, 0.0330),
  (0.0002, 0.0101, -0.0025, -0.0075),
  (0.0384, 0.0604, -0.0225, 0.0265),
  (0.0021, -0.0099, -0.0057, -0.0126),
  (0.0008, -0.0081, -0.0057, 0.0015),
  (0.0039, 0.0050, -0.0052, -0.0050),
  (0.0016, 0.0049, -0.0033, 0.0022),
  (0.0000, -0.0044, -0.0015, 0.0071),
  (-0.0008, 0.0023, 0.0014, -0.0024),
  (0.0007, 0.0030, 0.0018, -0.0020),
  (-0.0018, 0.0003, -0.0022, 0.0005),
];

// The middle of the blob, in picture widths.
const _middle = Offset(0.4460, 0.8979);

// Positions round the outline are counted in 48ths of it.
const double _steps = 48;

/// 1 at the place [at] on the outline, falling off over [width] of its steps.
double _near(double k, double at, double width) =>
    bell(turn(k * tau / _steps, at * tau / _steps) * _steps / tau, width);

// How far the light spills out of the two hollows, in pixels: the outermost
// ring moves by all of it, the next one by about a third.
Offset _spill(double k) =>
    const Offset(85, 15) * _near(k, 13.6, 1.5) +
    const Offset(-30, 8) * _near(k, 33.4, 1.2);

/// The outline of the blob and the places beside it.
class _Shape {
  const _Shape(this.swell, this.halo);

  /// The size of the lobes, as a share of their usual size.
  final double swell;

  /// The width of the glow along the edge, as a share of its usual width.
  /// The two innermost rings of the rim stay in place.
  final double halo;

  /// The outline at [k], in picture widths.
  Offset _on(double k) {
    var x = 0.0;
    var y = 0.0;
    for (var m = 0; m < _outline.length; m++) {
      final (xc, xs, yc, ys) = _outline[m];
      final c = math.cos(tau * m * k / _steps);
      final s = math.sin(tau * m * k / _steps);
      final w = m < 2 ? 1.0 : swell;
      x += w * (xc * c + xs * s);
      y += w * (yc * c + ys * s);
    }
    return Offset(x, y);
  }

  /// The point [out] pixels outside the outline at [k], inside if negative,
  /// moved by [shift] pixels.
  Offset beside(double k, double out, [Offset shift = Offset.zero]) {
    final along = _on(k + 0.005) - _on(k - 0.005);
    final normal = Offset(along.dy, -along.dx) / along.distance;
    return place(_on(k) + (normal * out + shift) * _px);
  }

  /// Where [p], in picture widths, lands in the box.
  ///
  /// The blob shrinks a little and moves left as its lobes grow past their
  /// usual size, which keeps it in frame.
  Offset place(Offset p) {
    final extra = math.max<double>(0, swell - 1);
    final q = _middle + (p - _middle) * (1 - 0.25 * extra);
    return Offset(q.dx - 0.02 * extra, q.dy * _aspect);
  }
}

// The rows of the body: where each starts on the left of the outline, where
// it ends on the right, and how far it sags in between, in pixels.
const _across = <(double, double, double)>[
  (46.3, 1, -36),
  (45.5, 1.75, -26),
  (44.8, 2.4, -19),
  (44, 3, -12),
  (43.25, 3.6, -7),
  (42.45, 4.15, -6),
  (41.7, 4.8, -3),
  (41, 5.7, 0),
  (40.4, 7.1, 0),
  (39.7, 8.7, 0),
  (38.9, 10, 0),
  (37.9, 11.25, 0),
  (36.5, 12.4, 0),
  (35.3, 13.3, -3),
  (34.8, 13.9, -8),
  (34.4, 14.5, -14),
  (33.95, 15.5, -14),
  (33.5, 16.65, -6),
  (33.05, 17.65, 0),
];

// Where the inner columns of the body stand on each row, from one side to
// the other: close together where the color turns fast.
const _lanes = [
  [0.11, 0.22, 0.33, 0.44, 0.56, 0.67, 0.78, 0.89],
  [0.11, 0.22, 0.33, 0.44, 0.56, 0.67, 0.78, 0.89],
  [0.13, 0.24, 0.35, 0.46, 0.57, 0.68, 0.79, 0.9],
  [0.11, 0.22, 0.33, 0.45, 0.57, 0.69, 0.8, 0.9],
  [0.1, 0.2, 0.31, 0.43, 0.56, 0.69, 0.8, 0.9],
  [0.12, 0.21, 0.32, 0.45, 0.58, 0.71, 0.83, 0.91],
  [0.105, 0.2, 0.33, 0.46, 0.59, 0.71, 0.82, 0.91],
  [0.1, 0.19, 0.32, 0.45, 0.58, 0.69, 0.79, 0.88],
  [0.09, 0.19, 0.32, 0.44, 0.55, 0.65, 0.75, 0.86],
  [0.1, 0.22, 0.33, 0.44, 0.55, 0.65, 0.76, 0.87],
  [0.12, 0.25, 0.37, 0.48, 0.59, 0.68, 0.78, 0.88],
  [0.13, 0.29, 0.41, 0.53, 0.64, 0.74, 0.83, 0.9],
  [0.145, 0.31, 0.44, 0.55, 0.66, 0.76, 0.85, 0.93],
  [0.14, 0.29, 0.42, 0.54, 0.65, 0.76, 0.86, 0.94],
  [0.13, 0.26, 0.39, 0.51, 0.63, 0.75, 0.86, 0.94],
  [0.13, 0.23, 0.35, 0.46, 0.58, 0.7, 0.82, 0.92],
  [0.11, 0.195, 0.3, 0.41, 0.52, 0.63, 0.74, 0.87],
  [0.09, 0.185, 0.29, 0.395, 0.5, 0.605, 0.73, 0.865],
  [0.08, 0.175, 0.28, 0.385, 0.485, 0.59, 0.72, 0.865],
];

// The last row of the body cuts across the top of the bottom lobe, then runs
// along the lower edge. The first columns stand on the cut, at a share of the
// way along it; the others stand at places on the outline.
const (double, double) _cut = (31, 22.9);
const List<double> _cutLanes = [0, 0.27, 0.52, 0.77];
const List<double> _hem = [22.9, 22.1, 21.4, 20.7, 20.05, 19.35];

// How far each row between the last of [_across] and the hem has come, 1 at
// the hem.
const List<double> _toHem = [0.27, 0.53, 0.77, 1];

// The colors of the body, row by row, from one side to the other.
const _flesh = [
  [
    0xfff39083,
    0xffee968f,
    0xffeb9998,
    0xffe89a9b,
    0xffe6999b,
    0xffe3989c,
    0xffe3979b,
    0xffe59496,
    0xffe98f8c,
    0xffef867a,
  ],
  [
    0xfff87952,
    0xfff87b5a,
    0xfff9826a,
    0xfff68576,
    0xfff48578,
    0xfff38478,
    0xfff48070,
    0xfff57763,
    0xfff46f55,
    0xffee6343,
  ],
  [
    0xfff96b23,
    0xfffa6015,
    0xfffa570b,
    0xfffa500b,
    0xfff9490b,
    0xfff4450e,
    0xfff0440f,
    0xffeb4713,
    0xffde430f,
    0xffcc4019,
  ],
  [
    0xfffa5b17,
    0xfffa4800,
    0xfff33a04,
    0xffe13207,
    0xffc22e0c,
    0xffa62f0c,
    0xff90300d,
    0xff8e3411,
    0xff923412,
    0xff7f331b,
  ],
  [
    0xffe44f20,
    0xffd43c0c,
    0xff9f310d,
    0xff6d2a0b,
    0xff49230a,
    0xff361f09,
    0xff2f210d,
    0xff3a2816,
    0xff572a19,
    0xff562b21,
  ],
  [
    0xff953a2a,
    0xff5a2c18,
    0xff2c1c09,
    0xff211407,
    0xff160d03,
    0xff151005,
    0xff151607,
    0xff2d2920,
    0xff483130,
    0xff5d3739,
  ],
  [
    0xff743737,
    0xff33291f,
    0xff171709,
    0xff120b06,
    0xff140b07,
    0xff1e1307,
    0xff3c220d,
    0xff6e392c,
    0xff924b54,
    0xffbe5653,
  ],
  [
    0xff794a4a,
    0xff372f2e,
    0xff181a0c,
    0xff141306,
    0xff201508,
    0xff481d09,
    0xffb0200b,
    0xffe73308,
    0xfffa5617,
    0xfff97d4d,
  ],
  [
    0xffe75223,
    0xff913c2c,
    0xff42230f,
    0xff291a0b,
    0xff301b0a,
    0xff752109,
    0xffbe150b,
    0xfff92c05,
    0xfffa620a,
    0xfff3aea6,
  ],
  [
    0xfff96319,
    0xfff54200,
    0xffbe260d,
    0xff71210c,
    0xff4c1d0b,
    0xff681f0c,
    0xffa5150d,
    0xfff72405,
    0xfffa5801,
    0xfff6a592,
  ],
  [
    0xfff9732e,
    0xfff95400,
    0xffee3807,
    0xffa32312,
    0xff5d200e,
    0xff671c0c,
    0xff9a160b,
    0xfff22006,
    0xfff95000,
    0xfff79e7e,
  ],
  [
    0xfff78358,
    0xfff96300,
    0xfff64501,
    0xffbe2e13,
    0xff5f240d,
    0xff571d0b,
    0xff8a1b0c,
    0xffdc2909,
    0xfff8530a,
    0xffec8b5f,
  ],
  [
    0xfff58a67,
    0xfffa680a,
    0xfff85301,
    0xffe43d09,
    0xff842e0f,
    0xff40210a,
    0xff3b1d08,
    0xff5b270d,
    0xffa73818,
    0xffd04b24,
  ],
  [
    0xfff1865e,
    0xfff96a15,
    0xfff75a09,
    0xffeb460a,
    0xffac330b,
    0xff4f2609,
    0xff241907,
    0xff1e1808,
    0xff352619,
    0xff512c1e,
  ],
  [
    0xffed7d4f,
    0xfff66b30,
    0xffec5526,
    0xffc6421e,
    0xff97330f,
    0xff4d2609,
    0xff201b08,
    0xff0f1807,
    0xff192319,
    0xff2d251e,
  ],
  [
    0xffe47357,
    0xffd65c43,
    0xffa74e42,
    0xff823c2c,
    0xff602d10,
    0xff3d260b,
    0xff1b1f0a,
    0xff082114,
    0xff132f2e,
    0xff2a363e,
  ],
  [
    0xffac5961,
    0xff594356,
    0xff2d2f37,
    0xff1a241d,
    0xff1a1e0b,
    0xff17210c,
    0xff132e2c,
    0xff1a3b4f,
    0xff344b68,
    0xff6c5d8d,
  ],
  [
    0xff643643,
    0xff1f2421,
    0xff0f0c04,
    0xff090804,
    0xff071207,
    0xff0d2c31,
    0xff434c6a,
    0xff8c6391,
    0xff9f71a9,
    0xffa478b3,
  ],
  [
    0xff57302d,
    0xff2a1e0f,
    0xff1a0b04,
    0xff0f0403,
    0xff0b0b05,
    0xff082422,
    0xff3f4c6c,
    0xffa86d9b,
    0xffdb8c99,
    0xffd491ab,
  ],
  [
    0xff883931,
    0xff72290f,
    0xff4f1507,
    0xff2c0f06,
    0xff160d04,
    0xff0b1b15,
    0xff26415f,
    0xff976aa2,
    0xffdd909b,
    0xffde97a6,
  ],
  [
    0xffe6412e,
    0xffdd2008,
    0xff9b100a,
    0xff5b1c0a,
    0xff331d0c,
    0xff111f18,
    0xff213e5c,
    0xff8a6aa4,
    0xffd692a3,
    0xffe19ba5,
  ],
  [
    0xfff45826,
    0xfff82c03,
    0xffc8110a,
    0xff93230c,
    0xff823928,
    0xff473440,
    0xff40436b,
    0xff8569a7,
    0xffd08fa9,
    0xffe09da5,
  ],
  [
    0xfff8631d,
    0xfff93902,
    0xffee1b06,
    0xffe12107,
    0xffd14522,
    0xff7b3f45,
    0xff584362,
    0xff87689b,
    0xffc38cae,
    0xffda9ca8,
  ],
];

// The rows of the bottom lobe, like [_across], and its inner columns.
const _bowl = <(double, double, double)>[
  (31.7, 22.29, 0),
  (31.4, 22.55, 2),
  (30.65, 23.1, 18),
  (29.8, 23.7, 48),
  (29.2, 24.15, 50),
  (28.6, 24.6, 42),
  (27.95, 25.05, 40),
];
const List<double> _bowlLanes = [0.13, 0.27, 0.42, 0.57, 0.72, 0.86];

// The colors of the bottom lobe, row by row. The first row is drawn clear.
const _embers = [
  [
    0xfff84e19,
    0xfff93500,
    0xfff01c05,
    0xffc6110a,
    0xff9d190b,
    0xff89280c,
    0xff8b3a2a,
    0xff8a4140,
  ],
  [
    0xfff7581c,
    0xfff94200,
    0xfff92a03,
    0xffe61608,
    0xffc5120a,
    0xffb4220c,
    0xffb03616,
    0xffaa4638,
  ],
  [
    0xfff96c22,
    0xfffa5501,
    0xfff94401,
    0xfff93502,
    0xfff92b03,
    0xfff92c02,
    0xfff93603,
    0xffef4315,
  ],
  [
    0xfff97636,
    0xfffa6c22,
    0xfffb5d01,
    0xfffa5b01,
    0xfff95c01,
    0xfffb6309,
    0xfff95b03,
    0xfff8561b,
  ],
  [
    0xfff8855f,
    0xfffa8865,
    0xfff98d68,
    0xfffa916a,
    0xfffa9269,
    0xfffb8953,
    0xfffa7a35,
    0xfff96b1f,
  ],
  [
    0xfff6957b,
    0xfff89a85,
    0xfff99d85,
    0xfff99d7f,
    0xfffa9f81,
    0xfffb9e7e,
    0xfffb9567,
    0xfffa864c,
  ],
  [
    0xfff69e8a,
    0xfff5a28e,
    0xfff2a48c,
    0xfff1a58d,
    0xfff0a791,
    0xfff4a68d,
    0xfff8a386,
    0xfffb9970,
  ],
];

// How far the rows run under the solid part of the rim, in pixels.
const double _under = 12;

/// The place under the solid part of the rim at [k], which hides the ends of
/// the rows.
Offset _end(_Shape shape, double k) => shape.beside(k, _under - _reach(k).$2);

/// The points of a row, at [lanes] and at both ends.
List<Offset> _row(
  _Shape shape,
  (double, double, double) row,
  List<double> lanes,
) {
  final (from, to, sag) = row;
  final left = _end(shape, from);
  final right = _end(shape, to);
  // Rows sag less in small lobes.
  final slack = 1 - 1.5 * math.max<double>(0, 1 - shape.swell);
  final drop = slack * sag * _px * _aspect * 4;
  return [
    for (final x in <double>[0, ...lanes, 1])
      Offset.lerp(left, right, x)! + Offset(0, drop * x * (1 - x)),
  ];
}

/// A mesh through [points], straight along its rows and curved across them.
OMeshRect _weave(
  List<List<Offset>> points,
  Color Function(int row, int col) color, [
  Color? bg,
]) {
  final cols = points.first.length;
  return surface(
    cols: cols,
    rows: points.length,
    bg: bg,
    flow: true,
    round: false,
    smoothColors: false,
    // The rows are straight between columns, so [u] is always at a column.
    at: (row, u) => points[row][(u * (cols - 1)).round()],
    color: (row, col, _) => color(row, col),
  );
}

/// Everything inside the rim down to the top of the bottom lobe.
OMeshRect _body(_Shape shape) {
  final rows = [
    for (final (i, row) in _across.indexed) _row(shape, row, _lanes[i]),
  ];
  final last = rows.last;
  final hem = [
    for (final x in _cutLanes)
      Offset.lerp(_end(shape, _cut.$1), _end(shape, _cut.$2), x)!,
    for (final k in _hem) _end(shape, k),
  ];
  return _weave(
    [
      ...rows,
      for (final t in _toHem)
        [
          for (final (col, p) in hem.indexed) Offset.lerp(last[col], p, t)!,
        ],
    ],
    (row, col) => C(_flesh[row][col]),
    black,
  );
}

/// The inside of the bottom lobe, which fades in over the body.
OMeshRect _lobe(_Shape shape) => _weave(
      [for (final row in _bowl) _row(shape, row, _bowlLanes)],
      (row, col) => fade(C(_embers[row][col]), row == 0 ? 0 : 1),
    );

// The columns of the rim: where each stands on the outline, closer together
// where it turns sharply, and how deep its three inner rings lie there, in
// pixels. They reach far in along the wide pale edges and stay close to the
// outline in the hollows, where a thin red line runs.
const _stops = <(double, double, double, double)>[
  (-0.5, 38, 60, 86),
  (1, 33, 52, 76),
  (2.3, 24, 40, 60),
  (3.5, 21, 31, 45),
  (4.35, 20, 31, 47),
  (5.5, 25, 46, 68),
  (7, 31, 68, 94),
  (8.4, 33, 92, 122),
  (9.8, 31, 84, 114),
  (11.2, 32, 60, 86),
  (12.5, 26, 44, 66),
  (13.8, 22, 34, 47),
  (15, 22, 34, 48),
  (16.2, 28, 50, 74),
  (17.7, 33, 58, 84),
  (19.1, 33, 58, 84),
  (20.4, 28, 46, 69),
  (21.6, 29, 40, 58),
  (22.6, 31, 45, 57),
  (23.5, 31, 48, 62),
  (24.9, 32, 60, 79),
  (26.9, 33, 72, 92),
  (29, 31, 56, 72),
  (30.6, 28, 50, 66),
  (32.1, 33, 50, 72),
  (33.05, 38, 49, 66),
  (33.9, 33, 48, 68),
  (35, 29, 50, 72),
  (36.4, 28, 56, 76),
  (37.9, 28, 56, 82),
  (39.3, 27, 52, 76),
  (40.4, 29, 45, 62),
  (41.3, 35, 47, 58),
  (42.2, 38, 50, 61),
  (43.2, 30, 45, 60),
  (44.3, 28, 45, 63),
  (45.6, 30, 55, 80),
];

/// How deep the inner rings of the rim lie at [k]: the third from the last,
/// the last solid one and the clear one.
(double, double, double) _reach(double k) {
  final first = _stops.first.$1;
  final at = (k - first) % _steps + first;
  final i = _stops.lastIndexWhere((stop) => stop.$1 <= at);
  final a = _stops[i];
  final b = _stops[(i + 1) % _stops.length];
  final t = (at - a.$1) / ((b.$1 - a.$1) % _steps);
  return (
    lerpD(a.$2, b.$2, t),
    lerpD(a.$3, b.$3, t),
    lerpD(a.$4, b.$4, t),
  );
}

// The colors of the rim: the rings between the first and the last, from the
// outside in, with one color for each of [_stops].
const _rim = [
  [
    0xff1f2e3d,
    0xff182326,
    0xff322732,
    0xff31222c,
    0xff281c27,
    0xff231c23,
    0xff151b24,
    0xff0b151b,
    0xff1e2f41,
    0xff05050d,
    0xff1e1a19,
    0xff1e1d22,
    0xff2a2733,
    0xff070911,
    0xff202433,
    0xff0d1b20,
    0xff15222f,
    0xff1b232f,
    0xff181920,
    0xff1b1f2e,
    0xff121b23,
    0xff232d40,
    0xff1e2531,
    0xff0b0f17,
    0xff212129,
    0xff17170f,
    0xff181710,
    0xff161921,
    0xff21151a,
    0xff200e13,
    0xff271419,
    0xff1b1d31,
    0xff08101e,
    0xff071323,
    0xff151723,
    0xff181314,
    0xff22181a,
  ],
  [
    0xff756abe,
    0xff7d5ba0,
    0xff9c4f67,
    0xff833740,
    0xff884251,
    0xffa977b5,
    0xff8d8ee4,
    0xff7778d8,
    0xff8285df,
    0xff594f98,
    0xff573d58,
    0xff462c28,
    0xff5c3f47,
    0xff694972,
    0xffa373bc,
    0xff7568ca,
    0xff7465b6,
    0xff825081,
    0xff995c8c,
    0xffa977c5,
    0xff8979d5,
    0xff887ce0,
    0xff9d89dd,
    0xff816ed0,
    0xff775db1,
    0xff463553,
    0xff4d3760,
    0xff7966ce,
    0xff9575ca,
    0xffa66faa,
    0xffbb7dbd,
    0xff967ede,
    0xff6159b7,
    0xff5753aa,
    0xff826dba,
    0xff9d75ba,
    0xff9e7ac1,
  ],
  [
    0xffd3b4c3,
    0xffda969b,
    0xffc95a4d,
    0xff96382a,
    0xffa94640,
    0xffe79690,
    0xffd4ccde,
    0xffbecce6,
    0xffb8c8e1,
    0xff929fc0,
    0xff834f5f,
    0xff522b21,
    0xff6e4551,
    0xffa66681,
    0xffd29cb7,
    0xffbcaac7,
    0xffaf88a7,
    0xffae4f5b,
    0xffdb6357,
    0xfff98f73,
    0xfff1c3c2,
    0xffcfcada,
    0xffecbcbe,
    0xffddadc2,
    0xffe27e69,
    0xff93454c,
    0xff73507f,
    0xffb2a7c2,
    0xffd4b4bf,
    0xffe4b5ab,
    0xfff4aea1,
    0xffef9c7f,
    0xffc06c65,
    0xffbd5849,
    0xffea7c61,
    0xfff29680,
    0xffeba9a4,
  ],
  [
    0xffe5aaac,
    0xffeb978c,
    0xffe04d24,
    0xff8e2b1b,
    0xff9d3d3d,
    0xfff98263,
    0xffecbec2,
    0xffedbfc1,
    0xfff4b7b1,
    0xffe8a98f,
    0xffb55942,
    0xff43281e,
    0xff604858,
    0xff926bad,
    0xffd397b2,
    0xffdda6af,
    0xffb37fab,
    0xff9e3b46,
    0xffbe4532,
    0xfff84e01,
    0xfffb9c73,
    0xfffaa899,
    0xfffa8f7a,
    0xfffa7a46,
    0xfff94801,
    0xffa03628,
    0xffa25a6d,
    0xffee9571,
    0xfff49472,
    0xfff88d6b,
    0xfff97029,
    0xfff55e25,
    0xffba3a28,
    0xffb62a1c,
    0xfff2511c,
    0xfffb6d2b,
    0xfff8896d,
  ],
];

/// The rim, from black outside to clear inside.
OMeshRect _edge(_Shape shape) => surface(
      cols: _stops.length + 1,
      rows: _rim.length + 2,
      us: [
        for (final stop in _stops) stop.$1 / _steps,
        _stops.first.$1 / _steps + 1,
      ],
      closed: true,
      smoothColors: false,
      at: (ring, u) {
        final k = u * _steps;
        final halo = shape.halo;
        final (outer, solid, clear) = _reach(k);
        return switch (ring) {
          0 => shape.beside(k, 11 * halo, _spill(k) * halo),
          1 => shape.beside(k, 3 * halo, _spill(k) * 0.35 * halo),
          2 => shape.beside(k, -12 * halo),
          3 => shape.beside(
              k,
              -math.min(outer * halo, lerpD(outer, solid, 0.4)),
            ),
          4 => shape.beside(k, -solid),
          _ => shape.beside(k, -clear),
        };
      },
      color: (ring, col, _) => switch (ring) {
        0 => black,
        5 => fade(C(_rim.last[col]), 0),
        _ => C(_rim[ring - 1][col]),
      },
    );

final GalleryEntry nucleusEntry = stillLayers(
  'Nucleus',
  'Three meshes: rows of color across the body, a bowl of color for the '
      'bottom lobe, and a rim of rings that fades out inwards.',
  (k) {
    final shape = _Shape(k[0], k[1]);
    return [_body(shape), _lobe(shape), _edge(shape)];
  },
  knobs: const [
    Knob('Lobes', 1, min: 0.6, max: 1.4),
    Knob('Rim', 1, min: 0.6, max: 1.4),
  ],
  aspect: _aspect,
);
