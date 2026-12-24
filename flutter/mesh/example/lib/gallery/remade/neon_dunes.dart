import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const neonDunesGrain = OMeshGrain(
  amount: 0.015,
  scatter: 0.6,
  shadows: 0.5,
  midtones: 1,
);

final GalleryEntry neonDunesEntry = stillLayers(
  'Neon Dunes',
  'Eight stacked meshes; the front dune and the floor have rows that follow '
      'their lines of light.',
  _build,
  knobs: const [
    Knob('Dune height', 1, min: 0.7, max: 1.3),
    Knob('Streamer sweep', 1, min: 0.7, max: 1.35),
    Knob('Floor spread', 1, min: 0.6, max: 1.35),
  ],
  aspect: _width / _height,
);

/// The size of the drawing the tables below are written in.
const _width = 1232.0;
const _height = 928.0;

/// The level the dunes rise from.
const _ground = 570.0;

/// The height the streamer sweeps up from.
const _hook = 470.0;

List<OMeshRect> _build(List<double> k) {
  Offset dune(double x, double y) =>
      Offset(x, y < _ground ? _ground + (y - _ground) * k[0] : y);
  // The crest the streamer and the veils end on moves with the dunes.
  final crest = dune(0, _hook).dy;
  // The sky stretches down to the crest, so its glow stays behind the dunes.
  Offset sky(double x, double y) =>
      Offset(x, y + (crest - _hook) * smooth(y / _hook));
  Offset sweep(double x, double y) =>
      Offset(x, crest + (y - _hook) * (y < _hook ? k[1] : 1));
  Offset veil(double x, double y) => Offset(x, crest + y - _hook);
  Offset spread(double x, double y) =>
      Offset(x, y > _ground ? _ground + (y - _ground) * k[2] : y);

  return [
    _sheet(_sky, sky, bg: black),
    _sheet(_streamer, sweep, flow: true, space: OMeshColorSpace.linear),
    _sheet(_veils, veil, space: OMeshColorSpace.linear),
    _sheet(_ridge, dune, space: OMeshColorSpace.linear),
    _sheet(_hollow, dune, flow: true, space: OMeshColorSpace.linear),
    _sheet(_dune, dune),
    _sheet(_floor, spread),
    _sheet(_streaks, spread),
  ];
}

/// A point of a table: x, y and an ARGB color.
typedef _Knot = (double, double, int);

/// A mesh through [rows] of knots, each moved by [place].
///
/// Rows bend smoothly through their knots. Columns run straight from row to
/// row, or bend through them too with [flow] on.
OMeshRect _sheet(
  List<List<_Knot>> rows,
  Offset Function(double x, double y) place, {
  bool flow = false,
  Color? bg,
  OMeshColorSpace? space,
}) {
  final width = rows.first.length;
  final at = [
    for (final row in rows)
      [
        for (final (x, y, _) in row) place(x, y).scale(1 / _width, 1 / _height),
      ],
  ];

  return OMeshRect(
    width: width,
    height: rows.length,
    backgroundColor: bg,
    colorSpace: space,
    vertices: [
      for (var r = 0; r < rows.length; r++)
        for (var c = 0; c < width; c++)
          () {
            final p = at[r][c];
            final (west, east) = _handles(
              c > 0 ? at[r][c - 1] : null,
              p,
              c < width - 1 ? at[r][c + 1] : null,
            );
            final (north, south) = _handles(
              r > 0 ? at[r - 1][c] : null,
              p,
              r < rows.length - 1 ? at[r + 1][c] : null,
              round: flow,
            );
            return BezierOVertex(
              p.dx,
              p.dy,
              north: north,
              east: east,
              south: south,
              west: west,
            );
          }(),
    ],
    colors: [
      for (final row in rows)
        for (final (_, _, color) in row) Color(color),
    ],
  );
}

/// The handles of [p] towards the knots before and after it.
///
/// With [round] on they share one tangent, weighted by how far each neighbor
/// is; otherwise each points straight at its neighbor.
(OVertex?, OVertex?) _handles(
  Offset? before,
  Offset p,
  Offset? after, {
  bool round = true,
}) {
  OVertex v(Offset o) => OVertex(o.dx, o.dy);
  if (!round || before == null || after == null) {
    return (
      before == null ? null : v(p + (before - p) / 3),
      after == null ? null : v(p + (after - p) / 3),
    );
  }
  final a = math.max((p - before).distance, 1e-6);
  final b = math.max((after - p).distance, 1e-6);
  final tangent = ((p - before) * (b / a) + (after - p) * (a / b)) / (a + b);
  return (v(p - tangent * (a / 3)), v(p + tangent * (b / 3)));
}

/// The sky: black at the top, bright blue where it meets the dunes.
const _sky = <List<_Knot>>[
  [
    (-15, -10, 0xff010011),
    (1247, -10, 0xff010011),
  ],
  [
    (-15, 310, 0xff021045),
    (1247, 310, 0xff010b3c),
  ],
  [
    (-15, 400, 0xff0a2688),
    (1247, 400, 0xff0a1c6c),
  ],
  [
    (-15, 480, 0xff2a86fa),
    (1247, 480, 0xff2c86f2),
  ],
  [
    (-15, 538, 0xffa8e0fc),
    (1247, 538, 0xff50a8ec),
  ],
];

/// The streamer, from its rust outer side to its blue inner side. Its bands
/// bend down together and fade out behind the crest.
const _streamer = <List<_Knot>>[
  [
    (-15, 95, 0x0009041a),
    (200, 170, 0x002e1435),
    (440, 262, 0x00391847),
    (590, 310, 0x00451f5b),
    (740, 336, 0x004a1c50),
    (882, 354, 0x00401c58),
    (996, 386, 0x002a1c62),
    (1100, 421, 0x00283894),
    (1074, 474, 0x002c60e0),
  ],
  [
    (-15, 150, 0xff09041a),
    (200, 226, 0xff2e1435),
    (440, 305, 0xff391847),
    (590, 342, 0xff451f5b),
    (740, 367, 0xff541f5c),
    (868, 387, 0xff662a68),
    (956, 406, 0xff732e65),
    (1004, 427, 0xff6c4088),
    (1000, 474, 0x005070f0),
  ],
  [
    (-15, 210, 0xff0a113b),
    (200, 272, 0xff1c2a72),
    (440, 333, 0xff302ca0),
    (590, 359, 0xff4428b0),
    (740, 376.5, 0xff602890),
    (867, 395, 0xff7a2c90),
    (951, 416, 0xff7034a0),
    (970, 438, 0xff7248b0),
    (976, 480, 0x006078ec),
  ],
  [
    (-15, 240, 0xff18286c),
    (200, 301, 0xff7872fa),
    (440, 348, 0xff9f6cfc),
    (590, 369, 0xff9c52fd),
    (740, 385.5, 0xffa832ea),
    (864, 405, 0xffc02cd2),
    (925, 423, 0xffc42cd0),
    (944, 442, 0xffa844d8),
    (930, 482, 0x009a78ea),
  ],
  [
    (-15, 263, 0xff103786),
    (200, 317, 0xff4090ff),
    (440, 361, 0xff4896ff),
    (590, 383, 0xff306eef),
    (764, 405, 0xff2a6cf0),
    (812, 420, 0xff2c80fa),
    (840, 436, 0xff40a0ff),
    (843, 453, 0xff62b6ff),
    (846, 478, 0x0062b6ff),
  ],
  [
    (-15, 308, 0x001c4ce0),
    (200, 346, 0x001c4ce0),
    (440, 385, 0x001c4ce0),
    (590, 405, 0x002a60e4),
    (702, 424, 0x002c66e8),
    (732, 440, 0x002c78f4),
    (764, 454, 0x0074c4ff),
    (776, 467, 0x0080c8ff),
    (786, 482, 0x0080c8ff),
  ],
];

/// Thin veils of light that fade in from the left and bend down to the crest.
const _veils = <List<_Knot>>[
  [
    (50, 385, 0x00081e71),
    (180, 388, 0x001f2da3),
    (340, 388, 0x004d37c0),
    (520, 400, 0x007955c9),
    (650, 416, 0x008056c9),
    (746, 429, 0x00a56bd9),
    (818, 461, 0x00e8dcff),
  ],
  [
    (50, 396, 0x000a2583),
    (180, 403, 0xb21f2da3),
    (340, 409, 0xff4b3cc0),
    (520, 427, 0xff8054c6),
    (645, 436, 0xff8050c8),
    (738, 442.5, 0xffa56bd9),
    (798, 464, 0xfff0e0ff),
  ],
  [
    (50, 401, 0x00102d91),
    (180, 413, 0xff3a6ef8),
    (340, 425, 0xff7198ff),
    (520, 436, 0xff8c94fc),
    (640, 446.5, 0xff6a7af6),
    (730, 454, 0xff90a0f6),
    (767, 469, 0xffb8e4ff),
  ],
  [
    (50, 408, 0x000f2c8f),
    (180, 420, 0xcc1c3bb6),
    (340, 431.5, 0xff4b56d6),
    (520, 441, 0xff8a80ea),
    (638, 451, 0xff6e6af0),
    (718, 454, 0xffa880f2),
    (748, 471, 0xfffac4ff),
  ],
  [
    (50, 418, 0x000d329b),
    (180, 432, 0x993042cc),
    (340, 438, 0xff625ee2),
    (520, 446.5, 0xffa188ed),
    (634, 454, 0xff6470f2),
    (703, 458, 0xff4090fb),
    (731, 473.5, 0xff74bcff),
  ],
  [
    (50, 430, 0x00113aad),
    (180, 447, 0xe6505fee),
    (340, 448, 0xff9c8bfd),
    (520, 455, 0xffbea5f8),
    (626, 459, 0xff7c74ea),
    (690, 462, 0xff9a78f0),
    (709, 476, 0xffe8a0fa),
  ],
  [
    (50, 437, 0x001143b8),
    (180, 453, 0x994472f8),
    (340, 456, 0xff6690fe),
    (520, 464, 0xff9aa0fc),
    (620, 465, 0xff7a86f0),
    (674, 466, 0xff4490f2),
    (692, 479, 0xff7cc8ff),
  ],
  [
    (50, 442, 0x00134ac0),
    (180, 458, 0x4c357bfd),
    (340, 464, 0xb45880fa),
    (520, 479, 0xff93aefb),
    (610, 477, 0xffa4a8fa),
    (656, 473, 0xffa08cf0),
    (674, 481, 0xffe4a4f8),
  ],
  [
    (50, 447, 0x00144fcc),
    (180, 464, 0x00357bfd),
    (340, 477, 0x005880fa),
    (520, 493, 0x0090b8ff),
    (600, 487, 0x0080a8fc),
    (640, 484, 0x0070b4fc),
    (654, 491, 0x0070c8fe),
  ],
];

/// The low hills behind the crest on the left, with the first flare.
const _ridge = <List<_Knot>>[
  [
    (98, 505, 0x005a90f0),
    (130, 498.5, 0x00d08cb0),
    (158, 501, 0x00c8b8e8),
    (188, 495, 0x00d8a4e0),
    (238, 492, 0x0040a0ff),
    (280, 479, 0x002c50d4),
    (308, 472, 0x006070d8),
    (346, 465, 0x007078d8),
    (384, 467, 0x0098b4fc),
    (413, 472, 0x0060a0fc),
    (440, 474, 0x00a890f8),
    (458, 473.5, 0x00b8a0f4),
    (480, 474.5, 0x00c0b8f4),
    (511, 480, 0x00b8c0f8),
    (550, 489, 0x0080b8ff),
  ],
  [
    (98, 508, 0x005a90f0),
    (130, 503.5, 0xffdc8a9c),
    (158, 504.5, 0xfff0d0d8),
    (188, 499, 0xffdc9cd8),
    (238, 494, 0x0040a0ff),
    (280, 484.5, 0xff2c50d4),
    (308, 480, 0xff584488),
    (346, 475.5, 0xffb48cb0),
    (384, 477.5, 0xffb8c8ff),
    (413, 480.5, 0xff5490fa),
    (438, 482, 0xffc058cc),
    (458, 482, 0xfffcb090),
    (480, 482.5, 0xfffcf4ec),
    (511, 486.5, 0xffd4dcff),
    (550, 494, 0x0080b8ff),
  ],
  [
    (98, 513, 0x005a90f0),
    (130, 507, 0xffb080b8),
    (158, 508, 0xffb8b0f4),
    (188, 503, 0xffa490f4),
    (238, 498, 0x0040a0ff),
    (280, 488, 0xff2838ac),
    (308, 484.5, 0xff40348c),
    (346, 481, 0xff644a8c),
    (384, 483, 0xff6470d8),
    (413, 485.5, 0xff2a30bc),
    (443, 486.5, 0xfff03c7c),
    (463, 487.5, 0xffffd86c),
    (483, 488, 0xffffffee),
    (512, 491, 0xfff8f6ff),
    (550, 499, 0x0080b8ff),
  ],
  [
    (98, 517, 0x005a90f0),
    (130, 511, 0xff8070c0),
    (158, 512, 0xff88a0f0),
    (188, 508, 0xff6c90f4),
    (238, 508, 0x0040a0ff),
    (280, 500, 0xff2a34b4),
    (308, 495.5, 0xff3830a8),
    (346, 493.5, 0xff5444b0),
    (384, 494, 0xff4c50c8),
    (413, 496, 0xff4038c4),
    (450, 496.5, 0xffe070b0),
    (470, 497, 0xfffbd8b8),
    (490, 498, 0xfffdf4fa),
    (514, 503, 0xffece4ff),
    (550, 509, 0x0080b8ff),
  ],
];

/// The slope behind the crest on the right. Its columns are slanted folds,
/// light and dark in turn, and its last row is the white of the second flare.
const _hollow = <List<_Knot>>[
  [
    (858, 450, 0x00a090e4),
    (888, 449, 0x00907ce8),
    (917, 455, 0x00907ae8),
    (946, 468, 0x007c84ee),
    (978, 472, 0x00547cfa),
    (1003, 473.5, 0x003a7cf8),
    (1019, 476, 0x00387cf8),
    (1036, 478, 0x00307cfa),
    (1066, 480, 0x002c7cfa),
    (1105, 485, 0x003084fa),
    (1160, 493, 0x00328cf4),
  ],
  [
    (862, 457, 0x00c8b0ec),
    (890, 457, 0xffb090ec),
    (921, 467, 0xffc0aaf0),
    (946, 474, 0xff8ca0fe),
    (978, 477.5, 0xff5a80f8),
    (1003, 479, 0xff8470dc),
    (1019, 482, 0xffd0a8e4),
    (1036, 484.5, 0xffa8bafc),
    (1066, 485.5, 0xff6480f0),
    (1105, 491.5, 0xffb888c0),
    (1150, 497.5, 0x008cb0f0),
  ],
  [
    (864, 461, 0x00f0dcec),
    (893, 463, 0xfff0dcec),
    (920, 475, 0xfff0f0ff),
    (945, 481, 0xff3c74f4),
    (977, 483.5, 0xff1a30bc),
    (996, 487.5, 0xff3068f4),
    (1011, 489.5, 0xff1c28a4),
    (1030, 493, 0xff2250dc),
    (1056, 498, 0xff14186c),
    (1098, 497, 0xff363698),
    (1136, 503, 0xff302f80),
  ],
  [
    (868, 466, 0x00ffffff),
    (896, 468, 0xffffffff),
    (921, 483, 0xffffffff),
    (938, 490, 0xff60b0fd),
    (956, 497, 0xff2a68f4),
    (969, 505, 0xff5a9cfe),
    (985, 511.5, 0xff3a40cc),
    (1002, 517, 0xff3880ff),
    (1026, 516, 0xff1c22a0),
    (1056, 514, 0xff3464ec),
    (1096, 512, 0xff182068),
  ],
  [
    (870, 478, 0x00fff8c0),
    (893, 480, 0xfffff8c0),
    (915, 498, 0xfffffcf0),
    (930, 508, 0xffffffff),
    (940, 514, 0xfffffffa),
    (951, 520, 0xfffdf0f4),
    (965, 527, 0xffc0a0ec),
    (983, 531, 0xff7c90f8),
    (1003, 534, 0xff7c7ce8),
    (1032, 532, 0xff4c60e4),
    (1080, 526, 0xff26238c),
  ],
];

/// The front dune: its lit crest, then the contours under it.
const _dune = <List<_Knot>>[
  [
    (-15, 508, 0x00b6e2fb),
    (105, 505.5, 0x00a0a8ec),
    (165, 500.5, 0x00b0bce8),
    (235, 498, 0x005aa0ff),
    (310, 488.5, 0x00625bdd),
    (380, 485.5, 0x007c7ae0),
    (440, 486.5, 0x00d090e8),
    (505, 489, 0x00f8f0ff),
    (570, 489, 0x004fa8ff),
    (655, 477.5, 0x0068c0ff),
    (790, 458, 0x00c0d8fd),
    (856, 452, 0x005a88f8),
    (886, 462, 0x00fff0c0),
    (945, 504, 0x00fffff0),
    (1010, 522.5, 0x005a68f3),
    (1080, 501, 0x00244cd0),
    (1145, 493, 0x0060a0f0),
    (1247, 503, 0x0078b0d0),
  ],
  [
    (-15, 517, 0xffe7def9),
    (105, 513, 0xffc0b4f6),
    (165, 507, 0xffb8b8fb),
    (235, 505, 0xff649bff),
    (310, 493.5, 0xff7987ff),
    (380, 490.5, 0xffa399f9),
    (440, 490.5, 0xffcc94f4),
    (505, 494, 0xffe4d4ff),
    (570, 497, 0xff8fd2ff),
    (655, 484, 0xff68d0ff),
    (790, 464, 0xffbcd8ff),
    (856, 457, 0xff5a5cd0),
    (886, 466.5, 0xfffff4c0),
    (945, 509, 0xfffff0b8),
    (1010, 527, 0xff7070e4),
    (1080, 506.5, 0xff3060e8),
    (1145, 499, 0xff5c80d0),
    (1247, 508, 0xffa08888),
  ],
  [
    (-15, 524, 0xffb08cdb),
    (105, 522, 0xff9b81e4),
    (165, 519.5, 0xff6a58be),
    (235, 512, 0xff423aaa),
    (310, 499.5, 0xff2c2e9c),
    (380, 496, 0xff372883),
    (440, 497.5, 0xff563c9a),
    (505, 500.5, 0xff6a58c8),
    (570, 506, 0xff243ba5),
    (655, 491, 0xff1b3886),
    (790, 471, 0xff0c1450),
    (856, 462, 0xff3c1450),
    (886, 474.5, 0xffe8482a),
    (945, 516, 0xffe85444),
    (1010, 530.5, 0xff804a98),
    (1080, 513, 0xff1a2088),
    (1145, 504.5, 0xff242a70),
    (1247, 512.5, 0xff3a1424),
  ],
  [
    (-15, 530.5, 0xff7a56a4),
    (105, 525.5, 0xff9c7ccc),
    (165, 528, 0xffb85cbc),
    (235, 525, 0xff463589),
    (310, 512, 0xff242077),
    (380, 503.5, 0xff34237f),
    (440, 505, 0xff6a48ac),
    (505, 512, 0xff583494),
    (570, 515, 0xff160e48),
    (655, 500, 0xff080224),
    (790, 482, 0xff08031a),
    (856, 488, 0xff1a041a),
    (886, 494, 0xff6a0e24),
    (945, 525, 0xff781c34),
    (1010, 534, 0xff5e1e50),
    (1080, 518.5, 0xff2a34b0),
    (1145, 510, 0xff222a74),
    (1247, 516, 0xff180c26),
  ],
  [
    (-15, 538, 0xff8082d0),
    (105, 528.5, 0xffa894c4),
    (165, 535.5, 0xffa690b0),
    (235, 544, 0xffa890e6),
    (310, 528, 0xff909cff),
    (380, 513, 0xff9a8ceb),
    (440, 509, 0xff9884d6),
    (505, 517.5, 0xffa448c2),
    (570, 526, 0xff432096),
    (655, 511.5, 0xff2a1076),
    (790, 494, 0xff21023d),
    (856, 510, 0xff4a0833),
    (886, 519.5, 0xff55163a),
    (945, 534, 0xff521949),
    (1010, 539, 0xff4e204a),
    (1080, 523, 0xff242078),
    (1145, 516, 0xff141546),
    (1247, 519, 0xff0e0a26),
  ],
  [
    (-15, 545, 0xff5a5ab4),
    (105, 533, 0xff644488),
    (165, 541, 0xffc45ab4),
    (235, 549.5, 0xffceaee6),
    (310, 534, 0xff6852c8),
    (380, 519.5, 0xff6a2a6c),
    (440, 519.5, 0xff7a3080),
    (505, 524, 0xff541c70),
    (570, 534, 0xff261460),
    (655, 522, 0xff110537),
    (790, 510, 0xff0b011c),
    (856, 523, 0xff230220),
    (886, 531, 0xff330824),
    (945, 541, 0xff4e1946),
    (1010, 543, 0xff4b1c46),
    (1080, 528, 0xff302888),
    (1145, 522, 0xff222264),
    (1247, 523, 0xff120e2c),
  ],
  [
    (-15, 551, 0xff56448e),
    (105, 540.5, 0xffb05cae),
    (165, 545, 0xff9858b0),
    (235, 553, 0xffe6c6ea),
    (310, 537.5, 0xff704cc6),
    (380, 531, 0xff4e2262),
    (440, 534, 0xff562262),
    (505, 533, 0xff341a5a),
    (570, 542, 0xff2a1e70),
    (655, 541, 0xff371a76),
    (790, 519.5, 0xff16042e),
    (856, 536, 0xff370d4c),
    (886, 543, 0xff441452),
    (945, 548, 0xff5f1854),
    (1010, 549, 0xff5c1a52),
    (1080, 540, 0xff44185a),
    (1145, 532, 0xff1c1044),
    (1247, 531, 0xff0c052a),
  ],
  [
    (-15, 556, 0xff755e88),
    (105, 546.5, 0xff9c6ca8),
    (165, 549, 0xffc090c8),
    (235, 557, 0xfff5d6da),
    (310, 542, 0xff8346c0),
    (380, 541, 0xff9a48ae),
    (440, 550.5, 0xffa854b8),
    (505, 559, 0xff8038b6),
    (570, 549, 0xff38288e),
    (655, 549, 0xff351560),
    (790, 533, 0xff330946),
    (856, 546, 0xff401461),
    (886, 550, 0xff4c186a),
    (945, 555, 0xff711e76),
    (1010, 556, 0xff822077),
    (1080, 552, 0xff5a1661),
    (1145, 547, 0xff340b42),
    (1247, 548, 0xff10011a),
  ],
  [
    (-15, 561, 0xffb4a2a8),
    (105, 554, 0xffd29db9),
    (165, 554, 0xffedc7de),
    (235, 562, 0xffffe9db),
    (310, 548, 0xff955e8c),
    (380, 549, 0xff6c3070),
    (440, 559, 0xff98387f),
    (505, 564, 0xff9238b4),
    (570, 557, 0xff482882),
    (655, 557, 0xff3e1c6a),
    (790, 548, 0xff400c54),
    (856, 557, 0xff401463),
    (886, 559, 0xff4c1870),
    (945, 561, 0xff6d1c7b),
    (1010, 561, 0xff7c1970),
    (1080, 560, 0xff68125d),
    (1145, 557, 0xff3f0e46),
    (1247, 556, 0xff190123),
  ],
  [
    (-15, 570, 0xffecd9ec),
    (105, 571, 0xfffdf4f0),
    (165, 571, 0xfffdf5ee),
    (235, 571, 0xfffdfdf8),
    (310, 571, 0xfffdece2),
    (380, 572, 0xfffaf1ec),
    (440, 572, 0xfffbe0f0),
    (505, 573, 0xffe498d9),
    (570, 573, 0xff9038e0),
    (655, 573, 0xff6c28c8),
    (790, 573, 0xff5c1cb0),
    (856, 573, 0xff5a1ca4),
    (886, 573, 0xff5a1c9c),
    (945, 573, 0xff741ca0),
    (1010, 573, 0xff841c90),
    (1080, 573, 0xff7c1a90),
    (1145, 573, 0xff5c1888),
    (1247, 573, 0xff240a48),
  ],
];

/// The level line of light and the lines that fall away under it, with their
/// glow on the ground.
const _floor = <List<_Knot>>[
  [
    (-15, 561, 0x00beaeaf),
    (270, 556, 0x00fbe6d8),
    (430, 560, 0x00e8a0c0),
    (560, 564.5, 0x008f36da),
    (690, 565, 0x006a20c8),
    (850, 565, 0x005a18b0),
    (1000, 565, 0x00801c98),
    (1110, 565, 0x007a2098),
    (1247, 566, 0x00321871),
  ],
  [
    (-15, 567, 0xffecdcec),
    (270, 568, 0xfffffefa),
    (430, 569.5, 0xfffffcff),
    (560, 571, 0xfffbdcff),
    (690, 571.5, 0xffeec4ff),
    (850, 572, 0xffc4c0fe),
    (1000, 571.5, 0xffe4b4fc),
    (1110, 572, 0xfff0cafe),
    (1247, 571.5, 0xffcbc0e4),
  ],
  [
    (-15, 572, 0xffa575a9),
    (270, 572.5, 0xffffd4ea),
    (430, 575, 0xffffcdf0),
    (560, 576, 0xfffda0fc),
    (690, 576, 0xfff98cff),
    (850, 576.5, 0xffe0aeff),
    (1000, 579, 0xffccbcff),
    (1110, 577, 0xff84bcfe),
    (1247, 576, 0xff9098da),
  ],
  [
    (-15, 576, 0xff884f84),
    (270, 581, 0xfff726a6),
    (430, 585.5, 0xfff611aa),
    (560, 587, 0xffd824e4),
    (690, 588, 0xff7a24e2),
    (850, 587, 0xff501eae),
    (1000, 588.5, 0xff331a6c),
    (1110, 587.5, 0xff2a2676),
    (1247, 582, 0xff243a94),
  ],
  [
    (-15, 579, 0xffa87494),
    (270, 583.5, 0xfff650b0),
    (430, 588.5, 0xfff63cb8),
    (560, 591, 0xffc820cc),
    (690, 593, 0xff7a2cdc),
    (850, 598, 0xff7e40e2),
    (1000, 598, 0xff4438c4),
    (1110, 592.5, 0xff2a3cb8),
    (1247, 584, 0xff222c74),
  ],
  [
    (-15, 581, 0xffcfa0b0),
    (270, 584.5, 0xfffa78c0),
    (430, 590, 0xfffb70cc),
    (560, 594, 0xffd83cd2),
    (690, 597, 0xffa844f0),
    (850, 603, 0xffb454f6),
    (1000, 620.5, 0xff44309c),
    (1110, 628, 0xff100c3a),
    (1247, 618, 0xff030410),
  ],
  [
    (-15, 582.5, 0xffecbcb4),
    (270, 586, 0xffffb0dc),
    (430, 592, 0xfffc98d8),
    (560, 596.5, 0xffec70e4),
    (690, 601.5, 0xfffa98fc),
    (850, 609.5, 0xffff76f0),
    (1000, 627.5, 0xffc844b0),
    (1110, 641, 0xff602462),
    (1247, 652, 0xff0c0212),
  ],
  [
    (-15, 584, 0xfff9cdb4),
    (270, 587.5, 0xffffc4e6),
    (430, 593.5, 0xffffb4f2),
    (560, 599, 0xffffb8fc),
    (690, 605, 0xfffea0ea),
    (850, 618, 0xffec4fa4),
    (1000, 636.5, 0xff6c3494),
    (1110, 649.5, 0xff1e1844),
    (1247, 667, 0xff060210),
  ],
  [
    (-15, 585.5, 0xfff0bc90),
    (270, 589.5, 0xffffc8d8),
    (430, 595.5, 0xffffb6f0),
    (560, 601, 0xffffb4fa),
    (690, 609, 0xffffb0f2),
    (850, 627, 0xffffb6dc),
    (1000, 647.5, 0xffffaabc),
    (1110, 663, 0xff944a62),
    (1247, 680, 0xff0e000e),
  ],
  [
    (-15, 591, 0xffc87044),
    (270, 595, 0xfff85464),
    (430, 599.5, 0xfff42c98),
    (560, 605.5, 0xffdc2cc4),
    (690, 614, 0xffee46dc),
    (850, 636, 0xfff830b4),
    (1000, 656, 0xfff62c90),
    (1110, 671, 0xff812862),
    (1247, 688, 0xff0e040f),
  ],
  [
    (-15, 602, 0xff82342a),
    (270, 604, 0xffcc2c4c),
    (430, 606, 0xffc80f6c),
    (560, 612, 0xff840d88),
    (690, 621, 0xff7c0e86),
    (850, 647, 0xff901060),
    (1000, 665, 0xffac1a5a),
    (1110, 680, 0xff5b143c),
    (1247, 697, 0xff0c020c),
  ],
  [
    (-15, 620, 0xff220812),
    (270, 628, 0xff360422),
    (430, 632, 0xff280228),
    (560, 640, 0xff1c0038),
    (690, 650, 0xff20022e),
    (850, 664, 0xff380228),
    (1000, 690, 0xff320020),
    (1110, 705, 0xff1e0215),
    (1247, 706, 0xff060006),
  ],
  [
    (-15, 690, 0xff000000),
    (270, 735, 0xff000000),
    (430, 765, 0xff000000),
    (560, 772, 0xff000000),
    (690, 768, 0xff000000),
    (850, 830, 0xff000000),
    (1000, 845, 0xff000000),
    (1110, 830, 0xff000000),
    (1247, 760, 0xff000000),
  ],
];

/// Faint streaks on the ground and a dim copper line below them.
const _streaks = <List<_Knot>>[
  [
    (420, 660, 0x00300840),
    (680, 668, 0x00300838),
    (930, 692, 0x00480830),
    (1180, 738, 0x00300418),
  ],
  [
    (420, 668, 0x00300840),
    (680, 679, 0x80300844),
    (930, 706, 0x90480834),
    (1180, 756, 0x00300418),
  ],
  [
    (420, 674, 0x000a0010),
    (680, 689, 0x7008000a),
    (930, 719, 0x80100008),
    (1180, 772, 0x00080004),
  ],
  [
    (420, 680, 0x00300840),
    (680, 699, 0x70280630),
    (930, 733, 0x80340420),
    (1180, 788, 0x00200408),
  ],
  [
    (420, 684, 0x000a0010),
    (680, 707, 0x6008000a),
    (930, 748, 0x60100004),
    (1180, 804, 0x00080002),
  ],
  [
    (420, 689, 0x001c100c),
    (680, 714.5, 0xff240c12),
    (930, 757, 0xff3a120c),
    (1180, 816, 0x00240a06),
  ],
  [
    (420, 697, 0x00100614),
    (680, 722.5, 0x30140408),
    (930, 766, 0x58260408),
    (1180, 826, 0x000a0301),
  ],
  [
    (420, 708, 0x00100614),
    (680, 750, 0x00180410),
    (930, 802, 0x001c0406),
    (1180, 840, 0x000a0301),
  ],
];
