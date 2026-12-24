import 'dart:math' as math;
import 'dart:ui';

import 'package:example/gallery/entry.dart';
import 'package:example/gallery/mesh_kit.dart';
import 'package:mesh/mesh.dart';

const warpGrain = OMeshGrain(
  amount: 0.014,
  scatter: 0.5,
  shadows: 0.5,
  highlights: 0.6,
);

final GalleryEntry warpEntry = stillLayers(
  'Warp',
  'Two fans of streaks open into a full circle; a tight stack of short bright '
      'streaks and ribbons of thin lines lie over the point they leave from.',
  (k) => [
    _fan(_upper, _aboveLine, 0, k[0]),
    _fan(_lower, _belowLine, 3, k[0], OMeshColorSpace.linear),
    _stack(k[0]),
    _ribbon(_fine, k[0], k[1]),
    _ribbon(_crisp, k[0], k[1]),
    _ribbon(_curves, k[0], k[1]),
    _ribbon(_arcs, k[0], k[1]),
    _ribbon(_rays, k[0], k[1]),
  ],
  knobs: const [
    Knob('Swirl', 0, min: -0.12, max: 0.12),
    Knob('Lines', 1, max: 2.5),
  ],
  aspect: _w / _h,
);

/// The size of the picture that every point below is written in.
const _w = 1232.0;
const _h = 928.0;

/// The level line the streaks leave from.
const _lineLeft = 590.0;
const _lineRight = 960.0;
const _lineY = 620.0;

/// Its colors from left to right, for the streaks above and below it.
const _aboveLine = [
  C(0xff7f6ad6),
  C(0xffb866c0),
  C(0xffc46cd0),
  C(0xffdc64d8),
  C(0xffe05688),
  C(0xff8c2a50),
];
const _belowLine = [
  C(0xff7f6ad6),
  C(0xffb05a90),
  C(0xffc83c4c),
  C(0xffc43a50),
  C(0xffa83060),
  C(0xff8c2a50),
];

/// One streak: where on that line it starts, the five points it runs through
/// after that, and its color at each of them.
typedef _Ray = (double, List<Offset>, List<int>);

/// The two streaks that leave from the ends of the line. They belong to both
/// halves of the circle.
const _Ray _leftSeam = (
  590,
  [
    Offset(570, 621),
    Offset(500, 632),
    Offset(395, 643),
    Offset(215, 648),
    Offset(-15, 650),
  ],
  [0xff7769d7, 0xff5955cb, 0xff383eb8, 0xff1d268c, 0xff0e1468],
);

const _Ray _rightSeam = (
  960,
  [
    Offset(1000, 622),
    Offset(1040, 632),
    Offset(1085, 639),
    Offset(1150, 643),
    Offset(1245, 645),
  ],
  [0xff7c172c, 0xff531032, 0xff440e2d, 0xff400d2d, 0xff400c2a],
);

/// Where the straight streaks at the upper right point back to.
const _source = Offset(830, 575);

/// A straight streak that leaves the line at [start], [degrees] above level.
/// Its last point lies just past the right or the top edge of the picture,
/// whichever comes first. With [end] it bends to that many degrees on the way.
_Ray _beam(double start, double degrees, List<int> colors, {double? end}) {
  final last = (end ?? degrees) * math.pi / 180;
  final length =
      math.min(420 / math.cos(last), 595 / math.max(0.01, math.sin(last)));
  Offset at(double t) =>
      _source +
      Offset.fromDirection(
        -lerpD(degrees * math.pi / 180, last, t),
        lerpD(100, length, t),
      );
  return (
    start,
    [
      _source + Offset.fromDirection(-degrees * math.pi / 180, 48),
      for (final t in const [0.0, 0.2, 0.56, 1.0]) at(t),
    ],
    colors,
  );
}

/// The streaks that open above the line, right to left.
final List<_Ray> _upper = [
  _rightSeam,
  // The red, the orange and the pink of the fan on the right.
  _beam(
    890,
    -3,
    [0xffe554aa, 0xffd53c6a, 0xffcd2b2d, 0xffc72928, 0xffbb282c],
  ),
  _beam(
    874,
    4,
    [0xffe256b0, 0xffe54567, 0xffe53d36, 0xffec4a37, 0xfff55e49],
  ),
  _beam(
    864,
    11.4,
    [0xffe25ba7, 0xffec5363, 0xfff55e3f, 0xfff56f50, 0xfff6805f],
    end: 10.9,
  ),
  _beam(
    857,
    14.8,
    [0xffe0529e, 0xfff0606c, 0xfff3684d, 0xfffa8e70, 0xfff9a97f],
    end: 14.4,
  ),
  _beam(
    851,
    20.3,
    [0xffe05093, 0xffed647a, 0xfff4837d, 0xfff298a6, 0xfff2a7b6],
  ),
  _beam(
    845,
    25,
    [0xffdb4e8a, 0xffe85881, 0xffe96b8b, 0xffdc6ea5, 0xffd26db6],
  ),
  _beam(
    840,
    32,
    [0xffd44985, 0xffdb5286, 0xffd860a0, 0xffc264c4, 0xffa56de1],
  ),
  // Pink and lavender meet between these two.
  _beam(
    837,
    38,
    [0xffcf4887, 0xffd2579b, 0xffc86bcb, 0xffb175e9, 0xff9a80ec],
    end: 34.8,
  ),
  _beam(
    834,
    41,
    [0xffcd4988, 0xffcd5aa7, 0xffbe73e0, 0xffa676ee, 0xff9681f2],
    end: 36.4,
  ),
  // Violet and blue, down to the dim veil.
  _beam(
    829,
    48,
    [0xffc5498a, 0xffc158b8, 0xffa472ee, 0xff7f71f2, 0xff5a63e6],
    end: 46.5,
  ),
  _beam(
    824,
    55.2,
    [0xffbd498f, 0xffb158be, 0xff8468ec, 0xff504acc, 0xff2c3fba],
  ),
  _beam(
    820,
    66,
    [0xffb54b96, 0xff9b4ca8, 0xff544bbe, 0xff2536a0, 0xff192d95],
  ),
  _beam(
    815,
    78,
    [0xffa84595, 0xff7e4393, 0xff303979, 0xff141d63, 0xff0c1556],
  ),
  ..._upperLeft,
];

/// The streaks above the line from the upright edge to the left.
const List<_Ray> _upperLeft = [
  // The upright edge.
  (
    797,
    [
      Offset(799, 577),
      Offset(799, 530),
      Offset(797, 450),
      Offset(792, 270),
      Offset(785, -15),
    ],
    [0xffbc60e0, 0xff883a96, 0xff1b2059, 0xff030e3c, 0xff00061e],
  ),
  (
    793,
    [
      Offset(789, 569),
      Offset(781, 520),
      Offset(780, 445),
      Offset(760, 270),
      Offset(715, -15),
    ],
    [0xff8e5ef0, 0xff54309c, 0xff151c65, 0xff030929, 0xff000314],
  ),
  // The blue arc, crisp along its upper edge.
  (
    790,
    [
      Offset(787, 566),
      Offset(735, 517),
      Offset(674, 452),
      Offset(600, 330),
      Offset(500, -15),
    ],
    [0xff8260ee, 0xff4c36c4, 0xff131b65, 0xff030720, 0xff000004],
  ),
  (
    784,
    [
      Offset(772, 565),
      Offset(718, 521),
      Offset(652, 452),
      Offset(588, 362),
      Offset(440, -15),
    ],
    [0xff8b79f4, 0xff5e5cf0, 0xff1e2388, 0xff060c2e, 0xff000105],
  ),
  (
    774,
    [
      Offset(738, 572),
      Offset(676, 525),
      Offset(614, 453),
      Offset(545, 345),
      Offset(330, -15),
    ],
    [0xffa59afe, 0xff6462ed, 0xff181d77, 0xff040a1e, 0xff000106],
  ),
  (
    762,
    [
      Offset(694, 566),
      Offset(640, 533),
      Offset(575, 470),
      Offset(480, 350),
      Offset(-30, -30),
    ],
    [0xffb080f6, 0xff6743a8, 0xff201862, 0xff02080f, 0xff020106],
  ),
  // The dark red rays.
  (
    756,
    [
      Offset(676, 560),
      Offset(592, 520),
      Offset(455, 440),
      Offset(270, 345),
      Offset(-15, 210),
    ],
    [0xffb274ef, 0xff56245c, 0xff190909, 0xff0d0403, 0xff0a0000],
  ),
  (
    752,
    [
      Offset(684, 568),
      Offset(592, 534),
      Offset(450, 480),
      Offset(255, 405),
      Offset(-15, 305),
    ],
    [0xffb87cf0, 0xff733073, 0xff401319, 0xff250604, 0xff180405],
  ),
  (
    748,
    [
      Offset(690, 578),
      Offset(588, 549),
      Offset(443, 511),
      Offset(233, 448),
      Offset(-15, 366),
    ],
    [0xffca89f6, 0xffa24a8c, 0xff691d2f, 0xff370f13, 0xff21060d],
  ),
  (
    734,
    [
      Offset(675, 587),
      Offset(580, 567),
      Offset(432, 532),
      Offset(227, 478),
      Offset(-15, 401),
    ],
    [0xffbc60d7, 0xff883b72, 0xff3c1b28, 0xff1c080e, 0xff180602],
  ),
  // The level blue streak.
  (
    705,
    [
      Offset(645, 597),
      Offset(528, 589),
      Offset(400, 580),
      Offset(215, 571),
      Offset(-15, 561),
    ],
    [0xff954ab1, 0xff54368b, 0xff2b2375, 0xff101354, 0xff090c3b],
  ),
  (
    675,
    [
      Offset(634, 602),
      Offset(525, 602),
      Offset(400, 599),
      Offset(215, 587),
      Offset(-15, 574),
    ],
    [0xff8e4eb3, 0xff6752c7, 0xff4a46cd, 0xff242bac, 0xff12197b],
  ),
  (
    640,
    [
      Offset(625, 609),
      Offset(522, 613),
      Offset(400, 616),
      Offset(215, 608),
      Offset(-15, 598),
    ],
    [0xff9a67cf, 0xff7975ee, 0xff6066f2, 0xff3b43d6, 0xff1b229c],
  ),
  _leftSeam,
];

/// The streaks that open below the line, left to right.
const List<_Ray> _lower = [
  _leftSeam,
  (
    620,
    [
      Offset(585, 636),
      Offset(500, 650),
      Offset(390, 670),
      Offset(212, 692),
      Offset(-15, 718),
    ],
    [0xff8f58aa, 0xff7853a8, 0xff423084, 0xff1b1a58, 0xff0e113c],
  ),
  // The pink streak, crisp on both sides.
  (
    660,
    [
      Offset(600, 648),
      Offset(500, 670),
      Offset(388, 706),
      Offset(212, 755),
      Offset(-15, 811),
    ],
    [0xffc55f93, 0xff9e579b, 0xff884a9c, 0xff5a2f7a, 0xff301951],
  ),
  (
    690,
    [
      Offset(615, 656),
      Offset(500, 690),
      Offset(386, 721),
      Offset(212, 776),
      Offset(-15, 840),
    ],
    [0xffd57fb0, 0xffe0a1d5, 0xffdd76c0, 0xffc93a85, 0xff791c49],
  ),
  (
    708,
    [
      Offset(618, 660),
      Offset(500, 698),
      Offset(386, 728),
      Offset(212, 789),
      Offset(-15, 867),
    ],
    [0xffd787b1, 0xffe8b0de, 0xffdf7dc5, 0xffc13c8c, 0xff5e1a52],
  ),
  (
    722,
    [
      Offset(622, 664),
      Offset(501, 705),
      Offset(388, 736),
      Offset(214, 797),
      Offset(-15, 876),
    ],
    [0xffef9aa2, 0xffdfb2ef, 0xffbc79df, 0xff5f349c, 0xff211753],
  ),
  // The pale violet streak below it.
  (
    735,
    [
      Offset(628, 670),
      Offset(508, 717),
      Offset(400, 758),
      Offset(240, 830),
      Offset(-15, 935),
    ],
    [0xfff4ac9f, 0xffe0c2fa, 0xffb28aef, 0xff6130af, 0xff301a5a],
  ),
  (
    748,
    [
      Offset(636, 677),
      Offset(520, 726),
      Offset(415, 770),
      Offset(270, 845),
      Offset(70, 945),
    ],
    [0xffe08faf, 0xffb98bdf, 0xff8c7cee, 0xff5a2c88, 0xff421e5a],
  ),
  (
    760,
    [
      Offset(648, 686),
      Offset(535, 736),
      Offset(430, 782),
      Offset(290, 852),
      Offset(118, 945),
    ],
    [0xffb04260, 0xff8e3160, 0xff6a2458, 0xff4c1532, 0xff541a36],
  ),
  // The dark floor: red near the bar, one dim blue ray, then black.
  (
    772,
    [
      Offset(656, 694),
      Offset(560, 746),
      Offset(455, 800),
      Offset(325, 868),
      Offset(160, 945),
    ],
    [0xff782344, 0xff441336, 0xff351027, 0xff2b0b1c, 0xff2a0b18],
  ),
  (
    794,
    [
      Offset(686, 697),
      Offset(608, 758),
      Offset(512, 826),
      Offset(412, 889),
      Offset(325, 945),
    ],
    [0xffa62f52, 0xff421a50, 0xff141440, 0xff10133c, 0xff0d0f35],
  ),
  (
    808,
    [
      Offset(726, 706),
      Offset(669, 766),
      Offset(608, 842),
      Offset(560, 898),
      Offset(515, 945),
    ],
    [0xff4c1428, 0xff0f0a1f, 0xff04071b, 0xff03061b, 0xff02051a],
  ),
  (
    813,
    [
      Offset(770, 690),
      Offset(743, 730),
      Offset(727, 785),
      Offset(720, 855),
      Offset(728, 945),
    ],
    [0xff88203f, 0xff2e0e28, 0xff120a20, 0xff060820, 0xff02071f],
  ),
  (
    820,
    [
      Offset(788, 682),
      Offset(766, 722),
      Offset(753, 778),
      Offset(756, 850),
      Offset(768, 945),
    ],
    [0xffa0254c, 0xff55184e, 0xff1c1046, 0xff0c0b36, 0xff090c3a],
  ),
  // The purple streak that turns down.
  (
    828,
    [
      Offset(804, 682),
      Offset(790, 722),
      Offset(780, 780),
      Offset(795, 850),
      Offset(818, 945),
    ],
    [0xffa82f6c, 0xff5d1f69, 0xff20103d, 0xff0f0e36, 0xff0b0e37],
  ),
  (
    834,
    [
      Offset(816, 678),
      Offset(803, 720),
      Offset(811, 780),
      Offset(836, 850),
      Offset(872, 945),
    ],
    [0xffa62854, 0xff6d1c57, 0xff31115c, 0xff2b0f4c, 0xff280d40],
  ),
  (
    838,
    [
      Offset(836, 676),
      Offset(825, 716),
      Offset(838, 780),
      Offset(872, 850),
      Offset(930, 945),
    ],
    [0xff881d3e, 0xff520d25, 0xff2d0a1f, 0xff250922, 0xff190513],
  ),
  (
    842,
    [
      Offset(852, 680),
      Offset(872, 730),
      Offset(945, 805),
      Offset(1070, 875),
      Offset(1290, 985),
    ],
    [0xff6c1634, 0xff2d0718, 0xff14040f, 0xff11010e, 0xff0e020f],
  ),
  // The dim blue streak, then the bright one with a crisp lower edge.
  (
    845,
    [
      Offset(876, 692),
      Offset(950, 728),
      Offset(1020, 756),
      Offset(1120, 801),
      Offset(1250, 857),
    ],
    [0xff48122c, 0xff1e0c27, 0xff1a0b2c, 0xff180a2a, 0xff13051f],
  ),
  (
    849,
    [
      Offset(882, 681),
      Offset(955, 712),
      Offset(1030, 740),
      Offset(1128, 784),
      Offset(1250, 832),
    ],
    [0xff4a1748, 0xff271a62, 0xff252280, 0xff1f2286, 0xff1a1d78],
  ),
  (
    854,
    [
      Offset(882, 662),
      Offset(958, 696),
      Offset(1035, 725),
      Offset(1130, 760),
      Offset(1250, 797),
    ],
    [0xff611948, 0xff2c1458, 0xff231f76, 0xff262694, 0xff262e9f],
  ),
  (
    860,
    [
      Offset(888, 656),
      Offset(962, 688),
      Offset(1037, 714),
      Offset(1131, 746),
      Offset(1250, 781),
    ],
    [0xff6f3885, 0xff413eb4, 0xff3f4cd2, 0xff4d65ee, 0xff5a75fb],
  ),
  (
    905,
    [
      Offset(935, 648),
      Offset(985, 661),
      Offset(1052, 674),
      Offset(1138, 690),
      Offset(1250, 704),
    ],
    [0xff64245f, 0xff38215f, 0xff2a2474, 0xff27298c, 0xff272b94],
  ),
  _rightSeam,
];

/// Where the points of every streak of the stack lie across the picture.
const _stackX = [600.0, 675.0, 745.0, 825.0, 910.0, 1010.0];

/// The short streaks of the stack, top to bottom: how far down each of its
/// points lies, and the color there. The ends and the outer streaks are
/// see-through.
const List<(List<double>, List<int>)> _streaks = [
  (
    [543, 551, 566, 560, 564, 585],
    [0x00a04694, 0x00c47aea, 0x00ab97fa, 0x00d45ce0, 0x00e05cae, 0x00bc2529],
  ),
  (
    [558, 568, 581, 585, 588, 592],
    [0x00a04694, 0xffc47aea, 0xffab97fa, 0xffc490f5, 0xffd44874, 0x00bc2529],
  ),
  (
    [573, 579, 589, 593, 594.5, 598],
    [0x00994481, 0xffcb76e7, 0xffb382f7, 0xffbc88f7, 0xffb94ca6, 0x00aa2029],
  ),
  (
    [598, 599, 600.5, 602, 602, 605],
    [0x0074439c, 0xff9c4cc4, 0xffb65ce0, 0xffc454d6, 0xffb03a88, 0x00981a2f],
  ),
  (
    [606, 608, 609, 609, 607, 609],
    [0x008b64d1, 0xffb074de, 0xffd496f6, 0xffd27be8, 0xffb84283, 0x00921b2f],
  ),
  (
    [613, 614, 615, 613, 612, 613],
    [0x009474dd, 0xffb780e3, 0xffca92ec, 0xffd68ee0, 0xffb64188, 0x008c192b],
  ),
  (
    [626, 627, 625, 624, 622, 621],
    [0x007e5dc0, 0xffa4529c, 0xffb654a4, 0xffdc62ae, 0xffc63c6c, 0x0075162e],
  ),
  (
    [644, 640, 634, 630.5, 628, 626],
    [0x00bb5794, 0xffde7ca2, 0xffe67498, 0xffea7ca2, 0xffbb6e8e, 0x00641338],
  ),
  (
    [667, 652, 641.5, 636, 632, 632],
    [0x00edb7bf, 0xffeb908e, 0xffe07872, 0xffe7717b, 0xffae4775, 0x005e1740],
  ),
  (
    [678, 660, 646, 640, 636, 636],
    [0x00f1bdc8, 0xfff4977a, 0xffef605b, 0xffdd556b, 0xffa93d70, 0x0056123b],
  ),
  (
    [694, 672, 663, 650, 643, 641],
    [0x00cc75c0, 0xffc9485e, 0xffd23b50, 0xffcb4872, 0xff953472, 0x0046103f],
  ),
  (
    [712, 690, 692, 670, 652, 648],
    [0x00cc75c0, 0x00c9485e, 0x00c02c44, 0x00c03050, 0x00903060, 0x0046103f],
  ),
];

/// A point of a line of light: where it is, half its width, and its color.
/// A point with no width is a tip, where one line ends and the next begins.
typedef _Bead = (double, double, double, int);

/// The red line on the floor, and the strands of the pink and violet beams.
const List<_Bead> _fine = [
  // The red line on the floor.
  (345, 928, 0, 0x00203038),
  (500, 806, 3.5, 0x48482434),
  (618, 724, 3.5, 0xa0a83034),
  (696, 678, 8, 0xe8d6343a),
  (775, 650, 5, 0xd0e03c48),
  (985, 621, 0, 0x00b02840),
  // The gold crest, the gap below it, the orange, and pale strands.
  (925, 626.8, 1.7, 0xb0d8a098),
  (725, 641.5, 2.4, 0xb0f4a884),
  (600, 667, 4, 0xe0f4c4c8),
  (500, 696, 4, 0xb0f0b0d8),
  (380, 730, 0, 0x00e080c8),
  (500, 703.5, 3, 0xc0d498e4),
  (665, 657.5, 2, 0xe0e87060),
  (800, 637, 0, 0x00f06050),
  (700, 655, 5, 0xf0ff7050),
  (620, 676, 7, 0xe0ffb8a4),
  (535, 704, 9, 0xc0f2dafa),
  (405, 763, 10, 0x60a094ff),
  (265, 825, 14, 0x007860f0),
];

/// The thin level lines of the stack, and the long line at the left.
const List<_Bead> _crisp = [
  // A light row of the blue beam that runs on into the stack.
  (40, 586, 0, 0x003038c0),
  (350, 607, 9, 0x50747cff),
  (545, 606, 1.4, 0x808c8cf4),
  // Rose and lavender lines, and pale ticks at the far end.
  (735, 608.8, 1.7, 0xe0dca8fc),
  (855, 609, 0, 0x00d088dc),
  (765, 602.5, 2.2, 0xb0da74dc),
  (640, 592, 0, 0x00a050c0),
  (730, 594.5, 1.8, 0x90e090ec),
  (830, 597, 0, 0x00d070d0),
  (882, 591, 2.2, 0x90dc88e4),
  (928, 593, 0, 0x00c86890),
  (890, 597, 1.7, 0x70dc80c4),
  (850, 601.5, 0, 0x00c04c98),
  (942, 604.5, 1.7, 0x80d47cac),
  (988, 608, 0, 0x00c83048),
  // A red line that runs back through the stack, and a pale one.
  (925, 617, 2, 0xc0e84860),
  (800, 625, 1.7, 0xb0e04474),
  (670, 630, 0, 0x00c84880),
  (765, 621, 1.6, 0x90e6a4ec),
  (868, 611, 0, 0x00f0b0e8),
  // White light over the middle, and a pale tick beside it.
  (822, 614.3, 2, 0xfffcf0ff),
  (712, 618, 0, 0x00e8c8f4),
  (692, 621.2, 1.5, 0x80c4c0e4),
  (645, 624, 0, 0x00a878c8),
  // The long violet-blue line.
  (470, 650.5, 1.5, 0x905c50cc),
  (-15, 700.5, 1.4, 0x382c2c88),
];

/// A narrow red strand, and the lines that turn down from the middle.
const List<_Bead> _curves = [
  // The red strand under the crest.
  (560, 733, 0, 0x00702040),
  (650, 689, 3, 0xb0c83450),
  (745, 652, 2, 0xe0ec4848),
  (860, 636, 0, 0x00d84458),
  // The violet streaks that turn down.
  (795, 669, 2, 0xd0c43c60),
  (766, 706, 2, 0xc0a42c58),
  (756, 765, 5, 0xe04428a4),
  (763, 860, 3, 0x7830209c),
  (800, 1040, 0, 0x00141450),
  (780, 900, 17, 0x60221c80),
  (765, 815, 13, 0x50402698),
  (767, 735, 8, 0x506c2a84),
  (850, 650, 0, 0x00c84470),
  // The lit edge of the purple one.
  (817, 672, 2.4, 0xa0cc4474),
  (813, 700, 3, 0x58902850),
  (826, 736, 0, 0x00501030),
];

/// Thin lines over the arc.
const List<_Bead> _arcs = [
  (793, 541, 0, 0x00c060d0),
  (818, 552.5, 1.5, 0xf0e490e4),
  (882, 568, 0, 0x00e87098),
  (862, 560, 2.4, 0xffe49ce8),
  (835, 546, 1.5, 0xe0dc60b4),
  (797, 512, 1.1, 0xa0c0409c),
  (757, 450, 0.9, 0x58383c98),
  (716, 366, 0, 0x00304090),
];

/// A pale tick, then thin straight rays inside the red and the orange.
const List<_Bead> _rays = [
  (889, 566.5, 0, 0x00e87098),
  (905, 571, 1.2, 0xc0f8a0b0),
  (922, 577, 0, 0x00f07080),
  (925, 556, 0, 0x00f86a48),
  (1010, 509, 5, 0x90f89a90),
  (1130, 463, 7, 0x90f6aab0),
  (1400, 376, 0, 0x00f0a8d0),
];

/// The stack of short streaks that hides where the fans meet.
OMeshRect _stack(double swirl) => surface(
      cols: _stackX.length,
      rows: _streaks.length,
      space: OMeshColorSpace.linear,
      at: (r, u) => _place(
        _through(
          [
            for (final (i, x) in _stackX.indexed) Offset(x, _streaks[r].$1[i]),
          ],
          u,
        ),
        swirl,
      ),
      color: (r, c, _) => C(_streaks[r].$2[c]),
    );

/// A run of streaks from the line to the edges of the picture: every row is
/// one streak. They start in the colors [line], and up to [overlap] above the
/// line in its middle, so no gap shows between two fans.
OMeshRect _fan(
  List<_Ray> rays,
  List<Color> line,
  double overlap,
  double swirl, [
  OMeshColorSpace? space,
]) {
  double along(double x) => (x - _lineLeft) / (_lineRight - _lineLeft);
  return surface(
    cols: 6,
    rows: rays.length,
    space: space,
    at: (r, u) {
      final (x, points, _) = rays[r];
      final y = _lineY - overlap * math.sin(math.pi * along(x));
      return _place(_through([Offset(x, y), ...points], u), swirl);
    },
    color: (r, c, _) {
      final (x, _, colors) = rays[r];
      return c == 0 ? ramp(line, along(x)) : C(colors[c - 1]);
    },
  );
}

/// Where the streaks turn around.
const _hub = Offset(790, 620);

/// [p] as a fraction of the picture, turned around the hub by [swirl]. The
/// turn grows with the distance from the hub. The far points also move
/// outwards, 2.6 times as fast as they turn, so the turned picture still fills
/// the box. The turn is full at 1 / 1.7 of the way to an edge.
Offset _place(Offset p, double swirl) {
  final d = p - _hub;
  final across = d.dx.abs() / (d.dx < 0 ? _hub.dx : _w - _hub.dx);
  final down = d.dy.abs() / (d.dy < 0 ? _hub.dy : _h - _hub.dy);
  final out = smooth(1.7 * math.sqrt(across * across + down * down));
  final cos = math.cos(swirl * out);
  final sin = math.sin(swirl * out);
  final grown = d * (1 + 2.6 * swirl.abs() * out);
  return Offset(
    (_hub.dx + grown.dx * cos - grown.dy * sin) / _w,
    (_hub.dy + grown.dx * sin + grown.dy * cos) / _h,
  );
}

/// The point at [u], from 0 to 1, of a smooth curve through [points].
Offset _through(List<Offset> points, double u) {
  final last = points.length - 1;
  final i = (u * last).floor().clamp(0, last - 1);
  final t = u * last - i;
  Offset slope(int n) => n <= 1
      ? points[n + 1] - points[n]
      : n == last
          ? points[last] - points[last - 1]
          : (points[n + 1] - points[n - 1]) / 2;
  final t2 = t * t;
  final t3 = t2 * t;
  return points[i] * (2 * t3 - 3 * t2 + 1) +
      slope(i) * (t3 - 2 * t2 + t) +
      points[i + 1] * (3 * t2 - 2 * t3) +
      slope(i + 1) * (t3 - t2);
}

/// Lines of light in one ribbon of three rows: the middle row carries the
/// colors, the outer two are see-through. The lines follow each other from
/// tip to tip. [strength] scales how solid they are, and above 1 their width
/// too.
OMeshRect _ribbon(List<_Bead> beads, double swirl, double strength) {
  final width = math.max<double>(1, strength);
  Offset point(int i) => Offset(beads[i].$1, beads[i].$2);

  final vertices = <OVertex>[];
  for (var row = 0; row < 3; row++) {
    for (final (i, bead) in beads.indexed) {
      final p = point(i);
      final back = i == 0 ? Offset.zero : p - point(i - 1);
      final ahead = i == beads.length - 1 ? Offset.zero : point(i + 1) - p;
      final tip = bead.$3 == 0;
      final along = (back + ahead) / math.max(1, (back + ahead).distance);
      final side =
          tip ? Offset.zero : Offset(-along.dy, along.dx) * bead.$3 * width;
      final from = p + side * (row - 1.0);

      // Measured on the turned picture, so a line has no corner at a bead.
      Offset slope(Offset v) =>
          (_place(from + v / 100, swirl) - _place(from - v / 100, swirl)) * 50;
      final at = _place(from, swirl);
      final east = at + slope(tip ? ahead : along * ahead.distance) / 3;
      final west = at - slope(tip ? back : along * back.distance) / 3;
      final across = slope(side) / 3;
      vertices.add(
        BezierOVertex(
          at.dx,
          at.dy,
          north: _vertex(at - across),
          east: _vertex(east),
          south: _vertex(at + across),
          west: _vertex(west),
        ),
      );
    }
  }
  return OMeshRect(
    width: beads.length,
    height: 3,
    colorSpace: OMeshColorSpace.linear,
    vertices: vertices,
    colors: [
      for (var row = 0; row < 3; row++)
        for (final bead in beads) _solid(C(bead.$4), row == 1 ? strength : 0),
    ],
  );
}

OVertex _vertex(Offset p) => OVertex(p.dx, p.dy);

/// [color] with its opacity times [strength], at most full.
Color _solid(Color color, double strength) =>
    color.withValues(alpha: math.min(1, color.a * strength));
