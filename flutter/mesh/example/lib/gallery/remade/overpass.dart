import 'dart:math' as math;

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:flutter/widgets.dart';
import 'package:mesh/mesh.dart';

const overpassGrain = OMeshGrain(
  amount: 0.018,
  scatter: 0.8,
  midtones: 0.8,
  highlights: 0.4,
);

final GalleryEntry overpassEntry = stillLayers(
  'Overpass',
  'Three bundles of trails, one row a trail, curve along a black road over '
      'a fan of straight rays and soft blocks.',
  _build,
  knobs: const [
    Knob('Streaks', 1, min: 0.45, max: 2),
    Knob('Road width', 1, min: 0.2, max: 2),
  ],
  tessellation: 20,
  aspect: _width / _height,
);

/// The size all positions below are given in.
const double _width = 1232;
const double _height = 928;

(double, double) _unit(double x, double y) => (x / _width, y / _height);

/// A path the trails follow: where it sits across the bundle, and the points
/// it passes at the stations of the bundle.
typedef _Guide = (double, List<Offset>);

/// One trail: where it sits across the bundle, and its colours at the
/// columns of the mesh.
typedef _Row = (double, List<Color>);

/// How far along the run each station of a bundle is, and each column of its
/// mesh.
const List<double> _leftStations = [0, 0.1, 0.27, 0.64, 1];
const List<double> _leftRuns = [0, 0.1, 0.24, 0.64, 1];
const List<double> _bendStations = [0, 0.061, 0.132, 0.245, 0.435, 0.649, 1];
const List<double> _bendRuns = [0, 0.065, 0.145, 0.28, 1];
const List<double> _rightStations = [0, 0.15, 0.33, 0.6, 1];
const List<double> _rightRuns = [0, 0.19, 0.42, 1];

/// The paths of the bundle along the left wall, from the wall side inwards.
const List<_Guide> _leftGuides = [
  (
    -0.08,
    [
      Offset(414, 554),
      Offset(402, 558),
      Offset(365, 572),
      Offset(200, 622),
      Offset(-16, 664),
    ],
  ),
  (
    0,
    [
      Offset(424, 550),
      Offset(420, 561),
      Offset(375, 582),
      Offset(200, 642),
      Offset(-16, 694),
    ],
  ),
  (
    0.3,
    [
      Offset(448, 541),
      Offset(463, 564),
      Offset(391, 617),
      Offset(200, 704),
      Offset(-16, 779),
    ],
  ),
  (
    0.5,
    [
      Offset(462, 541),
      Offset(485, 566),
      Offset(408, 643),
      Offset(200, 747),
      Offset(-16, 826),
    ],
  ),
];

/// The paths of the bundle beside it, which turns the tight bend, from under
/// the first one out to the road.
const List<_Guide> _bendGuides = [
  (
    0,
    [
      Offset(438, 541),
      Offset(456, 565),
      Offset(434, 588),
      Offset(396, 610),
      Offset(298, 655),
      Offset(178, 704),
      Offset(-16, 772),
    ],
  ),
  (
    0.1,
    [
      Offset(440, 541),
      Offset(468, 566),
      Offset(446, 600),
      Offset(400, 628),
      Offset(300, 680),
      Offset(180, 732),
      Offset(-16, 797),
    ],
  ),
  (
    0.27,
    [
      Offset(443, 541),
      Offset(479, 570),
      Offset(456, 606),
      Offset(400, 646),
      Offset(300, 702),
      Offset(180, 752),
      Offset(-16, 836),
    ],
  ),
  (
    0.42,
    [
      Offset(456, 539),
      Offset(494, 572),
      Offset(475, 610),
      Offset(400, 667),
      Offset(300, 725),
      Offset(180, 787),
      Offset(-16, 866),
    ],
  ),
  (
    0.5,
    [
      Offset(478, 543),
      Offset(507, 575),
      Offset(486, 612),
      Offset(400, 678),
      Offset(300, 737),
      Offset(180, 798),
      Offset(-16, 880),
    ],
  ),
  (
    0.58,
    [
      Offset(486, 543),
      Offset(523, 575),
      Offset(503, 615),
      Offset(400, 690),
      Offset(300, 748),
      Offset(180, 810),
      Offset(-16, 913),
    ],
  ),
  (
    0.68,
    [
      Offset(504, 547),
      Offset(538, 582),
      Offset(520, 624),
      Offset(400, 703),
      Offset(300, 762),
      Offset(180, 830),
      Offset(-16, 928),
    ],
  ),
  (
    0.8,
    [
      Offset(520, 550),
      Offset(552, 590),
      Offset(533, 636),
      Offset(418, 728),
      Offset(318, 795),
      Offset(200, 866),
      Offset(20, 960),
    ],
  ),
  (
    0.9,
    [
      Offset(536, 555),
      Offset(562, 600),
      Offset(540, 646),
      Offset(480, 722),
      Offset(400, 800),
      Offset(290, 880),
      Offset(160, 980),
    ],
  ),
  (
    1,
    [
      Offset(550, 558),
      Offset(580, 615),
      Offset(565, 690),
      Offset(510, 770),
      Offset(440, 850),
      Offset(360, 920),
      Offset(290, 985),
    ],
  ),
];

/// The paths of the bundle on the right, from the road outwards.
const List<_Guide> _rightGuides = [
  (
    -0.5,
    [
      Offset(506, 552),
      Offset(492, 640),
      Offset(400, 760),
      Offset(250, 870),
      Offset(60, 990),
    ],
  ),
  (
    -0.3,
    [
      Offset(514, 548),
      Offset(586, 624),
      Offset(596, 690),
      Offset(560, 810),
      Offset(480, 960),
    ],
  ),
  (
    -0.12,
    [
      Offset(519, 546),
      Offset(597, 604),
      Offset(630, 700),
      Offset(645, 810),
      Offset(645, 960),
    ],
  ),
  (
    0,
    [
      Offset(522, 545),
      Offset(604, 588),
      Offset(668, 664),
      Offset(706, 770),
      Offset(766, 945),
    ],
  ),
  (
    0.12,
    [
      Offset(522, 543.5),
      Offset(609, 583),
      Offset(692, 659),
      Offset(746, 764),
      Offset(822, 945),
    ],
  ),
  (
    0.2,
    [
      Offset(522, 542),
      Offset(612, 580),
      Offset(701, 653),
      Offset(771, 768),
      Offset(850, 945),
    ],
  ),
  (
    0.33,
    [
      Offset(522, 541),
      Offset(618, 575),
      Offset(711, 647),
      Offset(800, 754),
      Offset(920, 945),
    ],
  ),
  (
    0.42,
    [
      Offset(522, 540),
      Offset(625, 570),
      Offset(725, 641),
      Offset(830, 752),
      Offset(972, 945),
    ],
  ),
  (
    0.53,
    [
      Offset(522, 537.5),
      Offset(630, 564),
      Offset(743, 633),
      Offset(872, 751),
      Offset(1078, 950),
    ],
  ),
  (
    0.72,
    [
      Offset(522, 533),
      Offset(647, 555),
      Offset(770, 608),
      Offset(950, 722),
      Offset(1290, 943),
    ],
  ),
  (
    0.86,
    [
      Offset(522, 529),
      Offset(652, 549),
      Offset(793, 600),
      Offset(970, 675),
      Offset(1290, 843),
    ],
  ),
  (
    1,
    [
      Offset(522, 524),
      Offset(655, 543),
      Offset(800, 583),
      Offset(985, 640),
      Offset(1290, 761),
    ],
  ),
];

/// The trails of the three bundles; the thin ones sit between close neighbours.
const List<_Row> _leftRows = [
  (
    -0.05,
    [C(0x008445c3), C(0x00b897ef), C(0x00bc9cee), C(0x008343a9), C(0x002d2265)],
  ),
  (
    -0.031,
    [C(0x00a064d8), C(0x80c078e4), C(0xe0d47ccc), C(0xe0bc48bc), C(0x40442a74)],
  ),
  (
    -0.015,
    [C(0x00a64cc7), C(0xffc878e6), C(0xffc48ce0), C(0xff843aa8), C(0xff3a2670)],
  ),
  (
    0.001,
    [C(0x00b353cd), C(0xffcb77e6), C(0xfff28ade), C(0xffff3a66), C(0xff5c2050)],
  ),
  (
    0.013,
    [C(0x00ba58d0), C(0xffbf72e0), C(0xffd480dc), C(0xff8c2a86), C(0xff3c2468)],
  ),
  (
    0.028,
    [C(0x00c15bd4), C(0xffd98def), C(0xfff48cdc), C(0xffee2c78), C(0xff4c2068)],
  ),
  (
    0.045,
    [C(0x00c65ed8), C(0xffe39de9), C(0xffd888e6), C(0xff7440c8), C(0xff5c2464)],
  ),
  (
    0.088,
    [C(0x00c95fda), C(0xfffee1fc), C(0xfffbc2fa), C(0xffcc54d4), C(0xff5a36aa)],
  ),
  (
    0.112,
    [C(0x00c75dd6), C(0xfffde0fe), C(0xfffdd8fe), C(0xffa466e4), C(0xff4630a0)],
  ),
  (
    0.18,
    [C(0x00c251cc), C(0xfff2a9f7), C(0xffe8a8f6), C(0xff4830b4), C(0xff201c66)],
  ),
  (
    0.24,
    [C(0x00d755cd), C(0xffe878dc), C(0xffd294f0), C(0xff2c1054), C(0xff340c48)],
  ),
  (
    0.25,
    [C(0x00de5bcf), C(0xfffab0f8), C(0xffdca0f2), C(0xff50184a), C(0xff701440)],
  ),
  (
    0.258,
    [C(0x00de5bcf), C(0xffe06cd4), C(0xffc884ec), C(0xff281468), C(0xff1c0a48)],
  ),
  (
    0.273,
    [C(0x00f06bd8), C(0xfff887f5), C(0xffeeb4ff), C(0xff4036e0), C(0xff1f2f9a)],
  ),
  (
    0.287,
    [C(0x00f873db), C(0xffd858c8), C(0xffb85ce4), C(0xff480a5c), C(0xff2c1860)],
  ),
  (
    0.298,
    [C(0x00fa77d9), C(0xfff87ef4), C(0xffee4cb8), C(0xffa82460), C(0xff701a48)],
  ),
  (
    0.314,
    [C(0x00f873db), C(0x00fc80d8), C(0x00a830a4), C(0x001c1860), C(0x0010104a)],
  ),
];

const List<_Row> _bendRows = [
  (
    0,
    [C(0x00d860c0), C(0x00f880ec), C(0xffa8349c), C(0xff3c2c98), C(0xff121352)],
  ),
  (
    0.07,
    [C(0x00d850b0), C(0xfffd70c0), C(0xffa02c84), C(0xff3c288c), C(0xff0b1040)],
  ),
  (
    0.25,
    [C(0x00d048a8), C(0xffff8284), C(0xffff5a60), C(0xff681848), C(0xff120a26)],
  ),
  (
    0.28,
    [C(0x00c840a8), C(0xffff8480), C(0xfff64064), C(0xff901e42), C(0xff200828)],
  ),
  (
    0.37,
    [C(0x00b03090), C(0xfffa50b8), C(0xffd8349c), C(0xff482080), C(0xff0c0e34)],
  ),
  (
    0.43,
    [C(0x00b03078), C(0xfff44ac0), C(0xfff03c94), C(0xff482890), C(0xff0f1450)],
  ),
  (
    0.47,
    [C(0x00b03078), C(0xffd034b0), C(0xffa82878), C(0xff300e50), C(0xff14103e)],
  ),
  (
    0.495,
    [C(0x00b03078), C(0xfff04c90), C(0xffff3058), C(0xffa81858), C(0xff1c1048)],
  ),
  (
    0.515,
    [C(0x00982878), C(0xff801448), C(0xff681448), C(0xff340e50), C(0xff181450)],
  ),
  (
    0.548,
    [C(0x00882068), C(0xffe03c60), C(0xff5c1040), C(0xff240e48), C(0xff1c1a5c)],
  ),
  (
    0.569,
    [C(0x00882068), C(0xff6c104c), C(0xff5c1048), C(0xff18124c), C(0xff161a60)],
  ),
  (
    0.58,
    [C(0x00a04070), C(0xffff98b0), C(0xffc04c9c), C(0xff282a8c), C(0xff202c88)],
  ),
  (
    0.591,
    [C(0x00802058), C(0xff70144c), C(0xff641044), C(0xff100a44), C(0xff0c1660)],
  ),
  (
    0.655,
    [C(0x00701848), C(0xff90184a), C(0xffa02250), C(0xff130b3c), C(0xff161a6c)],
  ),
  (
    0.685,
    [C(0x00601448), C(0xff902056), C(0xffd4346e), C(0xff561656), C(0xff2a1f78)],
  ),
  (
    0.72,
    [C(0x00581450), C(0xff541040), C(0xffb82a68), C(0xff2c1046), C(0xff161a72)],
  ),
  (
    0.79,
    [C(0x00501250), C(0xff400b34), C(0xff74183e), C(0xff130828), C(0xff0c1156)],
  ),
  (
    0.9,
    [C(0x00400c40), C(0xff2c0a30), C(0xff241044), C(0xff0b0b32), C(0xff040826)],
  ),
  (
    1,
    [C(0x00380c38), C(0x00380b1c), C(0x00250510), C(0x00040213), C(0x0002072d)],
  ),
];

const List<_Row> _rightRows = [
  (
    -0.5,
    [C(0x00480e3c), C(0xff8e2064), C(0xff04082b), C(0xff050a33)],
  ),
  (
    -0.3,
    [C(0x00480e3c), C(0xff781422), C(0xff160306), C(0xff02000c)],
  ),
  (
    -0.13,
    [C(0x00480e3c), C(0xff3d0a19), C(0xff1c0606), C(0xff040203)],
  ),
  (
    0,
    [C(0x00480e3c), C(0xff6d131b), C(0xff4c110d), C(0xff1a0a18)],
  ),
  (
    0.113,
    [C(0x00480e3c), C(0xffba212a), C(0xffd52d2e), C(0xff4a184b)],
  ),
  (
    0.17,
    [C(0x00480e3c), C(0xffdc2534), C(0xfff63c42), C(0xff832993)],
  ),
  (
    0.19,
    [C(0x00480e3c), C(0xffe62b39), C(0xfff83c3e), C(0xffd42c86)],
  ),
  (
    0.207,
    [C(0x00480e3c), C(0xffee3041), C(0xfff83a3f), C(0xffa82688)],
  ),
  (
    0.29,
    [C(0x00480e3c), C(0xfff33a4a), C(0xfffb5a48), C(0xff8c2060)],
  ),
  (
    0.313,
    [C(0x00481050), C(0xfff63d51), C(0xfffa5e48), C(0xffb72a62)],
  ),
  (
    0.338,
    [C(0x00481050), C(0xfff9415c), C(0xfffe7d56), C(0xfff2505c)],
  ),
  (
    0.363,
    [C(0x00481050), C(0xfff6466a), C(0xfffa8a60), C(0xfff05860)],
  ),
  (
    0.385,
    [C(0x00481050), C(0xfffd557c), C(0xfffd9a68), C(0xfffd7066)],
  ),
  (
    0.396,
    [C(0x00481050), C(0xfffc587b), C(0xfff88c66), C(0xfff6645c)],
  ),
  (
    0.409,
    [C(0x00481050), C(0xfffc5c7c), C(0xfffc9e78), C(0xffff7c6e)],
  ),
  (
    0.427,
    [C(0x00481050), C(0xfffd688a), C(0xfffea480), C(0xfff66e6c)],
  ),
  (
    0.438,
    [C(0x00481050), C(0xfffc77a0), C(0xfff6906e), C(0xfff8747c)],
  ),
  (
    0.465,
    [C(0x006a30e4), C(0xfffc84c4), C(0xfffc9890), C(0xfffc6cba)],
  ),
  (
    0.505,
    [C(0x006a30e4), C(0xfffaa8f6), C(0xfffdc0e6), C(0xfffa9ce8)],
  ),
  (
    0.529,
    [C(0x006a30e4), C(0xffffd0ff), C(0xffffecf8), C(0xffffcce0)],
  ),
  (
    0.543,
    [C(0x006a30e4), C(0xfffcb8f8), C(0xfffbd6e8), C(0xfffc9ed2)],
  ),
  (
    0.555,
    [C(0x006a30e4), C(0xffffb8f6), C(0xffffd8ea), C(0xffff9ccc)],
  ),
  (
    0.6,
    [C(0x006a30e4), C(0xfffb80be), C(0xfffd97ab), C(0xfff05c94)],
  ),
  (
    0.615,
    [C(0x006a30e4), C(0xfffc7bac), C(0xfff98088), C(0xffe44670)],
  ),
  (
    0.65,
    [C(0x006a30e4), C(0xfffb6e80), C(0xfffb6e6d), C(0xffcd3071)],
  ),
  (
    0.715,
    [C(0x006a30e4), C(0xfffe80a8), C(0xfffc6bab), C(0xff5636c0)],
  ),
  (
    0.737,
    [C(0x006a30e4), C(0xfffc7490), C(0xfff45070), C(0xff6c287c)],
  ),
  (
    0.765,
    [C(0x006a30e4), C(0xfffa6f89), C(0xfffb535c), C(0xff6e38b4)],
  ),
  (
    0.79,
    [C(0x006a30e4), C(0xfffa6474), C(0xfff85848), C(0xff761e74)],
  ),
  (
    0.825,
    [C(0x006a30e4), C(0xfffa626e), C(0xfffa7648), C(0xffa81f5c)],
  ),
  (
    0.852,
    [C(0x006a30e4), C(0xfffa636d), C(0xffff9e56), C(0xffc02a58)],
  ),
  (
    0.863,
    [C(0x006a30e4), C(0xfffa636d), C(0xfffc8c50), C(0xfff45068)],
  ),
  (
    0.874,
    [C(0x006a30e4), C(0xfff96370), C(0xfffc8850), C(0xffb82860)],
  ),
  (
    0.905,
    [C(0x006a30e4), C(0xfffa6980), C(0xfffc8856), C(0xffd83870)],
  ),
  (
    1,
    [C(0x003a28d0), C(0x00f96286), C(0x00fb7a56), C(0x00fc6478)],
  ),
];

/// Rays: the height each has at the right side, where its first two colours
/// are, and its colours there and at the right side.
const List<(double, List<double>, List<Color>)> _rays = [
  (
    82,
    [820, 960],
    [C(0x00301850), C(0x00301850), C(0x00301850)],
  ),
  (
    91,
    [800, 980],
    [C(0x003a1440), C(0x3042184c), C(0x4848205c)],
  ),
  (
    100,
    [780, 960],
    [C(0x00200d2c), C(0x301c1a54), C(0x701e1b60)],
  ),
  (
    125,
    [750, 950],
    [C(0x0024103a), C(0xc0241c5e), C(0xe0202068)],
  ),
  (
    160,
    [750, 940],
    [C(0x0034102c), C(0xff3c2270), C(0xff312a8a)],
  ),
  (
    195,
    [745, 925],
    [C(0x00441234), C(0xff5a2884), C(0xff46309e)],
  ),
  (
    232,
    [745, 920],
    [C(0x00481238), C(0xff662a84), C(0xff5031a7)],
  ),
  (
    239,
    [745, 920],
    [C(0x00501538), C(0xff88347e), C(0xff5e42c0)],
  ),
  (
    246,
    [745, 920],
    [C(0x0050153b), C(0xff822a74), C(0xff5233af)],
  ),
  (
    278,
    [745, 880],
    [C(0x0058183c), C(0xff8c2256), C(0xff6934a9)],
  ),
  (
    285,
    [745, 880],
    [C(0x0060193e), C(0xffa82c5c), C(0xff7e40a8)],
  ),
  (
    292,
    [745, 880],
    [C(0x0058193d), C(0xff82203e), C(0xff67309d)],
  ),
  (
    345,
    [755, 885],
    [C(0x00651f44), C(0xff63192d), C(0xff5a1f4c)],
  ),
  (
    393,
    [770, 860],
    [C(0x00802a40), C(0xff86212f), C(0xffb52b3a)],
  ),
  (
    397,
    [770, 860],
    [C(0x00a0344d), C(0xffac3e3e), C(0xffd04a42)],
  ),
  (
    401,
    [770, 860],
    [C(0x00882b40), C(0xff92222c), C(0xffbe2c34)],
  ),
  (
    430,
    [700, 930],
    [C(0x00c44a64), C(0xff981f22), C(0xffa62a28)],
  ),
  (
    455,
    [700, 930],
    [C(0x00c84c64), C(0xffb02824), C(0xffc6342a)],
  ),
  (
    468,
    [700, 930],
    [C(0x00cc5068), C(0xffa42422), C(0xffac2c26)],
  ),
  (
    521,
    [690, 880],
    [C(0x00d84c58), C(0xffda3c30), C(0xfffb4b3b)],
  ),
  (
    527,
    [690, 880],
    [C(0x00dc4a54), C(0xffcc362e), C(0xfff24a38)],
  ),
  (
    534,
    [690, 880],
    [C(0x00e04a50), C(0xffe0402f), C(0xffff5640)],
  ),
  (
    578,
    [680, 870],
    [C(0x00f45650), C(0xfff04a38), C(0xfffb7044)],
  ),
  (
    584,
    [715, 920],
    [C(0x00f85a50), C(0xffff8c46), C(0xfffc9458)],
  ),
  (
    592,
    [680, 870],
    [C(0x00f85850), C(0xfff44f3a), C(0xfffb8c54)],
  ),
  (
    640,
    [680, 860],
    [C(0x00fc6050), C(0xfffd6248), C(0xfffbba88)],
  ),
  (
    700,
    [690, 870],
    [C(0x00fc7050), C(0xfffc7c52), C(0xfffa9066)],
  ),
  (
    748,
    [690, 890],
    [C(0x00fc7050), C(0xfffe8854), C(0xffff5486)],
  ),
  (
    800,
    [690, 870],
    [C(0x00fc6858), C(0xfffb7450), C(0xffcc2c6c)],
  ),
];

/// The wall on the left: the height of each row at the left side, partway
/// and at its end, where those two points are, and its colours.
const List<(List<double>, List<double>, List<Color>)> _wallRows = [
  ([200, 320, 345], [262, 346], [C(0x00041023), C(0x0018082a), C(0x002e1f74)]),
  ([335, 383, 396], [262, 346], [C(0xff121643), C(0xff210d30), C(0x00301e70)]),
  ([372, 420, 430], [300, 350], [C(0xff1e1e68), C(0xff2c1038), C(0x004a2a90)]),
  ([406, 446, 452], [300, 404], [C(0xff1c2278), C(0xb034266c), C(0x004434b0)]),
  ([434, 474, 496], [300, 404], [C(0xff1d2271), C(0xff3f3db4), C(0xff403cc0)]),
  ([480, 499, 502], [290, 412], [C(0xff141140), C(0xff342c7e), C(0xff4450c4)]),
  ([512, 514, 513], [230, 412], [C(0xff131444), C(0xff221f6a), C(0xff505cd0)]),
  (
    [514.2, 516, 515],
    [230, 412],
    [C(0xff7a1c4c), C(0xff421c62), C(0xff5866d2)],
  ),
  (
    [516.4, 518, 517],
    [230, 412],
    [C(0xff10144a), C(0xff241e66), C(0xff5a6ad4)],
  ),
  (
    [526.8, 524.8, 524],
    [230, 412],
    [C(0xff121546), C(0xff252270), C(0xff6a78d8)],
  ),
  (
    [529, 526.8, 526],
    [230, 412],
    [C(0xffa81f48), C(0xff5c204e), C(0xff727eda)],
  ),
  (
    [531.2, 528.8, 528],
    [230, 412],
    [C(0xff12154c), C(0xff262472), C(0xff7884dc)],
  ),
  ([575, 559, 541], [200, 412], [C(0xff171f7c), C(0xff302fae), C(0xffb4bcf4)]),
  ([592, 570, 550], [200, 412], [C(0xff2434b8), C(0xff4a54e2), C(0xfff4f8ff)]),
  ([650, 607, 576], [200, 412], [C(0xff221f80), C(0xff5c48c8), C(0xffe0a8ee)]),
  ([735, 675, 630], [200, 412], [C(0xff46236a), C(0xff8a4ab0), C(0xffe8b0f4)]),
];

/// The sky: the height of each row, where its columns are, and its colours.
const List<(double, List<double>, List<Color>)> _skyRows = [
  (
    -10,
    [-20, 262, 325, 400, 480, 640, 800, 1250],
    [
      C(0xff041440),
      C(0xff000306),
      C(0xff030914),
      C(0xff030f25),
      C(0xff041024),
      C(0xff03102a),
      C(0xff021131),
      C(0xff0e1445),
    ],
  ),
  (
    150,
    [-20, 262, 325, 385, 480, 640, 800, 1250],
    [
      C(0xff040e29),
      C(0xff00070d),
      C(0xff010b16),
      C(0xff031538),
      C(0xff051642),
      C(0xff06153c),
      C(0xff05143b),
      C(0xff181a55),
    ],
  ),
  (
    275,
    [-20, 262, 335, 365, 480, 640, 850, 1250],
    [
      C(0xff09112c),
      C(0xff060c21),
      C(0xff0c164a),
      C(0xff142678),
      C(0xff112b8f),
      C(0xff0e2676),
      C(0xff0c0b26),
      C(0xff30246c),
    ],
  ),
  (
    370,
    [-20, 262, 345, 354, 480, 640, 765, 1250],
    [
      C(0xff1c1c62),
      C(0xff180c28),
      C(0xff2b1e76),
      C(0xff3e37b6),
      C(0xff4948c4),
      C(0xff22228a),
      C(0xff0c0a20),
      C(0xff7a2648),
    ],
  ),
  (
    440,
    [-20, 262, 347, 353, 480, 640, 800, 1250],
    [
      C(0xff1c1f68),
      C(0xff3b2060),
      C(0xff3c2474),
      C(0xff5a40bc),
      C(0xff5a48c8),
      C(0xff331f72),
      C(0xff571c41),
      C(0xffb52e2b),
    ],
  ),
  (
    635,
    [-20, 262, 347, 440, 600, 690, 860, 1250],
    [
      C(0xff1d299c),
      C(0xff8a60d0),
      C(0xffc78ce6),
      C(0xff48103a),
      C(0xff5a1e4c),
      C(0xfffb585c),
      C(0xfffd6450),
      C(0xfffc9a60),
    ],
  ),
];

/// The tall blocks where the road ends: where each column is, its heights
/// from the top down, and its colours.
const List<(double, List<double>, List<Color>)> _streetBlocks = [
  (
    356,
    [375, 430, 450, 480, 520, 570],
    [
      C(0x005a48c8),
      C(0x306a56d0),
      C(0x005c44c4),
      C(0x003f35b8),
      C(0x00727cd9),
      C(0x00e0a8ee),
    ],
  ),
  (
    397,
    [375, 441, 468, 486, 520, 570],
    [
      C(0x005a4cd0),
      C(0x707060dc),
      C(0x005a44cc),
      C(0x003f35b8),
      C(0x00727cd9),
      C(0x00e0a8ee),
    ],
  ),
  (
    404,
    [375, 444, 464, 486, 522, 575],
    [
      C(0x006254d4),
      C(0xc06254d4),
      C(0xff6d50d9),
      C(0xff4c3bd2),
      C(0xe06a72da),
      C(0x40e0c0f4),
    ],
  ),
  (
    412,
    [375, 420, 450, 486, 520, 575],
    [
      C(0x005850cc),
      C(0xc05850cc),
      C(0xff6a58dc),
      C(0xff5048d6),
      C(0xff5a60d0),
      C(0xffc48eea),
    ],
  ),
  (
    421,
    [375, 432, 462, 488, 511, 570],
    [
      C(0x005f50d0),
      C(0xff5f50d0),
      C(0xff8074ee),
      C(0xff8684ee),
      C(0xff3b34b2),
      C(0xffd080e8),
    ],
  ),
  (
    431,
    [375, 436, 466, 494, 513, 560],
    [
      C(0x005647c8),
      C(0xff5647c8),
      C(0xff4c48d2),
      C(0xff6660ea),
      C(0xff2c2690),
      C(0xffc86cdc),
    ],
  ),
  (
    452,
    [370, 425, 464, 488, 512, 570],
    [
      C(0x005048c8),
      C(0xff6f4fcd),
      C(0xff7044bc),
      C(0xff642268),
      C(0xff3c1040),
      C(0xff942e8c),
    ],
  ),
  (
    480,
    [360, 420, 462, 488, 512, 570],
    [
      C(0x005048c8),
      C(0xff7755d4),
      C(0xff8c4cca),
      C(0xff98328a),
      C(0xff621443),
      C(0xff7e1952),
    ],
  ),
  (
    512,
    [360, 420, 462, 500, 540, 590],
    [
      C(0x004444c4),
      C(0xff7352d4),
      C(0xff7e48cc),
      C(0xff581c50),
      C(0xff4c103c),
      C(0x004a1038),
    ],
  ),
  (
    534,
    [350, 420, 452, 512, 528, 556],
    [
      C(0x003a42bf),
      C(0xff644cce),
      C(0xff6a44c0),
      C(0xff4c2c98),
      C(0xff5232bc),
      C(0x003e0e36),
    ],
  ),
  (
    612,
    [340, 405, 450, 505, 548, 580],
    [
      C(0x003a42bf),
      C(0x00644cce),
      C(0x006a44c0),
      C(0x004c2c98),
      C(0x005232bc),
      C(0x003e0e36),
    ],
  ),
];

/// The tall slivers of light on the right, laid out in the same way.
const List<(double, List<double>, List<Color>)> _slivers = [
  (
    552,
    [385, 456, 510, 540],
    [C(0x00603c98), C(0x00603c98), C(0x00683898), C(0x009048d0)],
  ),
  (
    600,
    [385, 453, 510, 550],
    [C(0x00482a88), C(0xc0482a88), C(0xe05e2e88), C(0x00b048c8)],
  ),
  (
    634,
    [385, 451, 510, 552],
    [C(0x0062206c), C(0xff62206c), C(0xff903074), C(0xffdc5298)],
  ),
  (
    656,
    [385, 450, 510, 558],
    [C(0x00742262), C(0xff742262), C(0xffa03c78), C(0xfff45c84)],
  ),
  (
    671,
    [385, 448, 508, 562],
    [C(0x007a2870), C(0xff7a2870), C(0xffb04c96), C(0xfff65a74)],
  ),
  (
    685,
    [385, 447, 508, 567],
    [C(0x007a2874), C(0xff7a2874), C(0xffa44888), C(0xfff85a68)],
  ),
  (
    692,
    [372, 444, 512, 568],
    [C(0x006c34a4), C(0xff6c34a4), C(0xffa45ccc), C(0xfff85a68)],
  ),
  (
    699,
    [385, 446, 508, 570],
    [C(0x00802a80), C(0xff802a80), C(0xffb45098), C(0xfff85a60)],
  ),
  (
    735,
    [385, 446, 508, 580],
    [C(0x0070287c), C(0xff70287c), C(0xffcc5cb8), C(0xfffa5a58)],
  ),
  (
    749,
    [385, 448, 508, 585],
    [C(0x00622668), C(0xff622668), C(0xffbc56a0), C(0xfffa5a56)],
  ),
  (
    763,
    [385, 450, 508, 589],
    [C(0x005e2a70), C(0xff5e2a70), C(0xffb456b8), C(0xfffa5a54)],
  ),
  (
    776,
    [385, 452, 508, 593],
    [C(0x005a2050), C(0xff5a2050), C(0xffcc5684), C(0xfffa5a52)],
  ),
  (
    816,
    [390, 456, 508, 605],
    [C(0x00701e3c), C(0xff701e3c), C(0xffcc4450), C(0xfffb5c50)],
  ),
  (
    880,
    [395, 460, 508, 625],
    [C(0x00701e3c), C(0x00701e3c), C(0x00cc4450), C(0x00fb5c50)],
  ),
];

/// The point [u] of the way along the trail [s] of the way across a bundle:
/// a smooth curve through the points the guides pass at the [stations].
Offset _trail(
  List<_Guide> guides,
  List<double> stations,
  double s,
  double u,
  double road,
) {
  var i = 0;
  while (i < guides.length - 2 && s > guides[i + 1].$1) {
    i++;
  }
  final (from, a) = guides[i];
  final (to, b) = guides[i + 1];
  final t = (s - from) / (to - from);
  final last = stations.length - 1;
  final p = [for (var j = 0; j <= last; j++) Offset.lerp(a[j], b[j], t)!];

  Offset step(int j) => (p[j + 1] - p[j]) / (stations[j + 1] - stations[j]);
  Offset slope(int j) {
    if (j == 0) return step(0) * 2 - slope(1);
    if (j == last) return step(last - 1) * 2 - slope(last - 1);
    final before = stations[j] - stations[j - 1];
    final after = stations[j + 1] - stations[j];
    return (step(j - 1) * after + step(j) * before) / (before + after);
  }

  var j = 0;
  while (j < last - 1 && u > stations[j + 1]) {
    j++;
  }
  final span = stations[j + 1] - stations[j];
  final x = (u - stations[j]) / span;
  final y = 1 - x;
  final q = p[j] * (y * y * (1 + 2 * x)) +
      slope(j) * (span * x * y * y) +
      p[j + 1] * (x * x * (3 - 2 * x)) -
      slope(j + 1) * (span * x * x * y);
  return _part(q, road);
}

/// Moves the point [p] away from the middle of the road, or towards it when
/// [road] is under 1. The push grows down the picture and ends at its sides.
Offset _part(Offset p, double road) {
  const middle = 570.0;
  final (reach, most) =
      p.dx < middle ? (middle, 160.0) : (_width - middle, 340.0);
  final side = ((p.dx - middle) / reach).clamp(-1.0, 1.0);
  final near = smooth((p.dy - 560) / 420);
  final ease = 1 - side * side;
  final push = (road - 1) * most * near * side * ease * ease;
  return Offset((p.dx + push) / _width, p.dy / _height);
}

/// The colour of a row with its difference from the rows around it scaled by
/// [contrast]. Its opacity stays.
Color _streak(List<_Row> rows, int row, int col, double contrast) {
  var r = 0.0;
  var g = 0.0;
  var b = 0.0;
  var sum = 0.0;
  for (var i = 0; i < rows.length; i++) {
    final span =
        rows[math.min(i + 1, rows.length - 1)].$1 - rows[math.max(i - 1, 0)].$1;
    final w = span * bell(rows[i].$1 - rows[row].$1, 0.05);
    final c = rows[i].$2[col];
    r += c.r * w;
    g += c.g * w;
    b += c.b * w;
    sum += w;
  }
  final own = rows[row].$2[col];
  double push(double mean, double v) =>
      (mean + (v - mean) * contrast).clamp(0.0, 1.0);
  return Color.from(
    alpha: own.a,
    red: push(r / sum, own.r),
    green: push(g / sum, own.g),
    blue: push(b / sum, own.b),
  );
}

/// Trails side by side, one row a trail.
OMeshRect _bundle(
  List<_Guide> guides,
  List<double> stations,
  List<double> runs,
  List<_Row> rows, {
  required double contrast,
  required double road,
}) =>
    surface(
      cols: runs.length,
      rows: rows.length,
      us: runs,
      smoothColors: false,
      at: (row, u) => _trail(guides, stations, rows[row].$1, u, road),
      color: (row, col, _) => _streak(rows, row, col, contrast),
    );

OMeshRect _sky() => grid(
      _skyRows.first.$2.length,
      _skyRows.length,
      straight: true,
      at: (c, r) => _unit(_skyRows[r].$2[c], _skyRows[r].$1),
      color: (c, r) => _skyRows[r].$3[c],
    );

OMeshRect _wall() => grid(
      3,
      _wallRows.length,
      straight: true,
      smoothColors: false,
      at: (c, r) {
        final (heights, ends, _) = _wallRows[r];
        return _unit(c == 0 ? -4 : ends[c - 1], heights[c]);
      },
      color: (c, r) => _wallRows[r].$3[c],
    );

OMeshRect _blocks(List<(double, List<double>, List<Color>)> columns) => grid(
      columns.length,
      columns.first.$2.length,
      straight: true,
      at: (c, r) => _unit(columns[c].$1, columns[c].$2[r]),
      color: (c, r) => columns[c].$3[r],
    );

/// Where the rays run together, and the heights of that point for the rays of
/// the wall and for the lowest rays; it slides from one to the other.
const double _meetX = 520;
const double _meetHigh = 488;
const double _meetLow = 527;

OMeshRect _fan() => grid(
      3,
      _rays.length,
      straight: true,
      smoothColors: false,
      at: (c, r) {
        final (y, places, _) = _rays[r];
        final x = c < 2 ? places[c] : _width + 8;
        final slide = ((y - 600) / 130).clamp(0.0, 1.0);
        final meet = lerpD(_meetLow, _meetHigh, slide);
        return _unit(x, lerpD(meet, y, (x - _meetX) / (_width - _meetX)));
      },
      color: (c, r) => _rays[r].$3[c],
    );

List<OMeshRect> _build(List<double> k) {
  final [contrast, road] = k;
  return [
    _sky(),
    _wall(),
    _blocks(_streetBlocks),
    _blocks(_slivers),
    _fan(),
    _bundle(
      _rightGuides,
      _rightStations,
      _rightRuns,
      _rightRows,
      contrast: contrast,
      road: road,
    ),
    _bundle(
      _bendGuides,
      _bendStations,
      _bendRuns,
      _bendRows,
      contrast: contrast,
      road: road,
    ),
    _bundle(
      _leftGuides,
      _leftStations,
      _leftRuns,
      _leftRows,
      contrast: contrast,
      road: road,
    ),
  ];
}
