import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const apexGrain = OMeshGrain(
  amount: 0.02,
  scatter: 0.5,
  shadows: 0.5,
  midtones: 1,
  highlights: 0.6,
);

final GalleryEntry apexEntry = stillLayers(
  'Apex',
  'Five meshes: a dark ground, a fan of streaks, a plate with one hard edge, '
      'a thin blade of light and the red line that bends away over them.',
  (k) {
    // Where the turn sits: up to a tenth of the picture to either side.
    final turn = (k[0] - 0.5) * 0.2 * _side;
    // How far the line along the top drops, and the turn with it.
    final drop = (0.5 - k[1]) * 0.2 * _side;
    // How far from the turn the light of the streaks carries: above 0 it runs
    // out towards the left, below 0 it draws back.
    final reach = 1.1 * (k[2] - 0.5);

    Offset move(Offset p) => _move(p, turn, drop);
    return [
      _sheet(_ground, move),
      _sheet(_fan, move, reach: reach),
      _sheet(_plate, move, reach: reach),
      _sheet(_blade, move, reach: reach),
      _sheet(_arc, move),
    ];
  },
  knobs: const [Knob('Turn', 0.5), Knob('Horizon', 0.5), Knob('Reach', 0.5)],
);

/// Shifts [p] by [turn] across and [drop] down. The shift across is full at the
/// turn and fades to the left edge, and to the right one when the turn moves
/// away from it. The drop is full at the height of the turn and fades towards
/// the top and the bottom.
Offset _move(Offset p, double turn, double drop) {
  final x = math.max<double>(0, p.dx / 835);
  final past = (p.dx - 835) / (_side - 835);
  final across = x < 1
      ? 1.25 * x - 0.25 * math.pow(x, 5)
      : turn > 0
          ? 1.0
          : math.max<double>(0, 1 - past * past);
  final down = smooth(p.dy < 392 ? p.dy / 392 : (_side - p.dy) / (_side - 392));
  return p + Offset(turn * across, drop * down);
}

/// The side of the square the points are placed on.
const _side = 1024.0;

/// One streak: the points it runs through and the color at each.
class _Row {
  const _Row(this.points, this.colors);

  final List<Offset> points;
  final List<Color> colors;
}

/// A mesh with a row for each streak. Rows are smooth curves through their
/// points, columns are straight between rows.
///
/// [move] places each point. [reach] slides the colors along the rows, away
/// from the last column above 0 and towards it below 0; both ends stay put.
OMeshRect _sheet(
  List<_Row> rows,
  Offset Function(Offset p) move, {
  double reach = 0,
}) {
  final cols = rows.first.points.length;
  final points = [
    for (final row in rows) [for (final p in row.points) move(p)],
  ];
  OVertex at(Offset p) => OVertex(p.dx / _side, p.dy / _side);

  double slide(double t) => t + reach * t * (1 - t);

  final vertices = <OVertex>[];
  for (var r = 0; r < rows.length; r++) {
    final row = points[r];
    for (var c = 0; c < cols; c++) {
      final p = row[c];
      final slope = _slope(row, c);
      vertices.add(
        BezierOVertex(
          p.dx / _side,
          p.dy / _side,
          north: r == 0 ? null : at(p + (points[r - 1][c] - p) / 3),
          south:
              r == rows.length - 1 ? null : at(p + (points[r + 1][c] - p) / 3),
          west: c == 0 ? null : at(p - slope * ((p - row[c - 1]).distance / 3)),
          east: c == cols - 1
              ? null
              : at(p + slope * ((row[c + 1] - p).distance / 3)),
        ),
      );
    }
  }
  return OMeshRect(
    width: cols,
    height: rows.length,
    vertices: vertices,
    colors: [
      for (final row in rows)
        for (var c = 0; c < cols; c++) ramp(row.colors, slide(c / (cols - 1))),
    ],
  );
}

/// The direction of a curve through [points] at the point [i], weighted
/// towards the nearer neighbor.
Offset _slope(List<Offset> points, int i) {
  Offset chord(int a) {
    final d = points[a + 1] - points[a];
    return d / d.distance;
  }

  if (i == 0) return chord(0);
  if (i == points.length - 1) return chord(i - 1);
  final before = (points[i] - points[i - 1]).distance;
  final after = (points[i + 1] - points[i]).distance;
  return (chord(i - 1) * after + chord(i) * before) / (before + after);
}

/// The ground: a dark haze over a black floor, with a dim red glow behind the
/// turn.
const _ground = <_Row>[
  // The top of the picture.
  _Row(
    [
      Offset(-20, -12),
      Offset(420, -12),
      Offset(620, -12),
      Offset(780, -12),
      Offset(910, -12),
      Offset(1044, -12),
    ],
    [
      C(0xff000504),
      C(0xff000305),
      C(0xff000205),
      C(0xff010708),
      C(0xff000408),
      C(0xff000408),
    ],
  ),
  // Teal haze.
  _Row(
    [
      Offset(-20, 190),
      Offset(420, 190),
      Offset(620, 190),
      Offset(780, 190),
      Offset(910, 190),
      Offset(1044, 190),
    ],
    [
      C(0xff000306),
      C(0xff010b11),
      C(0xff030e18),
      C(0xff030e18),
      C(0xff000d15),
      C(0xff010910),
    ],
  ),
  // The foot of the haze, where the red glow sits.
  _Row(
    [
      Offset(-20, 345),
      Offset(420, 345),
      Offset(620, 345),
      Offset(780, 345),
      Offset(910, 345),
      Offset(1044, 345),
    ],
    [
      C(0xff030912),
      C(0xff131325),
      C(0xff29172e),
      C(0xff25142a),
      C(0xff131222),
      C(0xff04101c),
    ],
  ),
  // Just above the red line.
  _Row(
    [
      Offset(-20, 373),
      Offset(420, 382),
      Offset(620, 387),
      Offset(780, 391),
      Offset(910, 404),
      Offset(1044, 425),
    ],
    [
      C(0xff05111e),
      C(0xff201b35),
      C(0xff3b1b38),
      C(0xff3a1733),
      C(0xff20152b),
      C(0xff0b1322),
    ],
  ),
  // Just below it.
  _Row(
    [
      Offset(-20, 384),
      Offset(420, 396),
      Offset(620, 400),
      Offset(780, 405),
      Offset(910, 425),
      Offset(1044, 455),
    ],
    [
      C(0xff000606),
      C(0xff0b0c16),
      C(0xff271327),
      C(0xff4a2450),
      C(0xff2e1f42),
      C(0xff0f1d38),
    ],
  ),
  // Behind the blade.
  _Row(
    [
      Offset(-20, 480),
      Offset(420, 480),
      Offset(620, 480),
      Offset(780, 480),
      Offset(925, 480),
      Offset(1044, 485),
    ],
    [
      C(0xff01050f),
      C(0xff0f1322),
      C(0xff281c32),
      C(0xff3a1c3c),
      C(0xff1a1123),
      C(0xff163058),
    ],
  ),
  // Behind the fan.
  _Row(
    [
      Offset(-20, 640),
      Offset(420, 640),
      Offset(620, 640),
      Offset(780, 640),
      Offset(910, 640),
      Offset(1044, 640),
    ],
    [
      C(0xff000807),
      C(0xff100c18),
      C(0xff241020),
      C(0xff1c1020),
      C(0xff050d18),
      C(0xff010f1b),
    ],
  ),
  // Lower down, almost black.
  _Row(
    [
      Offset(-20, 820),
      Offset(420, 820),
      Offset(620, 820),
      Offset(780, 820),
      Offset(910, 820),
      Offset(1044, 820),
    ],
    [
      C(0xff050407),
      C(0xff120709),
      C(0xff1a0c12),
      C(0xff070710),
      C(0xff020912),
      C(0xff000807),
    ],
  ),
  // The bottom of the picture.
  _Row(
    [
      Offset(-20, 1040),
      Offset(420, 1040),
      Offset(620, 1040),
      Offset(780, 1040),
      Offset(910, 1040),
      Offset(1044, 1040),
    ],
    [
      C(0xff0d0302),
      C(0xff110c11),
      C(0xff030303),
      C(0xff000408),
      C(0xff000405),
      C(0xff020607),
    ],
  ),
];

/// The fan: a hot streak and a violet one under the plate, from the bottom left
/// to the turn.
const _fan = <_Row>[
  // The dark rim, under the edge of the plate.
  _Row(
    [
      Offset(-20, 874),
      Offset(280, 720.5),
      Offset(400, 660),
      Offset(505, 607),
      Offset(605, 556),
      Offset(715, 499.4),
      Offset(776, 468),
      Offset(808.6, 449),
      Offset(836.5, 422),
      Offset(821, 401),
    ],
    [
      C(0xff000201),
      C(0xff0c0c17),
      C(0xff221934),
      C(0xff33213f),
      C(0xff452e5a),
      C(0xff57315f),
      C(0xff432853),
      C(0xff43254f),
      C(0xff54275a),
      C(0xff5e2a60),
    ],
  ),
  // Where the dark ends.
  _Row(
    [
      Offset(-20, 915),
      Offset(280, 755),
      Offset(400, 687),
      Offset(505, 625),
      Offset(605, 571),
      Offset(715, 510.6),
      Offset(777, 477),
      Offset(813, 454),
      Offset(843, 423.5),
      Offset(836, 396),
    ],
    [
      C(0xff000000),
      C(0xff020202),
      C(0xff0f0506),
      C(0xff200c14),
      C(0xff30132c),
      C(0xff461c3f),
      C(0xff451c40),
      C(0xff49204a),
      C(0xff562757),
      C(0xff59295c),
    ],
  ),
  // The pink side of the hot streak.
  _Row(
    [
      Offset(-20, 965),
      Offset(280, 787),
      Offset(400, 718),
      Offset(505, 657),
      Offset(605, 589.5),
      Offset(715, 521.6),
      Offset(781, 482),
      Offset(819.5, 458),
      Offset(850, 425),
      Offset(843, 397),
    ],
    [
      C(0xff040301),
      C(0xff22101a),
      C(0xff5a2040),
      C(0xffb45a86),
      C(0xffddabd2),
      C(0xffedc3c2),
      C(0xffbc5573),
      C(0xff712c5b),
      C(0xff542756),
      C(0xff572557),
    ],
  ),
  // Its core, yellow near the turn and red away from it.
  _Row(
    [
      Offset(-20, 1005),
      Offset(280, 829),
      Offset(400, 748),
      Offset(505, 679),
      Offset(605, 612.5),
      Offset(715, 539),
      Offset(786, 488.5),
      Offset(826, 461.5),
      Offset(855, 427),
      Offset(851, 397),
    ],
    [
      C(0xff0d0302),
      C(0xff2d0c11),
      C(0xff781d31),
      C(0xffe25d6c),
      C(0xfffbcdb2),
      C(0xfffcf6c1),
      C(0xffdf7d82),
      C(0xff652a59),
      C(0xff4e2754),
      C(0xff552454),
    ],
  ),
  // The orange edge below the core.
  _Row(
    [
      Offset(-20, 1022),
      Offset(280, 841),
      Offset(400, 761.5),
      Offset(505, 691.8),
      Offset(605, 623.5),
      Offset(715, 547),
      Offset(789, 493),
      Offset(831, 464),
      Offset(857, 428),
      Offset(854, 397),
    ],
    [
      C(0xff0d0302),
      C(0xff290a10),
      C(0xff6f1929),
      C(0xffdb4a50),
      C(0xfffcb985),
      C(0xfffbe39d),
      C(0xffd26874),
      C(0xff59274f),
      C(0xff4d2653),
      C(0xff532554),
    ],
  ),
  // A dark hair along that edge.
  _Row(
    [
      Offset(-20, 1025),
      Offset(280, 844.5),
      Offset(400, 765),
      Offset(505, 695.3),
      Offset(605, 627),
      Offset(715, 550.4),
      Offset(790.5, 494.8),
      Offset(833, 465.3),
      Offset(858.3, 428.8),
      Offset(855.5, 397),
    ],
    [
      C(0xff0c0302),
      C(0xff26090e),
      C(0xff661423),
      C(0xffc02f3c),
      C(0xffea935f),
      C(0xffebc076),
      C(0xffc2596b),
      C(0xff54264f),
      C(0xff4c2552),
      C(0xff532655),
    ],
  ),
  // A bright hair right under it.
  _Row(
    [
      Offset(-20, 1027),
      Offset(280, 846.5),
      Offset(400, 767),
      Offset(505, 697.4),
      Offset(605, 629.2),
      Offset(715, 552.6),
      Offset(792, 496.5),
      Offset(834, 466.2),
      Offset(859.6, 429.4),
      Offset(857, 397),
    ],
    [
      C(0xff0c0302),
      C(0xff24080d),
      C(0xff651322),
      C(0xffc4343f),
      C(0xfff28c5b),
      C(0xfff7b975),
      C(0xffbd5569),
      C(0xff53264f),
      C(0xff4c2552),
      C(0xff532655),
    ],
  ),
  // Where the hot streak ends.
  _Row(
    [
      Offset(-20, 1045),
      Offset(280, 860),
      Offset(400, 781),
      Offset(505, 708),
      Offset(605, 638.5),
      Offset(715, 559.8),
      Offset(796.5, 502.5),
      Offset(838, 468.5),
      Offset(862, 430),
      Offset(859, 398),
    ],
    [
      C(0xff0c0403),
      C(0xff1a0709),
      C(0xff4a0e18),
      C(0xff882133),
      C(0xffc0424e),
      C(0xffce5367),
      C(0xff7f305d),
      C(0xff522650),
      C(0xff4c2552),
      C(0xff552757),
    ],
  ),
  // The dim red between the two streaks.
  _Row(
    [
      Offset(-20, 1060),
      Offset(280, 880),
      Offset(400, 797),
      Offset(505, 724),
      Offset(605, 660),
      Offset(708, 584),
      Offset(793, 518),
      Offset(845, 471),
      Offset(865, 432),
      Offset(862, 398),
    ],
    [
      C(0xff050501),
      C(0xff120705),
      C(0xff2d090f),
      C(0xff551621),
      C(0xff7d2b48),
      C(0xff9e4072),
      C(0xff763162),
      C(0xff4f2856),
      C(0xff4b2554),
      C(0xff57295a),
    ],
  ),
  // Where the violet streak begins.
  _Row(
    [
      Offset(60, 1060),
      Offset(320, 915),
      Offset(430, 828),
      Offset(530, 747),
      Offset(625, 676),
      Offset(717, 604),
      Offset(788, 537),
      Offset(850, 474),
      Offset(869, 434),
      Offset(866, 399),
    ],
    [
      C(0xff010401),
      C(0xff0a0804),
      C(0xff1c0b0b),
      C(0xff3e1722),
      C(0xff783356),
      C(0xffa05a8e),
      C(0xff844c81),
      C(0xff522c5a),
      C(0xff4b2857),
      C(0xff5a2b5e),
    ],
  ),
  // Its pink side.
  _Row(
    [
      Offset(250, 1060),
      Offset(430, 900),
      Offset(500, 825),
      Offset(588, 752),
      Offset(665, 675),
      Offset(738, 603),
      Offset(797, 545),
      Offset(854, 482),
      Offset(874, 438),
      Offset(872, 400),
    ],
    [
      C(0xff060503),
      C(0xff1d0f16),
      C(0xff341722),
      C(0xff6f385b),
      C(0xffab6a9d),
      C(0xffb78fc3),
      C(0xff9e7eb5),
      C(0xff5e407b),
      C(0xff4d2b5f),
      C(0xff4e285a),
    ],
  ),
  // Its core.
  _Row(
    [
      Offset(330, 1060),
      Offset(494, 895),
      Offset(568, 820),
      Offset(640, 750),
      Offset(700, 672),
      Offset(762, 608),
      Offset(810, 553),
      Offset(858, 490),
      Offset(882, 442),
      Offset(880, 401),
    ],
    [
      C(0xff110c0f),
      C(0xff2e1b2d),
      C(0xff523559),
      C(0xff836ba8),
      C(0xffabaeea),
      C(0xffb2c3f4),
      C(0xff9ca8e8),
      C(0xff6a549b),
      C(0xff4d316a),
      C(0xff50295e),
    ],
  ),
  // Its blue side.
  _Row(
    [
      Offset(400, 1060),
      Offset(549, 906),
      Offset(609, 836),
      Offset(676, 760),
      Offset(736, 688),
      Offset(791, 620),
      Offset(836, 562),
      Offset(884, 500),
      Offset(894, 446),
      Offset(892, 403),
    ],
    [
      C(0xff110c11),
      C(0xff2a1b2e),
      C(0xff402d51),
      C(0xff533f77),
      C(0xff54488a),
      C(0xff4b4684),
      C(0xff3e396f),
      C(0xff302651),
      C(0xff432e5e),
      C(0xff562e65),
    ],
  ),
  // Where it is gone.
  _Row(
    [
      Offset(510, 1060),
      Offset(655, 912),
      Offset(706, 845),
      Offset(758, 769),
      Offset(802, 701),
      Offset(840, 635),
      Offset(875, 577),
      Offset(908, 512),
      Offset(926, 456),
      Offset(920, 410),
    ],
    [
      C(0x00090709),
      C(0x00180f1a),
      C(0x0024192d),
      C(0x002e2240),
      C(0x002f2849),
      C(0x00292545),
      C(0x00211e3a),
      C(0x001a152d),
      C(0x00251934),
      C(0x002f1938),
    ],
  ),
];

/// The plate: a band of light that ends in one hard edge and curls around at
/// the turn.
const _plate = <_Row>[
  // Where the light begins.
  _Row(
    [
      Offset(-20, 668),
      Offset(130, 617),
      Offset(280, 571),
      Offset(430, 516),
      Offset(580, 482),
      Offset(700, 441),
      Offset(745, 424),
      Offset(760, 419),
      Offset(768, 413),
      Offset(770, 405),
      Offset(768, 398),
    ],
    [
      C(0x0001090a),
      C(0x00030c13),
      C(0x0008101a),
      C(0x0013182a),
      C(0x00241a31),
      C(0x00341f3e),
      C(0x003d2145),
      C(0x00421e46),
      C(0x00472248),
      C(0x0056264e),
      C(0x0051254e),
    ],
  ),
  // Halfway up.
  _Row(
    [
      Offset(-20, 722),
      Offset(130, 677),
      Offset(280, 624),
      Offset(430, 560),
      Offset(580, 505),
      Offset(710, 457),
      Offset(762, 437),
      Offset(783, 428.5),
      Offset(798, 420),
      Offset(795.5, 411.5),
      Offset(781, 398),
    ],
    [
      C(0xff2e1217),
      C(0xff412134),
      C(0xff644571),
      C(0xff5f558b),
      C(0xff675b97),
      C(0xff54417c),
      C(0xff4c356a),
      C(0xff513263),
      C(0xff4f2b61),
      C(0xff4b2652),
      C(0xff51254a),
    ],
  ),
  // The ridge, pink away from the turn and pale blue near it.
  _Row(
    [
      Offset(-20, 748),
      Offset(130, 695),
      Offset(280, 642),
      Offset(430, 583),
      Offset(580, 530),
      Offset(710, 480),
      Offset(778, 449.5),
      Offset(796, 435),
      Offset(817.5, 421.5),
      Offset(809.5, 411),
      Offset(789, 398),
    ],
    [
      C(0xff591f24),
      C(0xff682e46),
      C(0xff8c669a),
      C(0xffa8a4dc),
      C(0xffb4d0ed),
      C(0xffb1ceef),
      C(0xff9298dc),
      C(0xff8272c0),
      C(0xff6c478e),
      C(0xff643570),
      C(0xff55244e),
    ],
  ),
  // The flat of the plate.
  _Row(
    [
      Offset(-20, 798),
      Offset(130, 736),
      Offset(280, 677),
      Offset(430, 613),
      Offset(580, 552),
      Offset(708, 490),
      Offset(777, 456.5),
      Offset(800.8, 438.6),
      Offset(825, 421.4),
      Offset(812, 409.4),
      Offset(791.5, 398.3),
    ],
    [
      C(0xff210e13),
      C(0xff281727),
      C(0xff352b50),
      C(0xff6b71b2),
      C(0xffb1d7f1),
      C(0xffcbe8f1),
      C(0xffa0a9e6),
      C(0xff8778c7),
      C(0xff6c4388),
      C(0xff673975),
      C(0xff55254d),
    ],
  ),
  // Just inside the edge.
  _Row(
    [
      Offset(-20, 865),
      Offset(130, 790),
      Offset(280, 716),
      Offset(430, 640.3),
      Offset(580, 564.5),
      Offset(700, 502.8),
      Offset(772.6, 462.6),
      Offset(804.4, 441.8),
      Offset(827.5, 421.2),
      Offset(814.2, 407.6),
      Offset(794, 398.5),
    ],
    [
      C(0xff0c0b12),
      C(0xff17162a),
      C(0xff302a4f),
      C(0xff7a7fc3),
      C(0xffc5e2f5),
      C(0xffddf6f3),
      C(0xffafbeed),
      C(0xff857cca),
      C(0xff6b4082),
      C(0xff69396f),
      C(0xff56254f),
    ],
  ),
  // The edge, a bright hair.
  _Row(
    [
      Offset(-20, 872),
      Offset(130, 794.3),
      Offset(280, 719.3),
      Offset(430, 643.2),
      Offset(580, 567.2),
      Offset(700, 505.4),
      Offset(774, 465.6),
      Offset(806.4, 445.2),
      Offset(831.8, 421.6),
      Offset(817, 405.6),
      Offset(795, 397.8),
    ],
    [
      C(0xff0e0d17),
      C(0xff231f37),
      C(0xff4c4470),
      C(0xffb9b2e5),
      C(0xffd7e8fe),
      C(0xffe1f4fd),
      C(0xffa7abe4),
      C(0xff8277c4),
      C(0xff6a4083),
      C(0xff6a3470),
      C(0xff662d5f),
    ],
  ),
  // Just outside it, a dark rim.
  _Row(
    [
      Offset(-20, 877),
      Offset(131, 798.8),
      Offset(281.5, 722.6),
      Offset(431.5, 646.4),
      Offset(581.5, 570.4),
      Offset(701.6, 508.6),
      Offset(776.4, 469.4),
      Offset(809.4, 450),
      Offset(837.2, 422),
      Offset(821.5, 401),
      Offset(797, 396),
    ],
    [
      C(0xff000201),
      C(0xff02060f),
      C(0xff0c0c17),
      C(0xff281d3a),
      C(0xff42305a),
      C(0xff5a3464),
      C(0xff432853),
      C(0xff43254f),
      C(0xff54275a),
      C(0xff5e2a60),
      C(0xff622f61),
    ],
  ),
];

/// The blade: a thin line of blue light with a soft glow above it, a dark gap
/// below and a faint second line under that.
const _blade = <_Row>[
  // The top of the glow.
  _Row(
    [
      Offset(-20, 539),
      Offset(100, 517),
      Offset(230, 491),
      Offset(360, 466),
      Offset(490, 444),
      Offset(610, 422),
      Offset(730, 402.8),
      Offset(776, 397.5),
    ],
    [
      C(0x00010d18),
      C(0x00031120),
      C(0x000b172c),
      C(0x00121830),
      C(0x001b182f),
      C(0x002a172b),
      C(0x004f2144),
      C(0x008a3063),
    ],
  ),
  // The glow, close to the line.
  _Row(
    [
      Offset(-20, 563.6),
      Offset(100, 539.6),
      Offset(230, 509.2),
      Offset(360, 483),
      Offset(490, 458),
      Offset(610, 434.5),
      Offset(730, 410.8),
      Offset(776, 400.5),
    ],
    [
      C(0xff041226),
      C(0xff142242),
      C(0xff2d4182),
      C(0xff43579b),
      C(0xff5560a5),
      C(0xff5e5398),
      C(0xff4b2653),
      C(0x00722b5d),
    ],
  ),
  // The line.
  _Row(
    [
      Offset(-20, 566),
      Offset(100, 541.8),
      Offset(230, 514),
      Offset(360, 488),
      Offset(490, 462.7),
      Offset(610, 438.8),
      Offset(730, 414),
      Offset(776, 402.5),
    ],
    [
      C(0xff293a57),
      C(0xff273659),
      C(0xff4f69b4),
      C(0xff9dbbf9),
      C(0xffbad3fc),
      C(0xffa29fe2),
      C(0xff4c2d5d),
      C(0x00873063),
    ],
  ),
  // The gap, right under the line.
  _Row(
    [
      Offset(-20, 568.6),
      Offset(100, 544.4),
      Offset(230, 517.6),
      Offset(360, 492),
      Offset(490, 466.8),
      Offset(610, 443),
      Offset(730, 418),
      Offset(776, 405.5),
    ],
    [
      C(0xff01070f),
      C(0xff020f1c),
      C(0xff0b1935),
      C(0xff0f1f42),
      C(0xff1d2650),
      C(0xff2a2250),
      C(0xff301a3c),
      C(0x0053254c),
    ],
  ),
  // The foot of the gap.
  _Row(
    [
      Offset(-20, 590.5),
      Offset(100, 562.5),
      Offset(230, 535),
      Offset(360, 506),
      Offset(490, 477.5),
      Offset(610, 449.5),
      Offset(730, 421.8),
      Offset(776, 407.5),
    ],
    [
      C(0xff000201),
      C(0xff000302),
      C(0xff01060e),
      C(0xff030d18),
      C(0xff11132b),
      C(0xff1e1534),
      C(0xff341c43),
      C(0x004f2448),
    ],
  ),
  // The second line.
  _Row(
    [
      Offset(-20, 622.5),
      Offset(100, 586.5),
      Offset(230, 550),
      Offset(360, 520),
      Offset(490, 489),
      Offset(610, 456.5),
      Offset(730, 427.8),
      Offset(776, 411.5),
    ],
    [
      C(0xff01060e),
      C(0xff020f18),
      C(0xff0f1a2f),
      C(0xff1d2a51),
      C(0xff30386f),
      C(0xff443a6f),
      C(0xff3a2045),
      C(0x00492146),
    ],
  ),
  // Where it is gone.
  _Row(
    [
      Offset(-20, 650.5),
      Offset(100, 606.5),
      Offset(230, 567),
      Offset(360, 536),
      Offset(490, 504),
      Offset(610, 471),
      Offset(730, 436.8),
      Offset(776, 418.5),
    ],
    [
      C(0x00000908),
      C(0x00010811),
      C(0x00040f17),
      C(0x000b131f),
      C(0x0017172a),
      C(0x00291b32),
      C(0x00381e41),
      C(0x00441e46),
    ],
  ),
];

/// The red line along the top, which turns blue as it falls away to the right.
const _arc = <_Row>[
  // The top of its glow.
  _Row(
    [
      Offset(-20, 358.5),
      Offset(400, 365.5),
      Offset(560, 369.5),
      Offset(690, 375.5),
      Offset(775, 378.5),
      Offset(845, 383.5),
      Offset(905, 382.5),
      Offset(970, 389),
      Offset(1045, 408),
    ],
    [
      C(0x00010912),
      C(0x001c192f),
      C(0x00301c36),
      C(0x00481b39),
      C(0x0046183a),
      C(0x003c1b38),
      C(0x002b1933),
      C(0x00271836),
      C(0x00121c32),
    ],
  ),
  // Close above.
  _Row(
    [
      Offset(-20, 367.5),
      Offset(400, 376.5),
      Offset(560, 381.5),
      Offset(690, 386.5),
      Offset(775, 389.3),
      Offset(845, 394.3),
      Offset(905, 399),
      Offset(970, 416),
      Offset(1045, 458),
    ],
    [
      C(0xff020e1a),
      C(0xff2c2348),
      C(0xff6f3360),
      C(0xffaa3e65),
      C(0xffb8456b),
      C(0xff9e4070),
      C(0xff653269),
      C(0xff35346b),
      C(0xff243d7a),
    ],
  ),
  // The line.
  _Row(
    [
      Offset(-20, 372.5),
      Offset(400, 381.5),
      Offset(560, 385.5),
      Offset(690, 389.5),
      Offset(775, 392.5),
      Offset(845, 398.5),
      Offset(905, 407.5),
      Offset(970, 429),
      Offset(1045, 480),
    ],
    [
      C(0xff071321),
      C(0xff392c58),
      C(0xff864170),
      C(0xffee7a99),
      C(0xffe3778b),
      C(0xffbd558c),
      C(0xff8258a8),
      C(0xff4853a3),
      C(0xff1f3a72),
    ],
  ),
  // Close below.
  _Row(
    [
      Offset(-20, 377.5),
      Offset(400, 386.5),
      Offset(560, 389.5),
      Offset(690, 393),
      Offset(775, 397),
      Offset(845, 405.5),
      Offset(905, 420),
      Offset(970, 455),
      Offset(1045, 540),
    ],
    [
      C(0xff010d17),
      C(0xff211937),
      C(0xff452141),
      C(0xff9b345b),
      C(0xff993564),
      C(0xff6d2d62),
      C(0xff5b3873),
      C(0xff303267),
      C(0xff0f2146),
    ],
  ),
  // The foot of its glow.
  _Row(
    [
      Offset(-20, 382.5),
      Offset(400, 393.5),
      Offset(560, 399.5),
      Offset(690, 403.5),
      Offset(775, 408.5),
      Offset(845, 423.5),
      Offset(905, 450),
      Offset(970, 505),
      Offset(1045, 665),
    ],
    [
      C(0x0001050d),
      C(0x000d0e18),
      C(0x001e101e),
      C(0x003c1830),
      C(0x004e2449),
      C(0x00582758),
      C(0x003a264f),
      C(0x00171630),
      C(0x00031225),
    ],
  ),
];
